# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Vẽ mặt đĩa và ảnh bìa của từng đĩa nhạc vào sprites/music/: uv run tools/build_discs.py

Mỗi đĩa là một cảnh pixel 240×60; mặt đĩa cắt từ giữa cảnh. Tên file theo `id` trong GameData.ALBUMS.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "sprites/music"
W, H, ZOOM, DISC = 240, 60, 4, 60


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def sky(*stops):
    """Nền chuyển màu theo dải, có ô bàn cờ ở chỗ giáp nhau."""
    img = Image.new("RGB", (W, H))
    n = len(stops)
    for y in range(H):
        for x in range(W):
            t = y / H * n + (0.25 if (x + y) % 2 else -0.25)
            img.putpixel((x, y), rgb(stops[max(0, min(n - 1, int(t)))]))
    return img


def cloud(d, x, y, s, light, dark):
    for dx, dy, r in ((-9, 2, 5), (-3, -1, 7), (5, 0, 6), (11, 3, 4)):
        d.ellipse((x + (dx - r) * s, y + (dy - r) * s, x + (dx + r) * s, y + (dy + r) * s), fill=light)
    d.rectangle((x - 13 * s, y + 4 * s, x + 14 * s, y + 7 * s), fill=dark)


def lofi(rnd):
    """Quán quen: cửa sổ đêm, tách cà phê bốc khói, đèn treo."""
    img = sky("#3a2420", "#43291f", "#4b2f22", "#4b2f22")
    d = ImageDraw.Draw(img)
    for x0 in (8, 62, 134, 188):
        d.rectangle((x0, 4, x0 + 42, 36), fill="#22304d")
        for _ in range(9):
            d.point((x0 + rnd.randrange(2, 40), rnd.randrange(6, 24)), fill="#f6e3b0")
        for i in range(6):
            h = rnd.randrange(5, 15)
            d.rectangle((x0 + 1 + i * 7, 36 - h, x0 + 6 + i * 7, 36), fill="#161f38")
            d.point((x0 + 3 + i * 7, 38 - h), fill="#f4b860")
        d.rectangle((x0, 4, x0 + 42, 36), outline="#7a4d33", width=2)
        d.line((x0 + 21, 4, x0 + 21, 36), fill="#7a4d33", width=2)
    d.rectangle((0, 46, W, H), fill="#8f5a38"), d.rectangle((0, 46, W, 47), fill="#c98a55")
    for x in (34, 206):
        d.line((x, 0, x, 8), fill="#1d1210")
        d.polygon([(x - 7, 14), (x + 7, 14), (x + 3, 8), (x - 3, 8)], fill="#e8a24a")
        d.rectangle((x - 3, 15, x + 3, 16), fill="#fff0bd")
    d.rectangle((108, 32, 131, 48), fill="#f1e3cc"), d.rectangle((108, 32, 111, 48), fill="#fffaf0"), d.rectangle((128, 32, 131, 48), fill="#cfb596")
    d.rectangle((110, 32, 129, 34), fill="#5a3323")
    d.arc((127, 35, 137, 44), -90, 90, fill="#cfb596", width=2)
    d.rectangle((102, 49, 138, 51), fill="#e0cdb0")
    for x, k in ((114, 0), (120, 2), (126, 4)):
        for y in range(12, 30):
            d.point((x + round(math.sin((y + k) / 3) * 2), y), fill="#cdb9a8")
    return img


def rain(rnd):
    """Phố mưa: ô đỏ dưới đèn đường, mặt đường loáng nước."""
    img = sky("#1f2c44", "#26364f", "#2f435c", "#374e66")
    d = ImageDraw.Draw(img)
    for i in range(16):
        h = rnd.randrange(14, 34)
        d.rectangle((i * 15, 46 - h, i * 15 + 13, 46), fill=("#1a2539", "#202e46")[i % 2])
        for _ in range(4):
            d.rectangle((x := i * 15 + rnd.choice((2, 6, 10)), y := 48 - h + rnd.randrange(0, max(1, h - 6)), x + 1, y + 2), fill=rnd.choice(("#e9b765", "#5f7c96", "#5f7c96")))
    d.rectangle((0, 46, W, H), fill="#2a3b50")
    for x in (70, 170):
        d.rectangle((x, 12, x + 1, 46), fill="#0f1726"), d.rectangle((x - 3, 9, x + 4, 13), fill="#ffe3a0")
        for y in range(47, 60, 2):
            d.line((x - 4 + y % 3, y, x + 5 - y % 3, y), fill="#b99a62")
    d.pieslice((104, 14, 136, 42), 180, 360, fill="#d95a4a")
    d.pieslice((114, 14, 126, 42), 180, 360, fill="#ef7c66")
    d.line((120, 28, 120, 38), fill="#e9dcc4"), d.rectangle((115, 34, 124, 47), fill="#3d3550"), d.ellipse((115, 27, 124, 36), fill="#f0c9a8")
    d.pieslice((114, 26, 125, 36), 180, 360, fill="#5b3a2c")
    d.rectangle((116, 47, 118, 51), fill="#1a2133"), d.rectangle((121, 47, 123, 51), fill="#1a2133")
    for _ in range(230):
        x, y = rnd.randrange(W), rnd.randrange(H)
        d.line((x, y, x - 1, y + 3), fill="#7f9db6")
    return img


def cloud_art(rnd):
    """Trên mây: trăng lưỡi liềm, biển mây hồng, khinh khí cầu."""
    img = sky("#5a5f9c", "#7a74b0", "#a789bd", "#d3a1bd", "#f0bfb5")
    d = ImageDraw.Draw(img)
    for _ in range(40):
        d.point((rnd.randrange(W), rnd.randrange(26)), fill="#f7e9f2")
    moon = Image.new("L", (W, H))
    ImageDraw.Draw(moon).ellipse((168, 5, 188, 25), fill=255), ImageDraw.Draw(moon).ellipse((174, 3, 194, 23), fill=0)
    img.paste("#fff2cf", (0, 0, W, H), moon)
    for x, y, s in ((20, 38, 1.4), (70, 46, 1.2), (160, 44, 1.5), (214, 36, 1.3), (118, 54, 1.7), (40, 58, 1.8), (190, 58, 1.8)):
        cloud(d, x, y, s, "#fbe3e4" if y < 50 else "#fff4ef", "#e3b9c8" if y < 50 else "#f2d3d3")
    d.ellipse((108, 8, 132, 32), fill="#e9785f")
    for x in (112, 124):
        d.ellipse((x, 8, x + 5, 32), fill="#ffd18a")
    d.polygon([(111, 27), (129, 27), (124, 35), (116, 35)], fill="#c95c4c")
    d.line((116, 35, 117, 39), fill="#5d3b33"), d.line((124, 35, 123, 39), fill="#5d3b33"), d.rectangle((116, 39, 124, 44), fill="#8a5a3c")
    return img


def city(rnd):
    """Đèn thành phố: mặt trời lặn sau các tòa nhà, tàu trên cao."""
    img = sky("#3b2358", "#6c2f6c", "#a93f6d", "#df6a5b", "#f5a25a")
    d = ImageDraw.Draw(img)
    d.ellipse((98, 12, 142, 56), fill="#ffd97a")
    for y in (34, 39, 44, 48):
        d.rectangle((96, y, 144, y + (y - 30) // 6), fill="#df6a5b")
    for layer, (col, lo, hi) in enumerate((("#5b2a62", 14, 32), ("#2b1a44", 6, 22))):
        x = -3
        while x < W:
            w = rnd.randrange(9, 17)
            h = rnd.randrange(lo, hi) if abs(x + w / 2 - 120) > 26 else rnd.randrange(5, 12)
            d.rectangle((x, 50 - h, x + w - 1, 50), fill=col)
            for yy in range(53 - h, 49, 3):
                for xx in range(x + 2, x + w - 2, 3):
                    if rnd.random() < 0.4:
                        d.point((xx, yy), fill=("#f58f6c", "#ffe08a")[layer])
            x += w + layer
    d.rectangle((0, 50, W, 52), fill="#160f2b"), d.rectangle((0, 53, W, H), fill="#22163a")
    for x in range(6, W, 24):
        d.rectangle((x, 53, x + 3, H), fill="#160f2b")
    d.rectangle((84, 43, 158, 50), fill="#46d2c8"), d.rectangle((84, 48, 158, 50), fill="#2a8f96")
    for x in range(88, 156, 9):
        d.rectangle((x, 44, x + 5, 46), fill="#fff3c0")
    return img


def disc(art):
    """Cắt giữa cảnh thành hình tròn, thêm rãnh, vòng giữa và lỗ. Vẽ ở cỡ to để khi xoay vẫn mịn."""
    n = DISC * ZOOM
    big = art.crop(((W - DISC) // 2, 0, (W + DISC) // 2, DISC)).resize((n, n), Image.NEAREST).convert("RGBA")
    d = ImageDraw.Draw(big, "RGBA")
    c = n / 2
    ring = lambda r, **kw: d.ellipse((c - r, c - r, c + r, c + r), **kw)
    for r in range(60, int(c) - 6, 12):
        shadow = Image.new("RGBA", (n, n))
        ImageDraw.Draw(shadow).ellipse((c - r, c - r, c + r, c + r), outline=(20, 12, 9, 34), width=2)
        big.alpha_composite(shadow)
    ring(c - 1, outline=(20, 12, 9, 255), width=5)
    ring(c - 6, outline=(255, 243, 220, 255), width=3)
    ring(30, fill=(20, 12, 9, 255)), ring(27, fill=(232, 214, 186, 255)), ring(20, fill=(190, 160, 126, 255)), ring(10, fill=(20, 12, 9, 255))
    mask = Image.new("L", (n * 4, n * 4))
    ImageDraw.Draw(mask).ellipse((4, 4, n * 4 - 5, n * 4 - 5), fill=255)
    big.putalpha(mask.resize((n, n), Image.LANCZOS))
    return big


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in {"lofi": lofi, "rain": rain, "cloud": cloud_art, "city": city}.items():
        art = make(random.Random(name))
        art.resize((W * ZOOM, H * ZOOM), Image.NEAREST).save(OUT / f"{name}_banner.png")
        disc(art).save(OUT / f"{name}_disc.png")
