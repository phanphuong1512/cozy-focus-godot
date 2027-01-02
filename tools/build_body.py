# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "scipy"]
# ///
"""Dựng thân người ngồi bằng khối tròn 3D, rồi in vào bốn ô của tools/avatar_art/*_sit.png
và các khung nhấc tay của *_taps.png.

Cùng đơn vị và góc nhìn với iso3d.py: a, b dọc hai trục phòng, z = 0 là mặt ghế; mặt bàn ở z = 14, sàn ở z = -18.
Đổi tư thế thì sửa tọa độ khớp trong `POSES`, chạy file này rồi chạy build_avatar.py.
    uv run tools/build_body.py
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

from build_avatar import NECKS

K = 7.02            # điểm ảnh của bảng trên một đơn vị phòng
SS = 2
INK = np.array((35, 28, 33.))
SHIRT, PANTS, SKIN, SHOE = (196, 98, 68), (128, 163, 199), (250, 203, 170), (226, 222, 218)

def ell(p, c, r):
    c, r = np.array(c, float), np.array(r, float)
    k0, k1 = np.linalg.norm((p-c)/r, axis=-1), np.linalg.norm((p-c)/r**2, axis=-1)
    return k0*(k0-1)/np.maximum(k1, 1e-6)
def cone(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b-a
    t = np.clip((p-a)@d/(d@d), 0, 1)
    return np.linalg.norm(p-a-t[..., None]*d, axis=-1)-(ra+(rb-ra)*t)
def smin(x, y, k): 
    h = np.maximum(k-np.abs(x-y), 0)/k
    return np.minimum(x, y)-h*h*k/4
def elbow(s, h, up, fore, pole):
    s, h = np.array(s, float), np.array(h, float); d = h-s; L = min(np.linalg.norm(d), up+fore-.01); d /= np.linalg.norm(d)
    x = (up*up-fore*fore+L*L)/(2*L); y = np.sqrt(max(up*up-x*x, 0)); pole = np.array(pole, float); pole -= pole@d*d
    return s+d*x+pole/np.linalg.norm(pole)*y

OUTFITS = {'sweater_slim': (SHIRT, PANTS), 'knit_jogger': ((202, 106, 78), (112, 146, 186)), 'cardigan_skirt': ((202, 108, 82), (62, 99, 163))}
SKIRT = (112, 166, 213)

MUG_SET = "knit_jogger"  # lúc nghỉ bộ này cầm cốc, các bộ khác cầm sách; ngồi bàn đọc sách (`read_se`) thì bộ nào cũng cầm sách
GREEN, MUG, COFFEE, PAPER = (32, 92, 66), (112, 158, 112), (112, 66, 44), (232, 230, 224)
FLIP = np.array((-1, 1, 1.))
TABLE = 14.5        # mặt bàn cao hơn mặt ghế bấy nhiêu (DESK - SEAT trong furniture_models.py); tay phải ở trên mức này
READ_UP = 4.        # ngồi bàn thì nâng sách lên để không lún vào mặt bàn
# Khớp của từng dáng, tả theo người quay mặt về -a (nhìn từ trước thì lật trục a): bàn tay (gần, xa), dài cẳng tay (gần, xa).
POSES = {
    "typing_nw": {"hands": ((-18, 4.9, TABLE+2.6), (-20, -4.6, TABLE+2.6)), "fore": (12.4, 14)},
    "typing_se": {"hands": ((-16.5, 4.9, TABLE+2.6), (-18.5, -4.6, TABLE+2.6)), "fore": (11, 13)},
    "chill_se": {"hands": ((-12.6, 7.2, 13), (-12.6, -6.6, 13)), "fore": (9.4, 9.4)},
    "read_se": {"hands": ((-12.6, 7.2, 13+READ_UP), (-12.6, -6.6, 13+READ_UP)), "fore": (9.4, 9.4)},
    "floor_se": {"hands": ((-11.5, 3.6, 8.2), (-11.5, -3.6, 8.2)), "fore": (9.6, 9.6)},
}


def slab(p, c, along, up, half):
    """Tấm phẳng: tâm, hướng ngang, hướng đứng, nửa kích thước (ngang, đứng, dày)."""
    x = np.array(along, float); x /= np.linalg.norm(x)
    y = np.array(up, float); y -= y@x*x; y /= np.linalg.norm(y)
    q = np.abs((p-np.array(c, float))@np.stack([x, y, np.cross(x, y)], 1))-np.array(half)
    return np.linalg.norm(np.maximum(q, 0), axis=-1)+np.minimum(q.max(-1), 0)-.25


def book(up=0):
    parts, tilt = [], (-.35, 0, 1)
    for side in (1, -1):  # gáy ở xa người đọc, hai bìa mở về phía người
        along = (3., side*7., 0)
        mid = np.array((-16.2, 0, 15.4+up))+np.array(along)/2
        parts.append((lambda p, m=mid, x=along: slab(p, m, x, tilt, (3.8, 5.2, .25)), GREEN, 1 if side > 0 else 1.2, f"b{side}", None))
        parts.append((lambda p, m=mid+(.9, 0, .5), x=along: slab(p, m, x, tilt, (3.3, 5., .5)), PAPER, 1, f"p{side}", None))
    return parts


def mug():
    c = np.array((-13.4, 0, 0))
    def cup(p):
        return np.maximum(np.hypot(p[..., 0]-c[0], p[..., 1])-4, np.abs(p[..., 2]-14.4)-4)
    def top(p, n):  # mặt trên: miệng cốc rồi tới cà phê
        coffee = (np.hypot(p[..., 0]-c[0], p[..., 1]) < 2.9) & (p[..., 2] > 18)
        return np.where(coffee[..., None], np.array(COFFEE), np.array(MUG)*np.where(p[..., 2] > 18, 1.12, 1)[..., None])
    return [(cup, MUG, 1, "m", top)]


def body(name, pose, hands=None):
    """Các khối của một người: (sdf, màu, độ sáng, nhóm viền, hoa văn)."""
    SHIRT, PANTS = OUTFITS[name]
    front, floor = pose.endswith("se"), pose == "floor_se"
    hands, fores = hands or POSES[pose]["hands"], POSES[pose]["fore"]
    parts = []
    def hem(p): return (2.6 if name == 'knit_jogger' else 3.4)+.02*p[..., 1]**2+3*floor
    def torso(p):
        d = smin(ell(p, (.4, 0, 7), (6.2, 8.4, 7.5)), ell(p, (-.6, 0, 14.5), (5.7, 7.9, 9.5)), 5)
        for q in (1, -1): d = smin(d, ell(p, (-1.2, q*4.6, 18.6), (3.9, 3.7, 3.9)), 3)
        return np.maximum(d, hem(p)-p[..., 2])
    def knit(p, n):
        band = p[..., 2] < hem(p)+(3.6 if front else 4.6)
        turn = np.arctan2(p[..., 0], p[..., 1])
        rib = np.sin(turn*26) > .55
        tone = np.where(band, np.where(rib, .8, .93), 1.)
        if name == 'knit_jogger': tone = np.where(~band & (np.sin(turn*15) > .9), .88, tone)
        if name == 'cardigan_skirt' and front:  # cổ chữ V, áo phông trắng, nẹp và cúc
            v = np.abs(p[..., 1])-(p[..., 2]-11.5)*.42
            ahead = p[..., 0] < 0
            col = np.array(SHIRT)*tone[..., None]
            col = np.where((ahead & (np.abs(v) < .35) & (p[..., 2] > 10.8))[..., None], np.array(SHIRT)*.72, col)
            col = np.where((ahead & (v < -.35))[..., None], np.array((240, 238, 236.)), col)
            col = np.where((ahead & (np.abs(p[..., 1]) < .22) & (p[..., 2] < 11.5))[..., None], np.array(SHIRT)*.72, col)
            return col
        return tone
    parts.append((torso, SHIRT, 1, 't', knit))
    if not (front and name == 'cardigan_skirt'):
        def collar(p, n): return np.where(front & (np.sin(np.arctan2(p[..., 0]+1.5, p[..., 1])*16) > .6), .84, 1.)
        wide = (5.2, 4.9) if front else (4.4, 4.1)
        parts.append((lambda p: cone(p, (-1.4, 0, 21.4 if front and name == 'knit_jogger' else 22.2 if front else 21), (-1.6, 0, 24.5), *wide), SHIRT, .95, 'c' if front else 't', collar))
    for k, side in enumerate((1, -1)):
        tone = 1 if side > 0 else .86
        sh, hd = (-1.6, side*(6.2 if front else 5.6), 18.2 if front else 18.6), hands[k]
        el = elbow(sh, hd, 8.2, fores[k], (.1, side*(.8 if front else .3), -1))
        wr = el+(np.array(hd)-el)*.72
        def arm(p, a=sh, e=el, w=wr): return smin(cone(p, a, e, 3.5, 3.), cone(p, e, w, 3., 2.8), 1.5)
        def cuff(p, n, e=el, w=wr):
            d = (w-e)/np.linalg.norm(w-e); return np.where((p-w)@d > -1.2, .87, 1.)
        parts.append((arm, SHIRT, 1 if side > 0 else .92, f'a{side}', cuff if side > 0 or front else None))  # cổ tay xa quá nhỏ để có bo
        size = 1 if side > 0 else .92 if front else .84
        parts.append((lambda p, h=hd, k=size: ell(p, h, (3.9*k, 3.5*k, 3.1*k)), SKIN, 1, f'h{side}', None))
        b = side*4.1
        if floor:  # khoanh chân, cẳng chân gần nằm ngoài
            hip, knee, an = (-1, b, 4), np.array((-10, side*14, 4.4)), np.array((-15.5, -2.5, 2.8) if side > 0 else (-8, 1, 3))
            toe = an+((-.6, -4, -.2) if side > 0 else (1, 2, 0))
            shoe = lambda p, t=toe: np.maximum(ell(p, t, (3.2, 4.6, 3)), -p[..., 2])
            low = 0
        else:
            hip, knee, an = (-1, b, 4), np.array((-12.6, b*1.05, 4.2)), (-13, b*1.05, -13.4)
            shoe = lambda p, b=b: np.maximum(ell(p, (-15, b*1.05, -15.4), (5.2, 3.1, 3.4)), -17.3-p[..., 2])
            low = -14.4
        def leg(p, side=side, h=hip, k=knee, an=an):
            d = smin(cone(p, h, k, 4.4, 3.8), cone(p, k, an, 3.8, 3.1), 2.5)
            return d if side < 0 else smin(d, ell(p, (.4, 0, 4.6), (5.9, 8.2, 4.9)), 3)
        parts.append((lambda p, f=leg, low=low: np.maximum(f(p), low-p[..., 2]), PANTS, tone, f'l{side}', None))
        parts.append((shoe, SHOE, tone, f's{side}', None))
    if name == 'cardigan_skirt':
        def skirt(p):
            d = np.maximum(np.maximum(ell(p, (-1.6, 0, 3.6), (8.8, 9.6, 6.6)), -.4-p[..., 2]), p[..., 2]-9)
            if front:  # nhìn từ trước thấy vạt váy phủ nửa đùi
                out = 3.5 if floor else 0
                lap = smin(cone(p, (0, 3.6, 4.2), (-14, 4.2+out, 4.4), 5.6, 5), cone(p, (0, -3.6, 4.2), (-14, -4.2-out, 4.4), 5.6, 5), 4)
                d = np.minimum(d, np.maximum(np.maximum(lap, (-7.8 if floor else -12.5)-p[..., 0]), .2-p[..., 2]))
            return d
        def pleat(p, n): return np.where(np.sin(np.arctan2(p[..., 0]+1.6, p[..., 1])*15) > .86, .84, 1.)
        parts.append((skirt, SKIRT, 1, 'k', pleat))
    if pose in ("chill_se", "read_se"):
        parts += mug() if name == MUG_SET and pose == "chill_se" else book(READ_UP if pose == "read_se" else 0)
    if front:
        turned = lambda f: (lambda p, *n: f(p*FLIP, *n))
        parts = [(turned(f), col, tone, g, tex and turned(tex)) for f, col, tone, g, tex in parts]
    return parts

def render(parts, w=432, h=432, ox=255, oy=250):
    ys, xs = np.mgrid[:h*SS, :w*SS]; u, v = ((xs+.5)/SS-ox)/K, ((ys+.5)/SS-oy)/K
    org = np.stack([v+u/2, v-u/2, np.zeros_like(u)], -1).reshape(-1, 3); n0 = len(org)
    best = np.full(n0, -99.); who = np.full(n0, -1); rgb = np.full((n0, 3), 255.)
    for i, (f, col, tone, g, tex) in enumerate(parts):
        # dò thưa trước, chỉ bắn tia dày quanh khối
        far = org.reshape(h*SS, w*SS, 3)[4::8, 4::8]; t, least = np.full(far.shape[:2], 30.), np.full(far.shape[:2], 99.)
        for _ in range(40):
            d = f(far+t[..., None]); least = np.minimum(least, d); t = np.maximum(t-np.maximum(d, .15)/np.sqrt(3)*.92, -40)
        near = nd.binary_dilation(least < 1.2, np.ones((3, 3)))
        t = np.full(n0, 30.); live = np.flatnonzero(np.kron(near, np.ones((8, 8), bool))[:h*SS, :w*SS]); hit = np.zeros(n0, bool)
        for _ in range(60):   # chỉ tính tiếp tia còn chạy
            d = f(org[live]+t[live, None]); t[live] -= np.maximum(d, 0)/np.sqrt(3)*.92
            near = d <= .05; hit[live[near]] = True
            live = live[~near & (t[live] > -26)]
            if not len(live): break
        hit = np.flatnonzero(hit & (t > best)); p = org[hit]+t[hit, None]
        n = np.stack([f(p+e)-f(p-e) for e in np.eye(3)*.05], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        light = n@np.array([.25, .45, .86])
        lv = np.select([light > .1, light > -.35], [1., .93], .85)*tone
        paint = np.array(col)[None]
        if tex:
            paint = tex(p, n)
            if paint.ndim == 1: paint = np.array(col)*paint[:, None]
        best[hit], who[hit] = t[hit], i; rgb[hit] = paint*lv[:, None]
    sh = u.shape; best, who, rgb = best.reshape(sh), who.reshape(sh), rgb.reshape(sh+(3,))
    ids = {g: k for k, g in enumerate(dict.fromkeys(q[3] for q in parts))}
    pick = lambda vals: np.where(who >= 0, np.array(vals)[who], -1)
    grp, mat = pick([ids[q[3]] for q in parts]), pick([q[1][0] for q in parts])
    bold, thin, soft = (np.zeros(sh, bool) for _ in range(3))
    for ax in (0, 1):
        for s in (1, -1):
            o, om, bz = np.roll(grp, s, ax), np.roll(mat, s, ax), np.roll(best, s, ax)
            bold |= (grp != o) & (grp >= 0) & ((o < 0) | (best-bz > .35)); thin |= (mat != om) & (mat >= 0) & (om >= 0); soft |= (grp != o) & (grp >= 0) & (o >= 0)
    for q in (bold, thin):
        lab, k = nd.label(q, np.ones((3, 3))); q[np.isin(lab, np.flatnonzero(np.bincount(lab.ravel()) < 40*SS))] = False
    disk = lambda r: (lambda y, x: y*y+x*x <= r*r)(*np.mgrid[-9:10, -9:10])
    line = nd.binary_dilation(bold, disk(2.5*SS)) | nd.binary_dilation(thin, disk(2*SS))
    fold = nd.binary_dilation(soft, disk(1.3*SS)) & ~line; rgb[fold] *= .74
    rgb[line] = INK
    return Image.fromarray(rgb.clip(0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)

TAP = 2
# mỗi dáng: ô trên bảng *_sit.png (cột, hàng), điểm gốc của người mẫu (giữa mặt ghế) trong khung dựng hình và so với mốc cổ
CELL = {"typing_se": (0, 0), "typing_nw": (1, 0), "chill_se": (0, 1), "read_se": (0, 1), "floor_se": (1, 1)}
AT = {True: (170, 205), False: (255, 250)}
NECK = {True: (-28, 139), False: (28, 181)}


def draw(job):
    name, pose, tap = job
    hands = [(a, b, z + TAP * (tap == k)) for k, (a, b, z) in enumerate(POSES[pose]["hands"])]
    ox, oy = AT[pose.endswith("se")]
    return render(body(name, pose, hands), ox=ox, oy=oy)


def onto(sheet, im, name, pose):
    """In thân vào ô của dáng; giữ đầu mẫu."""
    a = np.array(sheet.convert("RGB"))
    (col, row), front = CELL[pose], pose.endswith("se")
    nx, ny = NECKS[f"{name}_sit"][row * 2 + col]
    ox, oy = round(nx) + NECK[front][0], round(ny) + NECK[front][1]
    cell = (slice(row * 512, row * 512 + 512), slice(col * 512, col * 512 + 512))
    new = np.full_like(a, 255)
    x0, y0 = ox - AT[front][0], oy - AT[front][1]
    b = np.array(im)[: 1024 - y0, : 1024 - x0]
    new[y0 : y0 + b.shape[0], x0 : x0 + b.shape[1]] = b
    cut = round(ny) - 9  # build_avatar.py chỉ lấy từ hàng này trở xuống, phía trên là đầu mẫu
    keep = np.mgrid[:1024, :1024][0] < cut
    a[cell] = np.where(keep[..., None], a, new)[cell]
    return Image.fromarray(a)


if __name__ == "__main__":
    art = Path(__file__).parent / "avatar_art"
    jobs = [(name, pose, tap) for name in OUTFITS for pose in POSES if pose != "read_se" or name == MUG_SET for tap in ((None, 0, 1) if "typing" in pose else (None,))]
    with ProcessPoolExecutor() as pool:
        made = dict(zip(jobs, pool.map(draw, jobs)))
    for name in OUTFITS:
        path = art / f"{name}_sit.png"
        sheet = Image.open(path)
        for pose in POSES:
            if pose == "read_se":
                continue
            sheet = onto(sheet, made[name, pose, None], name, pose)
        sheet.save(path, optimize=True)
        if name == MUG_SET:
            onto(sheet, made[name, "read_se", None], name, "read_se").save(art / f"{name}_read.png", optimize=True)
        taps = Image.new("RGB", (1024, 1024), "white")  # khung gõ phím: cột là tay nhấc lên (gần, xa), hàng trên nhìn từ trước
        for row, pose in enumerate(("typing_se", "typing_nw")):
            x = CELL[pose][0] * 512
            for k in (0, 1):
                taps.paste(onto(sheet, made[name, pose, k], name, pose).crop((x, 0, x + 512, 512)), (512 * k, 512 * row))
        taps.save(art / f"{name}_taps.png", optimize=True)
