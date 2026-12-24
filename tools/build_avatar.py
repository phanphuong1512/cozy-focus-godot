# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "pillow"]
# ///
"""Tách tranh pixel của 12 nhân vật cũ thành các lớp phối được với nhau, căn về cùng một đầu và một thân.

Tranh gốc và mặt nạ vùng màu đọc từ commit SOURCE. Khuôn đầu, dáng người chuẩn là nhân vật c1.
Ra sprites/avatar/ (khung 180x240):
- body/<món>.png: các dáng xếp ngang theo OUT_FRAMES; áo gồm cả bàn tay.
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
USED = [1, 2, 4, 5, 8, 9, 10, 12]
# (nhân vật, dáng) -> (nhân vật, dáng) lấy thay vì hình gốc lỗi: tay bắt chéo, mất bàn tay, cốc trùng màu áo
SWAP = {(2, "idle_nw"): (2, "walk_nw_0"), (1, "sit_chill_se"): (5, "sit_chill_se")}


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
        order = FRAMES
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


# --- Bước đi: dựng từ dáng đứng, vì tranh gốc chỉ có vài khung và luôn là một chân đá ra ---
# Ranh giới tay, chân theo tọa độ khung: danh sách (y, x). Tay chân bên trái ảnh ở gần người xem hơn.
STEPS = 8
WALK = [f"walk_{d}_{i}" for d in ("se", "nw") for i in range(STEPS)]
OUT_FRAMES = ["idle_se", "idle_nw", *WALK, "sit_typing_se", "sit_typing_nw", "sit_chill_se", "sit_floor_se"]
BOB = [2, 1, -1, 0] * 2  # thân thấp nhất lúc hai chân dang rộng, cao nhất lúc hai chân lướt qua nhau
HIP = {"slim": 180, "jogger": 178, "skirt": 191}
LEG_CUT = {
    ("slim", 0): [(0, 90)], ("slim", 1): [(0, 92)],
    ("jogger", 0): [(0, 81)], ("jogger", 1): [(205, 85), (209, 81)],
    ("skirt", 0): [(205, 87), (211, 91)], ("skirt", 1): [(0, 91)],
}
ARM_CUT = {  # (tay gần, tay xa)
    ("knit", 0): ([(140, 79), (147, 76), (162, 74), (175, 71)], [(0, 110)]),
    ("knit", 1): ([(141, 82), (155, 78), (167, 74), (180, 68)], [(0, 114)]),
    ("sweater", 0): ([(142, 76), (155, 72), (167, 70), (178, 68)], [(130, 109), (152, 111), (168, 115)]),
    ("sweater", 1): ([(142, 81), (157, 77), (167, 73), (178, 68)], [(130, 112), (167, 114)]),
    ("cardigan", 0): ([(140, 76), (152, 71), (162, 69), (175, 66)], [(132, 111), (150, 114), (170, 115)]),
    ("cardigan", 1): ([(140, 79), (155, 74), (167, 70), (175, 67)], [(130, 112), (160, 115)]),
}


def cut(points):
    ys, xs = zip(*points)
    return np.interp(np.arange(H), ys, xs)[:, None]


def tidy(a):
    """Bỏ sợi viền mảnh một điểm ảnh thò ra ngoài."""
    a = a.copy()
    a[~nd.binary_opening(a[..., 3] > 0, np.ones((2, 2)))] = 0
    parts, n = nd.label(a[..., 3] > 0)
    for i in range(1, n + 1):  # và vụn rời
        if (parts == i).sum() < 25:
            a[parts == i] = 0
    return a


def stack(*layers):
    out = np.zeros_like(layers[0])
    for a in layers:
        out = np.where(a[..., 3:] > 0, a, out)
    return out


def shift_y(a, d):
    return nd.shift(a, (d, 0, 0), order=0)


# Một chân qua 8 khung: (trước sau -1..1, độ nhấc cổ chân, góc bàn chân: dương là hếch mũi, độ gập gối).
# chạm gót, dồn trọng tâm, trụ, sắp rời đất, đẩy mũi, co gối, đưa qua, duỗi ra trước
GAIT = [(1.0, 0, 8, 0.5), (0.55, 0, 0, 2), (0.0, 0, 0, 1), (-0.5, 0, -4, 1), (-0.95, 2, -16, 2), (-0.8, 6, -22, 5), (0.05, 7, -10, 6),
        (0.8, 3, 6, 2.5)]
STAND = (0.0, 0, 0, 0.5)
STRIDE = 10


def measure_leg(a, keep, hip):
    """Đọc một chân từ dáng đứng: tâm và nửa bề rộng ống quần ở từng hàng, và hàng bắt đầu của giày."""
    leg = keep & (a[..., 3] > 0)
    ankle = int(np.percentile(YY[leg & (a[..., 3] == 254 - SHOE)], 3))
    rows = np.arange(hip + 2, ankle)
    left = np.array([XX[y][leg[y]].min() for y in rows], float)
    right = np.array([XX[y][leg[y]].max() for y in rows], float)
    left, right = (nd.gaussian_filter1d(nd.median_filter(v, 9, mode="nearest"), 2, mode="nearest") for v in (left, right))
    return rows, (left + right) / 2, (right - left) / 2 + 0.5, ankle


def bone(root, joint, tip):
    """Đường xương từ gốc qua khớp tới đầu mút, cong mềm ở khớp."""
    t = np.linspace(0, 1, 160)[:, None]
    line = np.where(t < 0.5, root + (joint - root) * t * 2, joint + (tip - joint) * (t * 2 - 1))
    line = nd.gaussian_filter1d(line, 9, axis=0, mode="nearest")
    line[0], line[-1] = root, tip
    return line


def along_bone(line):
    """Mỗi điểm ảnh: chỗ gần nhất trên xương (0..1), lệch ngang có dấu, khoảng cách, phần thò quá đầu mút."""
    tang = np.gradient(line, axis=0)
    tang /= np.linalg.norm(tang, axis=1, keepdims=True)
    d = np.stack([XX, YY], -1)[:, :, None].astype(float) - line
    i = (d ** 2).sum(-1).argmin(-1)
    d = np.take_along_axis(d, i[..., None, None], 2)[:, :, 0]
    u = d[..., 0] * tang[i][..., 1] - d[..., 1] * tang[i][..., 0]
    over = np.where(i == len(line) - 1, (d * tang[i]).sum(-1), 0)
    return i / (len(line) - 1), u, np.sqrt((d ** 2).sum(-1)), over


def bend(root, tip, amount):
    """Khớp giữa hai đầu xương, đẩy ngang sang phải ảnh `amount` điểm (âm là sang trái)."""
    v = (tip - root) / np.linalg.norm(tip - root)
    side = np.array([v[1], -v[0]])
    return (root + tip) / 2 + side * np.sign(side[0]) * amount


def outline(a, inside, where):
    edge = inside & ~nd.binary_erosion(inside, iterations=2) & np.asarray(where)
    a[edge, :3], a[edge, 3] = INK, 255


def turn(a, pivot, to, deg):
    """Xoay một mẩu tranh quanh `pivot` rồi đặt vào `to`; phóng to bằng Scale2x trước nên nét không vỡ."""
    if not deg:
        return tidy(nd.shift(a, (*np.round(np.subtract(to, pivot))[::-1], 0), order=0))
    big = np.ascontiguousarray(a).view(np.uint32)[..., 0]
    for _ in range(3):
        up, down, left, right = (np.roll(big, v, ax) for v, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)))
        out = np.repeat(np.repeat(big, 2, 0), 2, 1)
        flat = (up == down) | (left == right)
        for (y, x), (p, q) in {(0, 0): (left, up), (0, 1): (up, right), (1, 0): (left, down), (1, 1): (down, right)}.items():
            out[y::2, x::2] = np.where((p == q) & ~flat, p, big)
        big = out
    r = np.radians(deg)
    px, py = XX - to[0], YY - to[1]
    qx = pivot[0] + px * np.cos(r) - py * np.sin(r)
    qy = pivot[1] + px * np.sin(r) + py * np.cos(r)
    at = [np.round(q * 8 + 3.5).astype(int).clip(0, n * 8 - 1) for q, n in ((qy, H), (qx, W))]
    return tidy(np.ascontiguousarray(big[at[0], at[1]])[..., None].view(np.uint8).copy())


def bend_leg(a, keep, hip, bob, pose, nw):
    fwd = -1 if nw else 1
    at, lift, pitch, flex = pose
    rows, mid, half, ankle = measure_leg(a, keep, hip)
    hip -= 9 if hip > 185 else 0  # khớp hông nằm khuất trong váy
    top = np.array([mid[0], hip + 3 + bob])
    foot0 = np.array([mid[-1], ankle])
    foot = foot0 + (fwd * STRIDE * at, fwd * 3.5 * at - lift)
    s, u, dist, over = along_bone(bone(top, bend(top, foot, fwd * flex), foot))
    r = np.round(s * (len(rows) - 1)).astype(int)
    inside = (dist <= half[r] + 0.6) & (over <= 1.5)

    v = lum(a)
    cloth = keep & (a[..., 3] == 254 - BOTTOM)
    good = cloth & (v > np.median(v[cloth]) * 0.72)  # bỏ nét viền cũ, chỉ lấy vải
    out = np.zeros_like(a)
    out[inside, :3], out[inside, 3] = np.median(a[good][:, :3], axis=0), 254 - BOTTOM
    dark = inside & (u * fwd < -half[r] * 0.45)  # bóng một phía theo ống chân
    out[dark, :3] = (out[dark, :3] * 0.84).astype(np.uint8)
    outline(out, inside, YY > hip + bob + 9)
    shoe = np.where((keep & (YY >= ankle - 1))[..., None], a, 0)
    return stack(turn(shoe, foot0, foot, pitch * fwd), out)


def walk_bottom(name, idle, nw, step):
    hip, side = HIP[name], cut(LEG_CUT[name, nw])
    far_pose, near_pose, bob = (STAND, STAND, 0) if step is None else (GAIT[(step + STEPS // 2) % STEPS], GAIT[step], BOB[step])
    idle = np.where(((YY < 178) & (XX > (112 if nw else 109)))[..., None], 0, idle)  # lưng quần khuất sau áo, đừng ló ra khi tay đánh
    low = (idle[..., 3] > 0) & (YY > hip)
    back, front = (low & (idle[..., 3] == 254 - BOTTOM) & k for k in (XX > side, XX <= side))
    gain = 0.82 * np.median(lum(idle)[front]) / np.median(lum(idle)[back])
    if gain > 1:  # chân xa chỉ hơi tối hơn chân gần
        idle[back, :3] = (idle[back, :3] * gain).clip(0, 255)
    far = bend_leg(idle, low & (XX > side), hip, bob, far_pose, nw)
    near = bend_leg(idle, low & (XX <= side), hip, bob, near_pose, nw)
    top = np.where((YY <= hip)[..., None], idle, 0)
    if name != "skirt":  # cạp quần: một mảng trơn, không rộng hơn hai ống
        row = np.flatnonzero(((idle[..., 3] > 0) & (YY == hip + 6)).any(0))
        belt = (YY >= 166) & (YY <= hip) & (XX >= row[0]) & (XX <= row[-1])
        cloth = idle[..., 3] == 254 - BOTTOM
        top[:] = 0
        top[belt, :3], top[belt, 3] = np.median(idle[cloth & low & (XX > side)][:, :3], axis=0), 254 - BOTTOM
        near_belt = belt & (XX <= side)
        top[near_belt, :3] = np.median(idle[cloth & low & (XX <= side)][:, :3], axis=0)
        outline(top, belt | (nd.binary_dilation(belt, iterations=3) & (YY > hip)), belt & (YY > 167))
    top = shift_y(top, bob)
    return stack(far, near, top)


SHOULDER = 134


def bend_arm(name, a, keep, swing, bob, nw, far):
    """Tay áo có vai, khuỷu, cổ tay; bàn tay một cỡ ở mọi khung. swing -1..1 là ra sau, ra trước."""
    fwd = -1 if nw else 1
    skin = keep & (a[..., 3] == 254 - SKIN)
    sleeve = keep & (a[..., 3] > 0)
    wrist = int(np.percentile(YY[skin], 5))
    root = np.array([np.mean(XX[SHOULDER + 5][sleeve[SHOULDER + 5]]), SHOULDER + bob])
    rest = np.array([np.mean(XX[wrist - 5][sleeve[wrist - 5]]), wrist - 1 + bob])
    if far:  # vai xa ló ra sau thân
        root = np.array([cut(ARM_CUT[name, nw][1])[138, 0] + 0.5, SHOULDER - 2 + bob])
    tip = rest + (fwd * 7.5 * swing, fwd * 1.5 * swing - 1.5 * abs(swing))
    line = bone(root, bend(root, tip, -fwd * (1 + 1.2 * max(swing, 0))), tip)
    s, u, dist, over = along_bone(line)
    wide = np.interp(s, [0, 0.45, 0.8, 0.86, 1], np.array([7.5, 8.5, 9.5, 8.5, 8]) - (1.5 if far else 0))
    inside = (dist <= wide) & (over <= 1)
    v = lum(a)
    cloth = a[..., 3] == 254 - TOP
    base = np.median(a[cloth & (v > np.percentile(v[cloth], 45))][:, :3], axis=0) * (0.84 if far else 1)
    tone = np.where(u * fwd < -wide * 0.4, 0.86, 1.0)
    if name == "knit":  # gân len chạy dọc tay
        tone = np.where(np.round(u).astype(int) % 5 == 0, tone * 0.92, tone)
    tone = np.where(s > 0.87, 0.85, tone)
    tone = np.where((s > 0.82) & (s <= 0.87), 0.7, tone)
    out = np.zeros_like(a)
    out[inside, :3], out[inside, 3] = (base * tone[..., None])[inside], 254 - TOP
    outline(out, inside, far | (YY > SHOULDER + bob + 8) | ((u < 0) & (YY > SHOULDER + bob - 3)))

    d = line[-1] - line[-25]
    d /= np.linalg.norm(d)
    c = tip + d * 4.5
    lx, ly = (XX - c[0]) * d[1] - (YY - c[1]) * d[0], (XX - c[0]) * d[0] + (YY - c[1]) * d[1]
    k = 0.85 if far else 1
    palm = (lx / (7 * k)) ** 2 + (ly / (6.5 * k)) ** 2 <= 1
    palm |= ((lx * fwd - 4.5 * k) / (3.2 * k)) ** 2 + ((ly + 0.5) / (4.2 * k)) ** 2 <= 1  # ngón cái phía trước
    hand = np.zeros_like(a)
    tint = np.percentile(a[skin][:, :3], 70, axis=0) * (0.88 if far else 1)
    hand[palm, :3], hand[palm, 3] = tint, 254 - SKIN
    low = palm & ((ly > 2.5 * k) | (lx * fwd < -3.5 * k))
    hand[low, :3] = tint * 0.88
    outline(hand, palm, True)
    return stack(hand, out)


def walk_top(name, idle, nw, step):
    near_cut, far_cut = (cut(c) for c in ARM_CUT[name, nw])
    bob, swing = (0, 0) if step is None else (BOB[step], np.cos(2 * np.pi * step / STEPS))
    solid = idle[..., 3] > 0
    low = YY >= 138
    near, far = low & (XX <= near_cut), low & (XX >= far_cut)
    # thân áo liền một khối: hai tay chỉ che lên trên, không khoét vào
    left = np.interp(np.arange(H), [138, 180], [near_cut[138, 0] - 5, near_cut[172, 0] - 3])[:, None]
    right = np.interp(np.arange(H), [138, 180], [far_cut[138, 0] + 3, far_cut[172, 0] + 2])[:, None]
    mid = solid & ~near & ~far & (idle[..., 3] != 254 - SKIN)
    cols = np.arange(int(near_cut[172, 0]) + 8, int(far_cut[172, 0]) - 5)
    hem = np.polyval(np.polyfit(cols, [YY[mid[:, x], x].max() for x in cols], 2), np.arange(W))
    body = low & (XX >= left) & (XX <= right) & (YY <= hem)
    v = lum(idle)
    cloth = idle[..., 3] == 254 - TOP
    base = np.median(idle[cloth & (v > np.percentile(v[cloth], 45))][:, :3], axis=0)
    # vai: làm mượt dáng, bỏ nét viền cũ lởm chởm rồi viền lại cùng cỡ nét
    slope = far_cut[138, 0] + 3 - np.clip(131 - YY, 0, 11) * 1.1
    top = nd.gaussian_filter((solid & (YY < 146)).astype(float), 1.5) > 0.5
    top &= (YY < 138) & (XX <= slope)
    torso = np.where(top[..., None], idle, 0)
    rim = top & ~nd.binary_erosion(top | body, iterations=5) & (np.abs(XX - 92) > 15) & ((v < lum(base) * 0.8) | ~cloth)
    torso[rim, :3], torso[rim, 3] = base, 254 - TOP
    torso[body, :3], torso[body, 3] = base * 0.84, 254 - TOP
    keep = body & mid & (XX > near_cut + 4) & (XX < far_cut - 3)
    torso[keep] = idle[keep]
    rib = body & ~keep & (YY > hem - 6)
    torso[rib, :3] = base * 0.74
    outline(torso, torso[..., 3] > 0, (YY > 119) & ((np.abs(XX - 92) > 13) | (YY > 150)))
    return stack(bend_arm(name, idle, far, swing, bob, nw, True), shift_y(torso, bob),
                 bend_arm(name, idle, near, -swing, bob, nw, False))


def with_walk(cells, walk, name):
    """Thay các khung đi trong tranh gốc bằng chu kỳ dựng từ dáng đứng."""
    made = {f"walk_{d}_{i}": walk(name, cells[nw], nw, i) for nw, d in enumerate(("se", "nw")) for i in range(STEPS)}
    made |= {f"idle_{d}": walk(name, cells[nw], nw, None) for nw, d in enumerate(("se", "nw"))}  # đứng cùng nét với đi
    return np.hstack([made[f] if f in made else cells[FRAMES.index(f)] for f in OUT_FRAMES])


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
        write(f"body/top_{name}", with_walk(cells, walk_top, name))
    for name, n in BOTTOMS.items():
        # dáng cầm cốc, cầm sách ngồi y như dáng gõ phím mà chân không bị che
        poses = [FRAMES.index("sit_typing_se") if f == "sit_chill_se" else i for i, f in enumerate(FRAMES)]
        # ngồi bệt: tay áo rộng của c9 che mất đùi, mượn chân c1
        who = [1 if n == 9 and f == "sit_floor_se" else n for f in FRAMES]
        cells = [body_layers(chars[k], i, ref, at)[1] for at, (k, i) in enumerate(zip(who, poses))]
        if n == 9:  # quần c1 tối hơn: kéo độ sáng về bằng quần c9
            pants = [x[..., 3] == 254 - BOTTOM for x in (cells[0], cells[-1])]
            gain = np.percentile(lum(cells[0])[pants[0]], 60) / np.percentile(lum(cells[-1])[pants[1]], 60)
            cells[-1][pants[1], :3] = (cells[-1][pants[1], :3] * gain).clip(0, 255)
        cells = [tidy(x) for x in cells]
        write(f"body/bottom_{name}", with_walk(cells, walk_bottom, name))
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
    heads = [[0, BOB[WALK.index(f) % STEPS]] if f in WALK else list(map(int, ref.off[FRAMES.index(f)])) for f in OUT_FRAMES]
    rig = {"frames": OUT_FRAMES, "parts": PARTS, "head": heads, "lum": lums}
    (OUT / "rig.json").write_text(json.dumps(rig, indent=1) + "\n")


if __name__ == "__main__":
    main()
