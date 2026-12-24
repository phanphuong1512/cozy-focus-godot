# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy", "resvg-py==0.6.0"]
# ///
"""Dựng logo và icon từ tranh góc bàn học (tools/icon_art/ban_hoc.svg, bản cỡ nhỏ ban_hoc_nho.svg).

    uv run tools/build_icon.py

Muốn đổi hình thì sửa hai file .svg (mở được bằng Inkscape, Illustrator, Figma) rồi chạy lại.
"""
import io
from pathlib import Path

import numpy as np
import resvg_py
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "tools/icon_art"
N = 1024
CREAM = "#f6e6c8"


def render(name: str, view: tuple = (0, 0, 512, 512), scale: float = 2) -> Image.Image:
    svg = (ART / name).read_text()
    w, h = round(view[2] * scale), round(view[3] * scale)
    svg = svg.replace('width="512" height="512" viewBox="0 0 512 512"', f'width="{w}" height="{h}" viewBox="{" ".join(map(str, view))}"', 1)
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg)))).convert("RGB")


def paper(name: str, view: tuple = (0, 0, 512, 512), scale: float = 2) -> Image.Image:
    """Mép cắt tay hơi run và hạt mực in, tính bằng đơn vị của tranh nên cỡ nào cũng giống nhau."""
    k, pad, rng = 2, 16, np.random.default_rng(4)
    x, y, w, h = view
    im = np.asarray(render(name, (x - pad, y - pad, w + 2 * pad, h + 2 * pad), scale * k)).astype(np.float32)
    H, W = im.shape[:2]

    def noise(step: float) -> np.ndarray:
        g = rng.normal(size=(int(H / step / scale / k) + 2, int(W / step / scale / k) + 2)).astype(np.float32)
        return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC))

    dx, dy = ((noise(38) * 1.7 + noise(13) * 0.5) * scale * k for _ in range(2))
    yy, xx = np.mgrid[0:H, 0:W]
    im = im[np.clip(yy + dy, 0, H - 1).astype(int), np.clip(xx + dx, 0, W - 1).astype(int)]
    c = round(pad * scale * k)
    out = Image.fromarray(im[c:H - c, c:W - c].astype(np.uint8)).resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    a = np.asarray(out).astype(np.float32)
    speck = np.asarray(Image.fromarray((rng.random((round(h * 1.4), round(w * 1.4))) > 0.86).astype(np.float32)).resize(out.size, Image.BICUBIC)).clip(0, 1)
    return Image.fromarray((a + (np.array((246, 230, 200)) - a) * speck[..., None] * 0.16).astype(np.uint8))


def tile(art: Image.Image, margin: int, border: int) -> Image.Image:
    """Bo góc, viền kem để nổi trên nền tối lẫn nền sáng."""
    out = Image.new("RGBA", (N, N))
    d, r = ImageDraw.Draw(out), 210
    d.rounded_rectangle((margin, margin, N - margin, N - margin), r, fill=CREAM)
    m = margin + border
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rounded_rectangle((m, m, N - m, N - m), r - border, fill=255)
    side = N - 2 * m + 1
    layer = Image.new("RGB", (N, N))
    layer.paste(art.resize((side, side), Image.LANCZOS), (m, m))
    out.paste(layer, mask=mask)
    return out


def main() -> None:
    icon = tile(paper("ban_hoc.svg"), 40, 22)
    small = tile(render("ban_hoc_nho.svg"), 0, 0)
    icon.resize((512, 512), Image.LANCZOS).save(ROOT / "icon.png")
    big, tiny = (256, 128, 64), (48, 32, 24, 16)
    ims = [icon.resize((s, s), Image.LANCZOS) for s in big] + [small.resize((s, s), Image.LANCZOS) for s in tiny]
    ims[0].save(ROOT / "icon.ico", sizes=[(s, s) for s in big + tiny], append_images=ims[1:])


if __name__ == "__main__":
    main()
