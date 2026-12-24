# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "pillow"]
# ///
"""Tách tranh pixel của 12 nhân vật cũ thành các lớp phối được với nhau, căn về cùng một đầu và một thân.

Tranh gốc và mặt nạ vùng màu đọc từ commit SOURCE. Khuôn đầu, dáng người chuẩn là nhân vật c1.
Ra sprites/avatar/ (khung 180x240):
- body/<món>.png: các dáng xếp ngang theo FRAMES; áo gồm cả bàn tay.
- head/<món>.png: hai ô, nhìn từ trước và từ sau. Tóc có hai hàng: phần nằm sau người, rồi phần trước.
- rig.json: chỗ đặt đầu ở từng dáng và độ sáng trung bình để đổi màu.
Alpha 255 là màu cố định; 254 - n là vùng đổi màu số n trong PARTS.
Chạy: uv run tools/build_avatar.py
"""
import io
import json
import subprocess
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

SOURCE = "e245c68"
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "sprites/avatar"
W, H = 180, 240
FRAMES = ["idle_se", "idle_nw", "walk_se_0", "walk_se_1", "walk_se_2", "walk_se_3", "walk_nw_0", "walk_nw_1",
          "walk_nw_2", "walk_nw_3", "sit_typing_se", "sit_typing_nw", "sit_chill_se", "sit_floor_se"]
PARTS = ["skin", "hair", "eye", "top", "bottom", "shoe"]
SKIN, HAIR, EYE, TOP, BOTTOM, SHOE = range(6)
FIXED = -1
M_HAIR, M_SKIN, M_TOP, M_BOTTOM = 1, 2, 3, 4
FACE = []  # vùng da mặt chuẩn nhìn từ trước, để cắt phần mắt lấn ra ngoài mặt
INK = np.array([20, 13, 22])
YY, XX = np.mgrid[:H, :W]

# Mốc đầu của từng nhân vật: (mép mặt, cằm) nhìn trước, (mép má, cằm) nhìn sau, hệ số phóng về cỡ đầu c1
HEAD = {
    1: ((131, 120), (47, 117), 1.0), 2: ((132, 119), (48, 117), 1.0), 4: ((133, 118), (46, 121), 1.0),
    5: ((130, 115), (47, 113), 1.0), 8: ((132, 111), (48, 107), 1.0), 9: ((130, 103), (55, 103), 1.19),
    10: ((141, 101), (49, 100), 1.1), 12: ((128, 92), (55, 88), 1.23),
}
EYES_AT = {1: ((86, 95), (120, 90)), 2: ((90, 97), (121, 91)), 4: ((94, 93), (125, 87)), 5: ((94, 89), (122, 84)),
           8: ((92, 82), (123, 78)), 12: ((92, 69), (117, 65))}
MOUTH_AT = {1: (107, 111), 8: (108, 100), 10: (121, 95)}

TOPS = {"knit": 1, "sweater": 2, "cardigan": 8}
BOTTOMS = {"slim": 1, "jogger": 9, "skirt": 10}
HAIRS = {"messy": 1, "part": 2, "long": 4, "bob": 5}
EYES = {"round": 1, "sparkle": 4, "smile": 12}
MOUTHS = {"soft": 1, "sweet": 10, "grin": 8}
REORDER = {"walk_nw_0": "walk_nw_1", "walk_nw_1": "walk_nw_3", "walk_nw_3": "walk_nw_0"}
USED = [1, 2, 4, 5, 8, 9, 10, 12]
# (nhân vật, dáng) -> (nhân vật, dáng) lấy thay vì hình gốc lỗi: tay bắt chéo, mất bàn tay, cốc trùng màu áo
SWAP = {(2, "walk_se_3"): (2, "idle_se"), (2, "idle_nw"): (2, "walk_nw_0"), (1, "sit_chill_se"): (5, "sit_chill_se")}


def git_png(path):
    data = subprocess.run(["git", "show", f"{SOURCE}:sprites/characters/{path}.png"], cwd=ROOT, check=True, capture_output=True).stdout
    return np.array(Image.open(io.BytesIO(data)))


def lum(a):
    return a[..., :3].astype(float) @ [0.299, 0.587, 0.114]


def disk(r):
    y, x = np.mgrid[-r : r + 1, -r : r + 1]
    return x * x + y * y <= r * r


class Char:
    def __init__(self, n):
        self.n = n
        mask = git_png(f"c{n}/mask") // 60
        # nhịp đi của c1 nhìn từ sau: xếp lại thành bước, thu, bước, thu
        order = [REORDER.get(f, f) if n == 1 else f for f in FRAMES]
        self.img = [git_png(f"c{n}/{f}") for f in order]
        self.mask = [mask[:, i * W : (i + 1) * W] for i in map(FRAMES.index, order)]
        if n == 10:  # nền trắng sót giữa hai chân
            for i, foot in ((0, 213), (1, 204)):
                a = self.img[i]
                labels, _ = nd.label((lum(a) > 100) & (a[..., 3] > 0) & (YY > 186) & (YY < foot))
                a[np.isin(labels, np.unique(labels[190:200])[1:])] = 0
        self.off = [self._head_offset(i) for i in range(len(FRAMES))]

    def _head_offset(self, i):
        """Đầu ở dáng i lệch bao nhiêu so với dáng đứng cùng hướng."""
        base = int("nw" in FRAMES[i])
        if i == base:
            return (0, 0)
        chin = HEAD[self.n][base][1]
        a, b = self.img[base].astype(int), self.img[i].astype(int)
        ys, xs = np.where((a[..., 3] > 0) & (YY < chin - 4))
        ys, xs = ys[::5], xs[::5]
        best = None
        for dy in range(-20, 34):
            for dx in range(-22, 23):
                y, x = ys + dy, xs + dx
                ok = (y >= 0) & (y < H) & (x >= 0) & (x < W)
                cost = (np.abs(a[ys[ok], xs[ok]] - b[y[ok], x[ok]]).sum() + 400 * (~ok).sum(), abs(dx) + abs(dy))
                if best is None or cost < best[0]:
                    best = (cost, (dx, dy))
        return best[1]


def shift(m, dx, dy):
    return nd.shift(m.astype(np.uint8), (dy, dx), order=0) > 0


def warp(rgb, part, solid, sx, sy, src, dst):
    """Phóng quanh điểm src rồi đặt vào dst. part đi theo điểm gần nhất, màu nội suy."""
    inv = (1 / sx, 0, src[0] - dst[0] / sx, 0, 1 / sy, src[1] - dst[1] / sy)

    def tf(a, mode):
        return np.array(Image.fromarray(a).transform((W, H), Image.AFFINE, inv, mode))

    if sx == 1 and sy == 1:
        inv = (1, 0, src[0] - dst[0], 0, 1, src[1] - dst[1])
        keep = tf(solid.astype(np.uint8), Image.NEAREST) > 0
        return tf(rgb.astype(np.uint8), Image.NEAREST), tf((part + 1).astype(np.uint8), Image.NEAREST).astype(int) - 1, keep
    # loang màu ra ngoài mép để viền không lẫn nền trong suốt
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    full = rgb[idx[0], idx[1]].astype(np.uint8)
    keep = tf((solid * 255).astype(np.uint8), Image.BICUBIC) > 127
    return tf(full, Image.BICUBIC), tf((part + 1).astype(np.uint8), Image.NEAREST).astype(int) - 1, keep


def cell(rgb, part, keep):
    out = np.zeros((H, W, 4), np.uint8)
    out[..., :3] = rgb
    out[..., 3] = np.where(part >= 0, 254 - part, 255)
    out[~keep] = 0
    return out


# ---------------------------------------------------------------- thân

def body_layers(c, i, ref, at=None):
    """at: dáng sẽ đặt vào, khi hình lấy từ dáng khác."""
    at = i if at is None else at
    a, m = c.img[i], c.mask[i]
    nw = int("nw" in FRAMES[i])
    dx, dy = c.off[i]
    chin = HEAD[c.n][nw][1] + dy
    solid = a[..., 3] > 0
    head = shift((c.img[nw][..., 3] > 0) & (YY <= HEAD[c.n][nw][1] + 1), dx, dy)
    m = m.copy()
    legs = nd.label(m == M_BOTTOM)
    low = nd.maximum(YY, legs[0], range(1, legs[1] + 1))
    waist = np.percentile(YY[m == M_BOTTOM], 25)
    m[(YY > 190) & (np.isin(m, (M_HAIR, M_TOP)) | (m == M_SKIN) & (FRAMES[i] != "sit_floor_se"))] = 0
    if FRAMES[i] != "sit_floor_se":
        m[(m == M_SKIN) & (YY > np.percentile(YY[m == M_TOP], 97) + 24)] = 0
    for k, y in enumerate(low, 1):  # tay, tay áo bị mặt nạ cũ nhận nhầm là quần
        if y < waist:
            m[legs[0] == k] = 0
    lab = m.copy()
    lab[(m == M_SKIN) & head] = 5
    dist, idx = nd.distance_transform_edt(lab == 0, return_indices=True)
    near = lab[idx[0], idx[1]]
    owner = np.where(solid, near, 0)
    other = solid & (m == 0)
    bright = other & (lum(a) > 110)
    legs_top = np.percentile(YY[m == M_BOTTOM], 25)
    if c.n == 10:  # nền trắng sót giữa tóc và vai
        solid &= ~(bright & (YY > chin - 10) & (YY < legs_top) & ~nd.binary_dilation(m == M_SKIN, disk(3)))
        owner[~solid] = 0
    owner[bright & solid & (YY > chin) & (YY < legs_top)] = M_TOP
    if FRAMES[i] == "sit_chill_se":  # cốc, sách trên tay
        prop = nd.binary_opening(other, np.ones((5, 5))) & (YY > chin + 14) & (YY < 200)
        owner[nd.binary_dilation(prop, np.ones((3, 3)), iterations=3) & other] = M_TOP
    # bàn tay: màu da nằm ngoài đầu, kể cả khi mặt nạ cũ bỏ sót
    tone = np.median(a[..., :3][m == M_SKIN].astype(float), axis=0)
    hand = solid & ~head & (m != M_TOP) & (YY < (212 if FRAMES[i] == "sit_floor_se" else 185)) & (np.sqrt(((a[..., :3] - tone) ** 2).sum(-1)) < 42) & (lum(a) > 120)
    if c.n == 1:
        solid &= ~(other & (lum(a) > 150) & (YY > 178))
    else:
        solid &= ~(other & (lum(a) > 150) & (YY > legs_top + 8) & (YY < 190) & ~hand)
    owner[~solid] = 0
    hand = biggest(hand, 12)
    owner[hand] = M_SKIN
    owner[nd.binary_dilation(hand, disk(3)) & other] = M_SKIN
    # vệt nhỏ tối màu ở cổ tay, gấu áo bị mặt nạ cũ nhận là quần
    legs = m == M_BOTTOM
    core = nd.binary_dilation(nd.binary_opening(np.pad(legs, 6), disk(5))[6:-6, 6:-6], disk(2))
    cuff = legs & ~core & (YY < waist + 14)
    m[cuff], owner[cuff] = 0, M_TOP
    # vệt màu da lẫn trong nếp tay áo
    if "sit" not in FRAMES[i]:
        flesh = (hand | (m == M_SKIN)) & ~head
        slit = flesh & ~nd.binary_dilation(nd.binary_opening(flesh, disk(2)), disk(2))
        hand &= ~slit
        m[slit], owner[slit] = M_TOP, M_TOP
    labels, n = nd.label((hand | (m == M_SKIN)) & ~head, np.ones((3, 3)))
    for k in range(1, n + 1):
        blob = labels == k
        if blob.sum() < 45 and YY[blob].min() < np.percentile(YY[m == M_TOP], 97) - 12:
            hand &= ~blob
            m[blob], owner[blob] = M_TOP, M_TOP
    owner[head & solid & ~np.isin(m, (M_TOP, M_BOTTOM))] = 5
    top = np.isin(owner, (M_TOP, M_SKIN))
    bottom = owner == M_BOTTOM
    # nét ngăn giữa vạt áo và quần thuộc về áo
    top |= bottom & (m == 0) & nd.binary_dilation(m == M_TOP, disk(3)) & (lum(a) < 80)
    bottom &= ~top
    rgb = a[..., :3].copy()

    # chỗ tóc buông che mất áo: lấp phẳng bằng màu áo
    hole = solid & ~top & ~bottom & (YY > chin + 5) & nd.binary_closing(np.pad(top, 30), disk(9))[30:-30, 30:-30]
    src = (m == M_TOP) & (lum(a) > 45)
    rgb[hole] = np.median(rgb[src], axis=0)
    top |= hole
    top = biggest(top, 60)
    bottom = biggest(bottom, 60)

    hem = np.percentile(YY[m == M_TOP], 97)
    top &= (YY < hem + (28 if "chill" in FRAMES[i] else 7)) | nd.binary_dilation(hand | (m == M_SKIN), disk(4))
    wisp = top & ~nd.binary_dilation(nd.binary_opening(np.pad(top, 4), disk(2))[4:-4, 4:-4], disk(1))  # sợi tóc, vệt sót
    top &= ~(("chill" not in FRAMES[i]) & wisp & (m != M_TOP) & ~nd.binary_dilation(hand | (m == M_SKIN), disk(4)))
    if "chill" in FRAMES[i]:  # bóng của sách trên đùi
        top &= (YY < hem + 7) | nd.binary_dilation(nd.binary_opening(top, disk(4)), disk(1))
    top = biggest(top, 60)
    tpart = np.full((H, W), FIXED)
    tpart[(m == M_TOP) | hole] = TOP
    tpart[(m == M_SKIN) & ~head | hand] = SKIN
    # nét gân, nét viền trong áo đổi màu theo áo; nét sát bàn tay thì về màu mực
    loose = top & (tpart == FIXED) & (m == 0)
    if "chill" in FRAMES[i]:
        loose &= ~(nd.binary_dilation(prop, disk(4)) & (XX > 98))
    wrist = nd.binary_dilation(hand | (m == M_SKIN) & ~head, disk(3))
    tpart[loose & ~wrist & (lum(a) > 45) & (lum(a) < (150 if c.n == 8 else 256))] = TOP
    dark = loose & (lum(a) <= 45)
    rgb[dark] = lum(a)[dark][:, None]
    rgb[loose & wrist & (lum(a) < 110)] = INK
    rim = top & ~nd.binary_erosion(a[..., 3] > 0, disk(1)) & (tpart != SKIN)
    rgb[rim], tpart[rim] = INK, FIXED
    bare = hole & ~nd.binary_erosion(top | bottom, disk(1))
    rgb[bare], tpart[bare] = INK, FIXED

    bpart = np.full((H, W), FIXED)
    bpart[bottom & (m == M_BOTTOM)] = BOTTOM
    brgb = a[..., :3].copy()
    shoes = shoe_mask(c, i, bottom, m, a)
    shoes &= nd.binary_dilation(nd.binary_opening(shoes, disk(2)), disk(2))
    shoes = biggest(shoes, 25)
    sliver = bottom & (m == 0) & (lum(a) > 110) & ~shoes  # nền trắng sót giữa hai chân
    bottom &= ~sliver
    bpart[shoes] = SHOE
    edge = bottom & ~nd.binary_erosion((a[..., 3] > 0) & ~sliver, disk(1))
    brgb[edge], bpart[edge] = INK, FIXED
    if c.n == 1:
        most = np.percentile(lum(brgb)[bpart == BOTTOM], 96)  # điểm sáng thành trắng khi đổi màu
        glare = (bpart == BOTTOM) & (lum(brgb) > most)
        brgb[glare] = (brgb[glare] * (most / lum(brgb)[glare])[:, None]).astype(np.uint8)
    stray = bottom & (bpart == FIXED) & (lum(brgb) > 60)
    toe = stray & nd.binary_dilation(shoes, disk(2))
    brgb[stray], bpart[stray] = np.median(brgb[bpart == BOTTOM], axis=0), BOTTOM
    if toe.any():
        brgb[toe], bpart[toe] = np.median(brgb[bpart == SHOE], axis=0), SHOE
    # kéo cạp quần lên dưới vạt áo để áo ngắn hơn cũng không hở
    flat = np.median(brgb[bpart == BOTTOM], axis=0) * 0.92
    lift = 45 if FRAMES[i] == "sit_chill_se" else 22
    body = nd.binary_erosion((a[..., 3] > 0) & (YY < 205) if "floor" in FRAMES[i] else solid | hole, np.ones((1, 5)))
    first = np.where((bpart == BOTTOM).any(0), (bpart == BOTTOM).argmax(0), H)
    waist_cols = np.where(first < first.min() + (30 if "sit" in FRAMES[i] else 14))[0]
    span = np.where(((m == M_TOP) & (YY > hem - 12)).any(0))[0]
    mid, wide = c.neck[nw] + dx, (232 - HEAD[c.n][0][1]) / 112
    left, right = mid - (20 if nw else 32) * wide, mid + (34 if nw else 24) * wide
    for x in range(int(max(waist_cols.min(), span.min() - 1, left)), int(min(waist_cols.max(), span.max() + 1, right)) + 1):
        y1 = min(first[x], first[max(0, x - 2) : x + 3].min() + 6)
        for y in range(max(0, y1 - lift), min(H, y1 + 8)):
            if body[y, x] and not (bpart[y, x] == BOTTOM) and YY[y, x] > chin + 20 and (y < y1 or not bottom[y, x]):
                brgb[y, x], bpart[y, x], bottom[y, x] = flat, BOTTOM, True
    # chỗ bàn tay che mất quần
    under = nd.binary_closing(np.pad(bottom, 20), disk(15 if "floor" in FRAMES[i] else 9))[20:-20, 20:-20] & solid & ~bottom & (YY > hem - 4)
    brgb[under], bpart[under], bottom[under] = flat, BOTTOM, True
    if "sit" in FRAMES[i]:  # khe hở giữa cạp quần và đùi
        under = nd.binary_closing(np.pad(bottom, 20), np.ones((13, 3)))[20:-20, 20:-20] & ~bottom & (YY < 205)
        brgb[under], bpart[under], bottom[under] = flat, BOTTOM, True

    ref_chin = HEAD[1][nw][1] + ref.off[at][1]
    sy = (232 - HEAD[1][0][1]) / (232 - HEAD[c.n][0][1])
    sx = sy**0.6
    ax, rx = c.neck[nw] + dx, ref.neck[nw] + ref.off[at][0]
    t = warp(rgb, tpart, top, sx, sy, (ax, chin), (rx, ref_chin))
    b = warp(brgb, bpart, bottom, sx, sy, (ax, 232), (rx, 232))
    # cổ: nối đầu với cổ áo khi áo khoét sâu
    neck = (np.abs(XX - rx - (3 if not nw else -1)) < 12) & (YY > ref_chin - 14) & (YY < ref_chin + 16) & ~t[2]
    neck &= np.cumsum(t[2][::-1], 0)[::-1] > 0
    first = np.where(t[2].any(0), t[2].argmax(0), H)
    neck &= YY < first[None, :]
    t[0][neck], t[1][neck] = np.array([176, 128, 108]), SKIN
    t[2][neck] = True
    return cell(*t), cell(*b)


def biggest(m, small):
    labels, n = nd.label(m, np.ones((3, 3)))
    sizes = nd.sum(m, labels, range(1, n + 1))
    return np.isin(labels, [k + 1 for k, s in enumerate(sizes) if s >= small])


def shoe_mask(c, i, bottom, m, a):
    if c.n == 1:  # giày đen liền màu quần: lấy phần bàn chân ở sát đất
        if FRAMES[i] == "sit_floor_se":
            return np.zeros((H, W), bool)
        low = np.where(bottom.any(0), H - 1 - bottom[::-1].argmax(0), 0)
        low = nd.maximum_filter1d(low, 13)
        return bottom & (m == M_BOTTOM) & (YY > (214 if FRAMES[i] == "sit_typing_nw" else 198)) & (YY > low[None, :] - 11)
    return bottom & (m != M_BOTTOM) & (lum(a) > 28) & (YY > (178 if "sit" in FRAMES[i] else 184 if "walk" in FRAMES[i] else 195))


# ---------------------------------------------------------------- đầu

def head_warp(c, nw, rgb, part, keep, nudge=(0, 0)):
    s = HEAD[c.n][2]
    d = HEAD[1][nw]
    return warp(rgb, part, keep, s, s, HEAD[c.n][nw], (d[0] + nudge[0], d[1] + nudge[1]))


def eye_zone(c, grow=0):
    z = np.zeros((H, W), bool)
    k = 1 / HEAD[c.n][2]
    for ex, ey in EYES_AT[c.n]:
        z |= (XX < ex + 10 * k + (3 if ex < 110 * k else 0)) & (((XX - ex) / (13 * k + grow)) ** 2 + ((YY - ey) / (13 * k + grow)) ** 2 <= 1)
    return z


def hair_cells(c):
    out = []
    for nw in (0, 1):
        a, m = c.img[nw], c.mask[nw]
        solid = a[..., 3] > 0
        hair = (m == M_HAIR) & (YY < HEAD[c.n][nw][1] + 72)
        hair &= nd.binary_dilation(nd.binary_opening(hair, disk(2)), disk(4))
        if not nw:  # nét mảnh quanh cổ bị mặt nạ cũ nhận là tóc
            hair &= (YY < HEAD[c.n][0][1] - 8) | nd.binary_dilation(nd.binary_opening(hair, disk(3)), disk(1))
        lash = (c.n == 1 and not nw) & (XX > 113) & (XX <= 125) & (YY >= 80) & (YY < 102)  # mi mắt dính liền lọn tóc
        hair &= ~lash
        dist, idx = nd.distance_transform_edt(m == 0, return_indices=True)
        near = m[idx[0], idx[1]]
        line = solid & (m == 0) & (near == M_HAIR) & (nd.distance_transform_edt(~hair) < 5)
        if not nw:
            line &= ~eye_zone(c) & ~lash
            line &= ~(nd.binary_dilation(m == M_SKIN, disk(4)) & (YY > HEAD[c.n][0][1] - 12))  # nét cằm, nét cổ
        line &= lum(a) < 95
        keep = biggest(hair | line, 40)
        keep = nd.binary_fill_holes(keep) & solid & ~lash & (keep | (near == M_HAIR) & (nd.distance_transform_edt(~hair) < 2.5))
        rgb = a[..., :3].copy()
        part = np.where(hair | keep & (lum(a) > 34), HAIR, FIXED)
        rim = keep & nd.binary_dilation(~solid, disk(1)) & ((lum(a) > 45) | (m == 0))
        fray = keep & ~rim & nd.binary_dilation(~keep, disk(2)) & (lum(a) > np.median(lum(a)[hair]) * 1.05)  # mép tóc sáng lên thành đốm khi nhuộm
        rgb[fray] = np.percentile(rgb[hair], 30, axis=0)
        labels, n = nd.label(hair & (lum(rgb) > np.median(lum(a)[hair]) * 1.35) & (YY > 70), np.ones((3, 3)))
        for k in range(1, n + 1):  # đốm sáng lẻ trên mái
            if (labels == k).sum() < 14:
                rgb[labels == k] = np.median(rgb[hair], axis=0)
        rgb[rim], part[rim] = INK, FIXED
        front = cell(*head_warp(c, nw, rgb, part, keep))
        # phần sau người: bóng tóc lấp khoảng hở giữa tóc và vai của thân khác
        back = np.zeros((H, W, 4), np.uint8)
        f = front[..., 3] > 0
        low = f & (YY > 112)
        if low.sum() > 700 and not nw:
            fill = nd.binary_closing(np.pad(f, 40), np.ones((1, 61)))[40:-40, 40:-40] & (YY > 100) & ~f
            rows = low.sum(1) > 0
            fill &= rows[:, None] & (YY < YY[low].max() - 6)
            tone = np.percentile(lum(front)[f & (front[..., 3] == 254 - HAIR)], 15)
            back[fill] = (tone, tone, tone, 254 - HAIR)
        out.append((back, front))
    return np.vstack([np.hstack([o[0] for o in out]), np.hstack([o[1] for o in out])])


def skull(c1):
    out = []
    for nw in (0, 1):
        a, m = c1.img[nw], c1.mask[nw]
        rgb = a[..., :3].astype(float)
        chin = HEAD[1][nw][1]
        cx, cy, rx, ry = ((92, 76, 41, 43), (90, 76, 41, 43))[nw]
        egg = ((XX - cx) / rx) ** 2 + ((YY - cy) / ry) ** 2 <= 1
        skin = biggest((m == M_SKIN) & (YY <= chin + 1), 30)
        face = nd.binary_fill_holes(nd.binary_closing(skin, disk(9)) | egg)
        base = np.median(rgb[skin & (lum(a) > 185)], axis=0)
        shade = base * 0.86
        col = np.repeat(np.repeat(base[None, None], H, 0), W, 1)
        # tối dần ở phía sau gáy và dưới cằm
        dark = (((XX - cx - (5 if not nw else -5)) / rx) ** 2 + ((YY - cy + 6) / ry) ** 2 > 1) & face & (YY < 88) & bool(nw)
        col[dark] = shade
        plain = skin & ~nd.binary_dilation(eye_zone(c1, 3) if not nw else np.zeros((H, W), bool), disk(2))
        plain &= ~(((XX - 107) / 9) ** 2 + ((YY - 111) / 5) ** 2 <= 1) if not nw else True
        plain &= (YY > 92) & ((lum(a) > 160) | (XX < 60) | (YY > 104))
        col[plain] = rgb[plain]
        part = np.where(face, SKIN, FIXED)
        rim = nd.binary_dilation(face, disk(2)) & ~face
        col[rim] = INK
        # nét gốc quanh tai và hàm
        ink = (a[..., 3] > 0) & (m == 0) & (lum(a) < 60) & (YY > 88) & (YY <= chin + 4) & nd.binary_dilation(skin, disk(4)) & ~face
        col[ink] = rgb[ink]
        out.append(cell(col.clip(0, 255).astype(np.uint8), part, face | rim | ink))
    return np.hstack(out)


def feature(c, zone, dst, thr=38):
    """Mắt, miệng: những điểm khác hẳn màu da quanh đó."""
    a, m = c.img[0], c.mask[0]
    rgb = a[..., :3].astype(float)
    skin = (m == M_SKIN) & nd.binary_dilation(zone, disk(4))
    base = np.median(rgb[skin & (lum(a) > np.percentile(lum(a)[skin], 40))], axis=0)
    diff = np.sqrt(((rgb - base) ** 2).sum(-1))
    keep = zone & (a[..., 3] > 0) & (m != M_HAIR) & (diff > thr)
    return keep, rgb


def eye_cells(c):
    zone = eye_zone(c, 1)
    keep, rgb = feature(c, zone, None)
    a, right = c.img[0], XX > np.mean(EYES_AT[c.n], axis=0)[0]
    limit, brow = {1: (125, 80), 4: (999, 76), 12: (121, 59)}[c.n]
    if c.n == 1:  # mi trên và đuôi mắt phải dính liền lọn tóc nên mặt nạ cũ tính là tóc
        keep |= (XX > 113) & (YY >= 80) & (YY < 102) & (lum(a) < 70)
        keep &= ~(right & (lum(a) > 150) & ((XX > 121) | (YY < 84)))
    keep &= ~(right & ((XX > limit) | (YY < brow)))
    keep &= ~((lum(a) > 125) & (rgb[..., 0] - rgb[..., 2] > 42))  # vệt da hồng quanh mắt
    labels, n = nd.label(keep, np.ones((3, 3)))
    for k in range(1, n + 1):  # vệt hồng nhạt quanh mi không phải nét mắt
        blob = labels == k
        if blob.sum() < 6 or lum(rgb)[blob].min() > 95:
            keep[blob] = False
    part = np.full((H, W), FIXED)
    labels, n = nd.label(keep, np.ones((3, 3)))
    for ex, ey in EYES_AT[c.n]:
        near = ((XX - ex) ** 2 + (YY - ey) ** 2) < 170
        dark = keep & near & (lum(rgb) < 125)
        core = nd.binary_erosion(nd.binary_fill_holes(dark), disk(1)) & dark
        if core.sum() < 25:
            continue
        ys = YY[core]
        part[core & (YY > ys.min() + (np.ptp(ys)) * 0.42)] = EYE
    s = HEAD[c.n][2]
    want = np.mean(EYES_AT[1], axis=0)
    got = (np.mean(EYES_AT[c.n], axis=0) - HEAD[c.n][0]) * s + HEAD[1][0]
    r = cell(*head_warp(c, 0, rgb.astype(np.uint8), part, keep, tuple(np.round(want - got))))
    r[~nd.binary_erosion(FACE[0], disk(3))] = 0
    return np.hstack([r, np.zeros_like(r)])


def mouth_cells(c):
    x, y = MOUTH_AT[c.n]
    zone = ((XX - x) / 9) ** 2 + ((YY - y) / 5) ** 2 <= 1
    keep, rgb = feature(c, zone, None, 42)
    s = HEAD[c.n][2]
    got = (np.array((x, y)) - HEAD[c.n][0]) * s + HEAD[1][0]
    r = cell(*head_warp(c, 0, rgb.astype(np.uint8), np.full((H, W), FIXED), keep, tuple(np.round(np.array(MOUTH_AT[1]) - got))))
    return np.hstack([r, np.zeros_like(r)])


def glasses_cells(c):
    a, m = c.img[0], c.mask[0]
    keep = np.zeros((H, W), bool)
    (x0, y0), (x1, y1) = EYES_AT[c.n]
    for ex, ey in EYES_AT[c.n]:
        r = np.hypot(XX - ex, YY - ey)
        keep |= (r > 8) & (r < 15)
    keep |= (XX > x0) & (XX < x1) & (np.abs(YY - (y0 + y1) / 2) < 5) & (np.hypot(XX - x0, YY - y0) > 9) & (np.hypot(XX - x1, YY - y1) > 9)
    keep |= (XX > x0 - 27) & (XX < x0 - 9) & (np.abs(YY - y0 + 1) < 5)
    keep &= (lum(a) < 100) & (a[..., 3] > 0) & (m != M_HAIR)
    keep &= XX <= x1 + 10  # phía ngoài là tóc
    keep = biggest(keep, 12)
    s = HEAD[c.n][2]
    want = np.mean(EYES_AT[1], axis=0)
    got = (np.mean(EYES_AT[c.n], axis=0) - HEAD[c.n][0]) * s + HEAD[1][0]
    r = cell(*head_warp(c, 0, a[..., :3], np.full((H, W), FIXED), keep, tuple(np.round(want - got))))
    return np.hstack([r, np.zeros_like(r)])


def main():
    with ProcessPoolExecutor() as pool:
        chars = dict(zip(USED, pool.map(Char, USED)))
    for c in chars.values():
        c.neck = []
        for nw in (0, 1):
            t = c.mask[nw] == M_TOP
            t &= YY > YY[t].max() - 45
            c.neck.append((np.percentile(XX[t], 2) + np.percentile(XX[t], 98)) / 2)
    ref = chars[1]
    (OUT / "body").mkdir(parents=True, exist_ok=True)
    (OUT / "head").mkdir(parents=True, exist_ok=True)
    for old in OUT.rglob("*.png"):
        old.unlink()
    lums = {}

    def write(name, sheet):
        means = {}
        for p, label in enumerate(PARTS):
            px = sheet[..., 3] == 254 - p
            if px.any():
                v = lum(sheet)[px]
                if p == BOTTOM:  # chân váy sáng hơn tất nhiều quá: nén lại
                    top = np.percentile(v, 60) * 1.1
                    gain = np.where(v > top, (top + (v - top) * 0.15) / np.maximum(v, 1), 1)
                    sheet[px, :3] = (sheet[px, :3] * gain[:, None]).astype(np.uint8)
                means[label] = round(float(np.percentile(v, 85) if p == SKIN and "body" in name else np.percentile(v, 60) if p in (SKIN, TOP, BOTTOM, SHOE) else v.mean() * (1.1 if p == HAIR else 1)), 1)
        lums[name] = means
        Image.fromarray(sheet).save(OUT / f"{name}.png", optimize=True)

    for name, n in TOPS.items():
        cells = []
        for at, f in enumerate(FRAMES):
            k, src = SWAP.get((n, f), (n, f))
            cells.append(body_layers(chars[k], FRAMES.index(src), ref, at)[0])
        if n == 1:  # cốc trên tay không đổi màu theo áo
            mug = cells[FRAMES.index("sit_chill_se")][131:162, 105:133]
            mug[mug[..., 3] == 254 - TOP, 3] = 255
        write(f"body/top_{name}", np.hstack(cells))
    for name, n in BOTTOMS.items():
        # dáng cầm cốc, cầm sách ngồi y như dáng gõ phím mà chân không bị che
        poses = [FRAMES.index("sit_typing_se") if f == "sit_chill_se" else i for i, f in enumerate(FRAMES)]
        # ngồi bệt: tay áo rộng của c9 che mất đùi, mượn chân c1
        who = [1 if n == 9 and f == "sit_floor_se" else n for f in FRAMES]
        if n != 1:  # tranh gốc bước liền ba khung rồi mới thu chân, nhìn như đi khập khiễng
            for d in ("se", "nw"):
                for step in (1, 3):
                    poses[FRAMES.index(f"walk_{d}_{step}")] = FRAMES.index(f"idle_{d}")
        cells = [body_layers(chars[k], i, ref, at)[1] for at, (k, i) in enumerate(zip(who, poses))]
        if n == 9:  # quần c1 tối hơn: kéo độ sáng về bằng quần c9
            pants = [x[..., 3] == 254 - BOTTOM for x in (cells[0], cells[-1])]
            gain = np.percentile(lum(cells[0])[pants[0]], 60) / np.percentile(lum(cells[-1])[pants[1]], 60)
            cells[-1][pants[1], :3] = (cells[-1][pants[1], :3] * gain).clip(0, 255)
        write(f"body/bottom_{name}", np.hstack(cells))
    sheet = skull(ref)
    FACE.append(sheet[:, :W, 3] == 254 - SKIN)
    write("head/skull", sheet)
    for name, n in HAIRS.items():
        write(f"head/hair_{name}", hair_cells(chars[n]))
    for name, n in EYES.items():
        write(f"head/eyes_{name}", eye_cells(chars[n]))
    for name, n in MOUTHS.items():
        write(f"head/mouth_{name}", mouth_cells(chars[n]))
    write("head/glasses_round", glasses_cells(chars[8]))
    rig = {"frames": FRAMES, "parts": PARTS, "head": [list(map(int, o)) for o in ref.off], "lum": lums}
    (OUT / "rig.json").write_text(json.dumps(rig, indent=1) + "\n")


if __name__ == "__main__":
    main()
