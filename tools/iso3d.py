"""Dựng đồ nội thất từ khối 3D thật, chiếu đúng góc isometric 2:1 của game.

Dùng cho món mà tranh vẽ tay sai góc hoặc sai tỉ lệ (xem build_furniture.py). Đơn vị là pixel thành phẩm,
TILE pixel là một cạnh ô; a dọc theo gx, b dọc theo gy, z hướng lên. Mắt nhìn theo hướng (-1, -1, -1), nên
điểm (a, b, z) nằm ở cột a - b, hàng (a + b) / 2 - z: mọi món tự khớp lưới sàn, không cần nắn lại.
"""
import numpy as np
from PIL import Image

TILE, SS = 48, 3
TOP, LEFT, RIGHT, UNDER = 1.12, 0.92, 0.7, 0.42  # độ sáng của mặt trên, mặt trái, mặt phải, mặt dưới


def grain(axis="a", amount=0.07, step=2.2):
    """Vân gỗ chạy dọc theo `axis`."""
    def tex(a, b, z):
        run, u, v = {"a": (a, b, z), "b": (b, a, z), "z": (z, a, b)}[axis]
        wave = np.sin((u + v) * 2 * np.pi / step / 2 + np.sin(run * 0.11) * 1.7) + 0.6 * np.sin((u - v) * 1.9 + run * 0.07)
        return 1 + amount * np.round(wave)
    return tex


def cloth(amount=0.035):
    return lambda a, b, z: 1 + amount * np.sign(np.sin(a * 2.1 + z) * np.sin(b * 2.3 + z * 1.4) - 0.35)


class Model:
    def __init__(self):
        self.parts = []

    def _add(self, sdf, box, color, tex, front, glow):
        self.parts.append((sdf, box, np.array(color, float), tex, front, glow))
        return self

    def box(self, a, b, z, la, lb, h, color, r=0.0, tex=None, front=False, glow=False):
        """Hộp có góc (a, b, z) nhỏ nhất và cỡ la × lb × h; r là độ bo cạnh."""
        mid, half = np.array([a + la / 2, b + lb / 2, z + h / 2]), np.array([la, lb, h]) / 2 - r

        def sdf(p):
            q = np.abs(p - mid) - half
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
        return self._add(sdf, ((a, b, z), (a + la, b + lb, z + h)), color, tex, front, glow)

    def slab(self, a, b, z, lean, lb, h, thick, color, tex=None, glow=False):
        """Tấm mỏng dựng dọc theo b, đỉnh ngả thêm `lean` về phía +a (âm là về phía -a)."""
        up = np.array([lean, 0, h], float)
        size = np.linalg.norm(up)
        up /= size
        out, mid = np.array([up[2], 0, -up[0]]), np.array([a + lean / 2, b + lb / 2, z + h / 2])

        def sdf(p):
            d = p - mid
            q = np.abs(np.stack([d @ out, d[..., 1], d @ up], -1)) - np.array([thick / 2, lb / 2, size / 2])
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0)
        lo, hi = min(a, a + lean) - thick, max(a, a + lean) + thick
        return self._add(sdf, ((lo, b, z - thick), (hi, b + lb, z + h + thick)), color, tex, False, glow)

    def cyl(self, a, b, z, radius, h, color, top=None, r=0.0, tex=None, front=False, glow=False):
        """Trụ đứng, hoặc nón cụt khi có bán kính `top`."""
        top = radius if top is None else top
        big = max(radius, top)
        slope = np.cos(np.arctan2(abs(top - radius), h))

        def sdf(p):
            t = np.clip((p[..., 2] - z) / h, 0, 1)
            side = (np.hypot(p[..., 0] - a, p[..., 1] - b) - (radius + (top - radius) * t)) * slope + r
            cap = np.abs(p[..., 2] - z - h / 2) - h / 2 + r
            q = np.stack([side, cap], -1)
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
        return self._add(sdf, ((a - big, b - big, z), (a + big, b + big, z + h)), color, tex, front, glow)

    def rod(self, p, q, radius, color, tex=None, front=False, glow=False):
        """Thanh tròn nối hai điểm."""
        p, q = np.array(p, float), np.array(q, float)
        d = q - p

        def sdf(x):
            t = np.clip(((x - p) @ d) / max(d @ d, 1e-6), 0, 1)
            return np.linalg.norm(x - p - t[..., None] * d, axis=-1) - radius
        return self._add(sdf, (np.minimum(p, q) - radius, np.maximum(p, q) + radius), color, tex, front, glow)

    def ball(self, a, b, z, ra, rb, rz, color, tex=None, front=False, glow=False):
        c, r = np.array([a, b, z], float), np.array([ra, rb, rz], float)

        def sdf(p):
            k0, k1 = np.linalg.norm((p - c) / r, axis=-1), np.linalg.norm((p - c) / r**2, axis=-1)
            return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        return self._add(sdf, (c - r, c + r), color, tex, front, glow)

    def spin(self, k, w=TILE, h=TILE):
        """Xoay cả món k × 90° quanh tâm ô w × h (a → b)."""
        for _ in range(k % 4):
            out = []
            for sdf, (lo, hi), color, tex, front, glow in self.parts:
                back = lambda p, w=w: np.stack([p[..., 1] + (w - w) / 2, w - p[..., 0], p[..., 2]], -1)
                out.append((lambda p, f=sdf, g=back: f(g(p)), ((w - hi[1], lo[0], lo[2]), (w - lo[1], hi[0], hi[2])), color,
                            tex and (lambda a, b, z, f=tex, w=w: f(b, w - a, z)), front, glow))
            self.parts = out
        return self

    def render(self, w=1, h=1, only_front=False, tall=170):
        """Ảnh có đáy là đỉnh trước và bề ngang là cả khung w × h ô, nên game đặt vào là khớp ô."""
        la, lb = w * TILE, h * TILE
        width, base = la + lb, (la + lb) // 2
        n = SS
        ys, xs = np.mgrid[:(base + tall) * n, :width * n]
        sx, sy = (xs + 0.5) / n - lb, (ys + 0.5) / n - tall
        best = np.full(sx.shape, -np.inf)  # quãng đi về phía mắt, càng lớn càng gần
        rgb, who = np.zeros(sx.shape + (3,)), np.full(sx.shape, -1)
        for i, (sdf, (lo, hi), color, tex, front, glow) in enumerate(self.parts):
            if only_front and not front:
                continue
            x0, x1 = (lo[0] - hi[1] + lb) * n - 2, (hi[0] - lo[1] + lb) * n + 2
            y0, y1 = ((lo[0] + lo[1]) / 2 - hi[2] + tall) * n - 2, ((hi[0] + hi[1]) / 2 - lo[2] + tall) * n + 2
            win = np.s_[max(0, int(y0)):max(0, int(y1) + 1), max(0, int(x0)):max(0, int(x1) + 1)]
            u, v = sx[win], sy[win]
            if not u.size:
                continue
            # tia: (v + u/2 + t, v - u/2 + t, t)
            org = np.stack([v + u / 2, v - u / 2, np.zeros_like(u)], -1)
            t = np.full(u.shape, float(min(hi[2], 400)) + 1)
            t = np.maximum(t, 0)
            alive = np.ones(u.shape, bool)
            for _ in range(90):
                d = sdf(org + t[..., None])
                alive &= t > lo[2] - 2
                t = np.where(alive & (d > 0.02), t - d / np.sqrt(3), t)
            hit = alive & (d <= 0.05) & (t > best[win])
            if not hit.any():
                continue
            p = (org + t[..., None])[hit]
            e = 0.05
            nrm = np.stack([sdf(p + np.eye(3)[k] * e) - sdf(p - np.eye(3)[k] * e) for k in range(3)], -1)
            nrm /= np.maximum(np.linalg.norm(nrm, axis=-1, keepdims=True), 1e-6)
            pos, neg = np.maximum(nrm, 0) ** 2, np.maximum(-nrm, 0) ** 2
            light = pos @ [RIGHT, LEFT, TOP] + neg @ [LEFT, RIGHT, UNDER]
            light = np.round(light * 24) / 24
            col = color * np.ones((len(p), 3)) if glow else color * light[:, None]
            if tex:
                m = tex(p[:, 0], p[:, 1], p[:, 2])
                col = m if m.ndim == 2 else col * m[:, None]
            rgb[win][hit], best[win][hit], who[win][hit] = col.clip(0, 255), t[hit], i
        # gộp về pixel thành phẩm
        H, W = base + tall, width
        cut = lambda x: x.reshape(H, n, W, n, *x.shape[2:]).swapaxes(1, 2).reshape(H, W, n * n, *x.shape[2:])
        got = cut(who >= 0)
        cover = got.sum(-1)
        out = np.zeros((H, W, 4), np.uint8)
        out[..., :3] = ((cut(rgb) * got[..., None]).sum(2) / np.maximum(cover, 1)[..., None]).clip(0, 255)
        out[..., 3] = np.where(cover * 2 > n * n, 255, 0)
        # nét tối ở chỗ khối này đứng trước khối kia, như tranh vẽ tay
        mid = np.where(np.isinf(best), -999, best)[n // 2::n, n // 2::n]
        ids = who[n // 2::n, n // 2::n]
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            step = (ids != np.roll(ids, (dy, dx), (0, 1))) & (np.roll(mid, (dy, dx), (0, 1)) - mid > 1.6) & (ids >= 0)
            out[step, :3] = (out[step, :3] * 0.62).astype(np.uint8)
        out[out[..., 3] == 0] = 0
        return Image.fromarray(out)
