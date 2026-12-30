# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "resvg-py"]
# ///
"""Ghép icon nút bấm vào sprites/ui/icons.png: uv run tools/build_icons.py

Nguồn: Pixel Icon Library (HackerNoon) và Pixelarticons (Gerrit Halfmann), đều giấy phép MIT.
Mỗi ô 24×24. Icon trắng được PixelIcons tô màu lúc chạy; icon trong COLOR đã tô sẵn, có viền.
Thứ tự ô trong ảnh được ghi vào sprites/ui/icons.json.
"""
import io, json, tarfile, urllib.request
from pathlib import Path

import resvg_py
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "sprites/ui"
CELL, COLS = 24, 10
NPM = "https://registry.npmjs.org/"
HN = NPM + "@hackernoon/pixel-icon-library/-/pixel-icon-library-1.1.0.tgz"
PA = NPM + "pixelarticons/-/pixelarticons-2.4.2.tgz"

HN_ICONS = {
    "home": "home", "door": "door-closed", "users": "users", "copy": "copy", "check": "check", "close": "times",
    "external": "external-link", "moon": "moon", "rain": "cloud-rain", "brush": "paint-brush", "lock": "lock",
    "timer": "clock", "headphones": "headphones", "pin": "thumbtack", "mini": "window-restore", "fullscreen": "expand",
    "minus": "minus", "plus": "plus", "play": "play", "pause": "pause", "reset": "refresh", "checklist": "check-list",
    "trash": "trash-alt", "palette": "themes", "shuffle": "shuffle", "volume_on": "sound-on", "volume_off": "sound-mute",
    "music": "music", "fire": "fire", "chat": "comment-dots", "send": "arrow-right", "download": "download",
    "sparkle": "sparkles", "floor": "grid", "desk": "laptop", "lamp": "lightbulb", "expand": "expand",
    "shrink": "collapse", "scene": "image", "smile": "face-grin", "sun": "sun",
    "left": "angle-left", "right": "angle-right", "up": "angle-up", "down": "angle-down", "user": "user", "trophy": "trophy", "book": "book", "camera": "video-camera",
}
PA_ICONS = {"keyboard": "keyboard-solid", "wind": "wind", "rotate": "flip-horizontal-2", "kitchen": "mug-solid", "wall": "wall"}

# Hai thư viện không có: '#' là nét, mỗi ký tự một ô 2×2 trên lưới 12.
DRAWN = {
    "sofa": [
        "............", "............", "..########..", ".##########.", ".##########.", "##.######.##",
        "###.####.###", "###......###", "############", "############", ".##......##.", "............"],
    "bath": [
        "............", "..###.......", ".##.##......", ".##.........", ".##.........", ".##.........",
        "############", "############", ".##########.", ".##########.", "..########..", "..##....##.."],
    "next": [
        "............", ".#....#.....", ".##...##....", ".###..###...", ".####.####..", ".##########.",
        ".##########.", ".####.####..", ".###..###...", ".##...##....", ".#....#.....", "............"],
    "prev": [
        "............", ".....#....#.", "....##...##.", "...###..###.", "..####.####.", ".##########.",
        ".##########.", "..####.####.", "...###..###.", "....##...##.", ".....#....#.", "............"],
    "repeat_one": [
        "........#...", "........##..", ".##########.", ".#......##..", ".#..##..#...", ".#...#....#.",
        ".....#....#.", "...#.#....#.", "..##.#....#.", ".##########.", "..##........", "...#........"],
    "mixer": [
        ".......##...", "######.##.##", ".......##...", "............", "..##........", "#.##.#######",
        "..##........", "............", "......##....", "#####.##.###", "......##....", "............"],
    "sunset": [
        ".....##.....", ".....##.....", ".#........#.", "..#.####.#..", "...######...", "..########..",
        "..########..", "............", "############", "............", "..########..", "............"],
}
SHAPES = {
    "sit": '<circle cx="12" cy="5" r="4"/><path d="M8 10h8l4 7-2 1-3-4v4H9v-4l-3 4-2-1z"/><rect x="1" y="19" width="22" height="4" rx="2"/>',
    "stand": '<circle cx="12" cy="4" r="3.5"/><path d="M8 9h8l2 2v6h-2v-4h-1v10h-2v-7h-2v7H9V13H8v4H6v-6z"/>',
}
# icon: (nguồn, sáng, chính, tối)
COLOR = {
    "crown": ("crown", "#fde09b", "#e5a039", "#a86419"),
    "sun_color": ("sun", "#fff1b8", "#f6bd4b", "#c67b26"),
    "react_heart": ("heart", "#f59a8c", "#df5248", "#a3322f"),
    "react_star": ("star", "#fff1b8", "#f3b63f", "#bd7424"),
    "react_fire": ("fire", "#ffd36b", "#ee7a35", "#b83f22"),
    "react_coffee": ("pa:coffee-fill", "#fffaf0", "#e9d5ba", "#b08d6a"),
    "react_clap": ("thumbsup", "#ffe3a8", "#f0b45f", "#b87732"),
    "react_zzz": ("star-crescent", "#d4eeff", "#8fc4eb", "#4b7da8"),
}


def tgz(url):
    return tarfile.open(fileobj=io.BytesIO(urllib.request.urlopen(url).read()))


def raster(tar, path):
    return mask_of(tar.extractfile(path).read().decode().split("?>", 1)[-1])


def mask_of(svg):
    img = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, width=CELL, height=CELL)))).convert("RGBA")
    return img.getchannel("A").point(lambda a: 255 if a > 127 else 0)


def drawn(rows):
    m = Image.new("L", (12, 12))
    m.putdata([255 if c == "#" else 0 for r in rows for c in r])
    return m.resize((CELL, CELL), Image.NEAREST)


def white(mask):
    img = Image.new("RGBA", (CELL, CELL), (255, 255, 255, 0))
    img.paste((255, 255, 255, 255), (0, 0), mask)
    return img


def shaded(mask, light, base, dark):
    """Viền tối 1 pixel, sáng ở mép trên, tối ở mép dưới."""
    img = Image.new("RGBA", (CELL, CELL))
    on = lambda x, y: 0 <= x < CELL and 0 <= y < CELL and mask.getpixel((x, y)) > 0
    rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
    for y in range(CELL):
        for x in range(CELL):
            if on(x, y):
                lit = not on(x, y - 1) or not on(x, y - 2) or not on(x - 1, y)
                shade = not on(x, y + 1) or not on(x, y + 2) or not on(x + 1, y)
                img.putpixel((x, y), rgb(dark if shade and not lit else light if lit and not shade else base))
            elif any(on(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                img.putpixel((x, y), rgb("#170f0b"))
    return img


hn, pa = tgz(HN), tgz(PA)
solid = lambda n: raster(hn, f"package/icons/SVG/solid/{n}-solid.svg")
article = lambda n: raster(pa, f"package/svg/{n}.svg")

icons = {k: white(solid(v)) for k, v in HN_ICONS.items()}
icons |= {k: white(article(v)) for k, v in PA_ICONS.items()}
icons |= {k: white(drawn(v)) for k, v in DRAWN.items()}
icons |= {k: white(mask_of(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">{v}</svg>')) for k, v in SHAPES.items()}
for name, badge in {"wall_add": "plus", "wall_del": "minus"}.items():
    m = article("wall").copy()
    m.paste(0, (11, 11, 24, 24))
    sign = [(12, 16, 24, 20)] + ([(16, 12, 20, 24)] if badge == "plus" else [])
    for box in sign:
        m.paste(255, box)
    icons[name] = white(m)
for name, (src, *cols) in COLOR.items():
    if src.startswith("pa:"):
        m = article("coffee")
        m.paste(255, (6, 6, 16, 14))
    else:
        m = solid(src)
    icons[name] = shaded(m, *cols)

sheet = Image.new("RGBA", (COLS * CELL, -(-len(icons) // COLS) * CELL))
for i, img in enumerate(icons.values()):
    sheet.paste(img, (i % COLS * CELL, i // COLS * CELL))
OUT.mkdir(parents=True, exist_ok=True)
sheet.save(OUT / "icons.png")
(OUT / "icons.json").write_text(json.dumps(list(icons)))
print(len(icons), "icon")
