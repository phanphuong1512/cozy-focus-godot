# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Cắt ghép ảnh do tools/stage_shots.gd chụp thành sprites/menu/ và docs/images/.

    uv run tools/build_shots.py <thư mục ảnh chụp>
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = Path(sys.argv[1])
MENU, DOCS = ROOT / "sprites/menu", ROOT / "docs/images"
BG = (49, 33, 14)  # màu nền phòng lúc hoàng hôn


def shot(name: str) -> Image.Image:
    return Image.open(SRC / f"{name}.png").convert("RGB")


def save(im: Image.Image, path: Path) -> None:
    im.save(path, quality=92)


def font(file: str, size: int, weight: int) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(ROOT / "fonts" / file), size)
    f.set_variation_by_axes([weight, 1, 2][:len(f.get_variation_axes())])
    return f


def cover() -> Image.Image:
    w, h = 1920, 820
    im = Image.new("RGB", (w, h), BG)
    im.paste(shot("light_sunset").crop((170, 60, 1880, 1080)), (680, -30))
    flat = Image.new("RGB", (w, h), BG)
    left = Image.new("L", (w, 1))
    for x in range(w):
        left.putpixel((x, 0), 255 if x < 620 else max(0, int(255 * (1 - (x - 620) / 220))))
    im.paste(flat, mask=left.resize((w, h)))
    bottom = Image.new("L", (1, h))
    for y in range(h):
        bottom.putpixel((0, y), max(0, int(200 * (y - 660) / 160)))
    im.paste(flat, mask=bottom.resize((w, h)))
    icon = Image.open(ROOT / "icon.png").resize((132, 132), Image.LANCZOS)
    im.paste(icon, (90, 150), icon)
    d = ImageDraw.Draw(im)
    d.text((92, 272), "Cozy", font=font("Handjet.ttf", 142, 800), fill="#fff3dc")
    d.text((92, 384), "Focus Room", font=font("Handjet.ttf", 142, 800), fill="#fff3dc")
    d.text((96, 540), "Phòng học lo-fi, có bạn ngồi cùng.", font=font("Nunito.ttf", 36, 600), fill="#e3c9a6")
    return im


def light() -> Image.Image:
    im = Image.new("RGB", (1920, 640))
    for i, m in enumerate(("day", "sunset", "night")):
        im.paste(shot(f"light_{m}").crop((520, 150, 1160, 790)), (i * 640, 0))
    return im


def cast() -> Image.Image:
    im = Image.new("RGB", (1920, 400), BG)
    d = ImageDraw.Draw(im)
    for i, name in enumerate("Minh Khoa Leo Linh Vy Miu Kaito Bách Sora Na Hân An".split()):
        a = Image.open(ROOT / f"sprites/characters/c{i + 1}/idle_se.png").convert("RGBA")
        a = a.crop(a.getbbox())
        a = a.resize((a.width * 270 // a.height, 270), Image.LANCZOS)
        x = 80 + i * 160
        im.paste(a, (x - a.width // 2, 40), a)
        d.text((x, 350), name, font=font("Handjet.ttf", 42, 700), fill="#fde09b", anchor="mm")
    return im


for m in ("day", "sunset", "night"):
    save(shot(f"menu_{m}"), MENU / f"menu_{m}.webp")
save(shot("card_shared").crop((150, 40, 1110, 520)), MENU / "card_shared.webp")
save(shot("card_personal").crop((130, 0, 930, 440)), MENU / "card_personal.webp")
save(cover(), DOCS / "cover.webp")
save(light(), DOCS / "light.webp")
save(cast(), DOCS / "cast.webp")
for n in ("focus", "chat", "build", "avatar", "mini"):
    save(shot(f"shot_{n}"), DOCS / f"{n}.webp")
