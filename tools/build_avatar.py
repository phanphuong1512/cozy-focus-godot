# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "pillow"]
# ///
"""Dựng các lớp của nhân vật tự phối: một thân người chung, rồi tóc, mắt, áo, quần xếp chồng lên.

Mọi món vẽ trên cùng một bộ khớp xương (POSES) nên món nào cũng khớp món nào, ở mọi dáng.
Ra sprites/avatar/:
- body/<món>.png: các dáng xếp ngang theo FRAMES. Áo có hai hàng: thân áo, rồi tay áo và bàn tay.
- head/<món>.png: hai ô, nhìn từ trước và từ sau; tóc, đầu, mắt, miệng, kính. Tóc có hai hàng: sau người, rồi trước đầu.
- rig.json: chỗ đặt đầu ở từng dáng, danh sách món và độ sáng trung bình để đổi màu.
Alpha 255 là màu cố định; 254 - n là vùng đổi màu số n trong PARTS; 128 (chỉ ở tóc) là chỗ xóa bớt đầu.
Chạy: uv run tools/build_avatar.py [ảnh xem thử.png]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "sprites/avatar"
W, H = 90, 120  # một điểm ở đây là 2x2 điểm trong game
FRAMES = ["idle_se", "idle_nw", "walk_se_0", "walk_se_1", "walk_se_2", "walk_se_3", "walk_nw_0", "walk_nw_1",
          "walk_nw_2", "walk_nw_3", "sit_typing_se", "sit_typing_nw", "sit_chill_se", "sit_floor_se"]
PARTS = ["skin", "hair", "eye", "top", "bottom", "shoe"]
SKIN, HAIR, EYE, TOP, BOTTOM, SHOE = range(6)
FIXED = -1
INK = (22, 13, 20)
YY, XX = np.mgrid[:H, :W].astype(float)

COLOR = {SKIN: "f3c5a8", TOP: "e9dcc3", BOTTOM: "4a5470", SHOE: "e6e2e6"}
WHITE = "efe6d8"


def rgb(h):
    return np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], float)


# ---------------------------------------------------------------- dáng

def walk(phase, facing):
    """Một nhịp trong chu kỳ bốn nhịp; facing 1 đi về phía người xem bên phải, -1 đi vào trong bên trái."""
    s = [1, 0, -1, 0][phase]
    near_up, far_up = (5 if phase == 3 else 0), (5 if phase == 1 else 0)
    bob = 0 if s else -1
    f = facing
    # trong góc nhìn chéo, chân gần lệch trái-dưới, chân xa lệch phải-trên, bước theo hướng (2, 1)
    near = [(43, 81 + bob), (43.5 + 4 * s * f, 93 + bob - near_up * 0.5), (43 + 7.5 * s * f - 4 * f * (near_up > 0), 104.5 + 2.5 * s * f - near_up)]
    far = [(52, 81 + bob), (51.5 - 4 * s * f, 92 + bob - far_up * 0.5), (52 - 7.5 * s * f - 4 * f * (far_up > 0), 101.5 - 2.5 * s * f - far_up)]
    return dict(
        near=near, far=far, bob=bob,
        arm_near=[(36.5, 57 + bob), (33.5 - 3 * s * f, 66 + bob), (33 - 5 * s * f, 75 + bob - abs(s))],
        arm_far=[(58.5, 57 + bob), (60.5 + 2 * s * f, 65 + bob), (60.5 + 5 * s * f, 73 + bob - abs(s))],
        torso=[(37, 52 + bob), (58, 52 + bob), (59.5, 81 + bob), (36.5, 81 + bob)], head=(0, 1 + bob),
    )


def idle():
    p = walk(1, 1)
    p.update(near=[(42, 81), (41.5, 93), (41.5, 105)], far=[(53, 81), (53, 91), (53.5, 100.5)], bob=0, head=(0, 1),
             arm_near=[(36.5, 57), (33.5, 66), (33, 76)], arm_far=[(58.5, 57), (61, 65), (61.5, 73)],
             torso=[(37, 52), (58, 52), (59.5, 81), (36.5, 81)])
    return p


SIT = dict(
    near=[(35, 80), (53, 83), (52, 103)], far=[(46, 77), (64, 80), (64, 98)], head=(-5, -4),
    torso=[(32, 47), (53, 47), (55, 76), (30, 78)],
)
POSES = {"idle_se": idle(), "idle_nw": idle()}
for i in range(4):
    POSES[f"walk_se_{i}"] = walk(i, 1)
    POSES[f"walk_nw_{i}"] = walk(i, -1)
POSES["sit_typing_se"] = SIT | dict(arm_near=[(31.5, 54), (34, 68), (49, 64)], arm_far=[(54, 53), (58, 63), (67, 60)])
POSES["sit_chill_se"] = SIT | dict(arm_near=[(31.5, 54), (32, 67), (45, 66)], arm_far=[(54, 53), (60, 62), (57, 65)], mug=(51, 63))
POSES["sit_typing_nw"] = dict(
    near=[(61, 88), (34, 86), (36, 104)], far=[(64, 86), (47, 86), (49, 97)], head=(9, 3),
    torso=[(46, 54), (67, 54), (69.5, 87), (45.5, 88)],
    arm_near=[(46, 61), (38, 73), (29, 63)], arm_far=[(50, 57), (43, 56), (37, 51)],
)
POSES["sit_floor_se"] = dict(
    near=[(43, 99), (28, 101), (52, 106)], far=[(54, 98), (68, 95), (50, 107)], head=(0, 16),
    torso=[(37, 67), (58, 67), (59, 100), (37, 100)],
    arm_near=[(36.5, 73), (33.5, 86), (45, 96)], arm_far=[(59.5, 73), (62, 85), (54, 95)],
)


def nw(name):
    return "nw" in name


# ---------------------------------------------------------------- nét vẽ

class Layer:
    def __init__(self):
        self.rgb = np.zeros((H, W, 3))
        self.a = np.zeros((H, W), int)

    def paint(self, mask, part, color=None, light=1.0, outline=True, soft=False):
        """Tô một mảng: sáng ở trên trái, tối ở mép phải và dưới, viền tối một điểm bên ngoài."""
        base = rgb(color or COLOR[part]) * light
        shade = np.ones((H, W))
        solid = nd.binary_dilation(mask) & mask
        low = mask & ~(np.roll(mask, (-1, -2), (0, 1)) & np.roll(mask, -2, 1))
        high = mask & ~np.roll(mask, (2, 2), (0, 1)) & ~low
        shade[low], shade[high] = 0.84, 1.07
        if soft:
            shade[:] = 1.0
        if outline:
            ring = nd.binary_dilation(mask) & ~mask
            inner = ring & (self.a > 0)
            self.rgb[inner] = base * 0.42
            self.a[inner] = self.alpha(part)
            outer = ring & ~inner
            self.rgb[outer] = INK
            self.a[outer] = 255
        self.rgb[solid] = np.clip(base * shade[solid][:, None], 0, 255)
        self.a[solid] = self.alpha(part)

    @staticmethod
    def alpha(part):
        return 255 if part == FIXED else 254 - part

    def tone(self, mask, k):
        """Đậm nhạt chi tiết trên phần đã tô, không đụng nét viền."""
        m = mask & (self.a > 0) & (self.rgb.sum(-1) > 120)
        self.rgb[m] = np.clip(self.rgb[m] * k, 0, 255)

    def dot(self, x, y, color, part=FIXED):
        self.rgb[int(y), int(x)] = rgb(color)
        self.a[int(y), int(x)] = self.alpha(part)

    def image(self):
        return np.dstack([self.rgb.round().clip(0, 255), self.a]).astype("uint8")


def limb(points, radii):
    m = np.zeros((H, W), bool)
    for (x0, y0), (x1, y1), r0, r1 in zip(points, points[1:], radii, radii[1:]):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((XX - x0) * dx + (YY - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
        m |= np.hypot(XX - x0 - t * dx, YY - y0 - t * dy) <= r0 + (r1 - r0) * t
    return m


def ell(x, y, rx, ry):
    return ((XX - x) / (rx + 0.3)) ** 2 + ((YY - y) / (ry + 0.3)) ** 2 <= 1  # +0.3 để không mọc gai một điểm ở bốn phía


def poly(points):
    img = Image.new("1", (W * 4, H * 4))
    from PIL import ImageDraw
    ImageDraw.Draw(img).polygon([(x * 4 + 2, y * 4 + 2) for x, y in points], fill=1)
    return np.array(img, float).reshape(H, 4, W, 4).mean((1, 3)) > 0.5


def tail(points, back):
    """Phần nằm sau điểm cách cuối đoạn `back` điểm, đo dọc theo đoạn cuối: cổ tay, gấu quần."""
    a, b = np.array(points[-2], float), np.array(points[-1], float)
    d = (b - a) / max(np.hypot(*(b - a)), 1e-6)
    return (XX - b[0]) * d[0] + (YY - b[1]) * d[1] > -back


def cut(points, t):
    """Đoạn đầu của đường gấp khúc, dài t phần của cả đường."""
    seg = [np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(points, points[1:])]
    left, out = t * sum(seg), [points[0]]
    for a, b, d in zip(points, points[1:], seg):
        if left <= d:
            k = left / d
            return out + [(a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)]
        out.append(b)
        left -= d
    return out


# ---------------------------------------------------------------- quần và giày

LEG = [5.8, 5.0, 4.4]


def shoe(layer, name, ankle, side):
    x, y = ankle
    if name == "sit_floor_se":
        if side == "near":
            m = limb([(x + 3, y + 1), (x + 9, y + 2)], [3.8, 3.4])
        else:
            m = limb([(x - 3, y + 4), (x + 1, y + 6)], [3.6, 3.0])
    else:
        d = -1 if nw(name) else 1
        # cổ giày, rồi mũi giày chếch theo hướng nhìn
        m = limb([(x - 0.5 * d, y + 3), (x + 1.5 * d, y + 6), (x + 5.5 * d, y + 6.6)], [4.2, 4.0, 3.3])
    layer.paint(m, SHOE)
    sole = m & ~np.roll(m, -2, 0)
    layer.tone(sole, 0.72)


def legs(style):
    def draw(name):
        p, layer = POSES[name], Layer()
        order = ("near", "far") if name == "sit_floor_se" else ("far", "near")
        for side in order:
            pts = p[side]
            dim = 0.86 if side == "far" else 1.0
            if style in ("shorts", "skirt"):
                layer.paint(limb(pts, [4.6, 4.3, 3.6]), SKIN, light=dim)
                sock = [tuple(np.array(pts[1]) + (np.array(pts[2]) - np.array(pts[1])) * 0.72), pts[2]]
                layer.paint(limb(sock, [4.0, 4.0]), FIXED, WHITE, light=dim)
            shoe(layer, name, pts[2], side)
            if style == "shorts":
                layer.paint(limb(cut(pts, 0.5), [6.4, 6.6, 6.6]), BOTTOM, light=dim)
            elif style == "skirt":
                pass
            else:
                r = {"slim": LEG, "wide": [6.2, 6.4, 6.6], "jogger": [6.0, 5.9, 5.0], "cargo": [6.0, 5.9, 5.6]}[style]
                end = [pts[0], pts[1], tuple(np.array(pts[2]) + [0, 1 if style == "wide" else -0.5])]
                m = limb(end, r)
                layer.paint(m, BOTTOM, light=dim)
                knee, foot = np.array(end[1]), np.array(end[2])
                cuff = tail(end, 1.0) & m
                if style == "jogger":
                    layer.tone(cuff, 0.78)
                if style == "slim":  # gấu quần lộn
                    layer.tone(cuff, 1.22)
                if style == "cargo" and side == "near":
                    c = knee + (foot - knee) * 0.12
                    box = (abs(XX - c[0] + 1) <= 3.2) & (abs(YY - c[1]) <= 4) & m
                    layer.tone(box, 0.9)
                    layer.tone(box & ~nd.binary_erosion(box), 0.72)
        t = p["torso"]
        hips = poly([(t[3][0] + 1, t[3][1] - 8), (t[2][0] - 1, t[2][1] - 8), (t[2][0] - 1.5, t[2][1] + 2), (t[3][0] + 1.5, t[3][1] + 2)])
        if style == "skirt":
            if name.startswith("sit"):
                m = hips | limb([p["near"][0], tuple(np.array(p["near"][1]) - 0.0)], [7, 7.4]) | limb([p["far"][0], p["far"][1]], [6.4, 7])
            else:
                m = poly([(t[3][0] + 1, t[3][1] - 6), (t[2][0] - 1, t[2][1] - 6), (t[2][0] + 4.5, t[2][1] + 12), (t[3][0] - 4, t[3][1] + 14)])
            layer.paint(m, BOTTOM)
            layer.tone(m & ((XX + (YY - 81) * (XX - 48) * -0.02).round() % 5 == 0) & (YY > t[2][1]), 0.76)
        elif name != "sit_floor_se":
            keep = layer.a.copy()
            layer.paint(hips & (keep == 0), BOTTOM, outline=False, soft=True)
        return [layer]
    return draw


# ---------------------------------------------------------------- áo

ARM = [4.4, 4.2, 3.7]


def top(style):
    def draw(name):
        p = POSES[name]
        body, arms = Layer(), Layer()
        back = nw(name)
        t = p["torso"]
        cx = (t[0][0] + t[1][0]) / 2
        neck_y = t[0][1]
        long = style != "tee"
        sleeve = {"vest": (FIXED, WHITE), "varsity": (FIXED, WHITE)}.get(style, (TOP, None))
        fat = 0.8 if style in ("hoodie", "knit", "varsity") else (0.3 if style != "tee" else 0.0)

        def arm(layer, pts, dim):
            hand = np.array(pts[2]) + (np.array(pts[2]) - np.array(pts[1])) / 9.0 * 3.4
            layer.paint(ell(*hand, 3.5, 3.5), SKIN, light=dim)
            if long:
                m = limb(pts, [r + fat for r in ARM])
                layer.paint(m, sleeve[0], sleeve[1], light=dim)
                band = tail(pts, 2.6) & m
                if style == "varsity":
                    ring = band & ~nd.binary_erosion(band, iterations=1)
                    layer.tone(ring, 0.6)
                else:
                    layer.tone(band, 0.88)
                if style == "knit":
                    layer.tone(m & (XX.astype(int) % 3 == 0), 0.9)
            else:
                layer.paint(limb(pts, [3.7, 3.6, 3.2]), SKIN, light=dim)
                layer.paint(limb(cut(pts, 0.42), [5.0, 5.4, 5.4]), TOP, light=dim)

        front_far = name in ("sit_typing_se", "sit_chill_se", "sit_floor_se")
        if not front_far:
            arm(body, p["arm_far"], 0.9)
        # thân áo: vai tròn, gấu áo cong xuống
        r = 3.2
        core = poly([(t[0][0] + 1, t[0][1] + r - 1), (cx - 5, t[0][1] - 1.5), (cx + 5, t[0][1] - 1.5), (t[1][0] - 1, t[1][1] + r - 1),
                     (t[2][0], t[2][1] - 1), (t[2][0] - 3, t[2][1] + 1), ((t[2][0] + t[3][0]) / 2, (t[2][1] + t[3][1]) / 2 + 1.6), (t[3][0] + 3, t[3][1] + 1), (t[3][0], t[3][1] - 1)])
        core |= ell(t[0][0] + r, t[0][1] + r, r, r) | ell(t[1][0] - r, t[1][1] + r, r, r)
        if fat > 0.5:
            core |= np.roll(core, 1, 0) & (YY < t[3][1] + 4)
        body.paint(core, TOP)
        rel = YY - (t[3][1] + (XX - t[3][0]) * (t[2][1] - t[3][1]) / (t[2][0] - t[3][0]))
        hem = core & (rel > -2.2)
        if style in ("hoodie", "knit", "varsity", "sweater", "vest"):
            body.tone(hem, 0.86)
        # cổ áo
        nx = cx + (0 if back else 1.5)
        if style == "knit":
            body.tone(core & (XX.astype(int) % 3 == 0), 0.9)
            col = ell(nx, neck_y, 7.5, 3.4)
            body.paint(col & (YY > neck_y - 3), TOP)
        elif style == "hoodie":
            if back:
                hood = ell(cx, neck_y + 3, 10.5, 6.5)
                body.paint(hood, TOP, light=0.97)
                body.tone(ell(cx, neck_y - 0.5, 8, 4) & hood, 0.74)
            else:
                hood = ell(nx, neck_y + 1, 10.5, 4.2)
                body.paint(hood, TOP, light=0.95)
                body.tone(ell(nx, neck_y - 0.5, 7, 3) & hood, 0.6)
                for dx in (-3, 3):
                    for dy in range(5, 11):
                        body.dot(nx + dx, neck_y + dy, "f3ece0")
                pocket = poly([(cx - 5, t[2][1] - 11), (cx + 6, t[2][1] - 11), (cx + 9, t[2][1] - 3), (cx - 8, t[2][1] - 3)]) & core
                body.tone(pocket & ~nd.binary_erosion(pocket), 0.7)
        elif style in ("jacket", "varsity"):
            if not back:
                w = 4.2 if style == "jacket" else 2.0
                open_ = poly([(nx - 4.5, neck_y - 2), (nx + 4.5, neck_y - 2), (nx + w * 0.6, t[2][1] - 1), (nx - w * 0.6, t[2][1] - 1)] if style == "jacket"
                             else [(nx - 4.5, neck_y - 2), (nx + 4.5, neck_y - 2), (nx, neck_y + 6)])
                body.paint(open_ & core, FIXED, WHITE)
                if style == "varsity":
                    body.tone(core & (abs(XX - nx) < 0.6) & (YY > neck_y + 6), 0.55)
                    for dy in (10, 15, 20):
                        body.dot(nx + 2, neck_y + dy, "f3ece0")
                else:
                    pk = (abs(XX - (cx - 7)) <= 2.4) & (abs(YY - neck_y - 9) <= 2.6) & core
                    body.tone(pk & ~nd.binary_erosion(pk), 0.7)
            else:
                yoke = core & (abs(YY - neck_y - 7) < 0.6)
                body.tone(yoke, 0.74)
            if style == "varsity":
                for k in (0, 2):
                    line = core & (abs(rel + 0.4 - k * -1.0) < 0.5)
                    body.rgb[line & (body.a < 255)] = rgb(WHITE)
                    body.a[line & (body.a < 255)] = 255
        elif style == "shirt":
            if not back:
                body.tone(core & (abs(XX - nx) < 0.6) & (YY > neck_y + 3), 0.72)
                for dy in (8, 13, 18, 23):
                    body.dot(nx + 1, min(neck_y + dy, H - 1), "6b4a3a") if core[int(neck_y + dy), int(nx + 1)] else None
                for s in (-1, 1):
                    body.paint(poly([(nx, neck_y + 2), (nx + s * 6.5, neck_y - 2), (nx + s * 5.5, neck_y + 5)]), TOP, light=1.05)
            else:
                body.paint(ell(cx, neck_y - 0.5, 7, 2.6), TOP, light=1.05)
        elif style == "vest":
            if not back:
                v = poly([(nx - 6, neck_y - 2), (nx + 6, neck_y - 2), (nx, neck_y + 9)])
                body.paint(v & core, FIXED, WHITE)
                body.tone(core & (abs(YY - neck_y - 20) < 1.1), 0.84)
            else:
                body.paint(ell(cx, neck_y - 0.5, 7, 2.4), FIXED, WHITE)
        elif not back:
            col = ell(nx, neck_y - 0.6, 6.4, 3.2) & core
            body.paint(ell(nx, neck_y - 1.4, 5.2, 2.6) & core, SKIN, light=0.9, outline=False, soft=True)
            body.tone(col & ~ell(nx, neck_y - 1.4, 5.2, 2.6), 0.82)
        else:
            body.tone(core & ell(cx, neck_y - 1, 7, 2.6), 0.82)

        if name == "sit_typing_nw":
            behind = Layer()
            arm(behind, p["arm_far"], 0.95)
            under = (body.a == 0) & (behind.a > 0)
            body.rgb[under], body.a[under] = behind.rgb[under], behind.a[under]
        if front_far:
            arm(arms, p["arm_far"], 0.93)
        if "mug" in p:
            mx, my = p["mug"]
            cup = (abs(XX - mx) <= 3.6) & (abs(YY - my) <= 4.2)
            arms.paint(cup, FIXED, "e8e1da")
            arms.paint((abs(XX - mx) <= 2.6) & (abs(YY - my + 3.4) <= 0.9), FIXED, "6b412c", outline=False, soft=True)
        arm(arms, p["arm_near"], 1.0)
        return [body, arms]
    return draw


# ---------------------------------------------------------------- đầu (tọa độ của dáng đứng)

def skull(back):
    layer = Layer()
    if back:
        neck = limb([(47, 44), (47.5, 47.5)], [4.6, 4.6])
        head = ell(47, 31, 19, 18.5) | ell(45, 38, 16, 12)
        ear = ell(34.5, 40, 3.2, 3.8)
    else:
        neck = limb([(49, 44), (49, 48)], [4.4, 4.4])
        head = ell(47, 31, 19, 18.5) | ell(50, 38.6, 15.6, 12.4)
        ear = ell(32.5, 40.5, 3.6, 4.2)
    layer.paint(neck, SKIN, light=0.86)
    layer.paint(head, SKIN, soft=True)
    layer.tone(head & ~np.roll(head, (-2, 0), (0, 1)) & (YY > 40), 0.9)
    layer.paint(ear, SKIN)
    layer.tone(ell(33, 41, 1.6, 2.2) if not back else (abs(XX - 34) < 1.1) & (abs(YY - 40) < 1.6), 0.82)
    if not back:
        for x, y in ((43, 45), (44, 45), (45, 45), (60, 44), (61, 44)):
            layer.rgb[y, x] = rgb("e9a48c")
    return layer


NEAR, FAR = (46, 38), (60, 38)


def eyes(style):
    layer = Layer()
    ink, white = "2a1b22", "fbf3ec"

    def art(rows, cx, cy):
        h, w = len(rows), len(rows[0])
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                x, y = cx - w // 2 + i, cy - h // 2 + j
                if ch == "#":
                    layer.dot(x, y, ink)
                elif ch == "o":
                    layer.dot(x, y, "5a3a2c", EYE)
                elif ch == "O":
                    layer.dot(x, y, "8a5c44", EYE)
                elif ch == "w":
                    layer.dot(x, y, white)
                elif ch == "-":
                    layer.dot(x, y, "6b4436")
    A = {
        "round": (["..----..", "........", "..####..", ".######.", "##ww##o#", "#wwwooo#", "w#ooooow", "w#oOOOow", ".#OOOO#.", "..####.."],
                  [".---.", ".....", ".###.", "#####", "#ww##", "#wwo#", "#ooo#", "#OOO#", "#OOO#", ".###."]),
        "sparkle": (["..----..", "........", ".######.", "########", "#www#oo#", "#wwwooo#", "#wwooow#", "#ooOOww#", "w#OOOO#w", "..####.."],
                    [".---.", ".....", ".###.", "#####", "#ww##", "#wwo#", "#woo#", "#oOw#", "#OOO#", ".###."]),
        "lash": (["..----..", "........", "#.#####.", "########", ".#ww##o#", ".#wwooo#", ".#ooooow", ".#oOOOow", "..#OOO#.", "...###.."],
                 [".---..", "......", "####.#", "######", "#ww##.", "#woo#.", "#ooo#.", "#OOO#.", ".#OO#.", "..##.."]),
        "sleepy": (["..----..", "........", "........", "........", "########", "w##ooo#w", "w#oOOo#w", ".#OOOO#.", "..####.."],
                   [".---.", ".....", ".....", ".....", "#####", "##oo#", "#oOO#", "#OOO#", ".###."]),
        "sharp": (["#-......", ".#---...", "....##..", "........", "#######.", ".##oo###", "w#oOOo#w", ".#OOOO#.", "..####.."],
                  ["...-#", ".--#.", "##...", ".....", ".####", "##oo#", "#oOO#", "#OOO#", ".###."]),
        "smile": (["..----..", "........", "........", "..####..", ".######.", "##....##", "#......#"],
                  [".---.", ".....", ".....", ".###.", "#####", "#...#", "#...#"]),
        "dot": ([".----.", "......", "......", ".####.", "#ww###", "#w####", "######", ".####."],
                [".---", "....", "....", ".##.", "#w##", "####", "####", ".##."]),
    }
    near, far = A[style]
    # canh theo mép dưới để mọi kiểu mắt cùng nằm trên một đường
    art(near, NEAR[0], NEAR[1] + 5 - (len(near) - 1 - len(near) // 2))
    art(far, FAR[0], FAR[1] + 5 - (len(far) - 1 - len(far) // 2))
    return layer


def mouth(style):
    layer = Layer()
    c = "a4574a"
    dots = {
        "soft": [(53, 46), (54, 47), (55, 47), (56, 47), (57, 46)],
        "flat": [(53, 47), (54, 47), (55, 47), (56, 47)],
        "small": [(54, 47), (55, 47)],
    }
    if style == "open":
        for x in range(52, 58):
            layer.dot(x, 45, c)
        for y, xs in ((46, range(52, 58)), (47, range(53, 57)), (48, range(54, 56))):
            for x in xs:
                layer.dot(x, y, "8c3a3a" if y < 48 else "e08a80")
    elif style == "cat":
        for x, y in ((51, 46), (52, 47), (53, 47), (54, 46), (55, 47), (56, 47), (57, 46)):
            layer.dot(x, y, c)
    else:
        for x, y in dots[style]:
            layer.dot(x, y, c)
    return layer


def glasses(style, back):
    layer = Layer()
    if back:
        for x in range(27, 33):
            layer.dot(x, 38, "2b2129")
        return layer
    def frame(cx, cy, rx, ry):
        if style == "square":
            m = (abs(XX - cx) <= rx) & (abs(YY - cy) <= ry - 0.5)
        else:
            m = ell(cx, cy, rx + 0.3, ry + 0.3)
        ring = m & ~nd.binary_erosion(m)
        layer.rgb[ring], layer.a[ring] = rgb("2b2129"), 255
    frame(NEAR[0], NEAR[1] + 1, 5, 5)
    frame(FAR[0] + 0.5, FAR[1] + 1, 4, 5)
    for x in range(53, 57):
        layer.dot(x, 39, "2b2129")
    for x in range(35, 42):
        layer.dot(x, 38, "2b2129")
    return layer


# ---------------------------------------------------------------- tóc

CAP = ell(47, 30, 22, 21)
CROWN = (48, 11)
BELOW = [(80, 60), (16, 60)]  # khép đa giác khuôn mặt ở phía dưới
HAIR_BASE = "6f4a3a"


def tri(*pts):
    return poly(pts)


def spikes(items):
    m = np.zeros((H, W), bool)
    for tip, a, b in items:
        m |= tri(tip, a, b)
    return m


def blobs(items):
    m = np.zeros((H, W), bool)
    for x, y, r in items:
        m |= ell(x, y, r, r)
    return m


def groove(layer, mask, lines, k=0.72):
    """Rãnh tóc: nét tối từ kẽ giữa hai lọn chạy về phía đỉnh đầu."""
    for (x0, y0), (x1, y1), t in lines:
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * t) + 1
        for i in range(n):
            u = i / max(n - 1, 1) * t
            bend = np.sin(u * np.pi) * 1.5 * (1 if x0 > x1 else -1)
            x, y = round(x0 + (x1 - x0) * u + bend), round(y0 + (y1 - y0) * u)
            if 0 <= x < W and 0 <= y < H and mask[y, x]:
                layer.tone((XX == x) & (YY == y), k)


def shine(layer, mask, cx=47, cy=30, rx=22, ry=21, back=False):
    """Vệt bóng gãy khúc vòng quanh đầu."""
    d = np.hypot((XX - cx) / rx, (YY - cy) / ry)
    ang = np.arctan2(YY - cy, XX - cx)
    band = (abs(d - 0.66) < 0.055) & (YY < cy - 3) & (np.sin(ang * 11 + 1) > -0.45)
    layer.tone(band & mask, 1.24)
    layer.tone(mask & (d > 0.86) & ((XX - cx) + (YY - cy) * 0.8 > 6), 0.86)


def style_masks(name, back):
    """Trả về (lớp sau đầu, lớp trước đầu, các đỉnh lọn mái). Mái là đường gấp khúc từ trái sang phải."""
    empty = np.zeros((H, W), bool)
    behind, extra = empty, empty
    cap = CAP
    if back:
        nape = {"bob": 50, "wolf": 53, "messy": 49, "curly": 48}.get(name, 47)
        nape = nape + 1 - ((XX - 49) / 17) ** 2 * 4
        shell = CAP & (YY < nape) | (ell(48, 38, 16.5, 12) & (YY < nape))
        face = [(16, 37), (31, 35), (33, 39), (36, 37), (38, 42), (37, 48), (34, 60)]
        if name in ("long", "wavy", "bob", "hime"):
            face = [(16, 34), (30, 32), (31, 38), (32, 44), (33, 60)]
        if name == "long":
            extra = poly([(29, 34), (69, 30), (69.5, 60), (67, 78), (62, 76), (57, 79), (51, 77), (45, 79), (39, 76), (34, 78), (31, 58)])
        elif name == "wavy":
            extra = poly([(29, 34), (69, 30), (71, 44), (69, 52), (72, 60), (67, 66), (61, 64), (54, 67), (47, 64), (40, 67), (33, 64), (29, 58), (31, 48)])
        elif name == "bob":
            extra = poly([(29, 32), (69, 30), (71, 47), (66, 51), (58, 49), (50, 52), (42, 49), (34, 51), (30, 46)])
        elif name == "ponytail":
            extra = limb([(58, 13), (70, 18), (74, 34), (71, 50), (75, 60)], [5, 7, 7, 5.5, 1.5])
        elif name == "braid":
            extra = blobs([(49, 48, 5.5), (50, 55, 5), (50, 62, 4.6), (51, 68, 4), (51, 74, 2.6)])
        elif name == "buns":
            extra = blobs([(30, 12, 7.5), (63, 10, 7)])
        elif name == "wolf":
            extra = spikes([((36, 57), (37, 44), (45, 48)), ((44, 60), (42, 46), (52, 47)), ((52, 59), (49, 46), (58, 46)), ((62, 56), (55, 45), (66, 40))])
        elif name == "messy":
            extra = MESSY_BACK
        elif name == "spiky":
            extra = SPIKY
        elif name == "curly":
            extra = CURLY
        elif name == "afro":
            extra = AFRO
        window = poly(face + [(16, 60)])
        if name == "short":
            shell = shell & (YY < nape - 1)
        front = (shell & ~window) | (extra & ~(window & (YY > 34)))
        notch = [(x, 46) for x in (43, 48, 53, 58)] if name not in ("long", "wavy") else [(39, 74), (45, 76), (51, 75), (57, 76), (63, 74)]
        return empty, front, notch

    ear_l, ear_r = [(16, 41), (30, 36)], [(66, 38), (80, 40)]
    fringe = {
        "short": ear_l + [(35, 38), (38, 31), (41, 34), (45, 29), (49, 33), (53, 28), (57, 32), (60, 28), (63, 33)] + ear_r,
        "messy": ear_l + [(34, 41), (37, 31), (41, 36), (44, 28), (48, 35), (51, 27), (55, 34), (58, 27), (62, 34), (64, 30)] + ear_r,
        "part": [(16, 44), (31, 39), (35, 41), (37, 35), (39, 30), (43, 26), (48, 23), (51, 19), (54, 23), (59, 25), (63, 30), (65, 36), (66, 42), (80, 43)],
        "wolf": [(16, 47), (30, 45), (35, 43), (36, 36), (40, 33), (42, 28), (46, 27), (49, 22), (52, 28), (56, 27), (60, 32), (63, 31), (65, 38), (66, 46), (80, 47)],
        "spiky": ear_l + [(35, 36), (37, 27), (42, 25), (48, 27), (54, 24), (60, 26), (64, 25)] + ear_r,
        "curly": [(16, 41), (30, 37), (35, 38), (37, 33), (41, 33), (44, 29), (48, 31), (52, 28), (56, 31), (60, 28), (64, 32), (67, 38), (80, 40)],
        "afro": [(16, 48), (30, 46), (34, 37), (39, 28), (45, 26), (52, 24), (58, 26), (63, 30), (66, 38), (68, 46), (80, 48)],
        "bob": [(33, 60), (35, 44), (36, 36), (40, 33), (43, 29), (46, 33), (50, 29), (54, 33), (58, 28), (62, 32), (65, 37), (66, 46), (65, 60)],
        "long": [(34, 60), (35, 46), (36, 32), (41, 33), (42, 31), (46, 33), (47, 31), (51, 33), (52, 31), (56, 33), (57, 31), (61, 32), (64, 32), (65, 46), (65, 60)],
        "wavy": [(34, 60), (36, 45), (35, 37), (39, 33), (44, 25), (49, 32), (54, 26), (58, 31), (61, 27), (64, 35), (66, 45), (65, 60)],
        "ponytail": ear_l + [(35, 40), (37, 32), (42, 34), (46, 28), (51, 33), (55, 27), (60, 32), (62, 29), (64, 36), (65, 44), (67, 45), (80, 45)],
        "buns": ear_l + [(34, 46), (36, 45), (37, 33), (41, 34), (44, 29), (48, 33), (52, 28), (56, 32), (60, 28), (63, 33), (65, 43), (67, 42), (80, 42)],
        "braid": [(16, 44), (31, 40), (35, 41), (36, 35), (39, 29), (44, 25), (49, 21), (54, 22), (59, 26), (63, 31), (65, 38), (80, 39)],
    }[name]
    if name == "messy":
        extra = MESSY
    elif name == "spiky":
        extra = SPIKY
    elif name in ("curly", "afro"):
        extra = (CURLY if name == "curly" else AFRO) & ~poly(fringe + BELOW)
    elif name == "buns":
        extra = blobs([(28, 11, 7.5), (64, 9, 7)])
        extra |= limb([(34, 38), (33.5, 47)], [2, 0.8])
    elif name == "bob":
        extra = poly([(25, 28), (37, 28), (36, 40), (37, 48), (31, 51), (25, 48), (23, 42)]) | poly([(64, 28), (69, 28), (71, 42), (69, 49), (65, 48), (66, 40)])
    elif name == "long":
        extra = poly([(25, 30), (36, 30), (36, 60), (32, 63), (28, 60)]) | poly([(64, 30), (69, 30), (69, 56), (66, 59), (64, 54)])
        behind = poly([(26, 26), (69, 26), (71, 58), (69, 74), (63, 72), (57, 74), (39, 74), (33, 77), (27, 74), (23, 76), (24, 56)])
    elif name == "wavy":
        extra = poly([(25, 30), (36, 30), (35, 40), (37, 47), (35, 56), (30, 58), (25, 50)]) | poly([(64, 30), (69, 30), (70, 44), (68, 52), (65, 46)])
        behind = poly([(26, 28), (69, 28), (70, 42), (72, 50), (70, 60), (64, 62), (32, 62), (25, 64), (20, 58), (23, 48), (22, 40)])
    elif name == "ponytail":
        behind = limb([(34, 12), (22, 16), (17, 30), (20, 44), (15, 57)], [5, 7, 7.5, 6, 1.5])
        extra = limb([(65, 36), (65.5, 45)], [2.2, 0.8])
    elif name == "braid":
        extra = blobs([(31, 46, 5), (32, 53, 5), (33.5, 60, 4.6), (35, 66, 4.2), (36, 72, 2.6)])
        behind = poly([(26, 30), (68, 30), (67, 50), (60, 54), (34, 54), (27, 48)])
    elif name == "wolf":
        extra = spikes([((25, 55), (25, 38), (36, 44)), ((32, 57), (28, 42), (37, 42)), ((71, 52), (64, 40), (69, 34))])
        behind = spikes([((38, 58), (30, 44), (46, 46)), ((60, 57), (52, 46), (68, 44))])
    window = poly(fringe + BELOW)
    front = (cap & ~window) | extra
    tips = [q for a, q, b in zip(fringe, fringe[1:], fringe[2:]) if q[1] < a[1] and q[1] <= b[1] and q[1] < 40]
    return behind, front, tips


MESSY = spikes([((21, 27), (27, 20), (27, 33)), ((22, 38), (26, 28), (31, 38)), ((29, 9), (28, 20), (38, 12)), ((44, 5), (40, 12), (52, 11)),
                ((60, 6), (50, 11), (62, 16)), ((74, 22), (65, 16), (68, 28)), ((73, 35), (67, 26), (66, 38))])
MESSY_BACK = spikes([((21, 27), (27, 20), (27, 33)), ((29, 9), (28, 20), (38, 12)), ((46, 5), (42, 12), (54, 11)), ((62, 7), (52, 11), (64, 17)),
                     ((74, 24), (66, 18), (68, 30)), ((72, 40), (68, 28), (62, 42)), ((42, 53), (38, 44), (48, 46)), ((52, 54), (46, 45), (58, 45)), ((64, 50), (56, 44), (67, 38))])
SPIKY = spikes([((22, 13), (27, 26), (38, 14)), ((30, 6), (32, 18), (44, 12)), ((43, 5), (38, 13), (51, 11)), ((55, 5), (46, 12), (60, 13)),
                ((67, 7), (54, 13), (66, 19)), ((75, 14), (62, 16), (69, 27))])
CURLY = blobs([(27, 34, 5), (25, 26, 5.5), (28, 19, 6), (34, 14, 6), (42, 12, 6), (50, 11.5, 6), (58, 13, 6), (65, 18, 6), (69, 24, 5.5), (69, 32, 4.5), (47, 20, 14)])
AFRO = ell(47, 28.5, 26.5, 22) & (YY < 46)


def hair(name, back):
    if name == "buzz":
        behind, front, tips = np.zeros((H, W), bool), None, []
        line = (YY < 27 + abs(XX - 50) * 0.12) | ((XX < 33) & (YY < 35)) if not back else (YY < 44) & ~poly([(16, 34), (32, 33), (37, 40), (36, 60), (16, 60)])
        front = ell(47, 30.5, 20, 19.5) & line
    else:
        behind, front, tips = style_masks(name, back)
    under, over = Layer(), Layer()
    if behind.any():
        under.paint(behind, HAIR, HAIR_BASE, light=0.72)
        groove(under, behind, [((x, 72), (x + (47 - x) * 0.2, 50), 0.8) for x in (28, 34, 60, 66)])
        if name == "ponytail":
            groove(under, behind, [((18, 48), (20, 20), 0.9), ((22, 40), (25, 16), 0.8)], 0.8)
    over.paint(front, HAIR, HAIR_BASE)
    if name == "spiky":  # hai bên cạo ngắn
        over.tone(front & (YY > 24 + (47 - XX) * (0.1 if not back else -0.02)) & ~SPIKY, 0.66)
    shine(over, front)
    if name in ("curly", "afro"):
        rng = np.random.default_rng(4)
        for _ in range(46 if name == "curly" else 80):
            x, y = rng.integers(22, 73), rng.integers(3, 46)
            curl = ell(x, y, 3, 2.6) & ~ell(x, y - 1, 3, 2.6)
            over.tone(curl & front & nd.binary_erosion(front, iterations=1), 0.78)
    elif name != "buzz":
        inner = nd.binary_erosion(front)
        long_back = back and name in ("long", "wavy")
        groove(over, inner, [((x, y), CROWN if not long_back else (x + (48 - x) * 0.25, 34), 0.45 if not long_back else 0.9) for x, y in tips])
        groove(over, inner, [((28, 30), CROWN, 0.5), ((67, 28), CROWN, 0.45)], 0.8)
        if name == "braid":
            pts = [(31, 49.5), (32.5, 56.5), (34, 63), (35.5, 69)] if not back else [(49.5, 51.5), (50, 58.5), (50.5, 65), (51, 71)]
            for x, y in pts:
                over.tone((abs(YY - y - abs(XX - x) * -0.5) < 0.8) & front & (abs(XX - x) < 5), 0.55)
        if name == "buns":
            for x, y in ((28, 11), (64, 9)) if not back else ((30, 12), (63, 10)):
                over.tone((ell(x, y, 5, 5) & ~ell(x, y, 4, 4)) | (ell(x, y, 2.4, 2.4) & ~ell(x, y, 1.4, 1.4)), 0.76)
        if name == "ponytail":
            x, y = (31, 13) if not back else (60, 14)
            over.paint(ell(x, y, 2.6, 3.4), FIXED, "d9756b")
    # đầu trần lòi ra ngoài tóc thì xóa
    for y in range(0, 34 if name != "buzz" else 0):
        xs = np.where(front[y])[0]
        if len(xs):
            over.a[y, ((XX[y] < xs.min()) | (XX[y] > xs.max())) & (over.a[y] == 0)] = 128
    return under, over


HAIRS = ["buzz", "short", "messy", "part", "spiky", "wolf", "curly", "afro", "bob", "long", "wavy", "ponytail", "buns", "braid"]
TOPS = ["tee", "sweater", "knit", "hoodie", "shirt", "vest", "varsity", "jacket"]
BOTTOMS = ["slim", "jogger", "cargo", "wide", "shorts", "skirt"]
EYES = ["round", "sparkle", "lash", "sleepy", "sharp", "smile", "dot"]
MOUTHS = ["soft", "small", "flat", "open", "cat"]
GLASSES = ["round", "square"]


def save(path, cells):
    path.parent.mkdir(parents=True, exist_ok=True)
    rows = [np.hstack([c.image() for c in row]) for row in cells]
    sheet = np.vstack(rows)
    Image.fromarray(sheet).save(path, optimize=True)
    lums = {}
    lum = sheet[..., :3] @ [0.299, 0.587, 0.114]
    for k in range(len(PARTS)):
        sel = (sheet[..., 3] == 254 - k) & (lum > 40)
        if sel.any():
            lums[PARTS[k]] = round(float(lum[sel].mean()) / 255, 4)
    return lums


def main():
    lums = {}
    for s in TOPS:
        d = [top(s)(f) for f in FRAMES]
        lums[f"body/top_{s}"] = save(OUT / f"body/top_{s}.png", [[x[0] for x in d], [x[1] for x in d]])
    for s in BOTTOMS:
        lums[f"body/bottom_{s}"] = save(OUT / f"body/bottom_{s}.png", [[legs(s)(f)[0] for f in FRAMES]])
    lums["head/skull"] = save(OUT / "head/skull.png", [[skull(False), skull(True)]])
    for s in EYES:
        lums[f"head/eyes_{s}"] = save(OUT / f"head/eyes_{s}.png", [[eyes(s), Layer()]])
    for s in MOUTHS:
        save(OUT / f"head/mouth_{s}.png", [[mouth(s), Layer()]])
    for s in GLASSES:
        save(OUT / f"head/glasses_{s}.png", [[glasses(s, False), glasses(s, True)]])
    for s in HAIRS:
        a, b = hair(s, False), hair(s, True)
        lums[f"head/hair_{s}"] = save(OUT / f"head/hair_{s}.png", [[a[0], b[0]], [a[1], b[1]]])
    rig = {"frames": FRAMES, "parts": PARTS, "head": [list(POSES[f]["head"]) for f in FRAMES], "lum": lums}
    (OUT / "rig.json").write_text(json.dumps(rig, indent=1) + "\n")


if __name__ == "__main__":
    main()
