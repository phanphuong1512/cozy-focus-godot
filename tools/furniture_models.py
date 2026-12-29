"""Đồ nội thất dựng bằng khối 3D (tools/iso3d.py): ghế, bàn có tranh cũ sai tỉ lệ hoặc sai góc, và đồ văn phòng.

Cỡ người: ống chân của nhân vật dài 14 pixel, từ mặt ngồi tới cằm 21, từ mặt ngồi tới bàn tay 16. Vì vậy mặt ghế
cao SEAT, mặt bàn cao DESK, lưng ghế không quá cằm. Ghế quay mặt về +a (se); `spin` xoay sang hướng khác.
"""
import numpy as np
from PIL import Image, ImageDraw

from iso3d import TILE, Model, cloth, grain

SEAT, DESK = 18, 32
WALNUT, OAK, GREEN = (118, 70, 42), (190, 144, 96), (46, 86, 54)
DARK, STEEL, WHITE = (52, 54, 64), (150, 156, 168), (226, 226, 222)
CORAL, TEAL, NAVY, SUN = (222, 112, 86), (66, 142, 140), (62, 78, 120), (236, 178, 74)


def study_chair():
    m, w = Model(), grain("z", 0.05)
    lo, hi = 14.5, 33.5
    for b in (lo, hi):
        m.rod((hi, b, 1.3), (hi - 1, b, SEAT - 4), 1.4, WALNUT)
        m.rod((lo - 1.5, b, 1.3), (lo, b, SEAT - 4), 1.4, WALNUT)
        m.rod((lo, b, SEAT - 4), (lo - 3, b, SEAT + 17), 1.4, WALNUT, front=True)
        m.rod((lo, b, 7), (hi, b, 7), 0.9, WALNUT)
    m.rod((24, lo, 7), (24, hi, 7), 0.9, WALNUT)
    m.box(12.5, 12.5, SEAT - 5, 23, 23, 3, WALNUT, tex=w)
    m.box(12.5, 12.5, SEAT - 3, 23, 23, 4, GREEN, r=1.8, tex=cloth())
    m.box(9.8, 12, SEAT + 9, 2.8, 24, 9, WALNUT, r=1.2, tex=grain("b", 0.05), front=True)
    return m


def office_chair(near, back=True):
    """`near`: tay vịn gần mắt sau khi xoay, 0 (b nhỏ) hay 1 (b lớn). `back`: lưng ghế quay về phía mắt."""
    m = Model()
    for k in range(5):
        t = k * 2 * np.pi / 5 + 0.3
        x, y = 24 + 12 * np.cos(t), 24 + 12 * np.sin(t)
        m.rod((24, 24, 5), (x, y, 3.6), 1.4, DARK)
        m.ball(x, y, 1.9, 1.9, 1.9, 1.9, (36, 36, 44))
    m.cyl(24, 24, 4, 1.8, SEAT - 7, STEEL)
    m.box(14, 13, SEAT - 4.5, 21, 22, 5, (74, 78, 92), r=2.2, tex=cloth())
    m.rod((14, 24, SEAT - 3), (10, 24, SEAT + 6), 1.6, DARK, front=back)
    m.box(9, 13.5, SEAT + 3, 3.6, 21, 18, (66, 70, 84), r=1.7, tex=cloth(0.05), front=back)
    m.box(8.3, 22, SEAT + 4, 1.4, 4, 15, DARK, front=back)
    for i, b in enumerate((11.5, 36.5)):
        m.rod((20, b, SEAT - 2), (20, b, SEAT + 7), 1.1, DARK, front=i == near)
        m.box(14, b - 1.6, SEAT + 7, 13, 3.2, 2, DARK, r=0.9, front=i == near)
    return m


def booth():
    """Bàn có vách ba phía; người ngồi ở ô bên cạnh, quay mặt vào."""
    m, felt = Model(), cloth(0.03)
    m.box(3, 3, 8, 3, 42, 56, GREEN, tex=felt).box(2.5, 2.5, 64, 4, 43, 2.5, WALNUT, tex=grain("b"))
    m.box(3, 3, 8, 42, 3, 56, GREEN, tex=felt).box(2.5, 2.5, 64, 43, 4, 2.5, WALNUT, tex=grain("a"))
    low = DESK + 5  # vách phía mắt nhìn thấp hơn để không che mặt bàn
    m.box(42, 3, 8, 3, 42, low - 8, GREEN, tex=felt).box(41.5, 2.5, low, 4, 43, 2.5, WALNUT, tex=grain("b"))
    for a, b in ((4, 4), (43.5, 4), (4, 43.5), (43.5, 43.5)):
        m.box(a - 1.5, b - 1.5, 0, 3, 3, 9, WALNUT)
    m.box(6, 6, DESK - 3, 36, 38, 3, OAK, tex=grain("a", 0.05)).box(6, 42, DESK - 9, 36, 2, 6, WALNUT, tex=grain("a"))
    m.box(17, 43.6, DESK - 6.6, 10, 1, 1.2, SUN)
    for i, (c, h) in enumerate(((CORAL, 11), (TEAL, 12.5), (SUN, 10), (NAVY, 12))):
        m.box(8 + i * 3, 8, DESK, 2.6, 8, h, c)
    m.cyl(30, 13, DESK, 3.6, 1.4, SUN).rod((30, 13, DESK + 1), (30, 13, DESK + 14), 0.8, SUN)
    m.cyl(30, 13, DESK + 12, 5.4, 6, (250, 226, 160), top=3.2, glow=True)
    return m


def two_seat_desk():
    m = Model()
    for b in (6, 86):
        for a in (6, 39):
            m.box(a, b, 0, 3, 3, DESK - 3, DARK)
        m.box(8, b + 0.5, 6, 32, 2, 2, DARK)
    m.box(5.5, 8, DESK - 7, 2, 80, 4, DARK)
    return m.box(3, 2, DESK - 3, 42, 92, 3, (150, 98, 60), r=0.4, tex=grain("b", 0.06))


def office_desk():
    m = Model()
    for b in (5, 88):
        for a in (6, 39):
            m.box(a, b, 0, 3, 3, DESK - 3, WHITE)
        m.box(6, b, 0, 36, 3, 2, WHITE)
    m.box(12, 66, 4, 27, 20, DESK - 8, WHITE, r=0.5)
    for z in (6, 13.5, 21):
        m.box(38.6, 67.5, z, 1, 17, 6.4, (206, 208, 208)).box(39.4, 74, z + 3, 1, 4, 1, DARK)
    m.box(3, 2, DESK - 3, 42, 92, 3, OAK, r=0.4, tex=grain("b", 0.045))
    return m.box(3.2, 4, DESK, 1.8, 88, 12, TEAL, r=0.6, tex=cloth())


def meeting_table():
    """2 × 3 ô."""
    m = Model()
    for b in (30, 114):
        m.cyl(48, b, 0, 15, 2, DARK, r=0.8).cyl(48, b, 1, 4, DESK - 4, DARK)
    m.box(12, 8, DESK - 3, 72, 128, 3, OAK, r=0.8, tex=grain("b", 0.045))
    m.box(44, 40, DESK, 8, 64, 0.5, DARK).cyl(48, 72, DESK, 5, 2, DARK, r=0.8).cyl(48, 72, DESK + 2, 1, 0.5, (110, 230, 160), glow=True)
    return m


def round_table():
    m = Model()
    for k in range(4):
        t = k * np.pi / 2
        m.rod((24 + 14 * np.cos(t), 24 + 14 * np.sin(t), 1.6), (24 + 11 * np.cos(t), 24 + 11 * np.sin(t), 22), 1.7, WALNUT)
    m.cyl(24, 24, 20, 14, 3, (104, 60, 36)).cyl(24, 24, 23, 21, 3, (136, 82, 50), r=0.8, tex=grain("a", 0.05))
    m.box(13, 17, 26, 9, 13, 1, (238, 228, 206)).box(22, 17, 26, 9, 13, 1, (226, 214, 190)).box(21.6, 17, 26, 0.8, 13, 1.4, (150, 120, 90))
    return m.cyl(33, 34, 26, 3.6, 0.8, WHITE).cyl(33, 34, 26.6, 1.9, 3.2, WHITE, top=2.4).cyl(33, 34, 29.7, 1.8, 0.3, (110, 66, 40))


def glass_table(high):
    m, z = Model(), 27 if high else 16
    for k in range(4):
        t = k * np.pi / 2
        m.rod((24 + 16 * np.cos(t), 24 + 16 * np.sin(t), 1.5), (24 + 13 * np.cos(t), 24 + 13 * np.sin(t), z), 1.5, OAK)
    if high:
        m.cyl(24, 24, 8, 14, 1.6, OAK, tex=grain("a", 0.05))
    return m


def glass_top(high):
    shine = lambda a, b, z: 1 + 0.16 * ((np.abs((a - b) + (a + b) * 0.35 - 14) % 40) < 5)
    return Model().cyl(24, 24, 27 if high else 16, 21, 2, (142, 188, 196), r=0.6, tex=shine)


def metal_shelf():
    m = Model()
    for z in (3, 18, 33):
        m.box(8, 5, z, 30, 38, 1.8, (112, 118, 134))
    for a in (8, 36):
        for b in (5, 41):
            m.box(a, b, 0, 2, 2, 36, DARK)
    m.box(12, 9, 4.8, 20, 14, 8, OAK, r=0.6).box(12, 26, 4.8, 20, 13, 6, (92, 72, 60), r=0.6)
    for i, c in enumerate((CORAL, SUN, TEAL)):
        m.cyl(18 + i * 7, 12 + i * 3, 19.8, 3, 6, c, r=0.6).cyl(18 + i * 7, 12 + i * 3, 25.8, 2.2, 1.4, WHITE)
    m.box(14, 25, 19.8, 16, 14, 7, TEAL, r=1)
    return m


def monitors(pair=True):
    """Đặt dọc theo cạnh bàn (b), màn hình quay về +a."""
    m, span = Model(), 32 if pair else 0
    m.box(20, 18 if not pair else 17, 0, 8, 13 if not pair else 15, 1.2, DARK, r=0.5).box(21.5, 23, 1, 2, 3, 9, DARK)
    for b in ((-8, 25) if pair else (9,)):
        m.box(23, b, 7, 1.6, 31, 18, DARK, r=0.4)
        rows = lambda a, y, z, o=b: _code(y - o - 1.5, z - 8)
        m.box(24.6, b + 1.5, 8.5, 0.4, 28, 15, (30, 40, 58), tex=rows, glow=True)
    return m


def _code(u, v):
    """Màn hình có mấy dòng lệnh."""
    line, col = np.floor(v / 2.2).astype(int), np.asarray(u)
    size, start = (line * 7 + 5) % 13 + 6, (line * 3) % 4 * 2 + 2
    on = (v % 2.2 < 1.1) & (28 - col > start) & (28 - col < start + size)
    ink = np.array([(120, 220, 190), (250, 190, 110), (150, 180, 250), (236, 140, 150)], float)[line % 4]
    return np.where(on[:, None], ink, np.array([(34, 44, 66)], float))


def beanbag():
    m = Model()
    return m.ball(24, 24, 8, 18, 18, 9.5, CORAL, tex=cloth()).ball(16, 24, 15, 10, 15, 13, (232, 126, 98), tex=cloth())


def ping_pong():
    """2 × 3 ô."""
    m, z = Model(), 27
    for b in (28, 112):
        for a in (24, 70):
            m.box(a, b, 0, 2.6, 2.6, z - 3, DARK)
        m.box(24, b + 0.5, 5, 46, 1.6, 1.6, DARK)
    line = lambda a, b, z: np.where(((a < 13.5) | (a > 82.5) | (b < 11.5) | (b > 132.5) | (np.abs(a - 48) < 0.7))[:, None], [[236, 240, 240]], [[52, 122, 128]]).astype(float)
    m.box(12, 10, z - 3, 72, 124, 3, (52, 122, 128), tex=lambda a, b, z: np.where((z > 26.9)[:, None], line(a, b, z) * 1.05, [[34, 74, 82]]))
    net = lambda a, b, z: np.where((((a + z) % 3 < 1) | (z > 33))[:, None], [[236, 236, 230]], [[96, 140, 146]]).astype(float)
    m.box(9, 71.6, z, 78, 0.8, 7.5, WHITE, tex=net).box(9, 71, z - 3, 2, 2, 11, DARK).box(85, 71, z - 3, 2, 2, 11, DARK)
    m.cyl(30, 40, z, 4.6, 1, CORAL).box(33.5, 39, z, 6, 2, 1, OAK).ball(56, 96, z + 1.4, 1.4, 1.4, 1.4, (255, 236, 190))
    return m.cyl(60, 112, z, 4.6, 1, NAVY).box(54, 111, z, 6, 2, 1, OAK)


def server_rack():
    m = Model()
    m.box(6, 6, 0, 36, 36, 74, (46, 48, 60), r=0.8).box(41.2, 9, 4, 1.2, 30, 66, (24, 26, 34))
    for i in range(8):
        z = 7 + i * 7.8
        m.box(42, 10, z, 0.8, 28, 6, (66, 70, 86))
        for k in range(4):
            c = [(110, 240, 160), (90, 200, 250), (250, 190, 90)][(i * 5 + k * 3) % 3]
            m.box(42.8, 12 + k * 3, z + 2.2, 0.4, 1.4, 1.4, c, glow=True)
        m.box(42.7, 26, z + 1.6, 0.4, 9, 2.6, (40, 42, 54))
    return m


def water_cooler():
    m = Model()
    m.box(13, 13, 0, 22, 22, 36, WHITE, r=1.4).box(34.6, 16, 20, 1, 16, 9, (92, 100, 116))
    m.box(35, 19, 24, 2, 2.4, 2.4, (86, 160, 230)).box(35, 26, 24, 2, 2.4, 2.4, CORAL).box(33, 17, 17.6, 5, 14, 1.4, STEEL)
    return m.cyl(24, 24, 36, 4, 3, (110, 170, 214)).cyl(24, 24, 38.5, 9, 18, (132, 194, 232), r=2.6, tex=lambda a, b, z: 1 + 0.12 * (z % 6 < 1.4))


def vending_machine():
    m = Model()
    m.box(6, 5, 0, 34, 38, 78, CORAL, r=1).box(39.6, 8, 20, 0.8, 24, 52, (38, 42, 58))
    goods = [CORAL, TEAL, SUN, NAVY, (150, 200, 120), WHITE]
    for r in range(4):
        m.box(40.2, 8, 21 + r * 12.6, 1, 24, 1.2, STEEL)
        for k in range(5):
            m.box(40.3, 9.4 + k * 4.5, 22.4 + r * 12.6, 0.8, 3, 7.4, goods[(r * 2 + k) % 6], glow=True)
    m.box(40, 34, 46, 0.6, 6, 10, (120, 230, 220), glow=True).box(40, 35, 32, 0.6, 4, 7, DARK)
    return m.box(39.8, 10, 6, 0.8, 20, 8, DARK, r=0.3)


def arcade():
    m = Model()
    m.box(8, 9, 0, 32, 30, 30, NAVY).box(8, 9, 30, 18, 30, 42, NAVY).box(8, 7.5, 0, 33, 1.6, 34, SUN).box(8, 39, 0, 33, 1.6, 34, SUN)
    m.box(8, 7.5, 34, 19, 1.6, 40, SUN).box(8, 39, 34, 19, 1.6, 40, SUN).box(8, 9, 66, 24, 30, 9, CORAL)

    def screen(a, b, z):
        u, v = np.floor((b - 12) / 2.4).astype(int), np.floor((z - 40) / 2.4).astype(int)
        ship = ((u + v) % 4 == 1) & (v > 4)
        hero = (v == 1) & (np.abs(u - 4) < 2)
        return np.where(hero[:, None], [[120, 240, 200]], np.where(ship[:, None], [[250, 130, 170]], [[34, 26, 66]])).astype(float)
    m.box(26, 11.5, 40, 0.8, 25, 24, DARK, tex=screen, glow=True).box(32, 13, 68, 0.6, 22, 5, (255, 226, 140), glow=True)
    m.rod((33, 17, 30), (33, 17, 35), 0.8, DARK).ball(33, 17, 36, 1.8, 1.8, 1.8, CORAL)
    for b, c in ((26, SUN), (31, TEAL)):
        m.cyl(33, b, 30, 1.7, 1.2, c)
    return m


def printer():
    m = Model()
    m.box(9, 8, 0, 28, 32, 18, OAK, r=0.6, tex=grain("b", 0.04)).box(36.6, 10, 3, 0.8, 28, 12, (172, 128, 82)).box(37, 22, 8, 1, 5, 1.2, DARK)
    m.box(10, 9, 18, 26, 30, 13, WHITE, r=1.4).box(35, 13, 21, 5, 21, 1.2, (246, 246, 242)).box(35.6, 12, 22.4, 1, 23, 3, DARK)
    return m.box(12, 12, 31, 16, 24, 2.4, (92, 98, 114), r=0.8).box(30, 30, 31, 4, 6, 0.8, (110, 220, 190), glow=True)


def sneakers():
    m = Model()
    for b, k in ((17, 0), (27, 3)):
        m.box(14 + k, b, 0, 17, 6.6, 1.8, WHITE, r=0.7).box(14.6 + k, b + 0.5, 1.4, 9, 5.6, 5.4, (84, 122, 172), r=1.6)
        m.ball(26 + k, b + 3.3, 2.6, 5, 2.9, 2.6, (84, 122, 172)).box(20 + k, b + 1.8, 5, 4, 3, 1, WHITE)
    return m


def kiosk():
    """Quầy lễ tân 2 × 1 ô, quay mặt về +b."""
    m = Model()
    slat = lambda a, b, z: 1 - 0.22 * (a % 4 < 1)
    m.box(4, 12, 0, 88, 26, 34, OAK, r=0.6, tex=slat).box(2, 9, 34, 92, 31, 3, WHITE, r=0.8).box(4, 37.6, 0, 88, 1, 3, DARK)
    m.box(34, 38, 14, 28, 1.2, 10, TEAL, r=0.3)
    for i, h in enumerate((4, 7, 5.6)):
        m.box(40 + i * 6, 39, 15.6, 3.6, 0.6, h, WHITE, glow=True)
    m.box(70, 14, 37, 14, 1.6, 11, DARK, r=0.4).cyl(16, 24, 37, 3.4, 5, WHITE, top=4.2)
    for k in range(6):
        t = k * np.pi / 3
        m.ball(16 + 3 * np.cos(t), 24 + 3 * np.sin(t), 45 + k % 2 * 2, 2.8, 2.8, 4, (84, 146, 84))
    return m


# --- tranh treo tường, vẽ thẳng mặt rồi build_furniture.wall() nghiêng theo tường -----------------

def _flat(w, h, fill, edge):
    img = Image.new("RGBA", (w, h), fill + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w - 1, h - 1), outline=edge + (255,), width=2)
    return img, d


def whiteboard():
    img, d = _flat(76, 42, (240, 242, 240), STEEL)
    ink = lambda *p, c=NAVY: d.line(p, fill=c + (255,))
    for x, y, c in ((8, 8, TEAL), (32, 8, CORAL), (56, 8, SUN)):
        d.rectangle((x, y, x + 12, y + 7), outline=c + (255,))
    ink(21, 11, 31, 11), ink(45, 11, 55, 11), ink(29, 9, 31, 11, 29, 13), ink(53, 9, 55, 11, 53, 13)
    ink(8, 36, 8, 22), ink(8, 36, 34, 36)
    d.line((9, 34, 15, 31, 21, 32, 27, 26, 33, 22), fill=CORAL + (255,), width=2)
    for i, n in enumerate((22, 16, 20, 12)):
        ink(44, 23 + i * 4, 44 + n, 23 + i * 4, c=(110, 116, 130))
    d.rectangle((26, 40, 50, 41), fill=(96, 100, 112, 255))
    return img


def kanban():
    img, d = _flat(76, 42, (186, 142, 98), (110, 74, 50))
    for x in (26, 50):
        d.line((x, 5, x, 37), fill=(236, 226, 206, 255))
    for x in (5, 29, 53):
        d.rectangle((x, 4, x + 17, 7), fill=(244, 238, 224, 255))
    notes = [SUN, CORAL, (132, 196, 188), (164, 190, 236), (236, 226, 140)]
    for i, (x, y) in enumerate([(5, 11), (15, 11), (5, 20), (15, 21), (5, 29), (29, 11), (39, 12), (29, 21), (53, 11), (63, 11), (53, 20), (63, 21), (53, 29), (63, 30)]):
        d.rectangle((x, y, x + 7, y + 6), fill=notes[(i * 3) % 5] + (255,))
        d.line((x + 1, y + 2, x + 5, y + 2), fill=(90, 80, 80, 255))
        d.line((x + 1, y + 4, x + 4, y + 4), fill=(90, 80, 80, 255))
    return img


def tv_chart():
    img, d = _flat(76, 42, (28, 34, 52), (30, 30, 38))
    for i, h in enumerate((8, 12, 10, 17, 15, 22, 27)):
        d.rectangle((7 + i * 6, 36 - h, 10 + i * 6, 36), fill=((86, 206, 180) if i < 6 else (250, 190, 96)) + (255,))
    d.line((7, 24, 14, 20, 20, 22, 27, 14, 33, 15, 40, 9, 47, 6), fill=(244, 128, 128, 255))
    d.ellipse((54, 7, 68, 21), fill=(96, 140, 236, 255))
    d.pieslice((54, 7, 68, 21), -90, 40, fill=(250, 190, 96, 255))
    for i, n in enumerate((14, 10, 12)):
        d.line((54, 26 + i * 4, 54 + n, 26 + i * 4), fill=(170, 180, 206, 255))
    return img


def neon():
    """Biển đèn hình tên lửa và tia chớp."""
    img = Image.new("RGBA", (76, 40))
    d = ImageDraw.Draw(img)

    def tube(p, c):
        d.line(p, fill=tuple(int(v * 0.55) for v in c) + (255,), width=5, joint="curve")
        d.line(p, fill=c + (255,), width=3, joint="curve")
        d.line(p, fill=tuple(min(255, v + 90) for v in c) + (255,), width=1)
    pink, cyan, gold = (255, 92, 140), (84, 220, 236), (255, 196, 84)
    tube([(20, 4), (28, 14), (28, 26), (12, 26), (12, 14), (20, 4)], cyan)
    tube([(12, 18), (6, 28), (12, 26)], pink), tube([(28, 18), (34, 28), (28, 26)], pink)
    tube([(17, 30), (17, 36)], gold), tube([(23, 30), (23, 36)], gold)
    tube([(60, 4), (48, 21), (58, 21), (52, 36), (69, 16), (59, 16), (64, 4)], gold)
    return img


def sunburst():
    img = Image.new("RGBA", (46, 46))
    d = ImageDraw.Draw(img)
    for k in range(24):
        t, r = k * np.pi / 12, 22 if k % 2 == 0 else 16
        p = (22.5 + r * np.cos(t), 22.5 + r * np.sin(t))
        d.line((22.5, 22.5, *p), fill=(204, 160, 78, 255) if k % 2 == 0 else (150, 106, 52, 255), width=2)
    d.ellipse((12, 12, 33, 33), fill=(150, 106, 52, 255))
    d.ellipse((13, 13, 32, 32), fill=(246, 238, 220, 255))
    for k in range(12):
        t = k * np.pi / 6
        d.point((22.5 + 8 * np.cos(t), 22.5 + 8 * np.sin(t)), fill=(90, 64, 40, 255))
    d.line((22, 23, 22, 16), fill=(60, 44, 34, 255), width=2)
    d.line((22, 23, 28, 25), fill=(60, 44, 34, 255), width=2)
    return img


# tên ảnh: (khối, số ô theo a, theo b, có lớp vẽ đè lên người ngồi không)
FLOOR = {
    "library/study_chair": (lambda: study_chair().spin(1), 1, 1, False),
    "library/study_chair_back": (lambda: study_chair().spin(2), 1, 1, True),
    "workspace/chair_back": (lambda: office_chair(1, back=False), 1, 1, True),
    "workspace/chair_front": (lambda: office_chair(0).spin(2), 1, 1, True),
    "workspace/chair_side": (lambda: office_chair(1).spin(3), 1, 1, True),
    "library/study_booth": (booth, 1, 1, False),
    "library/round_table": (round_table, 1, 1, False),
    "workspace/double_desk": (two_seat_desk, 1, 2, False),
    "living_room/metal_shelf": (metal_shelf, 1, 1, False),
    "living_room/sneakers": (sneakers, 1, 1, False),
    "office/office_desk": (office_desk, 1, 2, False),
    "office/meeting_table": (meeting_table, 2, 3, False),
    "office/beanbag": (lambda: beanbag().spin(1), 1, 1, False),
    "office/ping_pong": (ping_pong, 2, 3, False),
    "office/server_rack": (server_rack, 1, 1, False),
    "office/water_cooler": (water_cooler, 1, 1, False),
    "office/vending_machine": (vending_machine, 1, 1, False),
    "office/arcade": (arcade, 1, 1, False),
    "office/printer": (printer, 1, 1, False),
    "office/reception": (kiosk, 2, 1, False),
}
# đặt trên mặt bàn: cắt sát hình
SURFACE = {"workspace/monitors": monitors, "office/monitor": lambda: monitors(False)}
WALL = {"living_room/sunburst_clock": sunburst, "office/whiteboard": whiteboard, "office/kanban": kanban, "office/tv_chart": tv_chart, "office/neon": neon}


def glass(high):
    """Mặt kính trong mờ đặt trên phần chân."""
    top = np.array(glass_top(high).render())
    top[..., 3] = np.where(top[..., 3] > 0, 150, 0)
    img = glass_table(high).render()
    img.alpha_composite(Image.fromarray(top))
    return img


def floor_item(name):
    """(ảnh, lớp vẽ đè lên người ngồi hoặc None). Bề ngang giữ nguyên cả khung ô để game đặt đúng chỗ."""
    make, w, h, front = FLOOR[name]
    model = make()
    return model.render(w, h), model.render(w, h, only_front=True) if front else None
