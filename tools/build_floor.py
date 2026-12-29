# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Vẽ sàn gỗ, gạch men và thảm vào sprites/tiles/: uv run tools/build_floor.py

Cùng cỡ pixel với đồ nội thất (xem build_furniture.py). Mỗi ảnh là một bảng N×N ô:
- wood, tiles: hoa văn liền mạch qua N ô, game lấy ô (gx % N, gy % N).
- rug: ô thứ `mask` có viền ở những cạnh không giáp thảm (1: gx-1, 2: gy-1, 4: gx+1, 8: gy+1).
Mỗi ô vẽ lố ra 1 pixel để không hở khe khi phóng to thu nhỏ.
"""
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "sprites/tiles"
UP, TILE, N = 4, 48, 4
W, H = 2 * TILE + 4, TILE + 4  # khớp FLOOR_CELL trong isometric_room.gd
SPAN = TILE * N


def hexc(s, k=1.0):
    return tuple(min(255, round(int(s[i:i + 2], 16) * k)) for i in (1, 3, 5)) + (255,)


def cell(color, bleed=lambda a, b: True):
    """Vẽ một ô; `color(a, b)` nhận tọa độ pixel trong ô, dọc theo gx và gy."""
    img = Image.new("RGBA", (W, H))
    for y in range(H):
        for x in range(W):
            u, v = x + 0.5 - W / 2, y + 0.5 - 2
            a, b = v + u / 2, v - u / 2
            near = -1 <= a < TILE + 1 and -1 <= b < TILE + 1
            inside = 0 <= a < TILE and 0 <= b < TILE
            c = color(a, b)
            # pixel trong suốt vẫn giữ màu, nếu không mép ô bị viền đen khi lọc tuyến tính
            img.putpixel((x, y), c if inside or (near and bleed(a, b)) else c[:3] + (0,))
    return img


def sheet(name, make):
    out = Image.new("RGBA", (W * N, H * N))
    for j in range(N):
        for i in range(N):
            out.paste(make(i, j), (i * W, j * H))
    out.resize((out.width * UP, out.height * UP), Image.NEAREST).save(OUT / f"{name}.png", optimize=True)


# --- sàn gỗ: ván dài chạy dọc theo gx, mối nối so le ------------------------

PLANK, LONG = 12, 96
rnd = random.Random(7)
ROWS = SPAN // PLANK
shift = [(r * 37 + rnd.randrange(12)) % LONG for r in range(ROWS)]
tone = {(r, k): rnd.choice([0.955, 0.98, 1.0, 1.0, 1.02, 1.045]) for r in range(ROWS) for k in range(SPAN // LONG)}
grain = {}
for key in tone:
    grain[key] = [(rnd.randrange(3, 10), rnd.randrange(4, 60), rnd.randrange(14, 34)) for _ in range(3)]


def wood(a, b):
    a, b = a % SPAN, b % SPAN
    r = int(b // PLANK)
    along = (a + shift[r]) % SPAN
    k, p, q = int(along // LONG), along % LONG, b % PLANK
    base = tone[r, k]
    if q < 1:
        return hexc("#a87444")
    if p < 1:
        return hexc("#a06c3e")
    if q < 2:
        return hexc("#d3a26c", base)
    if any(row <= q < row + 1 and s <= p < s + n for row, s, n in grain[r, k]):
        return hexc("#bd8a56", base)
    return hexc("#c8955f", base)


# --- gạch men ----------------------------------------------------------------

stone = [[rnd.choice([0.975, 0.99, 1.0, 1.01]) for _ in range(2 * N)] for _ in range(2 * N)]


def tiles(a, b):
    a, b = a % SPAN, b % SPAN
    p, q = a % 24, b % 24
    if p < 1 or q < 1:
        return hexc("#bfae98")
    k = stone[int(b // 24)][int(a // 24)]
    return hexc("#efe5d5" if p < 2 or q < 2 else "#e2d6c3", k)


# --- văn phòng: bê tông mài khe rộng, thảm tấm xếp xen kẽ ---------------------

specks = {(rnd.randrange(SPAN), rnd.randrange(SPAN)): rnd.choice([0.95, 0.97, 1.03]) for _ in range(900)}


def concrete(a, b):
    a, b = a % SPAN, b % SPAN
    if a % 96 < 1 or b % 96 < 1:
        return hexc("#a9a8a6")
    k = 1.03 if a % 96 < 2 or b % 96 < 2 else 1.0
    return hexc("#cfcdc9", k * specks.get((int(a) // 2 * 2, int(b)), 1.0))


def carpet(a, b):
    a, b = a % SPAN, b % SPAN
    turn = (int(a // 24) + int(b // 24)) % 2
    rib = int((a if turn else b) // 2) % 2
    return hexc("#8d93a6" if rib else "#868ca0", 1.0 if turn else 0.955)


# --- thảm --------------------------------------------------------------------

RED = ("#5f2f24", "#8f4a37", "#e6cba0", "#c98a63", "#a95c43", "#a35740")
TEAL = ("#22384a", "#2f5266", "#e8d9b4", "#6fa8a6", "#3f7480", "#3b6e7a")


def rug(mask, palette=RED):
    line, band, trim, motif, even, odd = palette

    def edge(a, b):
        gaps = [d for bit, d in ((1, a), (2, b), (4, TILE - a), (8, TILE - b)) if mask & bit]
        return min(gaps, default=99)

    def color(a, b):
        d = edge(a, b)
        if d < 3:
            return hexc(line)[:3] + (0,)
        if d < 4:
            return hexc(line)
        if d < 8:
            return hexc(band)
        if d < 10:
            return hexc(trim)
        if d < 12:
            return hexc(band)
        m = max(abs(a - TILE / 2), abs(b - TILE / 2))
        if 5 <= m < 6 or m < 2:
            return hexc(motif)
        return hexc(even if int(b // 2) % 2 else odd)

    return cell(color, lambda a, b: edge(a, b) >= 3)


sheet("wood", lambda i, j: cell(lambda a, b: wood(a + i * TILE, b + j * TILE)))
sheet("tiles", lambda i, j: cell(lambda a, b: tiles(a + i * TILE, b + j * TILE)))
sheet("rug", lambda i, j: rug(j * N + i))
sheet("rug_office", lambda i, j: rug(j * N + i, TEAL))
sheet("concrete", lambda i, j: cell(lambda a, b: concrete(a + i * TILE, b + j * TILE)))
sheet("carpet", lambda i, j: cell(lambda a, b: carpet(a + i * TILE, b + j * TILE)))
