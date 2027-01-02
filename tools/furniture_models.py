"""Đồ nội thất dựng bằng khối 3D (tools/iso3d.py): ghế, bàn có tranh cũ sai tỉ lệ hoặc sai góc, và đồ văn phòng.

Cỡ người: ống chân của nhân vật dài 14 pixel, từ mặt ngồi tới cằm 21, từ mặt ngồi tới bàn tay 16. Vì vậy mặt ghế
cao SEAT, mặt bàn cao DESK, lưng ghế không quá cằm. Mọi món ngồi được đều có mặt ngồi SEAT (đệm phồng thêm 1), mọi bàn có
thể kê ghế đều cao DESK, bàn trà trước sofa cao LOW: dáng ngồi chỉ có một cỡ nên lệch độ cao là lệch tay, lệch chân. Ghế quay mặt về +a (se); `spin` xoay sang hướng khác.
"""
import numpy as np
from PIL import Image, ImageDraw

from iso3d import TILE, Model, cloth, grain

SEAT, DESK, LOW = 18, 32, 18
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
    m.box(14, 13, SEAT - 4.5, 21, 22, 5.5, (74, 78, 92), r=2.2, tex=cloth())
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


def library_table(deep):
    """Bàn thư viện dài 2 ô. `deep`: sâu 2 ô, hai người đối diện cùng đặt được laptop; không thì sâu 1 ô."""
    m = Model()
    wood, dark = (126, 74, 48), (100, 58, 38)
    a0, size = (12, 72) if deep else (3, 42)
    for a in (a0 + 5, a0 + size - 12) if deep else (a0 + 2, a0 + size - 9):
        for b in (7, 82):
            m.box(a, b, 0, 7, 7, DESK - 4, dark, r=0.6)
    for b in (8.5, 83.5):
        m.box(a0 + 8, b, 9, size - 16, 4, 5, dark, r=0.5)
    mid = a0 + size / 2 - 2
    m.box(mid, 12, 10, 4, 72, 4, dark, r=0.5)
    m.box(a0, 2, DESK - 5, size, 92, 5, wood, r=0.8, tex=grain("b", 0.05))
    return m.box(mid, 1.8, DESK - 4.6, 4, 92.4, 4.9, (206, 160, 62))


def round_table():
    m, z = Model(), DESK - 3
    for k in range(4):
        t = k * np.pi / 2
        m.rod((24 + 14 * np.cos(t), 24 + 14 * np.sin(t), 1.6), (24 + 11 * np.cos(t), 24 + 11 * np.sin(t), z - 1), 1.7, WALNUT)
    return m.cyl(24, 24, z - 3, 14, 3, (104, 60, 36)).cyl(24, 24, z, 21, 3, (136, 82, 50), r=0.8, tex=grain("a", 0.05))


def glass_table(high):
    m, z = Model(), (DESK if high else LOW) - 2
    for k in range(4):
        t = k * np.pi / 2
        m.rod((24 + 16 * np.cos(t), 24 + 16 * np.sin(t), 1.5), (24 + 13 * np.cos(t), 24 + 13 * np.sin(t), z), 1.5, OAK)
    if high:
        m.cyl(24, 24, 8, 14, 1.6, OAK, tex=grain("a", 0.05))
    return m


def glass_top(high):
    shine = lambda a, b, z: 1 + 0.16 * ((np.abs((a - b) + (a + b) * 0.35 - 14) % 40) < 5)
    return Model().cyl(24, 24, (DESK if high else LOW) - 2, 21, 2, (142, 188, 196), r=0.6, tex=shine)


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


def tablet(back=False):
    """Máy tính bảng dựng trên bao gập, có bút. Cùng chiều với laptop: màn hình quay về +a, `back` là nhìn từ sau."""
    m, rim = Model(), (58, 62, 76)
    if back:
        m.box(17, 13, 0, 12, 22, 0.8, CORAL, r=0.3)
        m.slab(25, 13, 0.6, 4, 22, 13, 1.4, (126, 134, 154))
        return m.slab(28.8, 15, 9.4, 0.9, 3.4, 3, 0.8, rim)
    page = lambda a, b, z: _page(b - 14.2, z - 1.6)
    m.box(18, 13, 0, 14, 22, 0.8, CORAL, r=0.3)
    m.slab(29, 13, 0.8, -7, 22, 12, 1.4, rim).slab(29.9, 14.2, 1.6, -5.9, 19.6, 10.2, 0.5, PAPER, tex=page, glow=True)
    return m.rod((34, 15, 0.7), (33, 24, 0.7), 0.7, WHITE)


def _page(u, v):
    """Trang ghi chú: vài dòng chữ và một hình vẽ."""
    text = (v % 2.4 < 1) & (u > 9) & (u < 17.4) & (v > 1.6) & (v < 9.6)
    blob = np.hypot(u - 4.6, v - 5.4) < 2.8
    out = np.where(text[:, None], [[120, 130, 160]], [[246, 242, 230]]).astype(float)
    return np.where(blob[:, None], [[236, 150, 110]], out)


def laptop_back():
    """Laptop nhìn từ sau nắp: người dùng ngồi phía xa, quay mặt về +a. Bản nhìn thấy màn hình là workspace/laptops."""
    m = Model().box(12, 11, 0, 16, 26, 1.8, DARK, r=0.5)
    m.slab(28, 11, 1.2, 4, 26, 15, 1.6, (70, 73, 86))
    return m.slab(30.9, 22, 7, 1, 4, 4, 0.8, (170, 226, 222), glow=True)


def held_book():
    """Sách mở cầm trên tay, nhìn từ sau lưng người đọc (người quay mặt về -a). Rộng vừa hai bàn tay của dáng ngồi."""
    m = Model()
    lines = lambda a, b, z: np.where((z % 3 < 1) & (z > 2) & (np.abs(b - 24) > 1.6) & (np.abs(b - 24) < 6.4), 0.78, 1.0)
    m.slab(26, 16, 0, -4, 16, 11, 1.4, GREEN).slab(27.2, 16.7, 0.7, -4, 14.6, 10.4, 1.2, (248, 242, 226), tex=lines)
    return m.slab(28, 23.5, 0.7, -4, 1, 10.4, 0.4, (176, 160, 134))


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


# --- đồ của văn phòng startup: xưởng nhỏ, bừa mà ấm ---------------------------------------------

CARD, PAPER, BLACK, MINT, PINK = (196, 150, 98), (240, 236, 224), (38, 38, 46), (140, 200, 172), (236, 150, 170)


def record_player():
    """Tủ thấp 2 × 1 ô: máy hát đĩa, loa, đĩa than dựng trong hộc."""
    m, top = Model(), 24
    w = grain("a", 0.05)
    for a in (7, 86):
        for b in (11, 39):
            m.box(a, b, 0, 3, 3, 5, DARK)
    m.box(4, 8, 4, 88, 36, 2, WALNUT, tex=w).box(4, 8, top - 3, 88, 36, 3, WALNUT, r=0.5, tex=w).box(4, 8, 5, 88, 2, 17, (84, 50, 32))
    for a in (4, 46.5, 89.5):
        m.box(a, 8, 5, 2.5, 36, 17, WALNUT)
    sleeves = [CORAL, PAPER, TEAL, SUN, NAVY, PINK, (120, 90, 150), MINT]
    for i in range(24):
        m.box(8 + i * 1.55, 14, 6, 1.1, 27 - (i * 5) % 4, 13 + (i * 3) % 3, sleeves[(i * 5 + i // 3) % 8])
    m.box(51, 14, 6, 18, 26, 10, CARD, r=0.4).box(72, 16, 6, 8, 23, 14, sleeves[2]).box(81, 14, 6, 5, 25, 11, SUN)
    m.box(26, 11, top, 36, 30, 5, (70, 72, 82), r=0.8).cyl(42, 26, top + 5, 13, 1.4, BLACK, tex=lambda a, b, z: 1 + 0.5 * (np.hypot(a - 42, b - 26) % 3 < 0.7))
    m.cyl(42, 26, top + 6.4, 4.4, 0.5, CORAL).cyl(42, 26, top + 6.8, 0.8, 1, PAPER)
    m.cyl(58, 15, top + 5, 2, 3, STEEL).rod((58, 15, top + 8), (57, 30, top + 8), 0.7, PAPER).rod((57, 30, top + 8), (51, 33, top + 7.4), 0.8, PAPER)
    for a in (6, 70):
        m.box(a, 13, top, 17, 22, 26, (58, 46, 42), r=0.7).box(a + 1.5, 34.6, top + 1.5, 14, 0.8, 23, (34, 32, 38))
        disc = lambda r, c, z, x=a: m.ball(x + 8.5, 35.6, z, r, 0.9, r, c)
        disc(5.4, (92, 92, 104), top + 8.6), disc(2.2, (180, 180, 188), top + 8.6), disc(3, (92, 92, 104), top + 19)
    return m


def cubby():
    """Kệ hộc 2 × 1 ô chất đủ thứ, quay mặt về +b."""
    m, w, h = Model(), grain("a", 0.05), 50
    m.box(3, 8, 0, 90, 2, h, (150, 108, 70))
    for z in (0, 16, 32, h - 2):
        m.box(3, 8, z, 90, 32, 2, OAK, tex=w)
    for i in range(5):
        m.box(3 + i * 22, 8, 0, 2, 32, h, OAK, tex=grain("z", 0.04))
    hues = [CORAL, TEAL, SUN, NAVY, PAPER, (120, 90, 150), MINT, PINK]

    def books(a, z, n, k):
        for i in range(n):
            m.box(a + i * 3.1, 16, z, 2.6, 20, 9 + (i * k) % 4, hues[(i * k + n) % 8])
    cell = lambda c, r: (5.5 + c * 22, 2 + r * 16)
    a, z = cell(0, 2); books(a, z, 6, 3)
    a, z = cell(1, 2); m.box(a + 1, 14, z, 16, 22, 10, CARD, r=0.5).box(a + 6, 36, z + 4, 6, 0.5, 3, PAPER)
    a, z = cell(2, 2); books(a, z, 4, 5); m.ball(a + 15, 30, z + 3.4, 3.4, 3.4, 3.4, SUN)
    a, z = cell(3, 2); m.box(a, 16, z, 17, 20, 3, NAVY).box(a + 1, 17, z + 3, 15, 18, 3, PAPER).box(a + 2, 16, z + 6, 14, 19, 3, CORAL)
    a, z = cell(0, 1); m.box(a + 1, 14, z, 16, 22, 11, TEAL, r=1).box(a + 6, 36, z + 5, 6, 0.6, 1.6, PAPER)
    a, z = cell(1, 1); books(a, z, 6, 7)
    a, z = cell(2, 1); m.cyl(a + 5, 28, z, 3.6, 8, MINT).cyl(a + 13, 30, z, 3, 6, PINK)
    a, z = cell(3, 1); books(a, z, 5, 2)
    a, z = cell(0, 0); m.box(a + 1, 13, z, 16, 24, 9, CARD, r=0.5)
    a, z = cell(1, 0); m.box(a + 1, 13, z, 16, 24, 11, CARD, r=0.5).box(a + 1, 24, z + 11, 16, 3, 0.4, PAPER)
    a, z = cell(2, 0); books(a, z, 6, 4)
    a, z = cell(3, 0); m.ball(a + 9, 26, z + 6, 6, 6, 6, CORAL, tex=lambda a, b, z: np.where(np.abs(z - 8) < 0.6, 0.6, 1.0))
    # nóc kệ: ấm đun, cốc, cây, rô bốt, sách nằm
    m.cyl(12, 24, h, 6, 9, (70, 74, 88), top=4.6, r=0.6).cyl(12, 24, h + 9, 1.4, 1.6, BLACK).rod((17, 24, h + 3), (20.5, 24, h + 8), 1, (70, 74, 88))
    m.cyl(26, 30, h, 2.4, 4, CORAL).cyl(32, 26, h, 2.4, 4, PAPER).cyl(29, 19, h, 2.4, 4, SUN)
    m.box(40, 17, h, 15, 18, 3, TEAL).box(41, 18, h + 3, 14, 16, 3, SUN)
    m.box(61, 22, h, 3, 4, 4, STEEL).box(67, 22, h, 3, 4, 4, STEEL).box(60, 20, h + 4, 11, 9, 9, MINT, r=0.8).box(61.5, 20.5, h + 13, 8, 8, 6, PAPER, r=0.8)
    m.box(63, 28.4, h + 15, 1.6, 0.5, 1.8, BLACK).box(66.6, 28.4, h + 15, 1.6, 0.5, 1.8, BLACK).rod((65.5, 24, h + 19), (65.5, 24, h + 22), 0.5, STEEL).ball(65.5, 24, h + 22.6, 1.2, 1.2, 1.2, CORAL)
    m.cyl(82, 25, h, 5, 7, (206, 120, 84), top=6)
    for k in range(9):
        t = k * 2 * np.pi / 9
        m.rod((82, 25, h + 6), (82 + 9 * np.cos(t), 25 + 9 * np.sin(t), h + 14 + k % 3 * 3), 1.3, (84, 146, 84) if k % 2 else (62, 122, 74))
    return m


def boxes():
    """Thùng các-tông chuyển nhà mãi chưa dỡ."""
    m = Model()
    tape = lambda a, b, z, la, lb, h: m.box(a, b, z, la, lb, h, CARD, r=0.4).box(a + la / 2 - 1.5, b - 0.2, z + h, 3, lb + 0.4, 0.3, (226, 204, 160)).box(a + la / 2 - 1.5, b + lb, z + h - 5, 3, 0.3, 5, (226, 204, 160))
    tape(4, 5, 0, 26, 28, 19), tape(7, 7, 19, 20, 22, 14)
    m.box(26, 27, 0, 18, 17, 13, (180, 134, 84), r=0.4)
    for a, b, la, lb in ((24, 29, 3, 13), (43, 29, 3, 13)):
        m.box(a, b, 12, la, lb, 1, (206, 164, 112))
    return m.box(29, 30, 12, 9, 11, 3, PAPER).cyl(40, 33, 10, 1.6, 12, SUN).cyl(38, 40, 10, 1.6, 9, TEAL).rod((32, 39, 12), (30, 40, 21), 1, CORAL)


def pc_tower():
    m = Model()
    m.box(12, 16, 1, 28, 15, 30, (44, 46, 58), r=0.8).box(39.6, 17, 3, 0.8, 13, 26, (26, 28, 38))
    for z, c in ((9, (180, 120, 250)), (21, (110, 210, 250))):
        ring = lambda a, b, zz, c=c, z0=z: np.where((np.abs(np.hypot(b - 23.5, zz - z0) - 4) < 1)[:, None], [c], [[44, 46, 62]]).astype(float)
        m.box(40.2, 18.5, z - 5, 0.6, 10, 10, DARK, tex=ring, glow=True)
    m.box(13, 31, 4, 26, 0.6, 24, (70, 84, 112))
    pts = [(12, 22, 2), (6, 27, 0.8), (5, 36, 0.8), (13, 41, 0.8), (22, 38, 0.8)]
    for p, q in zip(pts, pts[1:]):
        m.rod(p, q, 0.8, BLACK)
    return m.box(22, 36, 0, 14, 4.6, 2.6, PAPER, r=0.5).box(26, 37, 2.6, 2, 2, 1.6, CORAL)


def bicycle():
    """Xe đạp dựng dọc theo a, 2 × 1 ô."""
    m, b, r = Model(), 24, 15
    for a in (22, 74):
        ring = [(a + r * np.cos(t), b, r + 1.4 + r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 19)]
        for p, q in zip(ring, ring[1:]):
            m.rod(p, q, 1.3, BLACK)
        for t in np.linspace(0, np.pi, 5)[:-1]:
            d = np.array([np.cos(t), 0, np.sin(t)]) * (r - 1)
            c = np.array([a, b, r + 1.4])
            m.rod(c - d, c + d, 0.35, STEEL)
        m.ball(a, b, r + 1.4, 1.8, 1.8, 1.8, STEEL)
    crank, seat, head = (44, b, 14), (37, b, 32), (67, b, 34)
    for p, q in ((crank, seat), (crank, head), ((38, b, 30), (66, b, 32)), (seat, (22, b, 16.4)), (crank, (22, b, 16.4)), (head, (74, b, 16.4))):
        m.rod(p, q, 1.4, MINT)
    m.rod(seat, (36, b, 38), 1, STEEL).ball(36, b, 39, 5.5, 3, 1.8, (110, 66, 44))
    m.rod(head, (66, b, 41), 1, STEEL).rod((66, b - 9, 42), (66, b + 9, 42), 1.1, BLACK)
    m.cyl(44, b + 1.5, 13, 3.4, 1, STEEL).box(43, b + 3, 8, 5, 3, 1.4, BLACK)
    m.box(70, b - 6, 31, 12, 12, 8, CARD, r=0.6, tex=lambda a, b, z: 1 - 0.18 * ((a + b) % 3 < 1)).box(72, b - 4, 38, 8, 8, 2, CORAL)
    return m.rod((40, b, 9), (36, b + 9, 0.8), 0.8, DARK)


def duck():
    """Con vịt cao su khổng lồ: ai kẹt việc thì ra kể với nó."""
    m, y = Model(), (250, 204, 74)
    m.ball(22, 24, 13, 17, 15, 13, y).ball(8, 24, 20, 6, 7, 6, y).ball(29, 24, 33, 11.5, 11, 11, y)
    m.ball(41, 24, 31, 5, 6, 2.6, (236, 126, 62)).ball(20, 37, 15, 10, 4, 7, (240, 188, 58))
    for b in (17.5, 31):
        m.ball(38, b, 37, 1.9, 1.9, 2.4, BLACK)
    return m


def skateboard():
    m = Model()
    m.box(9, 17, 4.4, 30, 11, 1.6, CORAL, r=0.7).box(10, 17.6, 6, 28, 9.8, 0.5, BLACK).rod((9, 22.5, 5), (5, 22.5, 7.4), 2.4, CORAL).rod((39, 22.5, 5), (43, 22.5, 7.4), 2.4, CORAL)
    for a in (14, 34):
        for b in (18, 27):
            m.ball(a, b, 2.1, 2.1, 1.4, 2.1, PAPER)
    return m


def paper_balls():
    m = Model()
    m.cyl(16, 17, 0, 6.5, 15, STEEL, top=8, tex=lambda a, b, z: 1 - 0.25 * ((z % 3 < 1) | ((a - b) % 4 < 1)))
    for a, b, z, r in ((15, 16, 16, 4), (20, 20, 16, 3.4), (30, 27, 3, 3.2), (22, 36, 2.8, 2.8), (37, 17, 2.6, 2.6), (38, 37, 3, 3)):
        m.ball(a, b, z, r, r * 0.9, r, PAPER, tex=lambda a, b, z: 1 - 0.14 * (np.sin(a * 2.3 + b * 1.7 + z * 2.9) > 0.3))
    return m.box(28, 10, 0, 11, 8, 0.4, PAPER)


def snacks():
    m = Model()
    m.cyl(14, 16, 0, 4, 8, CORAL, top=5).cyl(14, 16, 8, 5, 0.6, PAPER).rod((12, 16, 8), (20, 9, 15), 0.5, OAK).rod((14, 17, 8), (22, 11, 15), 0.5, OAK)
    m.cyl(26, 12, 0, 2.6, 8.5, TEAL).cyl(26, 12, 8.5, 2.2, 0.5, STEEL)
    for k in range(3):
        pts = [(18 + 14 * t, 27 + k * 2.6 - 6 * t * (1 - t) * 2, 2 + k * 0.5) for t in (0, 0.35, 0.7, 1)]
        for p, q in zip(pts, pts[1:]):
            m.rod(p, q, 1.6, (250, 212, 84))
    return m.cyl(35, 20, 0, 5.4, 1.2, PAPER).ball(34, 19, 2.6, 2.2, 2.2, 1.6, (190, 126, 70)).ball(37, 22, 2.4, 2, 2, 1.4, (190, 126, 70))


def paper_mess():
    m = Model()
    for i, (a, b, c) in enumerate(((8, 8, PAPER), (17, 5, (226, 236, 240)), (13, 17, PAPER), (26, 14, (250, 226, 150)), (24, 25, PAPER))):
        ink = lambda x, y, z, a=a, b=b: 1 - 0.3 * ((y - b) % 3 < 0.9) * (x - a > 2) * (x - a < 11)
        m.box(a, b, i * 0.5, 14, 12, 0.5, c, tex=ink)
    m.rod((12, 32, 1.4), (24, 36, 1.4), 0.8, CORAL).rod((30, 9, 3), (38, 16, 2.6), 0.8, NAVY)
    return m.ball(36, 32, 2.6, 2.8, 2.6, 2.6, PAPER)


def headphones():
    m = Model()
    arc = [(24, 24 + 8 * np.cos(t), 6 + 11 * np.sin(t)) for t in np.linspace(0, np.pi, 9)]
    for p, q in zip(arc, arc[1:]):
        m.rod(p, q, 1.4, (70, 74, 90))
    for b in (16, 32):
        m.ball(24, b, 5, 4, 2.6, 5, CORAL)
    return m


def neon_name():
    """Biển đèn chữ "deskmates"."""
    img = Image.new("RGBA", (112, 34))
    d = ImageDraw.Draw(img)
    glyphs = {  # nét trên lưới rộng 6, cao 14; 5 là đỉnh chữ thường
        "d": [[(6, 0), (6, 14)], [(6, 6), (2, 5), (0, 8), (0, 11), (2, 14), (6, 13)]],
        "e": [[(0, 9), (6, 9), (5, 6), (3, 5), (1, 6), (0, 9), (0, 12), (2, 14), (5, 13)]],
        "s": [[(6, 6), (3, 5), (0, 6), (1, 9), (5, 10), (6, 12), (3, 14), (0, 13)]],
        "k": [[(0, 0), (0, 14)], [(5, 5), (0, 10), (6, 14)]],
        "m": [[(0, 14), (0, 5), (3, 5), (4, 7), (4, 14)], [(4, 7), (6, 5), (8, 7), (8, 14)]],
        "a": [[(6, 5), (6, 14)], [(6, 6), (2, 5), (0, 8), (0, 11), (2, 14), (6, 13)]],
        "t": [[(3, 1), (3, 12), (5, 14)], [(0, 5), (6, 5)]],
    }
    c, x = (255, 116, 96), 6
    for width, k in ((5, 0.5), (3, 1.0), (1, 1.6)):
        x = 6
        for ch in "deskmates":
            for path in glyphs[ch]:
                d.line([(x + a, 9 + b) for a, b in path], fill=tuple(min(255, int(v * k)) for v in c) + (255,), width=width, joint="curve")
            x += 13 if ch == "m" else 11
    return img


def posters():
    """Ảnh và tranh dán tường, mỗi tấm lệch một kiểu."""
    img = Image.new("RGBA", (84, 58))

    def put(x, y, w, h, fill, turn, draw):
        card = Image.new("RGBA", (w, h), fill + (255,))
        draw(ImageDraw.Draw(card), w, h)
        img.alpha_composite(card.rotate(turn, Image.NEAREST, expand=True), (x, y))
    sky = lambda d, w, h: (d.rectangle((2, 2, w - 3, h - 7), fill=(120, 176, 204, 255)), d.ellipse((5, 5, 9, 9), fill=SUN + (255,)), d.rectangle((2, h - 12, w - 3, h - 7), fill=(92, 140, 96, 255)))
    face = lambda d, w, h: (d.rectangle((2, 2, w - 3, h - 7), fill=(232, 178, 150, 255)), d.ellipse((w // 2 - 4, 4, w // 2 + 3, 11), fill=(70, 50, 46, 255)))
    band = lambda d, w, h: (d.ellipse((4, 6, w - 5, w - 3), fill=SUN + (255,)), d.rectangle((3, h - 10, w - 4, h - 8), fill=PAPER + (255,)), d.rectangle((3, h - 6, w - 9, h - 5), fill=PAPER + (255,)))
    text = lambda d, w, h: [d.line((3, 4 + i * 3, w - 4 - i % 3 * 3, 4 + i * 3), fill=(110, 110, 124, 255)) for i in range(h // 3 - 2)]
    put(0, 6, 26, 38, NAVY, 3, band), put(31, 2, 18, 20, PAPER, -5, sky), put(54, 5, 18, 20, PAPER, 4, face)
    put(33, 27, 15, 16, (250, 226, 150), 6, text), put(52, 29, 24, 26, (226, 120, 96), -3, lambda d, w, h: (d.polygon([(4, h - 5), (w // 2, 5), (w - 5, h - 5)], fill=PAPER + (255,)), d.ellipse((w // 2 - 2, 11, w // 2 + 2, 15), fill=NAVY + (255,))))
    return img


def bunting():
    img = Image.new("RGBA", (140, 26))
    d = ImageDraw.Draw(img)
    y = lambda x: 2 + 11 * (1 - ((x % 70) / 35 - 1) ** 2)
    d.line([(x, y(x)) for x in range(140)], fill=(238, 230, 214, 255))
    for i, x in enumerate(range(4, 134, 12)):
        d.polygon([(x, y(x)), (x + 8, y(x + 8)), (x + 4, y(x + 4) + 11)], fill=(CORAL, SUN, TEAL, PAPER, PINK)[i % 5] + (255,))
    return img


PLY, LEAF, LEAF2 = (214, 178, 130), (84, 146, 84), (62, 122, 74)


def shell_chair(color):
    """Ghế nhựa đúc chân gỗ; cùng mặt ngồi và khung với study_chair nên dùng chung độ cao người ngồi."""
    m = Model()
    for a, b in ((15, 14), (15, 34), (33, 14), (33, 34)):
        m.rod((a, b, 1.3), (24 + (a - 24) * 0.6, 24 + (b - 24) * 0.6, SEAT - 2), 1.3, OAK)
    m.box(12, 12, SEAT - 3, 24, 24, 4, color, r=1.9)
    m.box(9.5, 12, SEAT - 1, 4, 24, 9, color, r=1.9, front=True).box(8, 13, SEAT + 6, 3.6, 22, 13, color, r=1.7, front=True)
    return m


def couch(w=2, color=SUN):
    """Ghế nệm thấp quay mặt về +b, w ô; tay vịn bên phải vẽ đè lên người ngồi."""
    m, la, t = Model(), w * TILE - 8, cloth()
    for a in (8, w * TILE - 11):
        for b in (9, 38):
            m.box(a, b, 0, 3, 3, 5, DARK)
    m.box(4, 6, 4, la, 38, 9, color, r=1.6, tex=t)
    n = 2 if w > 1 else 1
    each = (la - 14) / n
    for i in range(n):
        m.box(11 + i * each, 14, 11, each - 0.6, 29, 8, tuple(min(255, int(c * 1.06)) for c in color), r=2.4, tex=t)
        m.box(11 + i * each, 8, 17, each - 0.6, 9, 19, color, r=3, tex=t)
    m.box(4, 5, 5, la, 6, 28, color, r=2, tex=t)
    m.box(4, 7, 5, 8, 37, 21, color, r=2.4, tex=t).box(w * TILE - 12, 7, 5, 8, 37, 21, color, r=2.4, tex=t, front=True)
    if w > 1:
        m.box(13, 16, 18, 12, 6, 12, TEAL, r=2.2, tex=t).box(24, 19, 18, 10, 5, 10, PAPER, r=2, tex=t)
    return m


def crate_table():
    """Bàn trà ghép từ thùng gỗ: tạp chí, tay cầm chơi game, cốc."""
    m, z = Model(), LOW
    for k in range(2):
        m.box(6, 8, 1.4 + k * 7.4, 36, 32, 6, PLY, tex=grain("a", 0.05))
    for a in (6, 39):
        for b in (7, 38):
            m.box(a, b, 0, 3, 3, z - 2, (176, 136, 90))
    m.box(4, 6, z - 2, 40, 36, 2, PLY, r=0.4, tex=grain("a", 0.05))
    m.box(9, 11, z, 13, 16, 1, NAVY).box(11, 13, z + 1, 13, 16, 1, PAPER).box(14, 16, z + 2, 6, 6, 0.3, CORAL)
    m.box(29, 24, z, 7, 11, 2.4, DARK, r=1.1).cyl(33, 27, z + 2.2, 1.1, 0.8, STEEL).cyl(33, 32, z + 2.2, 1.1, 0.8, STEEL)
    return m.cyl(34, 14, z, 2.8, 5, CORAL).cyl(34, 14, z + 4.8, 2.2, 0.3, (84, 54, 40))


def pantry():
    """Góc pha đồ uống 2 × 1 ô: tủ ván ép, mặt trắng, bày kín."""
    m, h = Model(), 38
    m.box(5, 8, 0, 86, 33, 4, DARK).box(4, 7, 4, 88, 35, h - 6, PLY, tex=grain("z", 0.03)).box(2, 5, h - 2, 92, 39, 3, WHITE, r=0.6)
    for i, c in enumerate((TEAL, PLY, SUN, PLY)):
        m.box(6 + i * 21.5, 42, 6, 20, 1, h - 10, c, r=0.3).box(22 + i * 21.5, 43, h - 12, 2, 0.8, 6, DARK)
    z = h + 1
    m.box(8, 10, z, 20, 22, 20, CORAL, r=1.6).box(9, 32, z + 13, 18, 4, 6, (90, 94, 106), r=0.6).box(9, 30, z, 18, 9, 2, DARK).cyl(18, 35, z + 10, 1.6, 3, STEEL).cyl(18, 34.5, z + 2, 2.6, 4, PAPER)
    m.cyl(36, 15, z, 4, 11, STEEL, top=3).cyl(36, 15, z + 11, 1.2, 1.4, DARK).rod((39, 15, z + 4), (42.5, 15, z + 9), 0.8, DARK)
    for i, c in enumerate((SUN, PAPER, TEAL, PINK, NAVY)):
        m.cyl(35 + i % 3 * 7, 28 + i // 3 * 8 + i % 2 * 2, z, 2.6, 4.6, c)
    m.box(56, 14, z, 20, 18, 5, PINK, r=0.6).box(57.5, 15.5, z + 4.6, 17, 15, 0.6, PAPER)
    for i in range(6):
        a, b, c = 61 + i % 3 * 5.2, 19.5 + i // 3 * 7, ((186, 116, 66), PINK, (112, 70, 50))[i % 3]
        m.cyl(a, b, z + 5, 2.3, 1.8, c, r=0.7).cyl(a, b, z + 6.7, 0.7, 0.2, PAPER)
    for i, c in enumerate((MINT, SUN, CORAL)):
        m.box(80, 10 + i * 6, z, 5, 4.6, 11 - i * 2, c)
    return m.box(78, 31, z, 11, 9, 1, OAK).ball(83, 35, z + 2.4, 2.6, 2.6, 2.2, (226, 110, 80))


def paper_lamp():
    """Đèn lồng giấy trên chân ba."""
    m = Model()
    for k in range(3):
        t = k * 2 * np.pi / 3 + 0.5
        m.rod((24 + 13 * np.cos(t), 24 + 13 * np.sin(t), 1), (24, 24, 52), 1.1, OAK)
    m.rod((24, 24, 48), (24, 24, 62), 0.9, DARK)
    ribs = lambda a, b, z: 1 - 0.09 * (z % 4 < 1)
    return m.ball(24, 24, 74, 14, 14, 14, (255, 236, 196), tex=ribs, glow=True)


def plant_shelf():
    """Ghế băng 2 × 1 ô kê chậu cây đủ kiểu, chậu nào cũng là đồ tận dụng."""
    m = Model()
    for a in (8, 84):
        m.box(a, 12, 0, 4, 24, 13, PLY, tex=grain("z", 0.04))
    m.box(3, 10, 13, 90, 28, 2.6, PLY, r=0.4, tex=grain("a", 0.05))
    pots = [(14, 23, 6, 9, PAPER), (32, 26, 5, 8, CORAL), (49, 21, 6.5, 10, TEAL), (67, 26, 5, 7, SUN), (83, 22, 5.5, 9, NAVY)]
    for i, (a, b, r, h, c) in enumerate(pots):
        z = 15.6 + h
        m.cyl(a, b, 15.6, r - 1, h, c, top=r).cyl(a, b, z - 0.3, r - 1, 0.4, (84, 58, 44))
        if i % 2 == 0:  # lưỡi hổ
            for k in range(8):
                t = k * 2 * np.pi / 8
                m.rod((a + 2 * np.cos(t), b + 2 * np.sin(t), z), (a + 5.4 * np.cos(t), b + 5.4 * np.sin(t), z + 15 + k * 5 % 9), 1.5, LEAF if k % 2 else LEAF2)
        else:  # bụi tròn
            for k in range(9):
                t, r2 = k * 2.4, 2 + k % 3 * 2
                m.ball(a + r2 * np.cos(t), b + r2 * np.sin(t), z + 4 + k % 4 * 2.6, 3.8, 3.8, 3.2, ((112, 172, 96), LEAF, (146, 196, 116))[k % 3])
    return m.cyl(24, 40, 0, 4.6, 9, STEEL, top=4).rod((28, 40, 3), (35, 40, 10), 0.9, STEEL)


def magazines():
    """Tạp chí và sách bìa mềm xếp ngả nghiêng dưới sàn."""
    m = Model()
    hues = [CORAL, PAPER, TEAL, SUN, NAVY, PINK, MINT]
    for i in range(9):
        m.box(9 + (i * 5) % 4, 8 + (i * 3) % 5, i * 2.3, 19, 15, 2.2, hues[i * 3 % 7])
    for i in range(4):
        m.box(20 + (i * 3) % 4, 27 + (i * 2) % 3, i * 2.3, 17, 14, 2.2, hues[(i * 2 + 1) % 7])
    return m.cyl(27, 34, 9.2, 2.6, 4.6, PAPER).box(14, 12, 20.7, 8, 7, 0.3, SUN)


def paperbacks():
    m = Model()
    for i, c in enumerate((TEAL, CORAL, PAPER, SUN)):
        m.box(8 + i % 2 * 2, 8 + i * 5 % 3, i * 2.4, 16, 12, 2.3, c)
    return m


def arm_lamp():
    """Đèn bàn tay gập màu đen."""
    m = Model()
    m.cyl(14, 24, 0, 5.4, 1.6, DARK, r=0.5).rod((14, 24, 1), (9, 24, 14), 0.9, DARK).rod((9, 24, 14), (22, 24, 25), 0.9, DARK).ball(9, 24, 14, 1.5, 1.5, 1.5, SUN)
    return m.cyl(24, 24, 19, 6, 6, (232, 176, 66), top=2.4).cyl(24, 24, 18.4, 5, 0.8, (255, 240, 196), glow=True)


def stool():
    """Ghế đẩu ngồi chơi, đệm len."""
    m = Model()
    knit = lambda a, b, z: 1 - 0.12 * (((a + b) % 5 < 1.2) | ((a - b) % 5 < 1.2))
    return m.cyl(24, 24, 0, 16, SEAT + 1, MINT, r=4.5, tex=knit)


def pouf():
    """Đệm tròn bọc vải, đường may tỏa từ một cúc ở giữa."""
    def seams(a, b, z):
        turn = np.arctan2(b - 24, a - 24) * 12 / np.pi
        return 1 - 0.2 * ((np.abs(turn - np.round(turn)) < 0.09) & (np.hypot(a - 24, b - 24) > 3))
    m = Model().cyl(24, 24, 0, 17.5, SEAT + 1, (222, 156, 42), r=6, tex=seams)
    return m.cyl(24, 24, SEAT + 0.6, 2, 1, (176, 112, 30), r=0.4)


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
    "library/study_table": (lambda: library_table(True), 2, 2, False),
    "library/reading_table": (lambda: library_table(False), 1, 2, False),
    "library/pouf": (pouf, 1, 1, False),
    "office/meeting_table": (meeting_table, 2, 3, False),
    "office/beanbag": (lambda: beanbag().spin(1), 1, 1, False),
    "office/ping_pong": (ping_pong, 2, 3, False),
    "office/server_rack": (server_rack, 1, 1, False),
    "office/water_cooler": (water_cooler, 1, 1, False),
    "office/vending_machine": (vending_machine, 1, 1, False),
    "office/arcade": (arcade, 1, 1, False),
    "office/printer": (printer, 1, 1, False),
    "office/reception": (kiosk, 2, 1, False),
    "office/record_player": (record_player, 2, 1, False),
    "office/cubby": (cubby, 2, 1, False),
    "office/boxes": (boxes, 1, 1, False),
    "office/pc_tower": (pc_tower, 1, 1, False),
    "office/bicycle": (bicycle, 2, 1, False),
    "office/duck": (duck, 1, 1, False),
    "office/skateboard": (skateboard, 1, 1, False),
    "office/paper_balls": (paper_balls, 1, 1, False),
    "office/shell_yellow": (lambda: shell_chair(SUN).spin(1), 1, 1, False),
    "office/shell_yellow_back": (lambda: shell_chair(SUN).spin(2), 1, 1, True),
    "office/shell_coral": (lambda: shell_chair(CORAL).spin(1), 1, 1, False),
    "office/shell_coral_back": (lambda: shell_chair(CORAL).spin(2), 1, 1, True),
    "office/couch": (couch, 2, 1, True),
    "office/lounge_chair": (lambda: couch(1, (92, 132, 150)), 1, 1, True),
    "office/crate_table": (crate_table, 1, 1, False),
    "office/pantry": (pantry, 2, 1, False),
    "office/paper_lamp": (paper_lamp, 1, 1, False),
    "office/plant_shelf": (plant_shelf, 2, 1, False),
    "office/magazines": (magazines, 1, 1, False),
    "office/stool": (stool, 1, 1, False),
}
# đặt trên mặt bàn: cắt sát hình
SURFACE = {"workspace/laptop_back": laptop_back, "workspace/tablet": tablet, "workspace/tablet_back": lambda: tablet(True), "character/held_book": held_book, "workspace/monitors": monitors, "office/monitor": lambda: monitors(False), "office/snacks": snacks, "office/paper_mess": paper_mess,
           "office/headphones": headphones, "office/paperbacks": paperbacks, "office/arm_lamp": arm_lamp}
WALL = {"living_room/sunburst_clock": sunburst, "office/whiteboard": whiteboard, "office/kanban": kanban, "office/tv_chart": tv_chart, "office/neon": neon,
        "office/neon_name": neon_name, "office/posters": posters, "office/bunting": bunting}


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
