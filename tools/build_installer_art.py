# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Vẽ ảnh cho bộ cài: cạnh trái bộ cài Windows (tranh gác mái) và nền cửa sổ .dmg của macOS (ảnh menu).

    uv run tools/build_installer_art.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
room = Image.open(ROOT / "sprites/menu/menu_sunset.webp").convert("RGB")


def windows_side() -> None:
    attic = Image.open(ROOT / "tools/icon_art/gac_mai.png").convert("RGB")
    attic.crop((320, 0, 320 + 535, 1024)).resize((164, 314), Image.LANCZOS).save(ROOT / ".github/windows/side.bmp")


def font(size: int, weight: int) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(ROOT / "fonts/Nunito.ttf"), size)
    f.set_variation_by_axes([weight])
    return f


def dmg_background() -> None:
    """Cỡ 640×400 và bản nét gấp đôi. Vị trí hai ô phải khớp `icon_locations` trong dmg_settings.py."""
    k = 2
    im = room.crop((860, 0, 860 + 1060, 662)).resize((640 * k, 400 * k), Image.LANCZOS)
    im = Image.blend(im, Image.new("RGB", im.size, (33, 23, 18)), 0.62)
    d = ImageDraw.Draw(im)
    text = lambda y, s, f, c: d.text((320 * k, y * k), s, font=f, fill=c, anchor="mm")
    text(48, "Kéo Gác Sách vào thư mục Applications", font(24 * k, 800), "#fff3dc")
    text(80, "Xong thì mở game từ Applications hoặc Launchpad", font(14 * k, 600), "#e3c9a6")
    # nền trung tính để tên icon đọc được cả khi macOS vẽ chữ đen lẫn chữ trắng
    for x in (170, 470):
        d.rounded_rectangle(((x - 88) * k, 122 * k, (x + 88) * k, 298 * k), 18 * k, fill="#a88560", outline="#d6a24e", width=2 * k)
    d.rectangle((276 * k, 204 * k, 342 * k, 216 * k), fill="#e8953c")
    d.polygon([(338 * k, 188 * k), (366 * k, 210 * k), (338 * k, 232 * k)], fill="#e8953c")
    text(336, "Nếu macOS chặn: vào System Settings, Privacy & Security, bấm Open Anyway", font(13 * k, 600), "#e3c9a6")
    out = ROOT / ".github/macos"
    im.save(out / "background@2x.png", optimize=True)
    im.resize((640, 400), Image.LANCZOS).save(out / "background.png", optimize=True)


windows_side()
dmg_background()
