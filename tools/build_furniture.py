# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Dựng lại đồ nội thất từ ảnh gốc trong git và tools/furniture_art/: uv run tools/build_furniture.py

Mọi món có cùng cỡ pixel (1 pixel = PX đơn vị phòng), cùng góc isometric 2:1 và cùng viền tối.
Ảnh xuất ra phóng UP lần, nên "scale" trong CATALOG_ITEMS luôn là PX / UP = 0.3125.
Hệ tọa độ khi vẽ khối: a dọc theo gx, b dọc theo gy, z hướng lên; TILE pixel là một cạnh ô.
"""
import io
import subprocess
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import furniture_models as models

ROOT = Path(__file__).resolve().parent.parent
SOURCE = "a86449f"  # bản cuối còn ảnh gốc
PX, UP, TILE = 1.25, 4, 48
CLEAR = (0, 0, 0, 0)


def load(name):
    data = subprocess.run(["git", "show", f"{SOURCE}:sprites/{name}.png"],
                          cwd=ROOT, check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def keyed(name, box):
    """Cắt một món trên nền hồng của tools/furniture_art/<name>.png, khử ánh hồng dính vào món đồ."""
    a = np.array(Image.open(ROOT / f"tools/furniture_art/{name}.png").convert("RGB").crop(box)).astype(int)
    pink = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    alpha = np.where(pink > 95, 0, 255)
    spill = np.clip(pink - 12, 0, None)
    a[..., 0] -= spill
    a[..., 2] -= spill
    return trim(Image.fromarray(np.dstack([a, alpha]).clip(0, 255).astype(np.uint8), "RGBA"))


def despeckle(img, keep=40):
    """Bỏ các đốm rời nhỏ hơn `keep` pixel còn sót lại từ lúc tách nền."""
    a = np.array(img)
    todo = a[..., 3] > 40
    h, w = todo.shape
    for y0, x0 in zip(*np.nonzero(todo)):
        if not todo[y0, x0]:
            continue
        todo[y0, x0] = False
        stack, blob = [(y0, x0)], []
        while stack:
            y, x = stack.pop()
            blob.append((y, x))
            for ny in range(max(0, y - 1), min(h, y + 2)):
                for nx in range(max(0, x - 1), min(w, x + 2)):
                    if todo[ny, nx]:
                        todo[ny, nx] = False
                        stack.append((ny, nx))
        if len(blob) < keep:
            ys, xs = zip(*blob)
            a[list(ys), list(xs)] = 0
    return Image.fromarray(a)


def drop_backdrop(img, lo=50, hi=82):
    """Bỏ mảng xám của nền cũ còn kẹt trong lòng món đồ."""
    a = np.array(img).astype(int)
    rgb = a[..., :3]
    grey = (np.ptp(rgb, axis=-1) < 9) & (rgb.mean(-1) > lo) & (rgb.mean(-1) < hi)
    a[grey] = 0
    return despeckle(Image.fromarray(a.astype(np.uint8)))


def iso(img, down, up):
    """Đưa món vẽ sai góc về đúng 2:1 bằng một phép affine, nên mặt phẳng vẫn phẳng.

    `down`, `up`: độ dốc đo trên tranh của cạnh đi xuống phải và cạnh đi lên phải. Cạnh đứng vẫn đứng.
    """
    k = 1 / (down + up)  # giãn dọc
    q = 0.5 - down * k  # xiên
    lift = max(0, -q * img.width)
    size = (img.width, round(img.height * k + abs(q) * img.width))
    a = np.array(img)
    a[a[..., 3] == 0] = 0
    return trim(Image.fromarray(a).transform(size, Image.AFFINE, (1, 0, 0, -q / k, 1 / k, -lift / k), Image.NEAREST))


def true_box(img, corners, depth, length, height):
    """Đưa ba mặt của một món hình hộp về đúng khối 2:1 để đặt sát nhau thì liền hàng.

    `corners`: nóc trái, nóc trước, nóc phải, nóc sau, đáy trái, đáy trước, đáy phải (tỉ lệ theo ảnh);
    `depth`, `length`, `height`: cỡ khối theo pixel thành phẩm. Trả về ảnh to gấp 4 thành phẩm.
    """
    src = [(x * img.width, y * img.height) for x, y in corners]
    base = depth / 2 + length / 2
    fit = lambda x, y: (x * 4 + 8, (y + base + height) * 4 + 8)
    dst = [fit(*p) for p in ((0, -depth / 2 - height), (depth, -height), (depth + length, -length / 2 - height),
                             (length, -base - height), (0, -depth / 2), (depth, 0), (depth + length, -length / 2))]
    size = ((depth + length) * 4 + 16, round(base + height) * 4 + 16)
    out = Image.new("RGBA", size)
    for face in ((1, 0, 2, 3), (1, 0, 5, 4), (1, 2, 5, 6)):  # nóc, hông, mặt trước: ba đỉnh đầu định phép biến đổi
        m = np.array([(*dst[i], 1) for i in face[:3]])
        to_src = [np.linalg.solve(m, np.array([src[i][k] for i in face[:3]])) for k in (0, 1)]
        part = img.transform(size, Image.AFFINE, [*to_src[0], *to_src[1]], Image.BICUBIC)
        mask = Image.new("L", size)
        ImageDraw.Draw(mask).polygon([dst[i] for i in (face[0], face[1], face[3], face[2])], fill=255, outline=255)
        out.paste(part, (0, 0), Image.composite(mask, Image.new("L", size), part.getchannel("A").point(lambda v: 255 * (v > 128))))
    return trim(out)


def shrink(img, scale, scale_y=None, glass=False):
    """Đưa ảnh về lưới pixel chung; `scale` là số đơn vị phòng trên một pixel ảnh gốc."""
    size = (max(1, round(img.width * scale / PX)), max(1, round(img.height * (scale_y or scale) / PX)))
    a = np.array(img).astype(float)
    alpha = a[..., 3:] / 255
    pre = Image.fromarray(np.concatenate([a[..., :3] * alpha, a[..., 3:]], -1).astype(np.uint8))
    a = np.array(pre.resize(size, Image.BOX)).astype(float)
    a[..., :3] = np.clip(a[..., :3] / np.maximum(a[..., 3:] / 255, 1e-3), 0, 255)
    if glass:
        a[a[..., 3] < 60] = 0
    else:
        a[..., 3] = np.where(a[..., 3] > 115, 255, 0)
        a[a[..., 3] == 0] = 0
    return Image.fromarray(a.astype(np.uint8))


def wall(img):
    """Nghiêng ảnh vẽ thẳng mặt cho khớp tường phải (thấp dần về bên phải)."""
    out = Image.new("RGBA", (img.width, img.height + img.width // 2))
    for x in range(img.width):
        out.paste(img.crop((x, 0, x + 1, img.height)), (x, x // 2))
    return out


def ground(img):
    """Đặt ảnh nằm phẳng trên mặt bàn: cạnh ngang dọc theo a, cạnh dọc theo b."""
    w, h = img.size
    out = Image.new("RGBA", (w + h, (w + h) // 2 + 1))
    for y in range(out.height):
        for x in range(out.width):
            a, b = (x - h) / 2 + y, y - (x - h) / 2
            if 0 <= a < w and 0 <= b < h:
                out.putpixel((x, y), img.getpixel((int(a), int(b))))
    return out


def trim(img):
    return img.crop(img.getbbox())


def outline(img):
    """Làm tối pixel ngoài cùng để mọi món có cùng một kiểu viền."""
    a = np.array(img).astype(float)
    solid = np.pad(a[..., 3] > 0, 1)
    inner = solid[:-2, 1:-1] & solid[2:, 1:-1] & solid[1:-1, :-2] & solid[1:-1, 2:]
    edge = (a[..., 3] > 0) & ~inner
    a[edge, :3] = a[edge, :3] * 0.28 + np.array([10, 7, 14])
    a[edge, 3] = 255
    return Image.fromarray(a.astype(np.uint8))


# Tranh gốc của sofa và ghế bành có mặt ngồi cao 27 tới 31 pixel, trong khi mọi ghế khác cao SEAT. Hạ bằng cách bớt một
# lát ngang: (cột và hàng của góc đế phía trước, bớt ở đế, bớt ở chân). Đế chỉ có vải trơn nên không lộ chỗ cắt.
LOWER = {
    "living_room/sofa_iso": (84, 98, 4, 4), "living_room/sofa_straight": (84, 98, 4, 4),
    "library/loveseat": (78, 106, 8, 4), "library/armchair": (38, 82, 6, 4),
}


def lower(img, x0, y0, rail, legs):
    """Bớt `rail` pixel ở đế và `legs` pixel ở chân; phần bên trên dời xuống nguyên vẹn nên vẫn đúng góc 2:1."""
    a = np.array(img)
    out = np.zeros_like(a)
    for x in range(img.width):
        base = y0 - abs(x - x0) // 2
        rows = np.r_[:base - 2 - rail, base - 2:base + 2, base + 2 + legs:img.height]
        out[rail + legs:, x] = a[rows, x]
    return Image.fromarray(out[rail + legs:])


def save(name, img, crop=True):
    img = outline(trim(img) if crop else img)
    sink = (lambda i: lower(i, *LOWER[name])) if name in LOWER else (lambda i: i)
    write(name, sink(img))
    if name in FRONT:
        mask = Image.new("L", img.size)
        ImageDraw.Draw(mask).polygon([(x * img.width, y * img.height) for x, y in FRONT[name]], fill=255)
        front = Image.composite(img, Image.new("RGBA", img.size), mask)
        write(name + "_front", sink(despeckle(front, 6)))


# Người ngồi quay lưng về phía mắt nhìn: cẳng chân buông ở mép ghế bên kia nên mặt ghế và chân ghế phải che nó.
# (x, y) là điểm dưới gối trái so với tâm ô, tính bằng điểm trong phòng; đường dưới đùi đi 2:1 từ đó tới mông.
# Đổi tranh chân ở `sit_typing_nw` hay `liftPx`, `back` của ghế thì đo lại.
SHINS = {
    "workspace/chair_front": (-13, -21), "workspace/chair_side": (-13, -21), "library/study_chair_back": (-13, -21),
    "office/shell_yellow_back": (-13, -21), "office/shell_coral_back": (-13, -21),
    "library/pouf": (-13, -21), "office/stool": (-13, -21),
}
FACING_NE = ("workspace/chair_side", "library/pouf", "office/stool")


def over_shins(name, img, front=None):
    """Lớp vẽ đè lên người ngồi: phần ghế nằm dưới đường đùi, cộng `front` (lưng ghế, tay vịn)."""
    a = np.array(img)
    h, w = a.shape[:2]
    y, x = np.mgrid[:h, :w]
    x = (x - w / 2) * PX * (-1 if name in FACING_NE else 1)
    y = min(30, w * PX / 4) - (h - y) * PX
    kx, ky = SHINS[name]
    a[y <= ky + 0.5 * np.minimum(x - kx, 24), 3] = 0  # giữ màu, chỉ bỏ alpha, để chỗ cắt không hiện vệt tối
    out = Image.fromarray(a)
    if front:
        out.alpha_composite(front)
    write(name + "_front", out)


def write(name, img):
    img.resize((img.width * UP, img.height * UP), Image.NEAREST).save(ROOT / f"sprites/{name}.png", optimize=True)


# --- vẽ khối ---------------------------------------------------------------

def shade(c, k):
    return tuple(min(255, int(v * k)) for v in c[:3]) + (255,)


class Scene:
    def __init__(self):
        self.img = Image.new("RGBA", (400, 400))

    def at(self, a, b, z=0):
        return 200 + a - b, 250 + (a + b) / 2 - z

    def box(self, a, b, z, la, lb, h, color, left=None, right=None, top=None, light="left"):
        """Khối tại (a, b, z). left/right/top là ảnh phẳng (la×h, lb×h, la×lb), không có thì tô màu trơn."""
        kl, kr = (0.98, 0.7) if light == "left" else (0.7, 0.98)
        left = left or Image.new("RGBA", (la, h), shade(color, kl))
        right = right or Image.new("RGBA", (lb, h), shade(color, kr))
        top = top or Image.new("RGBA", (la, lb), shade(color, 1.22))
        x0, y0 = self.at(a, b, z + h)
        cap = ground(top)
        self.img.alpha_composite(cap, (int(x0 - lb), int(y0)))
        xv, yv = self.at(a + la, b + lb, z + h)
        xv, yv = int(xv), int(yv)
        for i in range(la):
            self.img.alpha_composite(left.crop((i, 0, i + 1, h)), (xv - la + i, yv - (la - i) // 2))
        for i in range(lb):
            self.img.alpha_composite(right.crop((i, 0, i + 1, h)), (xv + i, yv - (i + 1) // 2))
        d = ImageDraw.Draw(self.img)  # gờ sáng ở mép trên, gờ tối ở cạnh đứng
        hi = shade(color, 1.45)
        d.line([(xv - la, yv - la // 2), (xv, yv)], fill=hi)
        d.line([(xv, yv), (xv + lb - 1, yv - lb // 2)], fill=hi)
        d.line([(xv, yv + 1), (xv, yv + h - 1)], fill=shade(color, 0.55))

    def stamp(self, img, a, b, z=0):
        x, y = self.at(a, b, z)
        self.img.alpha_composite(img, (int(x - img.width / 2), int(y - img.height)))


def panels(w, h, color, rows, cols=2, k=1.0, handle=(214, 208, 196)):
    """Mặt tủ: `rows` là chiều cao từng hàng (tỉ lệ); hàng thấp là ngăn kéo."""
    c = shade(color, k)
    img = Image.new("RGBA", (w, h), c)
    d = ImageDraw.Draw(img)
    y, total = 2, sum(rows)
    for r in rows:
        rh = round((h - 5) * r / total)
        for i in range(cols):
            x0, x1 = 2 + i * (w - 4) // cols, 1 + (i + 1) * (w - 4) // cols
            d.rectangle((x0, y, x1, y + rh - 1), outline=shade(color, k * 0.5))
            if rh > 12:
                d.rectangle((x0 + 3, y + 3, x1 - 3, y + rh - 4), outline=shade(color, k * 0.72))
                d.line((x0 + 4, y + rh - 5, x1 - 4, y + rh - 5), fill=shade(color, k * 1.25))
                hx = x1 - 2 if i % 2 == 0 and cols > 1 else x0 + 2
                d.line((hx, y + rh // 2 - 3, hx, y + rh // 2 + 3), fill=handle)
            else:
                m = (x0 + x1) // 2
                d.line((m - 2, y + rh // 2, m + 2, y + rh // 2), fill=handle)
        y += rh
    d.rectangle((0, h - 3, w, h), fill=shade(color, k * 0.55))
    return img


def cabinet(lb, la, h, color, rows, cols=2):
    s = Scene()
    s.box(0, 0, 0, la, lb, h, color, right=panels(lb, h, color, rows, cols), light="right")
    s.box(-1, -1, h, la + 2, lb + 2, 3, color, light="right")
    return s


def altar():
    wood = (128, 44, 40)
    s = cabinet(44, 30, 42, wood, [1, 3])
    frame = Image.new("RGBA", (16, 20), (196, 150, 70, 255))
    d = ImageDraw.Draw(frame)
    d.rectangle((2, 2, 13, 17), fill=(236, 222, 190, 255))
    d.ellipse((5, 5, 10, 10), fill=(120, 80, 60, 255))
    d.rectangle((4, 11, 11, 17), fill=(120, 80, 60, 255))
    s.box(2, 14, 45, 3, 16, 20, (170, 124, 56), right=frame, light="right")
    for b in (7, 37):
        s.box(12, b, 45, 4, 4, 9, (232, 214, 180), light="right")
        flame = Image.new("RGBA", (3, 5), CLEAR)
        ImageDraw.Draw(flame).ellipse((0, 0, 2, 4), fill=(255, 190, 70, 255))
        s.stamp(flame, 14, b + 2, 54)
    bowl = Image.new("RGBA", (14, 18), CLEAR)
    d = ImageDraw.Draw(bowl)
    for x in (5, 7, 9):
        d.line((x, 1, x, 10), fill=(150, 96, 56, 255))
        d.point((x, 1), fill=(255, 120, 60, 255))
    d.ellipse((1, 9, 12, 17), fill=(208, 160, 70, 255))
    d.ellipse((2, 8, 11, 11), fill=(120, 84, 50, 255))
    s.stamp(bowl, 21, 25, 44)
    return s.img


def upper_cabinets():
    cream = (226, 218, 190)
    front = panels(92, 50, cream, [1], 4, 0.98, (120, 112, 100))
    d = ImageDraw.Draw(front)
    d.rectangle((25, 4, 45, 43), fill=(96, 104, 112, 255))  # ô kính để bát đĩa
    for y in (22, 40):
        d.line((25, y, 45, y), fill=(200, 200, 196, 255))
        for x in range(27, 44, 4):
            d.ellipse((x, y - 9, x + 3, y - 1), fill=(240, 240, 236, 255))
    d.line((28, 8, 34, 5), fill=(190, 205, 214, 255))
    s = Scene()
    s.box(0, 0, 0, 92, 14, 50, cream, left=front)
    return s.img


def clutter():
    s = Scene()
    card, navy, rose = (186, 134, 84), (62, 70, 110), (198, 112, 122)

    def carton(w, h):
        f = Image.new("RGBA", (w, h), shade(card, 0.98))
        d = ImageDraw.Draw(f)
        d.rectangle((w // 2 - 2, 0, w // 2 + 1, h // 3), fill=shade(card, 1.3))
        d.rectangle((3, h - 8, 9, h - 4), outline=shade(card, 0.6))
        return f

    def case(w, h, c):
        f = Image.new("RGBA", (w, h), shade(c, 0.98))
        d = ImageDraw.Draw(f)
        for x in range(4, w - 2, 5):
            d.line((x, 3, x, h - 5), fill=shade(c, 0.75))
        d.rectangle((0, h - 2, w, h), fill=(34, 32, 40, 255))
        return f

    s.box(6, 6, 0, 26, 14, 42, navy, left=case(26, 42, navy))
    s.box(13, 11, 43, 12, 3, 4, (40, 40, 52))
    s.box(38, 8, 0, 22, 12, 32, rose, left=case(22, 32, rose))
    s.box(44, 12, 33, 10, 3, 4, (52, 40, 48))
    s.box(64, 8, 0, 28, 28, 22, card, left=carton(28, 22))
    s.box(68, 12, 23, 18, 18, 14, card, left=carton(18, 14))
    s.box(18, 28, 0, 24, 14, 5, (70, 120, 116))
    s.box(20, 29, 6, 20, 12, 4, (206, 150, 70))
    return s.img


def kitchen_props():
    src = load("kitchen/kitchen_props")
    cut = lambda *b: trim(src.crop(b))
    kettle, pot = shrink(cut(168, 20, 224, 95), 0.4), shrink(cut(232, 20, 310, 92), 0.4)
    s = Scene()
    s.stamp(kettle, 4, 20, 0)
    s.stamp(pot, 22, 4, 0)
    for i in range(4):
        jar = shrink(cut(128 + i * 24, 122, 151 + i * 24, 176), 0.32)
        s.stamp(jar, 12 + i * 7, 33 - i * 1, 0)
    return s.img


def phone():
    f = Image.new("RGBA", (12, 21), (40, 42, 60, 255))
    d = ImageDraw.Draw(f)
    d.rectangle((1, 2, 10, 17), fill=(150, 214, 244, 255))
    d.line((2, 12, 9, 5), fill=(226, 246, 255, 255))
    s = Scene()
    s.box(0, 0, 0, 12, 21, 2, (52, 54, 74), top=f)
    return s.img


def glasses():
    """Kính gập nằm trên bàn, vẽ thẳng theo góc 2:1."""
    img = Image.new("RGBA", (30, 24), CLEAR)
    d = ImageDraw.Draw(img)
    rim, lens = (232, 196, 180, 255), (104, 116, 136, 255)
    for x, y in ((2, 4), (15, 10)):
        d.polygon([(x, y), (x + 10, y + 5), (x + 10, y + 12), (x + 7, y + 13), (x + 1, y + 9), (x, y + 6)],
                  fill=lens, outline=rim)
        d.line((x + 3, y + 7, x + 5, y + 4), fill=(206, 216, 228, 255))
    d.line((12, 10, 15, 11), fill=rim, width=2)
    d.line((25, 15, 29, 12), fill=rim, width=2)
    d.line((2, 4, 7, 1), fill=rim, width=2)
    return img


def fridge_top(img, vertex, la, lb, erase):
    """Vẽ lại nóc tủ lạnh vốn bị cắt mất."""
    x, y = vertex
    pad = 45
    out = Image.new("RGBA", (img.width, img.height + pad))
    src = img.copy()
    if erase:
        px = src.load()
        for i in range(img.width):
            edge = y - ((x - i) if i < x else (i - x)) / 2
            for j in range(max(0, min(img.height, int(edge)))):
                px[i, j] = CLEAR
    y += pad
    cap = [(x, y), (x + lb, y - lb / 2), (x + lb - la, y - (la + lb) / 2), (x - la, y - la / 2)]
    d = ImageDraw.Draw(out)
    d.polygon(cap, fill=(196, 200, 206, 255))
    d.line([cap[3], cap[0], cap[1]], fill=(226, 230, 234, 255), width=2)
    out.alpha_composite(src, (0, pad))
    return out


def mend(img, r=4):
    """Lấp các khe nhỏ bị khuyết ở mép (đóng hình thái học), tô bằng màu lân cận."""
    a = np.pad(np.array(img), ((r, r), (r, r), (0, 0)))
    solid = a[..., 3] > 0

    def grow(m):
        return m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)

    closed = solid
    for _ in range(r):
        closed = grow(closed)
    for _ in range(r):
        closed = ~grow(~closed)
    while (holes := closed & ~solid).any():
        for y, x in zip(*np.nonzero(holes & grow(solid))):
            near = a[y - 1:y + 2, x - 1:x + 2].reshape(-1, 4)
            near = near[near[:, 3] > 0]
            if len(near):
                a[y, x] = np.median(near, 0)
        solid = a[..., 3] > 0
    return Image.fromarray(a)


def tint(img, color, lo=30):
    """Nhuộm phần vải xám xanh của sofa, giữ sáng tối, chân gỗ và gối."""
    a = np.array(img).astype(float)
    rgb = a[..., :3]
    cloth = (rgb[..., 2] - rgb[..., 0] > 3) & (rgb[..., 2] > lo)
    lum = np.minimum(rgb.mean(-1, keepdims=True) / 72, 1.5)
    a[cloth, :3] = np.clip(np.array(color) * lum, 0, 255)[cloth]
    return Image.fromarray(a.astype(np.uint8))


# phần ghế nằm trước người ngồi (lưng ghế quay ra ngoài, tay vịn gần), tọa độ theo ảnh gốc 0..1
FRONT = {
    "living_room/sofa_iso": [(0.685, 0.62), (0.96, 0.44), (1, 0.44), (1, 1), (0.685, 1)],
}
FRONT["library/armchair"] = [(0.47, 0.53), (0.52, 0.495), (0.95, 0.335), (1, 0.335), (1, 1), (0.47, 1)]
FRONT["library/loveseat"] = [(0.585, 0.55), (0.62, 0.53), (0.96, 0.365), (1, 0.365), (1, 1), (0.585, 1)]
FRONT["living_room/sofa_straight"] = FRONT["living_room/sofa_iso"]


# tên: số đơn vị phòng trên một pixel ảnh gốc
PLAIN = {
    "living_room/watermelon_mat": 0.75,
    
    "workspace/laptops": 0.38,
    "workspace/mouse_keyboards": 0.32, "workspace/drawing_tablet": 0.34,
    "workspace/coffee_mug": 0.30, "workspace/pen_holder": 0.32, "workspace/desk_plant": 0.38,
    "workspace/book_stack": 0.34, "workspace/open_book": 0.36, "workspace/sticky_notes": 0.34,
    "workspace/desk_clock": 0.38, "workspace/desk_bunny": 0.38, "workspace/ac_unit": 0.36,
    "kitchen/l_counter": 0.64, "kitchen/stove_counter": 0.72,
    "bathroom/vanity": 0.6, "bathroom/vanity_soap": 0.6,
    "bathroom/toilet_closed": 0.5, "bathroom/heat_lamp_off": 0.24, "bathroom/heat_lamp_on": 0.24,
    "bathroom/trash_bin": 0.42, "character/prop_bunny_heart": 0.40, "character/prop_gift_box": 0.31,
}
# tên: (bảng vẽ, khung cắt, đơn vị phòng trên một pixel)
LIBRARY = {
    "bookcase": ("library", (30, 20, 440, 490), 0.40), "armchair": ("library", (560, 110, 910, 440), 0.32),
    "coffee_bar": ("library", (505, 560, 990, 960), 0.39), 
    
    "loveseat": ("library2", (1010, 100, 1500, 490), 0.34), "ladder": ("library2", (70, 500, 340, 940), 0.30),
    "planter": ("library2", (500, 540, 960, 940), 0.35), "fireplace": ("library2", (1060, 520, 1470, 970), 0.38),
    "fig_tree": ("decor", (60, 30, 290, 440), 0.40), "monstera": ("decor", (430, 90, 720, 430), 0.32),
    "floor_lamp": ("decor", (870, 60, 1040, 440), 0.37), "globe": ("decor", (1230, 100, 1440, 430), 0.27),
    "grandfather_clock": ("decor", (90, 520, 270, 960), 0.36),
    "book_pile": ("decor", (810, 600, 1130, 880), 0.25), "telescope": ("decor", (1220, 580, 1470, 930), 0.30),
}
DOOR_W, DOOR_H, DOOR_BASE = 124, 142, 26  # khung ảnh chung của cửa đóng và mở; DOOR_BASE: từ giữa cạnh ô xuống đáy ảnh


def door(frame, leaf, glass, opened):
    """Cửa gắn sát tường phải: khung nằm trên cạnh ô, cánh mở vào phòng quanh bản lề phía trong góc.

    Đóng và mở vẽ trong cùng một khung ảnh, cùng khuôn cửa, nên bấm mở thì chỉ cánh cửa di chuyển.
    """
    img = Image.new("RGBA", (DOOR_W, DOOR_H), CLEAR)
    ox, oy = DOOR_W // 2 - TILE // 2, DOOR_H - DOOR_BASE - TILE // 4
    a0, a1, top, jamb = 5, 43, 104, 4

    def put(a, b, z, color):
        x, y = ox + a - b, oy + (a + b) // 2 - z
        img.putpixel((x, y), tuple(int(max(0, min(255, c))) for c in color) + (255,))

    def shade(color, k):
        return tuple(c * k for c in color)

    def leaf_color(u, z, w, h, k):
        """u đi từ bản lề ra mép, z từ dưới lên: ván cửa có ô lõm, hoặc ô kính mờ dọc."""
        if u in (0, w - 1) or z in (0, h - 1):
            return shade(leaf, 0.55 * k)
        if glass and w * 0.32 <= u <= w * 0.68 and h * 0.2 <= z <= h * 0.86:
            edge = u <= w * 0.32 + 1 or u >= w * 0.68 - 1 or z <= h * 0.2 + 1 or z >= h * 0.86 - 1
            return shade(leaf, 0.6 * k) if edge else shade(glass, (1.12 if (u + z // 2) % 13 < 3 else 1.0) * k)
        if not glass:
            for lo, hi in ((0.07, 0.25), (0.31, 0.66), (0.72, 0.93)):
                for l, r in ((0.12, 0.46), (0.54, 0.88)):
                    if l * w <= u <= r * w and lo * h <= z <= hi * h:
                        if z >= hi * h - 1 or u <= l * w + 1:
                            return shade(leaf, 0.62 * k)
                        if z <= lo * h + 1 or u >= r * w - 1:
                            return shade(leaf, 1.22 * k)
                        return shade(leaf, 0.86 * k)
        return shade(leaf, (1.04 if (z * 7 + u // 5) % 23 else 0.93) * k)

    inner_w, inner_h = a1 - a0 - 2 * jamb + 1, top - jamb
    for b in (0, 1):  # bề dày khuôn cửa, lấp kín khoảng giữa mặt khuôn và cánh
        for a in range(a0, a1 + 1):
            for z in range(0, top + 1):
                if a < a0 + jamb or a > a1 - jamb or z >= inner_h:
                    put(a, b, z, shade(frame, 0.5))
    for a in range(a0 + jamb, a1 - jamb + 1):
        for z in range(0, inner_h):
            if opened:  # hành lang bên ngoài: tối ở trên, có vệt sáng hắt xuống sàn
                glow = max(0.0, 1 - z / 46)
                put(a, 0, z, (38 + 96 * glow, 27 + 62 * glow, 26 + 34 * glow))
            else:
                put(a, 0, z, leaf_color(a - a0 - jamb, z, inner_w, inner_h, 0.92))
    if opened:
        for z in range(0, inner_h):  # bóng của khuôn cửa đổ vào trong
            for d in range(3):
                put(a1 - jamb - d, 0, z, (30, 21, 21))
    # khuôn cửa nhô ra khỏi tường 2 điểm
    for a in range(a0, a1 + 1):
        for z in range(0, top + 1):
            if a < a0 + jamb or a > a1 - jamb or z >= inner_h:
                rim = a in (a0, a1) or z == top or a in (a0 + jamb - 1, a1 - jamb + 1) or z == inner_h
                put(a, 2, z, shade(frame, 0.62 if rim else 1.06))
        put(a, 1, top + 1, shade(frame, 1.35))
        put(a, 0, top + 1, shade(frame, 1.35))
    for z in range(0, top + 1):
        put(a1, 1, z, shade(frame, 0.5))
    metal = (222, 190, 112)
    if not opened:
        for a in range(a0 + jamb, a1 - jamb + 1):
            put(a, 1, 0, shade(frame, 0.7))
        for z in range(46, 53):
            put(a1 - jamb - 4, 1, z, (70, 52, 40))
        for d in range(4):
            put(a1 - jamb - 4 - d, 1, 50, metal)
    else:
        h = a0 + jamb
        for b in range(2, 2 + inner_w):
            u = b - 2
            for z in range(1, inner_h - 1):
                put(h, b, z, leaf_color(u, z - 1, inner_w, inner_h - 2, 0.8))
            put(h + 1, b, inner_h - 1, shade(leaf, 1.25))
        for z in range(1, inner_h - 1):  # bề dày mép cánh
            for t in (1, 2):
                put(h + t, 1 + inner_w, z, shade(leaf, 0.98))
        for z in range(45, 52):
            put(h + 1, inner_w - 4, z, (70, 52, 40))
        for d in range(4):
            put(h + 1, inner_w - 4 - d, 49, metal)
    return img


def shelf_wall():
    """Vách kệ sách 4 ô × 6 kệ, đã nghiêng theo tường phải; game cắt theo chiều cao cần dùng."""
    art = Image.open(ROOT / "tools/furniture_art/shelf_wall.png").convert("RGBA")
    return wall(art.resize((TILE * 4, 216), Image.BOX))


def facade(stairs=False):
    """Mặt ngoài nhà gạch cũ: cùng khổ với shelf_wall (4 cột ô, 6 tầng), mỗi tầng một dãy cửa sổ khung gỗ.

    `stairs`: mặt ngoài buồng thang, ba cột đầu là một ô kính lớn suốt các tầng, thấy vế thang bên trong."""
    img = Image.new("RGBA", (TILE * 4, 216), (142, 84, 66, 255))
    d = ImageDraw.Draw(img)
    for row in range(54):  # gạch 8 × 4, so le, vài viên cháy sẫm
        y = row * 4
        for i in range(-1, 25):
            x = i * 8 + row % 2 * 4
            k = (1.0, 0.94, 1.07, 0.86, 1.0)[(i * 7 + row * 3) % 5]
            d.rectangle((x, y, x + 6, y + 2), fill=shade((142, 84, 66), k))
        d.line((0, y + 3, img.width, y + 3), fill=(104, 60, 50, 255))
    if stairs:
        x0, x1, frame = 26, 118, (74, 62, 58, 255)
        d.rectangle((x0 - 3, 0, x1 + 3, img.height), fill=(92, 54, 44, 255))
        d.rectangle((x0, 0, x1, img.height), fill=(248, 212, 150, 255))
        for floor in range(3):
            y = floor * 72
            for k in range(10):  # hai vế thang chữ chi, chiếu nghỉ ở hai đầu; vế sau tối hơn
                for x, top, c in ((x1 - 14 - k * 8, y + 40 + k * 3, (176, 132, 96)), (x0 + 7 + k * 8, y + 4 + k * 3, (142, 88, 60))):
                    d.rectangle((x, top, x + 7, top + 7), fill=c + (255,))
                    d.line((x, top, x + 7, top), fill=shade(c, 1.35))
            d.rectangle((x0, y, x0 + 7, y + 6), fill=(142, 88, 60, 255))
            d.rectangle((x1 - 6, y + 36, x1, y + 42), fill=(142, 88, 60, 255))
        for x in (x0, 56, 87, x1):
            d.rectangle((x, 0, x + 1, img.height), fill=frame)
        for y in range(0, img.height, 72):
            d.rectangle((x0, y, x1, y + 1), fill=frame)
    for floor in range(0 if stairs else 3):
        for c in range(4):
            x, y = c * TILE + 12, floor * 72 + 18
            lit = (c * 3 + floor * 2) % 5 < 3
            d.rectangle((x - 2, y - 3, x + 25, y + 37), fill=(92, 54, 44, 255))
            d.rectangle((x, y, x + 23, y + 35), fill=(250, 206, 132, 255) if lit else (70, 84, 104, 255))
            if lit:
                d.rectangle((x + 1, y + 1, x + 5, y + 34), fill=(236, 168, 112, 255))
                d.rectangle((x + 18, y + 1, x + 22, y + 34), fill=(236, 168, 112, 255))
            for bar in ((x + 11, y, x + 12, y + 35), (x, y + 13, x + 23, y + 14)):
                d.rectangle(bar, fill=(232, 220, 198, 255))
            d.rectangle((x - 4, y + 36, x + 27, y + 39), fill=(214, 200, 178, 255))
            if (c + floor) % 2:
                for i in range(7):
                    d.ellipse((x - 3 + i * 4, y + 28 + i % 2 * 2, x + 3 + i * 4, y + 35), fill=((88, 134, 84), (116, 160, 96))[i % 2] + (255,))
    return wall(img)


def loft_window():
    """Một ô cửa sổ khung thép nhìn ra tán cây trên tường bê tông, cao 156 pixel (bằng WALL_HEIGHT)."""
    w, h, frame, wall_c = TILE, 156, (74, 78, 82), (189, 184, 175)
    img = Image.new("RGBA", (w, h), wall_c + (255,))
    d = ImageDraw.Draw(img)
    for y in range(14, 104):
        k = (y - 14) / 90
        d.line((0, y, w, y), fill=(int(176 + 60 * k), int(214 + 24 * k), int(226 - 14 * k), 255))
    leaves = [(104, 150, 92), (128, 174, 100), (84, 130, 88), (158, 196, 112)]
    for i in range(46):  # tán lá, càng xuống càng dày; lặp lại mỗi ô nên lá ở mép vẽ cả hai bên
        x, y, r = (i * 29) % w, 103 - (i * 17) % 52, 4 + i % 4
        for o in (-w, 0, w):
            d.ellipse((x + o - r, y - r, x + o + r, y + r - 1), fill=leaves[(i * 3 + i // 7) % 4] + (255,))
    for x in (0, 23, 46):
        d.rectangle((x, 14, x + 1, 104), fill=frame + (255,))
    for y in (14, 44, 102):
        d.rectangle((0, y, w, y + 2), fill=frame + (255,))
        d.line((0, y, w, y), fill=shade(frame, 1.4))
    for x in (8, 32):  # vệt nắng trên kính
        for y in range(50, 98):
            xx = x + (98 - y) // 6
            img.putpixel((xx, y), tuple(min(255, v + 26) for v in img.getpixel((xx, y))[:3]) + (255,))
    d.rectangle((0, 0, w, 2), fill=(216, 211, 200, 255))
    d.rectangle((0, 105, w, 109), fill=(222, 214, 198, 255))
    d.line((0, 110, w, 110), fill=shade(wall_c, 0.7))
    for x in range(5, w - 4, 6):  # lò sưởi dưới bệ cửa
        d.rectangle((x, 118, x + 3, 146), fill=(226, 222, 212, 255))
        d.line((x + 4, 119, x + 4, 146), fill=shade(wall_c, 0.72))
    d.rectangle((0, 150, w, h), fill=(138, 133, 125, 255))
    return wall(img)


def tower():
    """Mặt ngoài tòa nhà văn phòng 4 ô × 6 tầng, đã nghiêng theo tường phải; dùng như shelf_wall."""
    img = Image.new("RGBA", (TILE * 4, 216), (74, 82, 100, 255))
    d = ImageDraw.Draw(img)
    for floor in range(6):
        y = floor * 36
        d.rectangle((0, y, img.width, y + 7), fill=(98, 106, 124, 255))
        d.line((0, y + 7, img.width, y + 7), fill=(48, 54, 70, 255))
        for i in range(16):
            x, k = i * 12, (i * 7 + floor * 5 + i * floor) % 11
            glow = [(250, 206, 132), (232, 178, 108)][k % 2] if k < 4 else [(70, 98, 128), (62, 88, 118), (80, 110, 138)][k % 3]
            d.rectangle((x + 1, y + 9, x + 10, y + 34), fill=glow + (255,))
            d.line((x + 2, y + 10, x + 2, y + 33), fill=shade(glow, 1.25))
            if k in (1, 3):  # bóng người, màn hình trong cửa sổ sáng đèn
                d.rectangle((x + 4, y + 26, x + 8, y + 34), fill=(96, 74, 70, 255))
            if k in (0, 5):  # rèm kéo nửa chừng
                d.rectangle((x + 1, y + 9, x + 10, y + 17), fill=shade(glow, 0.8))
    return wall(img)


def city_window():
    """Một ô tường kính sát sàn nhìn ra thành phố lúc chập tối, cao 156 pixel (bằng WALL_HEIGHT)."""
    w, h, frame = TILE, 156, (58, 64, 78)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(h):
        k = y / h
        d.line((0, y, w, y), fill=(int(52 + 190 * k ** 1.6), int(62 + 96 * k ** 1.6), int(112 + 8 * k), 255))
    for x, y in ((9, 14), (30, 22), (17, 34), (38, 9)):  # sao
        d.point((x, y), fill=(226, 224, 236, 255))
    for x, top, bw, c in ((0, 78, 13, (98, 92, 134)), (12, 60, 10, (84, 80, 124)), (24, 86, 12, (98, 92, 134)), (37, 68, 11, (84, 80, 124)),
                          (4, 104, 12, (54, 56, 94)), (18, 94, 13, (48, 50, 86)), (33, 110, 14, (54, 56, 94))):
        d.rectangle((x, top, x + bw, h), fill=c + (255,))
        for yy in range(top + 4, h - 14, 6):
            for xx in range(x + 2, x + bw - 1, 4):
                d.point((xx, yy), fill=((252, 212, 138) if (xx * 3 + yy) % 5 < 2 else shade(c, 1.18)[:3]) + (255,))
    for x in (0, 23, 46):
        d.rectangle((x, 0, x + 1, h), fill=frame + (255,))
    for y in (0, 40, 146):
        d.rectangle((0, y, w, y + (3 if y != 146 else 10)), fill=frame + (255,))
        d.line((0, y, w, y), fill=shade(frame, 1.5))
    for x in (6, 30):  # vệt nắng trên kính
        for y in range(48, 140):
            xx = x + (140 - y) // 7
            img.putpixel((xx, y), tuple(min(255, v + 16) for v in img.getpixel((xx, y))[:3]) + (255,))
    return wall(img)


def window_wall():
    """Một ô tường gỗ có cửa sổ vòm, cao 156 pixel (bằng WALL_HEIGHT)."""
    w, h, wood = TILE, 156, (104, 66, 44)
    img = Image.new("RGBA", (w, h), shade(wood, 1))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 5), fill=shade(wood, 1.35))
    d.line((0, 6, w, 6), fill=shade(wood, 0.55))
    d.rectangle((0, 118, w, 120), fill=shade(wood, 1.35))
    d.rectangle((5, 125, w - 6, 147), outline=shade(wood, 0.68))
    d.line((6, 148, w - 6, 148), fill=shade(wood, 1.25))
    d.rectangle((0, 151, w, h), fill=shade(wood, 0.6))

    def arch(x0, y0, x1, y1, fill, on):
        r = x1 - x0
        on.ellipse((x0, y0, x1, y0 + r), fill=fill)
        on.rectangle((x0, y0 + r // 2, x1, y1), fill=fill)

    arch(4, 14, 43, 113, shade(wood, 0.5), d)
    arch(5, 15, 42, 112, shade(wood, 1.4), d)
    mask = Image.new("L", img.size)
    arch(8, 18, 39, 109, 255, ImageDraw.Draw(mask))
    sky = Image.new("RGBA", img.size)
    s = ImageDraw.Draw(sky)
    for i, c in enumerate([(126, 172, 206), (146, 188, 214), (168, 203, 220), (192, 217, 222), (214, 228, 220)]):
        s.rectangle((0, 18 + i * 19, w, 38 + i * 19), fill=c + (255,))
    for x, y, r in ((13, 50, 5), (19, 47, 7), (26, 51, 5), (34, 74, 6), (28, 77, 4)):
        s.ellipse((x - r, y - r // 2, x + r, y + r // 2), fill=(240, 243, 238, 255))
    for x, y, r, c in ((8, 108, 12, (74, 112, 84)), (24, 110, 11, (92, 132, 92)), (38, 108, 13, (66, 102, 80))):
        s.ellipse((x - r, y - r, x + r, y + r), fill=c + (255,))
    img.paste(sky, (0, 0), mask)
    dark = shade(wood, 0.45)
    for x in (18, 29):
        d.line((x, 21, x, 109), fill=dark)
    for y in (36, 60, 84):
        d.line((8, y, 39, y), fill=dark)
    d.rectangle((3, 110, 44, 113), fill=shade(wood, 1.5))
    d.line((3, 114, 44, 114), fill=shade(wood, 0.5))
    return wall(img)


# độ dốc (xuống phải, lên phải) đo trên tranh gốc của các món vẽ thoải hoặc dốc hơn 2:1
ISO = {
    "armchair": (0.415, 0.425), "coffee_bar": (0.415, 0.46),
    "loveseat": (0.41, 0.40), "planter": (0.435, 0.445), "fireplace": (0.415, 0.485), "ladder": (0.465, 0.43),
    "book_pile": (0.50, 0.445),
    "living_room/sofa_iso": (0.425, 0.42),
    "workspace/laptops": (0.56, 0.49), "workspace/drawing_tablet": (0.60, 0.52),
    "workspace/open_book": (0.55, 0.525), "character/prop_gift_box": (0.40, 0.46),
}


def slant(img, box, slope, pivot):
    """Xiên riêng phần trong `box` để cạnh ngang dốc lên phải thêm `slope`, đứng yên tại cột `pivot`."""
    x0, y0, x1, y1 = box
    pad = img.width
    out = Image.new("RGBA", (img.width, img.height + pad))
    rest = img.copy()
    rest.paste(CLEAR, box)
    out.alpha_composite(rest, (0, pad))
    for x in range(x0, x1):
        out.alpha_composite(img.crop((x, y0, x + 1, y1)), (x, pad + y0 - round((x - pivot) * slope)))
    return trim(out)


def desk_lamp():
    """Chao đèn vẽ thẳng mặt: xiên theo cạnh bàn, chân đèn giữ nguyên."""
    img = trim(load("workspace/desk_lamp"))
    chain = img.crop((66, 33, 84, 60))
    img.paste(CLEAR, (66, 33, 84, 60))
    top = Image.new("RGBA", img.size)
    top.paste(img.crop((0, 0, img.width, 33)), (0, 0))
    top.paste(chain, (66, 33))
    img.paste(CLEAR, (0, 0, img.width, 33))
    top = slant(top, (0, 0, top.width, top.height), 0.5, 42)
    out = Image.new("RGBA", (img.width, img.height + 60))
    out.alpha_composite(img, (0, 60))
    # đáy chao tại cột 42 phải chạm cần đèn (hàng 33)
    col = np.nonzero(np.array(top)[:, 42, 3])[0].max()
    out.alpha_composite(top, (0, 60 + 34 - col))
    return trim(out)


def build_models():
    """Món dựng bằng khối 3D (furniture_models.py): giữ nguyên bề ngang khung ô, chỉ bỏ phần trống phía trên."""
    (ROOT / "sprites/office").mkdir(exist_ok=True)
    with ProcessPoolExecutor() as pool:
        for name, (img, front) in zip(models.FLOOR, pool.map(models.floor_item, models.FLOOR)):
            top = img.getbbox()[1]
            box = (0, top, img.width, img.height)
            save(name, img.crop(box), crop=False)
            if name in SHINS:
                over_shins(name, outline(img.crop(box)), outline(front.crop(box)) if front else None)
            elif front:
                write(name + "_front", outline(front.crop(box)))
    for i in (1, 2):
        img = models.glass(i == 1)
        save(f"living_room/table_glass_round_{i}", img.crop((0, img.getbbox()[1], img.width, img.height)), crop=False)
    for name, make in models.SURFACE.items():
        save(name, make().render())
    for name, make in models.WALL.items():
        save(name, wall(make()))


def main():
    (ROOT / "sprites/library").mkdir(exist_ok=True)
    for name, (sheet, box, k) in LIBRARY.items():
        img = despeckle(keyed(sheet, box))
        if name == "bookcase":
            corners = [(3, 148), (77, 190), (441, 38), (368, 3), (3, 527), (77, 557), (441, 403)]
            img, k = true_box(img, [(x / 444, y / 560) for x, y in corners], 17, 96, 92), PX / 4
        if name in ISO:
            img = iso(img, *ISO[name])
        save(f"library/{name}", despeckle(shrink(img, k), 20))  # lần hai bỏ mảnh rời ra lúc thu nhỏ
    write("tiles/shelf_wall", shelf_wall())
    write("tiles/window_wall", window_wall())
    write("tiles/facade", facade())
    write("tiles/stairwell", facade(stairs=True))
    write("tiles/loft_window", loft_window())
    write("tiles/tower", tower())
    write("tiles/city_window", city_window())
    for name, k in PLAIN.items():
        img = despeckle(load(name))
        if name in ISO:
            img = iso(trim(img), *ISO[name])
        save(name, shrink(img, k))
    save("workspace/desk_lamp", shrink(desk_lamp(), 0.40))
    save("bathroom/glass_partition", shrink(load("bathroom/glass_partition"), 0.5, glass=True))
    build_models()

    # đồ treo tường vốn vẽ thẳng mặt
    save("living_room/window_curtains", wall(shrink(load("living_room/window_curtains"), 0.62)))
    for n in ("closed", "half_open"):
        img = load(f"kitchen/window_{n}").resize((163, 153), Image.LANCZOS)
        back = Image.new("RGBA", img.size, (74, 82, 96, 255))
        back.alpha_composite(img)
        save(f"kitchen/window_{n}", wall(shrink(back, 0.62)))
    save("workspace/pegboard", wall(shrink(load("workspace/pegboard"), 0.52, 0.7)))
    save("workspace/wire_grid", wall(shrink(load("workspace/wire_grid"), 0.48)))
    decor = np.array(drop_backdrop(load("workspace/hanging_decor")))
    decor[:, 190:207] = 0
    decor[:, 241:] = 0
    decor[78:, 200:] = 0
    save("workspace/hanging_decor", wall(shrink(Image.fromarray(decor), 0.48)))
    save("bathroom/shower_set", shrink(drop_backdrop(load("bathroom/shower_set")), 0.58))

    for name, frame, leaf, glass in (
        ("interior/main_door", (118, 70, 48), (146, 90, 56), None),
        ("office/studio_door", (62, 66, 74), (78, 84, 94), (176, 206, 206)),
        ("bathroom/bathroom_door", (206, 196, 180), (176, 184, 184), (170, 206, 214)),
    ):
        for state in ("closed", "open"):
            save(f"{name}_{state}", door(frame, leaf, glass, state == "open"), crop=False)

    # đồ vẽ lại vì ảnh gốc bị cắt hoặc sai góc
    save("living_room/cabinet_tall", cabinet(44, 26, 100, (150, 92, 50), [5, 1, 4]).img)
    save("living_room/cabinet_shoes", cabinet(44, 22, 29, (150, 92, 50), [1]).img)
    save("living_room/altar", altar())
    save("kitchen/upper_cabinets", upper_cabinets())
    save("kitchen/kitchen_props", kitchen_props())
    save("workspace/floor_clutter", clutter())
    save("character/prop_phone", phone())
    save("character/prop_glasses", glasses())
    sofa = shrink(iso(trim(mend(despeckle(load("living_room/sofa_iso")), 6)), *ISO["living_room/sofa_iso"]), 0.72)
    save("living_room/sofa_iso", sofa)
    save("living_room/sofa_straight", tint(sofa, (92, 104, 84)))
    toilet = load("bathroom/toilet_open").transpose(Image.FLIP_LEFT_RIGHT)  # cùng hướng với bản đóng nắp
    save("bathroom/toilet_open", shrink(toilet, 0.5))
    save("kitchen/fridge_closed", shrink(despeckle(fridge_top(load("kitchen/fridge_closed"), (62, 60), 57, 76, True)), 0.62))
    opened = np.array(load("kitchen/fridge_open"))
    ys, xs = np.mgrid[:opened.shape[0], :opened.shape[1]]  # bóng đổ còn sót của nền cũ
    opened[(xs > 58) & (xs < 131) & (ys > 232 - (xs - 56) / 2)] = 0
    opened[(xs >= 131) & (ys > 201 + (xs - 130) * 0.22)] = 0
    save("kitchen/fridge_open", shrink(despeckle(fridge_top(Image.fromarray(opened), (56, 36), 52, 72, False)), 0.62))


if __name__ == "__main__":
    main()
