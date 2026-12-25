"""Các món dựng bằng iso_render: bàn, ghế, sofa, máy tính. Đơn vị là pixel thành phẩm.

Số đo khớp với dáng ngồi của nhân vật (xem `liftPx` trong game_data.gd): mặt ghế cao SEAT, mặt bàn cao DESK,
đệm sofa cao SOFT. Đổi các số này thì phải đổi `surfaceHeightPx`, `liftPx` (1 pixel = 1.25 đơn vị).
"""
from PIL import Image, ImageDraw

from iso_render import Model, cloth, plain, ribbed, wood

SEAT, DESK, SOFT = 16, 30, 13
WALNUT, OAK, DARKWOOD = (108, 70, 48), (122, 72, 42), (92, 56, 38)
STEEL, BRASS = plain((52, 52, 62)), plain((206, 158, 66))
SE, SW, NE, NW = 1, 0, 2, 3  # hướng mặt của món -> `turn`


def desk():
    m = Model(1, 2)
    m.box((3, 3, DESK - 3), (45, 93, DESK), wood(WALNUT))
    for b in (5, 88):
        for a in (5, 40):
            m.box((a, b, 0), (a + 3, b + 3, DESK - 3), STEEL)
        m.box((7, b + .5, 4), (41, b + 2.5, 6.5), STEEL)
        m.box((7, b, DESK - 6), (41, b + 3, DESK - 3), STEEL)
    m.box((22, 7, 4), (25, 90, 6.5), STEEL)
    return m


def reading_table():
    top = wood(DARKWOOD)

    def inlay(p, axis):
        c = top(p, axis)
        c[(axis == 2) & (abs(p[:, 0] - 24) < 1)] = (190, 144, 60)
        return c
    m = Model(1, 2)
    m.box((2, 2, DESK - 4), (46, 94, DESK), inlay, r=1)
    leg, bar = wood(DARKWOOD, 2), wood(DARKWOOD, 0)
    for b in (6, 83):
        for a in (5, 36):
            m.box((a, b, 0), (a + 7, b + 7, DESK - 4), leg)
        m.box((10, b + 2, 5), (38, b + 5, 10), bar)
    m.box((22, 10, 6), (26, 86, 9), wood(DARKWOOD))
    return m


# Đệm ghế rộng 28 cho vừa hông nhân vật, mép trước ở b = 34 để ống chân buông ra ngoài mép.
def wood_chair(turn):
    away = turn in (NE, NW)
    m, leg = Model(turn=turn), wood(OAK, 2)
    for a in (10, 35):
        m.box((a, 30.5, 0), (a + 3, 33.5, SEAT - 3), leg)
        m.box((a, 10, 0), (a + 3, 13, SEAT + 2), leg)
        m.box((a, 10, SEAT + 1), (a + 3, 12.5, 41), leg, lean=.1, front=away)
        m.box((a + .5, 12, 5), (a + 2.5, 32, 7), wood(OAK, 1))
    m.box((11, 31, 6.5), (37, 33, 8.5), wood(OAK, 0))
    m.box((9.5, 10, SEAT - 4.5), (38.5, 34.5, SEAT - 2), wood(OAK, 0))
    m.box((10, 11, SEAT - 3), (38, 34, SEAT), cloth((52, 86, 58)), r=1.5)
    m.box((9, 8, 30), (39, 10.5, 42), wood(OAK, 0), r=1, front=away)
    return m


def office_chair(turn):
    away = turn in (NE, NW)
    dark, seat, mesh = plain((58, 60, 74)), cloth((104, 112, 140)), cloth((78, 84, 108), .1)
    m = Model(turn=turn)
    for a, b in ((0, 14), (13.3, 4.3), (8.2, -11.3), (-8.2, -11.3), (-13.3, 4.3)):
        m.rod((24, 23, 4.5), (24 + a, 23 + b, 3), 1.3, dark)
        m.rod((24 + a, 23 + b, 1.6), (24 + a, 23 + b, 1.8), 1.9, plain((40, 40, 50)))
    m.rod((24, 23, 3), (24, 23, SEAT - 4), 2, plain((130, 132, 146)))
    m.box((12, 13, SEAT - 5), (36, 33, SEAT - 3), dark, r=1)
    m.box((10, 11, SEAT - 4), (38, 34, SEAT), seat, r=2)
    m.rod((24, 12, SEAT - 4), (24, 7.5, 25), 1.7, dark, front=away)
    m.box((10.5, 8.5, 20), (37.5, 11, 45), mesh, r=1.2, lean=.1, front=away)
    m.box((10, 7.8, 29), (38, 9.5, 31), dark, lean=.1, front=away)
    near = 8.5 if turn in (SE, NE) else 39.5  # tay ghế ở phía người xem
    for a in (8.5, 39.5):
        m.rod((a, 17, SEAT - 3), (a, 17, 24), 1.1, dark, front=a == near)
        m.box((a - 1.6, 11, 24), (a + 1.6, 23, 26), dark, r=1, front=a == near)
    return m


def sofa(color, w=2, pillows=(), arm=8, back=35, legs=OAK, tufted=False):
    """Sofa nhìn về +b. Lưng dày tới b = 16, mép đệm ở b = 39 để ống chân người ngồi buông sát mép."""
    m, end = Model(w, 1), w * 48 - 4
    fab = cloth(color)
    for a in (6, end - 5):
        for b in (6, 34):
            m.box((a, b, 0), (a + 3, b + 3, 4), wood(legs, 2))
    m.box((4, 4, 3), (end, 38, 9), fab, r=1)
    m.box((4, 3, 3), (end, 11, back - 2), fab, r=2)
    m.box((4, 4, 3), (4 + arm, 39, SOFT + 9), fab, r=2)
    m.box((end - arm, 4, 3), (end, 39, SOFT + 9), fab, r=2, front=True)
    inner = end - 4 - 2 * arm
    for i in range(w):
        a0, a1 = 4 + arm + i * inner / w, 4 + arm + (i + 1) * inner / w
        m.box((a0 + .3, 10, 7), (a1 - .3, 39.5, SOFT), fab, r=2)
        m.box((a0 + .3, 9, SOFT - 1), (a1 - .3, 15.5, back + 1), fab, r=3)
        if tufted:
            for a in (a0 + inner / w * .3, a0 + inner / w * .7):
                m.rod((a, 15.6, SOFT + 14), (a, 15.7, SOFT + 14), .8, plain([c * .55 for c in color]))
    for a, c in pillows:
        m.box((a - 6, 15, SOFT), (a + 6, 18.5, SOFT + 12), cloth(c), r=1.8, lean=.18)
    return m


def pouf():
    m = Model()
    m.disc((24, 24), 17, 0, 12, ribbed((196, 138, 42), (24, 24)), r=5)
    m.disc((24, 24), 2, 11.5, 12.4, plain((170, 112, 30)))
    return m


def round_table():
    m = Model()
    m.disc((24, 24), 20, DESK - 3, DESK, wood(DARKWOOD, 1, 8), r=1)
    m.disc((24, 24), 3.2, 3, DESK - 3, wood(DARKWOOD, 2))
    m.disc((24, 24), 12, 0, 3.5, wood(DARKWOOD, 1), r=1, top=8)
    return m


def booth():
    """Bàn có vách ba phía, mở về +b."""
    m, felt, trim = Model(), cloth((46, 82, 50), .2), 50
    m.box((3, 7, DESK - 3), (45, 46, DESK), wood(OAK, 0))
    m.box((6, 40, DESK - 9), (42, 42, DESK - 3), wood(OAK, 0))
    m.box((23.5, 42, DESK - 8), (24.5, 42.6, DESK - 4), plain((70, 42, 28)))
    for a in (15, 33):
        m.rod((a - 2, 42.4, DESK - 6), (a + 2, 42.4, DESK - 6), .6, BRASS)
    for a in (3, 42):
        m.box((a, 42, 0), (a + 3, 45, DESK - 3), wood(OAK, 2))
    m.box((2, 3, 3), (46, 6, trim), felt)
    m.box((2, 3, 3), (5, 40, trim), felt)
    m.box((43, 3, 3), (46, 40, trim), felt)
    for lo, hi, axis in (((1.5, 2.5, trim), (46.5, 6.5, trim + 2.5), 0), ((1.5, 2.5, trim), (5.5, 41, trim + 2.5), 1),
                         ((42.5, 2.5, trim), (46.5, 41, trim + 2.5), 1), ((1.5, 39, 0), (5.5, 41.5, trim + 2.5), 2),
                         ((42.5, 39, 0), (46.5, 41.5, trim + 2.5), 2), ((42.5, 3, 0), (46.5, 41, 3), 1)):
        m.box(lo, hi, wood(OAK, axis))
    for i, (c, h) in enumerate((((150, 60, 48), 12), ((196, 160, 96), 10), ((60, 92, 120), 13), ((92, 120, 70), 11))):
        m.box((7, 24 + i * 3, DESK), (13, 26.6 + i * 3, DESK + h), plain(c))
    m.disc((17, 12), 3.5, DESK, DESK + 1.5, BRASS)
    m.rod((17, 12, DESK), (17, 10, DESK + 13), .8, BRASS)
    m.box((10, 9, DESK + 12), (25, 15, DESK + 16), plain((190, 150, 62)), r=1.8)
    m.box((11, 9.5, DESK + 11), (24, 15.5, DESK + 12.6), plain((255, 236, 170)), glow=True)
    return m


def metal_shelf():
    m = Model()
    for a in (10, 36):
        for b in (10, 36):
            m.box((a, b, 0), (a + 2, b + 2, 52), STEEL)
    for z in (5, 26, 49):
        m.box((10, 10, z), (38, 38, z + 2), plain((96, 100, 116)))
    for i, c in enumerate(((150, 66, 54), (208, 170, 104), (72, 104, 132), (100, 128, 82), (188, 116, 74))):
        m.box((13 + i * 4, 14, 28), (16.4 + i * 4, 28, 39 + (i * 5) % 4), plain(c))
    m.box((13, 13, 7), (35, 35, 18), cloth((186, 140, 88), .3), r=1)
    m.box((14, 14, 17.5), (34, 34, 18.6), plain((120, 86, 54)))
    return m


# --- máy tính: người dùng ở phía +a (`back` = False, thấy màn hình) hoặc -a (`back` = True, thấy lưng màn hình)

def screen(w, h):
    img = Image.new("RGB", (w, h), (38, 62, 92))
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, w - 2, 2), fill=(96, 140, 176))
    for i in range(4, h - 2, 2):
        d.line((3, i, 3 + (i * 7) % (w - 8), i), fill=[(150, 226, 214), (244, 206, 130), (188, 200, 240)][i // 2 % 3])
    return img


def glass(w, h, at, axis_front):
    """Nội dung màn hình trên mặt quay về người dùng."""
    art = screen(w, h)
    px = art.load()

    def paint(p, axis):
        out = plain((40, 42, 54))(p, axis)
        for i in range(len(p)):
            x, y = int(p[i, 0] - at[0]), int(at[1] - p[i, 2])
            if axis[i] == 1 and p[i, 1] > axis_front and 0 <= x < w and 0 <= y < h:
                out[i] = px[x, y]
        return out
    return paint


def laptop(back):
    m = Model(turn=NW if back else SE)
    body = plain((108, 112, 128))
    # vẽ lúc quay về +b: bàn phím phía trước (+b), màn hình phía sau
    m.box((13.5, 18, 0), (34.5, 32, 1.6), body, r=.5)
    m.box((15, 19.5, 1.4), (33, 26, 1.9), plain((48, 50, 62)), r=.1)
    m.box((21, 27.5, 1.4), (27, 31, 1.9), plain((86, 90, 104)), r=.1)
    m.box((13.5, 16.5, 1), (34.5, 18, 16), body, r=.5, lean=.14)
    m.box((14.5, 17.9, 2.5), (33.5, 18.4, 15), glass(19, 12, (14.5, 15), 17), r=.1, lean=.14, glow=not back)
    if back:
        m.rod((24, 14.7, 9.4), (24, 14.8, 9.4), 1.3, plain((214, 220, 232)))
    return m


def monitors(back):
    m = Model(turn=NW if back else SE)
    dark = plain((56, 58, 72))
    m.disc((24, 20), 6, 0, 1.5, dark)
    m.rod((24, 19, 1), (24, 18, 10), 1.4, dark)
    for a in (1, 24.5):
        m.box((a, 18, 6), (a + 22.5, 20.5, 22), dark, r=.6)
        m.box((a + 1, 20, 7), (a + 21.5, 20.8, 21), glass(20, 14, (a + 1.2, 21), 20), r=.1, glow=not back)
        if back:
            m.box((a + 6, 16.8, 10), (a + 16, 18.2, 17), plain((74, 76, 92)), r=.4)
    return m


def keyboard(back):
    m = Model(turn=NW if back else SE)
    m.box((9, 19, 0), (31, 28, 1.6), plain((206, 190, 172)), r=.5)
    for i in range(7):
        for j in range(3):
            m.box((10 + i * 2.9, 20 + j * 2.6, 1.4), (12.2 + i * 2.9, 21.9 + j * 2.6, 2.2), plain((240, 230, 214)), r=.2)
    m.box((34, 21, 0), (37.5, 26.5, 2.2), plain((236, 226, 214)), r=1.1)
    return m


FLOOR = {
    "workspace/double_desk": desk, "library/reading_table": reading_table,
    "library/study_chair": lambda: wood_chair(SW), "library/study_chair_back": lambda: wood_chair(NW),
    "workspace/chair_front": lambda: office_chair(NW), "workspace/chair_side": lambda: office_chair(NE),
    "workspace/chair_back": lambda: office_chair(SE),
    "living_room/sofa_iso": lambda: sofa((62, 67, 88), pillows=((17, (150, 156, 172)),)),
    "living_room/sofa_straight": lambda: sofa((96, 112, 86), pillows=((17, (206, 196, 160)),)),
    "library/loveseat": lambda: sofa((48, 82, 48), arm=6, back=33, tufted=True),
    "library/armchair": lambda: sofa((162, 84, 44), 1, arm=7, back=36, pillows=((14, (112, 124, 60)),)),
    "library/pouf": pouf, "library/round_table": round_table, "library/study_booth": booth,
    "living_room/metal_shelf": metal_shelf,
}
SURFACE = {"workspace/laptops": laptop, "workspace/monitors": monitors, "workspace/mouse_keyboards": keyboard}
