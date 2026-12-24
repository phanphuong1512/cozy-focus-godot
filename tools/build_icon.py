# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Dựng logo và icon từ tranh ô cửa gác mái (tools/icon_art/gac_mai.png).

    uv run tools/build_icon.py

icon.png, icon.ico cắt sát cửa sổ để thu nhỏ vẫn rõ; sprites/menu/logo.png thấy cả mái nhà, dùng ở chỗ hiện lớn.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
ART = Image.open(ROOT / "tools/icon_art/gac_mai.png").convert("RGB")
N = 1024
CENTER = (587, 455)  # tâm ô cửa trong tranh


def tile(box: tuple, light: float, border: int) -> Image.Image:
    art = ImageEnhance.Brightness(ART.crop(box).resize((N, N), Image.LANCZOS)).enhance(light)
    frame = (40, 40, N - 40, N - 40)
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rounded_rectangle(frame, 200, fill=255)
    out = Image.new("RGBA", (N, N))
    out.paste(art, mask=mask)
    ImageDraw.Draw(out).rounded_rectangle(frame, 200, outline="#f4c274", width=border)
    return out


def around(r: int) -> tuple:
    return (CENTER[0] - r, CENTER[1] - r, CENTER[0] + r, CENTER[1] + r)


def main() -> None:
    icon = tile(around(300), 1.25, 34)
    small = tile(around(235), 1.6, 60)
    icon.resize((512, 512), Image.LANCZOS).save(ROOT / "icon.png")
    big, tiny = (256, 128, 64), (48, 32, 24, 16)
    ims = [icon.resize((s, s), Image.LANCZOS) for s in big] + [small.resize((s, s), Image.LANCZOS) for s in tiny]
    ims[0].save(ROOT / "icon.ico", sizes=[(s, s) for s in big + tiny], append_images=ims[1:])
    tile((130, 0, 1024, 894), 1.1, 24).resize((512, 512), Image.LANCZOS).save(ROOT / "sprites/menu/logo.png")


if __name__ == "__main__":
    main()
