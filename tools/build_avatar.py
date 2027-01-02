# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "pillow"]
# ///
"""Dựng các lớp nhân vật phối được với nhau, căn về cùng một đầu và một thân.

Dáng đứng và đi lấy từ tranh trong tools/avatar_art; đầu và dáng ngồi tách từ tranh pixel của 12 nhân vật cũ.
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
PARTS = ["skin", "hair", "eye", "top", "bottom", "shoe"]
SKIN, HAIR, EYE, TOP, BOTTOM, SHOE = range(6)
FIXED = -1
M_HAIR, M_SKIN = 1, 2
FACE = []  # vùng da mặt chuẩn nhìn từ trước, để cắt phần mắt lấn ra ngoài mặt
INK = np.array([20, 13, 22])
YY, XX = np.mgrid[:H, :W]

# Mốc đầu của từng nhân vật: (mép mặt, cằm) nhìn trước, (mép má, cằm) nhìn sau, hệ số phóng về cỡ đầu c1
HEAD = {
    1: ((131, 120), (47, 117), 1.0), 2: ((132, 119), (48, 117), 1.0), 4: ((133, 118), (46, 121), 1.0),
    5: ((130, 115), (47, 113), 1.0), 8: ((132, 111), (48, 107), 1.0),
    10: ((141, 101), (49, 100), 1.1), 12: ((128, 92), (55, 88), 1.23),
}
EYES_AT = {1: ((86, 95), (120, 90)), 2: ((90, 97), (121, 91)), 4: ((94, 93), (125, 87)), 5: ((94, 89), (122, 84)),
           8: ((92, 82), (123, 78)), 12: ((92, 69), (117, 65))}
MOUTH_AT = {1: (107, 111), 8: (108, 100), 10: (121, 95)}

HAIRS = {"messy": 1, "part": 2, "long": 4, "bob": 5}
EYES = {"round": 1, "sparkle": 4, "smile": 12}
MOUTHS = {"soft": 1, "sweet": 10, "grin": 8}
USED = [1, 2, 4, 5, 8, 10, 12]


def git_png(path):
    data = subprocess.run(["git", "show", f"{SOURCE}:sprites/characters/{path}.png"], cwd=ROOT, check=True, capture_output=True).stdout
    return np.array(Image.open(io.BytesIO(data)))


def lum(a):
    return a[..., :3].astype(float) @ [0.299, 0.587, 0.114]


def disk(r):
    y, x = np.mgrid[-r : r + 1, -r : r + 1]
    return x * x + y * y <= r * r


class Char:
    """Hai dáng đứng (nhìn trước, nhìn sau) của một nhân vật cũ, để tách đầu."""
    def __init__(self, n):
        self.n = n
        mask = git_png(f"c{n}/mask") // 60
        self.img = [git_png(f"c{n}/{f}") for f in ("idle_se", "idle_nw")]
        self.mask = [mask[:, i * W : (i + 1) * W] for i in (0, 1)]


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


def biggest(m, small):
    labels, n = nd.label(m, np.ones((3, 3)))
    sizes = nd.sum(m, labels, range(1, n + 1))
    return np.isin(labels, [k + 1 for k, s in enumerate(sizes) if s >= small])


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


# mép trong và mép ngoài của phần tóc ôm bên phải mặt: các hàng, cột trong, cột ngoài
SIDE = {
    4: ((66, 74, 80, 88, 100, 112), (122, 125, 128, 129, 129, 127), (141, 141, 140, 139, 138, 138)),
    5: ((58, 68, 74, 80, 88, 100, 108), (108, 111, 119, 127, 129, 129, 127), (136, 139, 141, 142, 144, 145, 140)),
}


def smooth(m, r):
    return nd.gaussian_filter(m.astype(float), r) > 0.5


def redraw_hair(front, back, skin, nw):
    """Vẽ lại tóc đã tách cho sạch: mép trơn, mỗi mảng một sắc độ, viền đều. Tranh gốc có nhiễu, nhuộm sáng lên là thành sạn."""
    shape = front[..., 3] > 0
    if nw:
        shape = nd.binary_opening(shape, disk(6)) | shape & (YY < 100)  # mẩu vụn ở đuôi tóc
    shape = biggest(smooth(nd.binary_fill_holes(shape), 2), 150)
    whole = shape | (back[..., 3] > 0)
    if back.any():
        whole = smooth(nd.binary_fill_holes(nd.binary_closing(whole, disk(4))), 2) | shape
    old = front[..., 3] > 0
    v = nd.median_filter(lum(front), 3)
    ratio = v / np.median(v[front[..., 3] == 254 - HAIR])
    idx = nd.distance_transform_edt(~(nd.distance_transform_edt(old) > 3), return_distances=False, return_indices=True)
    ratio = ratio[idx[0], idx[1]]  # bỏ viền cũ, lấy sắc độ từ trong tóc ra
    shine = nd.binary_closing(ratio > 1.3, np.ones((1, 5))) & (YY < 74)
    levels = [(shine, 1.22), (~shine & (ratio >= 0.8), 1.0), ((ratio < 0.8) & (ratio >= 0.58), 0.78), (ratio < 0.58, 0.58)]
    votes = np.stack([nd.gaussian_filter(m.astype(float), 1.1) for m, _ in levels])
    tone = np.array([t for _, t in levels])[votes.argmax(0)]
    depth, near = nd.distance_transform_edt(shape, return_indices=True)
    on_face = skin[near[0], near[1]] & (near[0] < 118) & (not nw)  # mép tóc nằm trên mặt: nét mảnh cùng màu tóc thay cho viền đen
    tone[(on_face | (YY > 110) & (not nw)) & (depth <= 1.5)] = 0.45  # cả lọn nằm trên áo
    ink = ~on_face & (nd.distance_transform_edt(whole) <= 2.3)

    def layer(m, tone):
        g = np.repeat((tone * 130).clip(0, 255)[..., None], 3, 2)
        g[ink] = INK
        return cell(g.astype(np.uint8), np.where(ink, FIXED, HAIR), m)

    return layer(shape, tone), layer(whole & ~shape, np.full((H, W), 0.5))


def hair_cells(c, skulls):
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
        if c.n == 4 and not nw:  # tóc dài: nối lại đoạn sau má phải bị vùng mắt cắt mất, lấp khe hở ở tai
            strand = solid & (XX >= 132) & (YY > 72) & (YY < 102) & (lum(a) < 95) & ~keep
            keep |= strand
            slit = nd.binary_fill_holes(keep) & ~keep & (XX < 70)
            slit = nd.binary_dilation(slit, disk(3)) & (slit | (lum(a) > 50))
            rgb[slit], rgb[strand] = np.median(rgb[hair], axis=0), np.percentile(rgb[hair], 15, axis=0)
            keep, hair = keep | slit, hair | slit | strand
        part = np.where(hair | keep & (lum(a) > 34), HAIR, FIXED)
        rim = keep & nd.binary_dilation(~solid, disk(1)) & ((lum(a) > 45) | (m == 0) | (c.n == 4))
        fray = keep & ~rim & nd.binary_dilation(~keep, disk(2)) & (lum(a) > np.median(lum(a)[hair]) * 1.05)  # mép tóc sáng lên thành đốm khi nhuộm
        rgb[fray] = np.percentile(rgb[hair], 30, axis=0)
        if c.n in (1, 5) and not nw:  # trán lộ qua khe mái bị tính là tóc, nhuộm lên thành đốm vàng
            gap = keep & (YY > 62) & (lum(rgb) > np.median(lum(a)[hair]) * 2.2)
            gap = nd.binary_dilation(gap, disk(1)) & keep & (lum(rgb) > np.median(lum(a)[hair]))
            rgb[gap] = np.median(rgb[hair], axis=0)
        labels, n = nd.label(hair & (lum(rgb) > np.median(lum(a)[hair]) * 1.35) & (YY > 70), np.ones((3, 3)))
        for k in range(1, n + 1):  # đốm sáng lẻ trên mái
            if (labels == k).sum() < 14:
                rgb[labels == k] = np.median(rgb[hair], axis=0)
        rgb[rim], part[rim] = INK, FIXED
        front = cell(*head_warp(c, nw, rgb, part, keep, (0, -3) if c.n == 5 and not nw else (0, 0)))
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
        skin = skulls[:, nw * W : (nw + 1) * W, 3] > 0
        if nw and c.n in (4, 5):  # từ sau tóc phủ kín gáy; tóc dài che cả má
            cover = skin & (XX > (36 if c.n == 4 else 72)) & (YY < (125 if c.n == 4 else 121))
            grown = nd.binary_closing(np.pad((front[..., 3] > 0) | cover, 12), disk(7))[12:-12, 12:-12] & (YY < 121) | (front[..., 3] > 0)
            idx = nd.distance_transform_edt(front[..., 3] == 0, return_distances=False, return_indices=True)
            front = np.where(grown[..., None], front[idx[0], idx[1]], 0).astype(np.uint8)
        elif c.n == 5:  # lấp khe giữa má và lọn bên kia
            rows = nd.binary_closing(np.pad(front[..., 3] > 0, 60), np.ones((1, 91)))[60:-60, 60:-60]
            back[rows & (front[..., 3] == 0) & (YY > 80) & (YY < 116)] = (0, 0, 0, 254 - HAIR)
        if c.n in SIDE and not nw:  # tóc ôm từ mái xuống sát đuôi mắt; mặt chuẩn rộng hơn mặt của tranh gốc nên trán và má lấn vào tóc
            at, inner, outer = SIDE[c.n]
            add = (XX >= np.interp(YY, at, inner)) & (XX <= np.interp(YY, at, outer)) & (YY >= at[0]) & (YY <= at[-1])
            add &= front[..., 3] == 0
            front[add] = (*[np.median(lum(front)[front[..., 3] == 254 - HAIR])] * 3, 254 - HAIR)
            back[add] = 0
        front, back = redraw_hair(front, back, skin, nw)
        far = (front[..., 3] > 0) & (XX > 112) & (YY > 110) & (c.n == 4) & (not nw)  # lọn bên kia mặt nằm sau má, vai và tay
        back[far], front[far] = front[far], 0
        out.append((back, front))
    return np.vstack([np.hstack([o[0] for o in out]), np.hstack([o[1] for o in out])])


# tai nhìn từ trước và từ sau: tâm, bán kính
EAR = (((53.5, 97.5), (7.5, 9.5)), ((57, 98.5), (6.5, 9)))


def skull(c1):
    """Đầu trần: đường bao theo c1, còn da và tai tô phẳng. Da trong tranh gốc lẫn vệt tóc và hai hướng lệch màu nhau."""
    def oval(c, r):
        return ((XX - c[0]) / r[0]) ** 2 + ((YY - c[1]) / r[1]) ** 2 <= 1

    a = c1.img[0]
    base = np.median(a[(c1.mask[0] == M_SKIN) & (lum(a) > 185)][:, :3].astype(float), axis=0)
    out = []
    for nw in (0, 1):
        skin = biggest((c1.mask[nw] == M_SKIN) & (YY <= HEAD[1][nw][1]), 30)
        egg = oval(((92, 76), (90, 76))[nw], (41, 43))
        at, size = EAR[nw]
        ear = oval(at, size)
        face = smooth(nd.binary_fill_holes(nd.binary_closing(skin, disk(9)) | egg | ear), 2)
        col = np.repeat(np.repeat(base[None, None], H, 0), W, 1)
        edge = ear & ~nd.binary_erosion(ear, disk(1)) & ((XX > at[0]) if not nw else (XX < at[0] + 2))  # nét vành tai, hở ở chỗ nối với má
        col[edge] = base * 0.66
        if not nw:  # từ sau không thấy lòng tai
            col[oval((55, 98.5), (3, 4.5))] = base * 0.8
        part = np.where(face, SKIN, FIXED)
        rim = nd.binary_dilation(face, disk(2)) & ~face
        col[rim] = INK
        out.append(cell(col.clip(0, 255).astype(np.uint8), part, face | rim))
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


# --- Thân: tranh vẽ trong tools/avatar_art, mỗi bảng một bộ áo quần: 8 khung đi một hướng, hoặc 4 dáng ngồi ---
# Bảng chỉ có một phần đầu để căn, đầu thật ghép từ các lớp head/. Áo và quần của các bảng khác nhau phối chéo
# được vì cổ, gấu áo và đế giày của mọi khung đều kéo về cùng một mốc.
ART = ROOT / "tools/avatar_art"
STEPS = 8
WALK = [f"walk_{d}_{i}" for d in ("se", "nw") for i in range(STEPS)]
SIT = {"sit_typing_se": (4, -9), "sit_typing_nw": (6, 8), "sit_chill_se": (4, -9), "sit_floor_se": (4, 28)}  # đầu lệch so với lúc đứng
TAPS = {f"{f}_{i}": (f, i - 1) for f in ("sit_typing_se", "sit_typing_nw") for i in (1, 2)}  # khung gõ phím: (dáng gốc, bàn tay nhấc lên)
READ = "sit_read_se"  # đọc sách ở bàn: như sit_chill_se, nhưng bộ cầm cốc lúc nghỉ lấy tranh ở bảng *_read.png
OUT_FRAMES = ["idle_se", "idle_nw", *WALK, *SIT, *TAPS, READ]
BOB = [2, 3, 0, -1] * 2  # nhún của cả người
LEAN = [1, 1, 0, 0] * 2  # người ngả về phía trước
SOLE = [[234, 234, 233, 232, 231, 231, 230, 230], [231, 232, 233, 234, 231, 230, 230, 231]]  # hàng đế giày
NECK, HEM, SOLE_IDLE = (92, 121), 177, 233
SIT_ZOOM = 1024 / 1520 * 4  # điểm ảnh của bảng dáng ngồi trên một điểm ảnh game
SETS = ("sweater_slim", "knit_jogger", "cardigan_skirt")
# Vị trí điểm NECK trong từng ô của mỗi bảng (điểm ảnh của bảng). Vẽ lại bảng thì đo lại.
NECKS = {
    "sweater_slim_se": [(176.5, 197.8), (519.9, 198.5), (858.3, 197.2), (1200.1, 197.0), (176.6, 708.0), (522.4, 708.1), (858.7, 707.5), (1200.4, 707.5)],
    "sweater_slim_nw": [(167.2, 191.1), (510.6, 191.2), (855.0, 190.9), (1198.2, 190.7), (167.1, 695.1), (510.9, 695.5), (854.9, 694.2), (1198.0, 694.4)],
    "knit_jogger_se": [(177.2, 195.5), (521.1, 196.4), (860.8, 195.4), (1199.5, 194.7), (178.1, 703.7), (524.3, 705.6), (861.3, 704.3), (1202.0, 704.3)],
    "knit_jogger_nw": [(166.7, 195.8), (510.0, 197.4), (856.7, 196.3), (1199.8, 194.5), (167.2, 702.2), (510.8, 703.2), (856.8, 702.5), (1200.4, 701.4)],
    "cardigan_skirt_se": [(179.3, 197.6), (524.5, 198.0), (864.0, 197.1), (1202.6, 197.1), (180.2, 708.4), (525.5, 708.6), (864.1, 707.8), (1203.2, 707.9)],
    "cardigan_skirt_nw": [(164.1, 190.8), (504.5, 191.4), (854.5, 190.6), (1199.4, 190.8), (164.9, 697.6), (507.1, 698.6), (856.1, 697.4), (1199.8, 696.8)],
    "sweater_slim_sit": [(271.6, 165.1), (786.7, 209.2), (271.9, 676.8), (783.4, 738.6)],
    "knit_jogger_sit": [(271.4, 165.2), (787.7, 210.5), (271.5, 677.8), (784.4, 744.9)],
    "cardigan_skirt_sit": [(271.2, 165.8), (783.0, 211.0), (271.2, 677.3), (782.3, 741.8)],
    "idle": [(173.8, 187.4), (516.9, 187.7), (861.1, 187.7), (172.6, 705.8), (517.8, 705.9), (858.5, 706.0)],
}
DYE = {SKIN: (236, 192, 166), TOP: (214, 160, 130), BOTTOM: (140, 170, 200), SHOE: (190, 186, 190)}
SHIRT, PROP = 6, 7  # áo phông trắng, trang sách; sách, cốc: giữ nguyên màu


def tidy(a):
    """Bỏ sợi viền mảnh một điểm ảnh thò ra ngoài và vụn rời."""
    a = a.copy()
    a[~nd.binary_opening(a[..., 3] > 0, np.ones((2, 2)))] = 0
    parts, n = nd.label(a[..., 3] > 0)
    for i in range(1, n + 1):
        if (parts == i).sum() < 25:
            a[parts == i] = 0
    return a


def art_cell(sheet, neck, bob, lean, sole):
    """Lấy một khung từ bảng tranh về khung 180x240: neo cổ; dáng đứng và đi neo thêm gấu áo, đế giày (sole)."""
    nx, ny = neck
    sub = np.array([0.15, 0.38, 0.62, 0.85])
    rows, z = (np.arange(H)[:, None] + sub).ravel(), SIT_ZOOM
    ys = ny + (rows - NECK[1] - bob) * z
    if sole:
        box = sheet[int(ny):int(ny) + 310, max(0, int(nx) - 125):int(nx) + 150]
        blue = (box[..., 2] > box[..., 0] + 18) & (box[..., 2] < box[..., 1] + 60)
        hem = np.flatnonzero(blue.sum(1) > 40).min() + int(ny)
        foot = np.flatnonzero((lum(box) < 215).sum(1) > 8).max() + int(ny)
        z = (foot - ny) / (sole - NECK[1] - bob)
        ys = np.interp(rows, [0, NECK[1] + bob, HEM + bob, sole, H], [ny - (NECK[1] + bob) * z, ny, hem, foot, foot + (H - sole) * z])
    xs = nx + ((np.arange(W)[:, None] + sub).ravel() - NECK[0] - lean) * z
    grid = np.meshgrid(ys, xs, indexing="ij")
    out = np.stack([nd.map_coordinates(sheet[..., c], grid, order=1, cval=255) for c in range(3)], -1)
    return np.median(out.reshape(H, 4, W, 4, 3).transpose(0, 2, 1, 3, 4).reshape(H, W, 16, 3), axis=2)


def art_parts(a, bob, sit):
    """Lớp của từng điểm ảnh: -2 nền, FIXED viền, còn lại theo PARTS và SHIRT."""
    v, r, g, b = lum(a), a[..., 0], a[..., 1], a[..., 2]
    sat = (a.max(-1) - a.min(-1)) / np.maximum(a.max(-1), 1)
    floor = sit and bob > 12  # ngồi bệt: không có khe chân, chỉ có giày trắng
    chest = YY < 158 + bob
    m = np.full((H, W), SHOE)
    m[b > r + 18] = BOTTOM
    m[(r > b + 25) & (sat > 0.45)] = TOP
    m[(r > b + 25) & (sat <= 0.45) & (v > 120)] = SKIN
    m[(m == SHOE) & (YY < 195)] = SKIN
    if not sit:
        m[(m == SKIN) & (YY > HEM + bob + 22)] = SHOE
    m[chest & (sat < 0.2) & (v > 150)] = SHIRT
    prop = nd.binary_opening((g > r + 8) & (g > b + 8), np.ones((3, 3))) & sit
    if prop.any():
        m[prop | (nd.binary_closing(prop, np.ones((9, 9))) & (v > 35) & (m != SHIRT))] = PROP
        m[nd.binary_opening(nd.binary_dilation(prop, disk(8)) & (m == TOP) & (v > 60) & (v < 90), np.ones((3, 3)))] = PROP  # cà phê trong cốc
    m[(v < 62) & (m != PROP)] = FIXED
    clear = v > 236
    parts, _ = nd.label(clear & (sat < 0.05))
    back = clear & np.isin(parts, np.r_[parts[0], parts[-1], parts[:, 0], parts[:, -1]]) & (parts > 0)
    for i in range(1, parts.max() + 1):  # khe hở giữa tay và thân, giữa hai chân
        q = parts == i
        slit = not floor and q.sum() > 5 and np.ptp(YY[q]) > 1.2 * np.ptp(XX[q]) and YY[q].mean() < 216  # giày trắng thì dẹt
        if (slit or (q.sum() > 25 and YY[q].mean() < 200)) and not (chest & q).any():
            back |= q
    parts, _ = nd.label((v > 222) & (sat < 0.07) & (YY < 196) & (YY > 165))
    back |= (parts > 0) & (not sit)
    if sit:  # khe giữa cánh tay và đùi: nền trắng tinh, còn áo phông, giày, trang sách đều tối hơn
        back |= v > 249
    m[back | (YY < 118 + bob)] = -2
    for _ in range(2):  # gọt răng cưa sáng bên ngoài nét viền
        m[(m > FIXED) & nd.binary_dilation(m == -2)] = -2
    for part in (TOP, BOTTOM, SKIN, SHOE):  # đốm lạc nhận lớp của xung quanh
        spots, n = nd.label(m == part)
        for i in range(1, n + 1):
            q = spots == i
            if q.sum() < 14:
                near = m[nd.binary_dilation(q, iterations=2) & ~q]
                near = near[near >= 0]
                if len(near):
                    m[q] = np.bincount(near).argmax()
    shoe = m == SHOE
    m[shoe & ~nd.binary_opening(shoe, np.ones((4, 4)))] = FIXED  # vệt sáng mảnh lọt giữa hai chân
    keep = biggest(m > -2, 60)
    smooth = (nd.gaussian_filter(keep.astype(float), 1.1) > 0.5) | (keep & (YY < 124 + bob))
    m[smooth & ~keep] = FIXED
    keep = smooth
    m[~keep] = -2
    # viền kín, dày hai điểm quanh người; một điểm giữa hai lớp khác nhau
    m[keep & ~nd.binary_erosion(keep, iterations=2) & (YY > 121 + bob)] = FIXED
    legs = nd.binary_dilation(m == BOTTOM)
    m[legs & np.isin(m, (TOP, SKIN, SHOE))] = FIXED
    return m


def undye(a):
    """Tay áo xa ở một bảng còn sót màu tím của hình nộm: nhuộm lại theo màu áo."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    q = (r > g + 18) & (b > g + 8) & (lum(a) > 40)
    if q.sum() > 40:
        a = a.copy()
        cloth = (r > b + 60) & (YY > 130) & (YY < 175) & ~q
        tone = np.clip(lum(a)[q] / np.median(lum(a)[q]), 0.85, 1.05) * 0.9
        a[q] = np.median(a[cloth], axis=0) * tone[:, None]
    return a


def paint(a, m, cuffs=False):
    """Tô lại bằng màu gốc của từng lớp với đậm nhạt chia bậc, để mọi khung cùng độ sáng."""
    v = nd.median_filter(lum(a), 3)
    out = np.zeros((H, W, 4), np.uint8)
    out[m == FIXED, :3], out[m > -2, 3] = INK, 255
    q = m == SHIRT
    out[q, :3] = np.clip(np.round(v[q] / 12) * 12, 0, 245)[:, None]
    q = m == PROP
    out[q, :3] = np.round(a[q] / 10) * 10
    for part, dye in DYE.items():
        q = m == part
        if not q.any():
            continue
        tone = v[q] / np.percentile(v[q], 70)
        if part == BOTTOM:  # ống xa chỉ hơi tối hơn ống gần
            tone = 1 - (1 - tone) * 0.62
            if cuffs:  # bo gấu quần jogger
                near = nd.binary_dilation(m == SHOE, np.ones((3, 3)), iterations=7)
                tone = np.where(near[q], tone * 0.84, tone)
        tone = np.round(np.clip(tone, 0.66, 1.12) * 16) / 16
        out[q, :3], out[q, 3] = np.clip(np.array(dye) * tone[:, None], 0, 255), 254 - part
    return out


def art_top(a, m):
    """Áo, bàn tay và nét viền của chúng."""
    mine = np.isin(m, (TOP, SHIRT, SKIN, PROP))
    reach, at = nd.distance_transform_edt(m < 0, return_indices=True)
    owner = m[at[0], at[1]]
    ink = (m == FIXED) & ((reach <= 5) & np.isin(owner, (TOP, SHIRT, SKIN, PROP)) | nd.binary_dilation(mine, iterations=2))
    out = np.where((mine | ink)[..., None], a, 0).astype(np.uint8)
    return tidy(out)


def art_bottom(a, m, top, bob):
    """Quần, giày. Phần khuất sau gấu áo và bàn tay được nối liền để mặc được với áo khác."""
    cloth = np.isin(m, (BOTTOM, SHOE))
    reach, at = nd.distance_transform_edt(m < 0, return_indices=True)
    own = cloth | ((m == FIXED) & (reach <= 5) & np.isin(m[at[0], at[1]], (BOTTOM, SHOE)))
    out = np.where(own[..., None], a, 0).astype(np.uint8)
    hide = nd.binary_dilation(top[..., 3] > 0, iterations=1)
    y0 = HEM + bob - 9
    low = int(YY[(m == SKIN) | (m == TOP)].max()) + 3
    rows = np.arange(y0, low + 1)
    edge = {}
    for side in (0, 1):
        ys, xs = [], []
        for y in np.arange(HEM + bob, low + 8):
            x = np.flatnonzero(own[y])
            if len(x):
                x = x[-1] if side else x[0]
                if not hide[y, x + 1 if side else x - 1]:
                    ys.append(y), xs.append(x)
        edge[side] = np.interp(rows, ys, xs) if ys else None
    if edge[0] is None or edge[1] is None:
        return tidy(out)
    span = np.zeros((H, W), bool)
    for i, y in enumerate(rows):
        span[y, int(round(edge[0][i])):int(round(edge[1][i])) + 1] = True
    hole = span & hide & ~cloth
    _, at = nd.distance_transform_edt(m != BOTTOM, sampling=(1, 1.6), return_indices=True)
    out[hole] = a[at[0], at[1]][hole]
    whole = span | own
    rim = hole & ~nd.binary_erosion(whole, iterations=2) & (YY > y0 + 1)
    out[rim, :3], out[rim, 3] = INK, 255
    return tidy(out)


def sit_bottom(a, m, top, tops):
    """Như art_bottom, cho dáng ngồi: vá chỗ bàn tay che đùi, nối cạp quần lên tới phần thân mà áo nào (tops) cũng che."""
    cloth = np.isin(m, (BOTTOM, SHOE))
    reach, at = nd.distance_transform_edt(m < 0, return_indices=True)
    own = cloth | ((m == FIXED) & (reach <= 5) & np.isin(m[at[0], at[1]], (BOTTOM, SHOE)))
    out = np.where(own[..., None], a, 0).astype(np.uint8)
    under = nd.binary_closing(np.pad(own, 30), disk(12))[30:-30, 30:-30] & nd.binary_dilation(top[..., 3] > 0)
    torso = np.all([nd.binary_opening(t[..., 3] > 0, np.ones((42, 22))) for t in tops], axis=0)
    core = nd.binary_erosion(torso, iterations=2)
    for x in np.flatnonzero(own.any(0) & core.any(0)):
        first, hem = own[:, x].argmax(), H - 1 - core[::-1, x].argmax()
        if hem < first <= hem + 22:
            under[hem - 3 : first + 3, x] = True
    # bo tròn góc hông: vá kẽ lõm sát gấu áo, gọt mỏm nhọn thò ra ngoài áo hẹp hơn
    pad = lambda q: np.pad(q, 12)
    hip = YY < (YY[core].max() if core.any() else 0) + 12
    under |= nd.binary_closing(pad(under | own | torso), disk(5))[12:-12, 12:-12] & ~torso & ~own & hip
    spur = (under | own) & ~torso & hip & ~nd.binary_opening(pad(under | own | torso), disk(6))[12:-12, 12:-12]
    under &= ~spur
    own &= ~spur
    cloth &= ~spur
    out[spur] = 0
    trim = own & nd.binary_dilation(spur, iterations=2) & ~torso
    out[trim, :3], out[trim, 3] = INK, 255
    hole = under & ~cloth & ~trim
    _, at = nd.distance_transform_edt(~nd.binary_erosion(m == BOTTOM, iterations=3), return_indices=True)
    out[hole] = a[at[0], at[1]][hole]
    rim = hole & ~nd.binary_erosion(under | own, iterations=2) & ~torso
    out[rim, :3], out[rim, 3] = INK, 255
    return tidy(out)


def art_cells():
    """{(món, tên khung): lớp} cho mọi dáng."""
    made, seated = {}, {}
    sheets = {n: np.asarray(Image.open(ART / f"{n}.png").convert("RGB")).astype(float) for n in NECKS}
    jobs = [(name, i, f"{s}_{d}", BOB[i], LEAN[i] * (1, -1)[nw], SOLE[nw][i], f"walk_{d}_{i}")
            for s in SETS for nw, d in enumerate(("se", "nw")) for name in (s,) for i in range(STEPS)]
    jobs += [(s, k + 3 * nw, "idle", 0, 0, SOLE_IDLE, f"idle_{d}") for k, s in enumerate(SETS) for nw, d in enumerate(("se", "nw"))]
    jobs += [(s, i, f"{s}_sit", dy, dx, None, f) for s in SETS for i, (f, (dx, dy)) in enumerate(SIT.items())]
    for s in SETS:
        own = (ART / f"{s}_read.png").exists()
        sheets[f"{s}_read"] = np.asarray(Image.open(ART / f"{s}_{'read' if own else 'sit'}.png").convert("RGB")).astype(float)
        (dx, dy), i = SIT["sit_chill_se"], list(SIT).index("sit_chill_se")
        jobs.append((s, i, f"{s}_read", dy, dx, None, READ))
    for name, i, sheet, bob, lean, sole, frame in jobs:
        raw = undye(art_cell(sheets[sheet], NECKS[sheet.replace("_read", "_sit")][i], bob, lean, sole))
        m = art_parts(raw, bob, not sole)
        a = paint(raw, m, name.endswith("jogger"))
        top, bottom = name.split("_")
        made[top, frame] = art_top(a, m)
        if sole:
            made[bottom, frame] = art_bottom(a, m, made[top, frame], bob)
        else:
            seated[name, frame] = a, m
    for (name, frame), _ in seated.items():
        top, bottom = name.split("_")
        # chân lúc cầm sách, cầm cốc y như lúc gõ phím, mà không bị che
        pose = "sit_typing_se" if frame in ("sit_chill_se", READ) else frame
        made[bottom, frame] = sit_bottom(*seated[name, pose], made[top, pose], [made[s.split("_")[0], frame] for s in SETS])
    for name in SETS:
        top, bottom = name.split("_")
        taps = np.asarray(Image.open(ART / f"{name}_taps.png").convert("RGB")).astype(float)  # build_body.py dựng
        for frame, (pose, which) in TAPS.items():
            (dx, dy), back = SIT[pose], pose == "sit_typing_nw"
            nx, ny = NECKS[f"{name}_sit"][int(back)]
            raw = art_cell(taps, (nx - 512 * back + 512 * which, ny + 512 * back), dy, dx, None)
            m = art_parts(raw, dy, True)
            made[top, frame], made[bottom, frame] = art_top(paint(raw, m), m), made[bottom, pose]
    return made


def main():
    with ProcessPoolExecutor() as pool:
        chars = dict(zip(USED, pool.map(Char, USED)))
    (OUT / "body").mkdir(parents=True, exist_ok=True)
    (OUT / "head").mkdir(parents=True, exist_ok=True)
    for old in OUT.rglob("*.png"):
        old.unlink()
    lums = {}

    def write(name, sheet):
        means = {}  # độ sáng coi là "đúng màu đã chọn" của từng vùng
        for p, label in enumerate(PARTS):
            v = lum(sheet)[sheet[..., 3] == 254 - p]
            if len(v):
                level = lum(np.array(DYE[p])) if name.startswith("body") else np.percentile(v, 60) if p == SKIN else v.mean() * (1.1 if p == HAIR else 1)
                means[label] = round(float(level), 1)
        lums[name] = means
        Image.fromarray(sheet).save(OUT / f"{name}.png", optimize=True)

    art = art_cells()
    for item in dict.fromkeys(k for k, _ in art):
        kind = "top" if any(item == s.split("_")[0] for s in SETS) else "bottom"
        write(f"body/{kind}_{item}", np.hstack([art[item, f] for f in OUT_FRAMES]))
    sheet = skull(chars[1])
    FACE.append(sheet[:, :W, 3] == 254 - SKIN)
    write("head/skull", sheet)
    for name, n in HAIRS.items():
        write(f"head/hair_{name}", hair_cells(chars[n], sheet))
    for name, n in EYES.items():
        write(f"head/eyes_{name}", eye_cells(chars[n]))
    for name, n in MOUTHS.items():
        write(f"head/mouth_{name}", mouth_cells(chars[n]))
    write("head/glasses_round", glasses_cells(chars[8]))
    heads = [[LEAN[int(f[-1])] * (-1 if "nw" in f else 1), BOB[int(f[-1])]] if f in WALK else list(SIT.get("sit_chill_se" if f == READ else TAPS.get(f, (f,))[0], (0, 0))) for f in OUT_FRAMES]
    rig = {"frames": OUT_FRAMES, "parts": PARTS, "head": heads, "lum": lums}
    (OUT / "rig.json").write_text(json.dumps(rig, indent=1) + "\n")


if __name__ == "__main__":
    main()
