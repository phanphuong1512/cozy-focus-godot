"""Dựng đồ nội thất từ khối 3D, chiếu trực giao đúng góc 2:1. build_furniture.py gọi file này.

Tọa độ tính bằng pixel thành phẩm: a dọc gx, b dọc gy, z hướng lên; một ô dài TILE. Điểm (a, b, z) rơi vào
(a - b, (a + b) / 2 - z) trên ảnh, nên mọi cạnh song song với ô đều đúng góc, không phải nắn bằng mắt.
Khung ảnh rộng đúng bằng footprint và đáy ảnh là góc trước của footprint, khớp get_footprint_screen_metrics.
"""
import numpy as np
from PIL import Image

TILE, SS = 48, 4  # SS: số điểm mẫu trên một pixel
# độ sáng theo hướng mặt: +a (phải), -a, +b (trái), -b, +z (trên), -z
LIGHT = np.array([[0.70, 0.55], [0.97, 0.55], [1.20, 0.42]])
rng = np.random.default_rng(7)
GRID = rng.random((256, 256))


def noise(u, v):
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - iu, v - iv
    g = lambda i, j: GRID[(iu + i) % 256, (iv + j) % 256]
    return (g(0, 0) * (1 - fu) + g(1, 0) * fu) * (1 - fv) + (g(0, 1) * (1 - fu) + g(1, 1) * fu) * fv


# --- chất liệu: (điểm trong tọa độ của món, trục pháp tuyến) -> màu ---------------------------------

def wood(color, along=1, plank=0):
    """Vân chạy dọc trục `along`; `plank` là bề rộng từng tấm ván."""
    def paint(p, axis):
        across = [i for i in range(3) if i != along]
        u = p[:, across[0]] + p[:, across[1]] * 1.7
        t = p[:, along]
        n = noise(u * 0.75, t * 0.07) * 0.6 + noise(u * 1.9 + 40, t * 0.16) * 0.4
        k = 0.80 + 0.40 * n
        if plank:
            k = k * np.where((p[:, across[0]] % plank) < 0.8, 0.72, 1)
        return np.array(color) * k[:, None]
    return paint


def cloth(color, amount=0.16):
    def paint(p, axis):
        u, v = p[:, 0] + p[:, 2] * 0.6, p[:, 1] + p[:, 2] * 0.8
        n = noise(u * 0.16, v * 0.16) * 0.7 + noise(u * 0.9 + 9, v * 0.9) * 0.3
        return np.array(color) * (1 - amount / 2 + amount * n)[:, None]
    return paint


def plain(color):
    return lambda p, axis: np.tile(np.array(color, float), (len(p), 1))


def ribbed(color, center, count=12):
    def paint(p, axis):
        ang = np.arctan2(p[:, 1] - center[1], p[:, 0] - center[0]) * count / (2 * np.pi)
        r = np.hypot(p[:, 0] - center[0], p[:, 1] - center[1])
        seam = (np.abs(ang - np.round(ang)) * r * 2 * np.pi / count < 0.55) & (r > 2)
        return cloth(color)(p, axis) * np.where(seam, 0.72, 1)[:, None]
    return paint


def panel(image, axis, u0, v1, base):
    """Dán ảnh phẳng lên mặt vuông góc với `axis` (0: mặt phải, 1: mặt trái); ngoài ảnh thì dùng `base`."""
    art = np.asarray(image.convert("RGB")).astype(float)

    def paint(p, n):
        out = base(p, n)
        u = p[:, 1] if axis == 0 else p[:, 0]
        x = np.floor((u0 - u) if axis == 0 else (u - u0)).astype(int)
        y = np.floor(v1 - p[:, 2]).astype(int)
        ok = (n == axis) & (x >= 0) & (x < art.shape[1]) & (y >= 0) & (y < art.shape[0])
        out[ok] = art[y[ok], x[ok]]
        return out
    return paint


class Model:
    """`w`×`h` ô. `turn` xoay món quanh tâm: 0 là quay mặt về +b, mỗi bước là +b → +a → -b → -a."""

    def __init__(self, w=1, h=1, turn=0, size=None):
        self.w, self.h, self.turn, self.prims = w, h, turn, []
        self.la, self.lb = size or (w * TILE, h * TILE)

    def local(self, p):
        """Từ tọa độ phòng về tọa độ lúc vẽ (quay mặt về +b)."""
        a, b, z = p[..., 0] - self.la / 2, p[..., 1] - self.lb / 2, p[..., 2]
        a, b = [(a, b), (-b, a), (-a, -b), (b, -a)][self.turn]
        return np.stack([a + TILE / 2 if self.turn else a + self.la / 2, b + (TILE / 2 if self.turn else self.lb / 2), z], -1)

    def world(self, c):
        if not self.turn:
            return np.array(c, float)
        a, b = c[0] - TILE / 2, c[1] - TILE / 2
        a, b = [(a, b), (b, -a), (-a, -b), (-b, a)][self.turn]
        return np.array([a + self.la / 2, b + self.lb / 2, c[2]])

    def add(self, sdf, center, radius, paint, front=False, glow=False):
        self.prims.append((sdf, self.world(center), radius, paint, front, glow))

    def box(self, lo, hi, paint, r=0.6, lean=0.0, **kw):
        """Hộp bo góc từ `lo` tới `hi`; `lean`: ngả ra sau (về -b) bấy nhiêu mỗi pixel chiều cao."""
        lo, hi = np.array(lo, float), np.array(hi, float)
        c, half = (lo + hi) / 2, (hi - lo) / 2
        r = min(r, half.min())

        def sdf(p):
            q = p - c
            if lean:
                q = np.stack([q[..., 0], q[..., 1] + lean * (p[..., 2] - lo[2]), q[..., 2]], -1)
            q = np.abs(q) - half + r
            d = np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
            return d * (0.8 if lean else 1)
        self.add(sdf, c, np.linalg.norm(half) + abs(lean) * half[2] * 2 + 1, paint, **kw)

    def disc(self, center, radius, z0, z1, paint, r=0.6, top=None, **kw):
        """Trụ tròn; `top` là bán kính ở trên nếu loe."""
        c, h, top = np.array([*center, (z0 + z1) / 2], float), (z1 - z0) / 2, radius if top is None else top

        def sdf(p):
            q = p - c
            rad = radius + (top - radius) * np.clip((q[..., 2] + h) / (2 * h), 0, 1)
            d = np.stack([np.hypot(q[..., 0], q[..., 1]) - rad + r, np.abs(q[..., 2]) - h + r], -1)
            return (np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - r) * (0.7 if top != radius else 1)
        self.add(sdf, c, np.hypot(max(radius, top), h) + 1, paint, **kw)

    def rod(self, p0, p1, radius, paint, **kw):
        p0, p1 = np.array(p0, float), np.array(p1, float)
        d = p1 - p0

        def sdf(p):
            t = np.clip(((p - p0) @ d) / max(d @ d, 1e-6), 0, 1)
            return np.linalg.norm(p - p0 - t[..., None] * d, axis=-1) - radius
        self.add(sdf, (p0 + p1) / 2, np.linalg.norm(d) / 2 + radius + 1, paint, **kw)

    def render(self, width=None, height=170, drop=None):
        """Trả về (ảnh, lớp nằm trước người ngồi). `width`, `drop` dùng cho đồ để bàn: bề ngang khung và khoảng từ tâm xuống đáy."""
        width = width or int(self.la + self.lb)
        mid = np.array([self.la / 2 - self.lb / 2, (self.la + self.lb) / 4])
        bottom = (self.la + self.lb) / 2 if drop is None else mid[1] + drop
        sx = (np.arange(width * SS) + 0.5) / SS - width / 2 + mid[0]
        sy = (np.arange(height * SS) + 0.5) / SS - height + bottom
        gx, gy = np.meshgrid(sx, sy)
        base = np.stack([gy + gx / 2, gy - gx / 2, np.zeros_like(gx)], -1)
        best = np.full(gx.shape, -1e9)
        who = np.full(gx.shape, -1)
        for i, (sdf, c, radius, *_) in enumerate(self.prims):
            u, v = c[0] - c[1], (c[0] + c[1]) / 2 - c[2]
            hit = (np.abs(gx - u) < radius * 1.42) & (np.abs(gy - v) < radius * 1.3)
            p0 = base[hit]
            if not len(p0):
                continue
            t = np.full(len(p0), 0.0) + c[2] + radius * 1.8  # t là lượng cộng vào cả a, b, z
            end = c[2] - radius * 1.8
            alive = np.ones(len(p0), bool)
            for _ in range(70):
                d = sdf(self.local(p0[alive] + t[alive][:, None]))
                t[alive] -= np.maximum(d, 0) / 1.7321
                idx = np.flatnonzero(alive)
                alive[idx[(d < 0.03) | (t[idx] < end)]] = False
                if not alive.any():
                    break
            good = sdf(self.local(p0 + t[:, None])) < 0.12
            sub, subw = best[hit], who[hit]
            win = good & (t > sub)
            sub[win], subw[win] = t[win], i
            best[hit], who[hit] = sub, subw

        color = np.zeros((*gx.shape, 3))
        solid = who >= 0
        pts = base[solid] + best[solid][:, None]
        ids = who[solid]
        scene = lambda p: np.min([s(p) for s, *_ in self.prims], 0)
        out, normal = np.zeros((len(pts), 3)), np.zeros((len(pts), 3))
        for i, (sdf, _, _, paint, _, glow) in enumerate(self.prims):
            m = ids == i
            if not m.any():
                continue
            p = pts[m]
            n = np.stack([sdf(self.local(p + e)) - sdf(self.local(p - e)) for e in np.eye(3) * 0.15], -1)
            n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
            normal[m] = n
            lp = self.local(p)
            ln = self.local(p + n) - lp
            lum = (n ** 2 * np.where(n > 0, LIGHT[:, 0], LIGHT[:, 1])).sum(-1)
            out[m] = paint(lp, np.abs(ln).argmax(-1)) * (1 if glow else lum)[..., None] if not glow else paint(lp, np.abs(ln).argmax(-1))
        # khe và chỗ khuất tối đi
        glowing = np.array([g for *_, g in self.prims])[ids]
        lp = lambda k: np.clip(scene(self.local(pts + normal * k)) / k, 0, 1)
        floor = np.clip(pts[:, 2] / 5, 0, 1) * 0.18 + 0.82
        out *= np.where(glowing, 1, (0.62 + 0.24 * lp(2.5) + 0.14 * lp(7)) * floor)[:, None]
        color[solid] = out

        cells = lambda x: x.reshape(height, SS, width, SS, *x.shape[2:])
        cover = cells(solid.astype(float)).mean((1, 3))
        rgb = cells(color).sum((1, 3)) / np.maximum(cover * SS * SS, 1)[..., None]
        near = np.array([f for *_, f, _ in self.prims] + [False])[who]
        front = cells(near.astype(float)).mean((1, 3)) / np.maximum(cover, 1e-6) > 0.5
        # nét tối ở chỗ một khối đứng trước khối khác
        depth = np.where(cover > 0.45, cells(np.where(solid, best, 0)).sum((1, 3)) / np.maximum(cover * SS * SS, 1), np.nan)
        step = np.zeros_like(depth)
        for ax, k in ((0, 1), (0, -1), (1, 1), (1, -1)):
            step = np.fmax(step, np.roll(depth, k, ax) - depth)
        rgb *= np.where(step > 4, 0.55, 1)[..., None]
        img = np.dstack([rgb.clip(0, 255), np.where(cover > 0.45, 255, 0)]).astype(np.uint8)
        img[img[..., 3] == 0] = 0
        return Image.fromarray(img), front
