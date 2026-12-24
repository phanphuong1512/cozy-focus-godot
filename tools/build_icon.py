# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Dựng icon game (icon.png, icon.ico) từ thỏ ôm tim, cùng hình với logo ở màn hình đăng nhập.

    uv run tools/build_icon.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
N = 1024


def main() -> None:
    bunny = Image.open(ROOT / "sprites/character/prop_bunny_heart.png").convert("RGBA")
    bunny = bunny.crop(bunny.getbbox())
    k = int(N * 0.76 / bunny.height)
    bunny = bunny.resize((bunny.width * k, bunny.height * k), Image.NEAREST)

    box = (40, 40, N - 40, N - 40)
    glow = Image.new("RGB", (N, N), "#4a3226")
    ImageDraw.Draw(glow).ellipse((190, 190, N - 190, N - 190), fill="#c9803f")
    glow = glow.filter(ImageFilter.GaussianBlur(110))
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, 200, fill=255)

    icon = Image.new("RGBA", (N, N))
    icon.paste(glow, mask=mask)
    ImageDraw.Draw(icon).rounded_rectangle(box, 200, outline="#f4c274", width=34)
    icon.alpha_composite(bunny, ((N - bunny.width) // 2, (N - bunny.height) // 2))

    icon.resize((512, 512), Image.LANCZOS).save(ROOT / "icon.png")
    sizes = [16, 24, 32, 48, 64, 128, 256]
    icon.save(ROOT / "icon.ico", sizes=[(s, s) for s in sizes])


if __name__ == "__main__":
    main()
