# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "scipy"]
# ///
"""Dựng thân người ngồi gõ phím nhìn từ sau bằng khối tròn 3D, rồi in vào ô thứ hai của tools/avatar_art/*_sit.png
và hai khung nhấc tay của *_taps.png.

Cùng đơn vị và góc nhìn với iso3d.py: a, b dọc hai trục phòng, z = 0 là mặt ghế; mặt bàn ở z = 14, sàn ở z = -18.
Người quay mặt về -a. Đổi tư thế thì sửa tọa độ khớp trong `typing_nw`, chạy file này rồi chạy build_avatar.py.
    uv run tools/build_body.py
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd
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

def typing_nw(name, hands):
    SHIRT, PANTS = OUTFITS[name]
    parts = []  # (sdf, màu, độ sáng, nhóm viền, hoa văn, lo, hi)
    def hem(p): return (2.6 if name == 'knit_jogger' else 3.4)+.02*p[..., 1]**2
    def torso(p):
        d = smin(ell(p, (.4, 0, 7), (6.2, 8.4, 7.5)), ell(p, (-.6, 0, 14.5), (5.7, 7.9, 9.5)), 5)
        for q in (1, -1): d = smin(d, ell(p, (-1.2, q*4.6, 18.6), (3.9, 3.7, 3.9)), 3)
        return np.maximum(d, hem(p)-p[..., 2])
    def knit(p, n):
        band = p[..., 2] < hem(p)+4.6
        rib = np.sin(np.arctan2(p[..., 0], p[..., 1])*26) > .55
        tone = np.where(band, np.where(rib, .8, .93), 1.)
        if name == 'knit_jogger': tone = np.where(~band & (np.sin(np.arctan2(p[..., 0], p[..., 1])*15) > .9), .88, tone)
        return tone
    parts.append((torso, SHIRT, 1, 't', knit))
    parts.append((lambda p: cone(p, (-1.4, 0, 21), (-1.6, 0, 24.5), 4.4, 4.1), SHIRT, .95, 't', None))
    for side, tone in ((1, 1), (-1, .86)):
        sh, hd = (-1.6, side*5.6, 18.6), ((-18, 4.9) if side > 0 else (-20.5, -4.6))+(hands[int(side < 0)],)
        el = elbow(sh, hd, 8.2, 12.4 if side > 0 else 14, (.1, side*.3, -1))
        wr = el+(np.array(hd)-el)*.72
        def arm(p, a=sh, e=el, w=wr): return smin(cone(p, a, e, 3.5, 3.), cone(p, e, w, 3., 2.8), 1.5)
        def cuff(p, n, e=el, w=wr):
            d = (w-e)/np.linalg.norm(w-e); return np.where((p-w)@d > -1.2, .87, 1.)
        parts.append((arm, SHIRT, 1 if side > 0 else .92, f'a{side}', cuff if side > 0 else None))  # cổ tay xa quá nhỏ để có bo
        parts.append((lambda p, h=hd, k=1 if side > 0 else .84: ell(p, h, (3.9*k, 3.5*k, 3.1*k)), SKIN, 1, f'h{side}', None))
        b = side*4.1; knee = np.array((-12.6, b*1.05, 4.2)); an = (-13, b*1.05, -13.4)
        def leg(p, b=b, k=knee, an=an): return smin(cone(p, (-1, b, 4), k, 4.4, 3.8), cone(p, k, an, 3.8, 3.1), 2.5) if b < 0 else smin(smin(cone(p, (-1, b, 4), k, 4.4, 3.8), cone(p, k, an, 3.8, 3.1), 2.5), ell(p, (.4, 0, 4.6), (5.9, 8.2, 4.9)), 3)
        parts.append((lambda p, f=leg, an=an: np.maximum(f(p), -14.4-p[..., 2]), PANTS, tone, f'l{side}', None))
        parts.append((lambda p, b=b: np.maximum(ell(p, (-15, b*1.05, -15.4), (5.2, 3.1, 3.4)), -17.3-p[..., 2]), SHOE, tone, f's{side}', None))
    if name == 'cardigan_skirt':
        def skirt(p): return np.maximum(np.maximum(ell(p, (-1.6, 0, 3.6), (8.8, 9.6, 6.6)), -.4-p[..., 2]), p[..., 2]-9)
        def pleat(p, n): return np.where(np.sin(np.arctan2(p[..., 0]+1.6, p[..., 1])*15) > .86, .84, 1.)
        parts.append((skirt, SKIRT, 1, 'k', pleat))
    return parts

def render(parts, w=430, h=430, ox=255, oy=250):
    ys, xs = np.mgrid[:h*SS, :w*SS]; u, v = ((xs+.5)/SS-ox)/K, ((ys+.5)/SS-oy)/K
    org = np.stack([v+u/2, v-u/2, np.zeros_like(u)], -1).reshape(-1, 3); n0 = len(org)
    best = np.full(n0, -99.); who = np.full(n0, -1); rgb = np.full((n0, 3), 255.)
    for i, (f, col, tone, g, tex) in enumerate(parts):
        t = np.full(n0, 30.); live = np.arange(n0); hit = np.zeros(n0, bool)
        for _ in range(60):   # chỉ tính tiếp tia còn chạy
            d = f(org[live]+t[live, None]); t[live] -= np.maximum(d, 0)/np.sqrt(3)*.92
            near = d <= .05; hit[live[near]] = True
            live = live[~near & (t[live] > -26)]
            if not len(live): break
        hit = np.flatnonzero(hit & (t > best)); p = org[hit]+t[hit, None]
        n = np.stack([f(p+e)-f(p-e) for e in np.eye(3)*.05], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        light = n@np.array([.25, .45, .86])
        lv = np.select([light > .1, light > -.35], [1., .93], .85)*tone
        if tex: lv = lv*tex(p, n)
        best[hit], who[hit] = t[hit], i; rgb[hit] = np.array(col)*lv[:, None]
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

HANDS, TAP = (9.2, 8), 2


def draw(job):
    name, tap = job
    return render(typing_nw(name, [h + TAP * (tap == k) for k, h in enumerate(HANDS)]))

# điểm gốc của người mẫu (giữa mặt ghế) trên từng bảng, lệch theo mốc cổ `NECKS` trong build_avatar.py
ORIGIN = {'sweater_slim': (815, 390), 'knit_jogger': (816, 391), 'cardigan_skirt': (811, 392)}


def onto(sheet, im, ox, oy):
    """In thân vào ô dáng gõ phím nhìn từ sau; giữ đầu mẫu."""
    a = np.array(sheet.convert('RGB')); src = a.copy()
    x0, y0 = ox-255, oy-250; a[200:512, 560:1000] = 255
    b = np.array(im); a[y0:y0+430, x0:x0+430][60:372] = b[60:372]
    Y, X = np.mgrid[:1024, :1024]
    head = (Y < 206) & (X > 560) & ~((src[..., 0].astype(int) > src[..., 2]+70) & (Y > 196))
    a[head] = src[head]
    return Image.fromarray(a)

if __name__ == "__main__":
    art = Path(__file__).parent / "avatar_art"
    jobs = [(name, tap) for name in OUTFITS for tap in (None, 0, 1)]
    with ProcessPoolExecutor() as pool:
        made = dict(zip(jobs, pool.map(draw, jobs)))
    for name in OUTFITS:
        path = art / f"{name}_sit.png"
        sheet = onto(Image.open(path), made[name, None], *ORIGIN[name])
        sheet.save(path, optimize=True)
        taps = Image.new("RGB", (1024, 512), "white")  # hai khung gõ phím: nhấc tay gần, nhấc tay xa
        for k in (0, 1):
            taps.paste(onto(sheet, made[name, k], *ORIGIN[name]).crop((512, 0, 1024, 512)), (512 * k, 0))
        taps.save(art / f"{name}_taps.png", optimize=True)
