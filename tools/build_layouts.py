"""Dựng layout mẫu của phòng cá nhân, phòng theo mã và phòng chung: uv run tools/build_layouts.py

Ghi cùng một nội dung ra server/layouts.json (server đọc) và data/layouts.json (game dùng khi ngoại tuyến).

Phòng chung gồm các khu (zone) hình chữ nhật, mỗi khu một độ cao. Cầu thang có thêm `z2` (độ cao ở đầu
phía trước) và `axis`; chúng luôn cao dần về phía sau, tức gx hoặc gy giảm dần, để nhìn thấy bậc.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEVEL = 45  # một ô cầu thang cao bấy nhiêu đơn vị phòng, bằng một ngăn kệ sách


class Room:
    def __init__(self, prefix):
        self.prefix, self.items = prefix, []

    def add(self, catalog_id, gx, gy, flip=False, layer="floor", elev=0, parent=None, toggled=False):
        item = {"uid": f"{self.prefix}{len(self.items) + 1}", "catalogId": catalog_id, "gx": gx, "gy": gy,
                "rotation": 0, "flipped": flip, "layer": layer, "elevationPx": elev, "toggled": toggled}
        if parent:
            item["parentSurfaceUid"] = parent["uid"]
        self.items.append(item)
        return item

    def on(self, parent, catalog_id, dx, dy, flip=False, elev=40):
        return self.add(catalog_id, parent["gx"] + dx, parent["gy"] + dy, flip, "surface", elev, parent)

    def wall(self, catalog_id, gx, gy, left, elev):
        return self.add(catalog_id, gx, gy, left, "wall", elev)

    def chairs(self, *cells, front="study_chair", back="study_chair_back", turn=("se", "ne")):
        """(gx, gy, hướng nhìn), ô ngay cạnh bàn; ghế được đẩy sát vào để tay người ngồi chạm mặt bàn."""
        for gx, gy, facing in cells:
            dx, dy = AHEAD[facing]
            near = TUCK_FAR if facing in ("se", "sw") else TUCK_NEAR
            self.add(front if facing in ("se", "sw") else back, round(gx + dx * near, 2), round(gy + dy * near, 2), facing in turn)

    def swivels(self, *cells):
        """Như `chairs`, bằng ghế văn phòng."""
        self.chairs(*cells, front="chair_back", back="chair_front", turn=("sw", "ne"))

    def shells(self, *cells):
        """Như `chairs`, bằng ghế nhựa: (màu, gx, gy, hướng nhìn)."""
        for color, *cell in cells:
            self.chairs(cell, front=f"shell_{color}", back=f"shell_{color}_back")

    def use(self, table, gx, gy, facing, thing="laptop"):
        """Để `thing` trên bàn ngay trước ghế ở (gx, gy). Laptop luôn quay màn hình về phía người ngồi."""
        dx, dy = AHEAD[facing]
        far = facing in ("se", "sw")
        if thing == "laptop":
            thing = "laptop_back" if far else "laptops"
        reach = 1.1 if far else 1.02  # đồ trên bàn vẽ dồn về phía xa một chút, nên phía xa phải đặt sâu hơn để cả máy nằm trên mặt bàn
        return self.on(table, thing, round(gx + 0.5 + dx * reach - table["gx"], 2), round(gy + 0.5 + dy * reach - table["gy"], 2), facing in ("sw", "ne"))

    def study(self, x, y, flip=False):
        """Bàn học đôi 2 × 2 ô, bốn ghế, laptop trước mỗi ghế; `flip` xoay ghế sang hai cạnh kia."""
        t = self.add("study_table", x, y, flip)
        self.on(t, "desk_lamp", 1.0, 1.0)
        seats = [(x + i, y + d, f) if flip else (x + d, y + i, f) for d, f in ((-1, "sw" if flip else "se"), (2, "ne" if flip else "nw")) for i in (0, 1)]
        for seat in seats:
            self.use(t, *seat)
        self.chairs(*seats)


AHEAD = {"se": (1, 0), "sw": (0, 1), "nw": (-1, 0), "ne": (0, -1)}
TUCK_FAR, TUCK_NEAR = 0.24, 0.24  # dưới 0.25 để bản cài cũ (làm tròn nửa ô) vẫn thấy ghế đúng ô


def perimeter(floor):
    has = lambda x, y: 0 <= y < len(floor) and 0 <= x < len(floor[y]) and floor[y][x] != "."
    walls = []
    for y, row in enumerate(floor):
        for x in range(len(row)):
            if has(x, y):
                walls += [f"L:{x},{y}"] * (not has(x - 1, y)) + [f"R:{x},{y}"] * (not has(x, y - 1))
    return walls


def layout(room, floor, theme, **extra):
    return {"allowGuestBuild": False, "floorMap": floor, "wallTheme": theme, "lightingMode": "day",
            "rainEnabled": False, **extra, "items": room.items}


def default_room():
    r = Room("item_")
    r.add("bookcase", 0, 0)
    r.add("bookcase", 0, 2)
    r.add("loveseat", 2, 0)
    r.add("floor_lamp", 4, 0)
    r.add("fig_tree", 7, 0)
    r.study(3, 3)
    r.add("armchair", 6, 3)
    r.add("round_table", 6, 4)
    r.add("monstera", 7, 6)
    r.add("main_door_t", 0, 5)
    r.wall("sunburst_clock", 2, 0, False, 95)
    r.wall("window_curtains", 5, 0, False, 65)
    floor = ["WWWWWWWW", "WWWWWWWW", "WWCCCCWW", "WWCCCCWW", "WWCCCCWW", "WWCCCCWW", "WWWWWWWW"]
    return layout(r, floor, "cream", allowGuestBuild=True)


def personal_room():
    r = Room("p_")
    r.add("fig_tree", 3, 3)
    d = r.add("double_desk", 3, 4)
    r.swivels((4, 4.5, "nw"))
    r.on(d, "desk_lamp", 0.35, 0.3, elev=44)
    r.on(d, "laptops", 0.5, 0.95, elev=44)
    r.on(d, "desk_plant", 0.4, 1.65, elev=44)
    r.wall("window_curtains", 3, 4, True, 65)
    r.add("bookcase", 4, 3, True)
    r.wall("sunburst_clock", 6, 3, False, 95)
    r.add("armchair", 7, 3)
    r.add("floor_lamp", 8, 3)
    r.add("round_table", 6, 5.5)
    r.add("pouf", 6, 6.5)
    r.add("main_door_t", 3, 7)
    room = ["WWWWWW", "WWWWWW", "WWCCCW", "WWCCCW", "WWCCCW", "WWWWWW"]
    floor = ["." * 14] * 3 + ["..." + row + "....." for row in room] + ["." * 14] * 5
    return layout(r, floor, "cream", walls=perimeter(floor), isPersonal=True, maxItems=30, maxFloorTiles=50, maxWallTiles=50)


def lay_zones(zones):
    """(bảng ô sàn, danh sách tường) của một phòng nhiều tầng."""
    w, h = max(z["x"] + z["w"] for z in zones), max(z["y"] + z["h"] for z in zones)
    grid = [["."] * w for _ in range(h)]
    used = set()
    walls = []
    for z in zones:
        for y in range(z["y"], z["y"] + z["h"]):
            for x in range(z["x"], z["x"] + z["w"]):
                assert (x, y) not in used, f"{z['name']} chồng lên khu khác ở {x},{y}"
                used.add((x, y))
                grid[y][x] = z["floor"]
        walls += [f"L:{z['x']},{z['y'] + i}" for i, c in enumerate(z.get("left", "")) if c != "-"]
        walls += [f"R:{z['x'] + i},{z['y']}" for i, c in enumerate(z.get("right", "")) if c != "-"]
    return grid, walls


def mansion():
    zones, r = [], Room("m_")

    def zone(name, x, y, w, h, z, floor="W", **extra):
        z2 = {"z2": extra.pop("z2") * LEVEL} if "z2" in extra else {}
        zones.append({"name": name, "x": x, "y": y, "w": w, "h": h, "z": z * LEVEL, **z2, "floor": floor, **extra})

    # mỗi khu một màu gỗ, một kiểu tường: S kệ sách, W cửa sổ vòm, P sơn theo `theme`; "-" là lan can
    zone("Phòng yên lặng", 0, 0, 7, 7, 7, tint="#a98a78", left="SSSSSSS", right="SSSSSSS")
    zone("Cầu trên cao", 7, 2, 4, 1, 7, slab=18, tint="#c9a283")
    zone("Gác ngắm sao", 11, 0, 10, 4, 7, tint="#b99a86", right="SSWWSWWSWW")
    zone("Nhà kính", 1, 8, 6, 7, 6, floor="B", tint="#dfe8d6", left="WWWWWWW", right="WWWW--")
    zone("Phòng đọc lớn", 10, 8, 10, 8, 3, tint="#b08c74", left="SSSSS---", right="SSWWSSS---")
    zone("Khu học nhóm", 22, 7, 6, 7, 1, tint="#e8d3b8", left="PPP----", right="PWWPWW", theme="navy")
    zone("Sảnh cà phê", 14, 19, 9, 7, 0, tint="#d8b795", left="PWWPPPP", theme="forest")
    zone("Lò sưởi", 24, 16, 6, 6, -1, tint="#a5826b")
    zone("Vườn treo", 14, 28, 6, 4, -2, floor="B", tint="#cfe0c4", slab=40)
    zone("Thang nhà kính", 5, 7, 2, 1, 7, z2=6, axis="y")
    zone("Thang gác", 17, 4, 2, 4, 7, z2=3, axis="y")
    zone("Thang phía tây", 7, 13, 3, 2, 6, z2=3, axis="x")
    zone("Thang phía đông", 20, 10, 2, 2, 3, z2=1, axis="x")
    zone("Thang lớn", 16, 16, 3, 3, 3, z2=0, axis="y")
    zone("Thang lò sưởi", 25, 14, 2, 2, 1, z2=-1, axis="y")
    zone("Bậc tam cấp", 23, 20, 1, 2, 0, z2=-1, axis="x")
    zone("Thang vườn", 16, 26, 2, 2, 0, z2=-2, axis="y")
    # tháp sách trang trí, không đi lên được
    for x, y, w, h, z in ((8, 9, 1, 2, 5), (23, 2, 2, 2, 5), (27, 4, 1, 1, 3), (8, 18, 2, 2, 1), (11, 22, 1, 2, -1), (5, 17, 1, 1, 3),
                          (21, 28, 2, 1, -2), (22, 15, 1, 1, 1)):
        zone("Tháp sách", x, y, w, h, z, floor=".")

    grid, walls = lay_zones(zones)

    def rug(x, y, w, h):
        for j in range(y, y + h):
            for i in range(x, x + w):
                grid[j][i] = "C"

    # Sảnh cà phê
    rug(17, 20, 2, 5)
    r.add("main_door_t", 14, 24)
    r.add("grandfather_clock", 14, 22)
    r.add("fig_tree", 14, 19)
    r.add("coffee_bar", 20, 19)
    r.add("monstera", 22, 19)
    for x, y in ((20, 22), (20, 24)):
        r.add("round_table", x, y)
        r.chairs((x - 1, y, "se"), (x + 1, y, "nw"))
    r.add("round_table", 15, 20)
    r.add("armchair", 15, 19)
    r.add("floor_lamp", 14, 20)
    r.add("planter", 15, 25)
    r.add("monstera", 22, 25)

    # Phòng đọc lớn
    rug(11, 10, 8, 4)
    for x in (12, 16):
        for y in (10, 12):
            r.study(x, y)
    r.add("globe", 10, 8)
    r.add("ladder", 12, 8)
    r.add("bookcase", 14, 8, True)
    r.add("floor_lamp", 10, 12)
    r.add("book_pile", 10, 10)
    r.add("planter", 11, 15)
    r.add("planter", 13, 15)
    r.add("fig_tree", 19, 15)
    r.add("monstera", 19, 8)

    # Nhà kính
    rug(2, 10, 4, 3)
    r.add("planter", 1, 8)
    r.add("planter", 3, 8)
    r.add("fig_tree", 1, 10)
    r.add("monstera", 1, 11)
    r.add("fig_tree", 1, 13)
    r.add("loveseat", 3, 10)
    r.add("round_table", 3, 11)
    r.add("armchair", 2, 11, True)
    r.add("pouf", 4, 12)
    r.add("planter", 2, 14)
    r.add("planter", 4, 14)
    r.add("monstera", 6, 11)

    # Phòng yên lặng
    rug(1, 3, 5, 1)
    for x, y in ((1, 1), (3, 1), (5, 1), (1, 4), (3, 4)):
        r.add("study_booth", x, y)
        r.chairs((x, y + 1, "ne"))
    r.add("monstera", 0, 0)
    r.add("book_pile", 0, 3)
    r.add("planter", 0, 6)  # ba ô này khuất sau tường nhà kính nên không để ai đứng
    r.add("book_pile", 2, 6)
    r.add("fig_tree", 6, 0)

    # Gác ngắm sao
    rug(12, 1, 4, 2)
    r.add("armchair", 12, 1, True)
    r.add("round_table", 13, 1)
    r.add("armchair", 14, 1)
    r.add("book_pile", 11, 0)
    r.add("telescope", 20, 1)
    r.add("globe", 20, 0)
    r.study(17, 1, True)
    r.add("planter", 13, 3)
    r.add("fig_tree", 20, 3)

    # Khu học nhóm
    rug(23, 9, 4, 2)
    r.study(24, 9)
    r.add("fridge", 27, 7, True)
    r.add("bookcase", 22, 7, True)
    r.add("loveseat", 25, 7)
    r.add("round_table", 27, 10)
    r.chairs((27, 9, "sw"), (27, 11, "ne"))
    r.add("fig_tree", 22, 13)
    r.add("planter", 23, 13)
    r.add("monstera", 27, 13)

    # Lò sưởi
    rug(25, 18, 4, 3)
    r.add("fireplace", 27, 16)
    r.add("loveseat", 25, 18, True)
    r.add("round_table", 27, 18)
    r.add("pouf", 27, 20)
    r.add("pouf", 28, 19)
    r.add("floor_lamp", 24, 17)
    r.add("book_pile", 29, 17)
    r.add("monstera", 29, 21)

    # Vườn treo
    r.add("fig_tree", 14, 28)
    r.add("planter", 18, 28)
    r.add("armchair", 15, 29, True)
    r.add("round_table", 16, 29)
    r.add("watermelon_mat", 18, 30)
    r.add("planter", 14, 31)
    r.add("monstera", 19, 31)

    return layout(r, ["".join(row) for row in grid], "brick", walls=walls, locked=True, spawn=[17.5, 23.5],
                  zones=back_to_front(zones), roomName="Phòng chung")


def office():
    """Phòng chung thứ hai: xưởng nhỏ của một nhóm khởi nghiệp. Một căn phòng, một bàn lớn, đồ đạc bừa vừa đủ.

    Đồ ở đây phải cùng chất với phòng (nhựa màu, ván ép, thép, đồ tận dụng); đừng lấy đồ gỗ cổ của thư viện sang."""
    r = Room("o_")
    # Phòng chỉ là một phần của tòa nhà: sau cửa là buồng thang, sau hai bức tường là mái các căn bên cạnh.
    ox, oy = 3, 2  # đồ bên dưới tính theo góc phòng, dời một lượt ở cuối
    # G cửa sổ nhìn ra vườn, P bê tông; openFront: hai mép trước để trống, không lan can
    room = {"name": "Văn phòng", "x": ox, "y": oy, "w": 13, "h": 9, "z": 0, "floor": "W", "theme": "concrete", "openFront": True,
            "tint": "#f0d9bd", "left": "PGGGPPPPP", "right": "PPPPPGGGPPPPP"}
    block = lambda name, x, y, w, h, z, **extra: {"name": name, "x": x, "y": y, "w": w, "h": h, "z": z, "floor": ".", "sheet": "concrete",
                                                "drop": z + 315, **extra}
    zones = back_to_front([block("Nhà phía sau", 3, 0, 13, 2, 90), block("Nhà bên cạnh", 0, 0, 3, 7, 90),
                           block("Buồng thang", 0, 7, 3, 4, 270, face="stairwell"), room])
    grid, walls = lay_zones(zones)

    def rug(x, y, w, h):
        for j in range(oy + y, oy + y + h):
            for i in range(ox + x, ox + x + w):
                grid[j][i] = "C"

    # bàn lớn: hai bàn kê sát mép (mặt bàn hụt 1/6 ô mỗi đầu nên lùi 1/3 ô), mỗi người một kiểu ghế
    a, b = r.add("meeting_table", 4, 3.5, True), r.add("meeting_table", 6.67, 3.5, True)
    for t, things in ((a, (("coffee_mug", 0.95, 0.35), ("paper_mess", 1.5, 0.95), ("arm_lamp", 2.05, 0.6), ("headphones", 0.75, 1.05), ("sticky_notes", 2.1, 1.65))),
                      (b, (("snacks", 0.5, 1.0), ("desk_plant", 1.3, 1.0), ("coffee_mug", 1.75, 0.45), ("pen_holder", 2.0, 1.0), ("desk_bunny", 2.55, 1.0)))):
        for thing in things:
            r.on(t, *thing)
    for t, x, y, facing, thing in ((a, 4, 2.5, "sw", "laptop"), (a, 5, 2.5, "sw", "open_book"), (b, 6.5, 2.5, "sw", "laptop"), (b, 8.5, 2.5, "sw", "laptop"),
                                   (a, 4, 5.5, "ne", "laptop"), (a, 5, 5.5, "ne", "monitor"), (b, 7.5, 5.5, "ne", "laptop"), (b, 8.5, 5.5, "ne", "drawing_tablet"),
                                   (a, 3, 4, "se", "paperbacks")):
        r.use(t, x, y, facing, thing)
    r.swivels((4, 2.5, "sw"), (6.5, 2.5, "sw"), (8.5, 2.5, "sw"), (5, 5.5, "ne"), (7.5, 5.5, "ne"), (10, 4, "nw"))
    r.shells(("yellow", 5, 2.5, "sw"), ("coral", 7.5, 2.5, "sw"), ("coral", 4, 5.5, "ne"), ("yellow", 6.5, 5.5, "ne"),
             ("yellow", 8.5, 5.5, "ne"), ("coral", 3, 4, "se"))
    r.add("pc_tower", 10, 2.5)
    r.add("paper_balls", 3, 5.5)

    # tường sau: kệ, máy hát, xe đạp dưới cửa sổ, góc cà phê
    r.add("fig_tree", 0, 0)
    r.add("cubby", 1, 0)
    r.add("record_player", 3, 0)
    r.add("bicycle", 5.5, 0)
    r.add("pantry", 8, 0)
    r.add("fridge", 10, 0)
    r.add("floor_clutter", 11, 0)
    r.add("boxes", 12, 0.5)
    r.wall("neon_name", 3, 0, False, 110)
    r.wall("posters", 8, 0, False, 102)
    r.wall("bunting", 10, 0, False, 158)
    r.wall("wire_grid", 11, 0, False, 80)

    # góc sofa bên trái
    rug(0, 1, 3, 3)
    r.add("sofa_iso", 0, 1, True)
    r.add("crate_table", 2, 2.5)
    r.add("lounge_chair", 2, 1)
    r.add("magazines", 0, 3)
    r.add("stool", 1, 3.5)
    r.add("metal_shelf", 0, 5)
    r.wall("kanban", 0, 5, True, 80)
    r.wall("bunting", 0, 6, True, 150)
    r.add("studio_door", 0, 7, True)
    r.add("sneakers", 1, 6.5)
    r.add("skateboard", 0, 8)
    r.add("duck", 2.5, 7)
    r.add("watermelon_mat", 4.5, 7.5)

    # góc ngả lưng phía trước
    rug(7, 7, 5, 2)
    r.add("beanbag", 7, 7.5, True)
    r.add("beanbag", 8.5, 7)
    r.add("couch", 10, 7)
    r.add("crate_table", 9, 8)
    r.add("paper_lamp", 12, 7)
    r.add("monstera", 12, 8)
    r.add("plant_shelf", 12, 4.5, True)

    for item in r.items:
        item["gx"], item["gy"] = item["gx"] + ox, item["gy"] + oy
    return layout(r, ["".join(row) for row in grid], "cream", walls=walls, locked=True, spawn=[ox + 1.5, oy + 6.0],
                  zones=zones, roomName="Văn phòng startup", style="office")


def corp():
    """Phòng chung thứ ba: một tầng của tập đoàn lớn trong tòa tháp kính, mặt sàn phẳng chia khu bằng tường ngăn.

    Đồ gỗ cổ của thư viện không vào đây: ghế nhựa, ghế xoay, bàn kính, cửa khung thép."""
    zones, r = [], Room("c_")

    def zone(name, x, y, w, h, floor="W", **extra):
        for side, size in (("left", h), ("right", w)):
            for plan in (extra, extra.get("inner", {})):
                assert len(plan.get(side, "-" * size)) == size, f"{name}: tường {side} phải dài {size} ô"
        zones.append({"name": name, "x": x, "y": y, "w": w, "h": h, "z": 0, "floor": floor, "glassFront": True, **extra})

    # left, right: tường bao phía sau (G kính nhìn ra thành phố, P sơn).
    # inner: tường ngăn với khu bên cạnh (p tường sơn, g vách kính, - lối đi).
    zone("Phòng họp", 0, 0, 8, 8, sheet="carpet", left="GGPPPPGG", right="GGPPPPGG", theme="teal")
    zone("Khu kỹ sư", 8, 0, 13, 8, sheet="concrete", right="GGPPPPGGGGGGG", inner={"left": "ggg--ggg"}, theme="loft")
    zone("Xưởng ý tưởng", 21, 0, 8, 8, tint="#f0dcc0", right="GPPPPPGG", inner={"left": "pppp--pp"}, theme="loft")
    zone("Sảnh lễ tân", 0, 8, 11, 6, sheet="concrete", left="PPPPPP", inner={"right": "ppppp--p---"}, theme="teal")
    zone("Khu chung", 11, 8, 10, 6, sheet="concrete", inner={"right": "----gggggg"}, theme="loft")
    zone("Khu tập trung", 21, 8, 8, 6, sheet="carpet", tint="#e6dcf0", inner={"left": "gg--gg", "right": "pppppp--"}, theme="navy")
    zone("Bếp chung", 0, 14, 10, 7, floor="B", left="PPGGGPP", inner={"right": "pppp--pppp"}, theme="teal")
    zone("Khu giải trí", 10, 14, 11, 7, tint="#e2c3a2", inner={"left": "pp--ppp", "right": "ppp----pppp"}, theme="brick")
    zone("Vườn trong nhà", 21, 14, 8, 7, floor="B", tint="#d4dccb", inner={"left": "ggg--gg", "right": "gg----gg"}, theme="forest")
    grid, walls = lay_zones(zones)
    for z in zones:
        inner = z.get("inner", {})
        walls += [f"L:{z['x']},{z['y'] + i}" for i, c in enumerate(inner.get("left", "")) if c != "-"]
        walls += [f"R:{z['x'] + i},{z['y']}" for i, c in enumerate(inner.get("right", "")) if c != "-"]

    def rug(x, y, w, h):
        for j in range(y, y + h):
            for i in range(x, x + w):
                grid[j][i] = "C"

    # Phòng họp
    rug(1, 2, 5, 5)
    t = r.add("meeting_table", 3, 3)
    for x, y, facing in ((2, 3, "se"), (2, 5, "se"), (5, 4, "nw")):
        r.use(t, x, y, facing)
    r.use(t, 2, 4, "se", "open_book")
    r.on(t, "coffee_mug", 1.5, 0.9)
    r.swivels((2, 3, "se"), (2, 4, "se"), (2, 5, "se"), (5, 3, "nw"), (5, 4, "nw"), (5, 5, "nw"), (3.5, 6, "ne"))
    r.wall("tv_chart", 3, 0, False, 72)
    r.wall("whiteboard", 0, 3, True, 72)
    r.add("fig_tree", 0, 0)
    r.add("monstera", 7, 0)

    # Khu kỹ sư
    for x in (9, 12, 15):
        for n, y in enumerate((1, 3, 5)):
            d = r.add("office_desk", x, y)
            r.on(d, "monitors" if (x + y) % 3 == 0 else "monitor", 0.32, 0.55)
            r.on(d, "mouse_keyboards", 0.68, 0.5)
            if n == 1:
                r.on(d, "laptops", 0.5, 1.45)
            else:
                r.on(d, "monitor", 0.32, 1.5)
                r.on(d, ("coffee_mug", "desk_plant", "pen_holder")[(x // 3 + n) % 3], 0.65, 1.8)
            r.swivels((x + 1, y, "nw"), (x + 1, y + 1, "nw"))
    r.wall("kanban", 10, 0, False, 72)
    r.wall("whiteboard", 12, 0, False, 72)
    r.add("printer", 18, 0)
    r.add("server_rack", 19, 0, True)
    r.add("server_rack", 20, 0, True)
    r.add("table_glass_round_1", 19, 4)
    r.swivels((18, 4, "se"), (20, 4, "nw"), (19, 3, "sw"))
    r.add("monstera", 20, 7)
    r.add("fig_tree", 8, 0)

    # Xưởng ý tưởng
    rug(23, 3, 4, 3)
    r.wall("whiteboard", 22, 0, False, 72)
    r.wall("kanban", 24, 0, False, 72)
    r.add("beanbag", 24, 3)
    r.add("beanbag", 25, 3)
    r.add("table_glass_round_1", 24, 4)
    r.add("beanbag", 23, 4, True)
    r.add("pouf", 26, 5, True)
    d = r.add("office_desk", 27, 1, True)
    r.on(d, "drawing_tablet", 0.6, 0.65)
    r.on(d, "monitor", 1.4, 0.32, True)
    r.swivels((27, 2, "ne"), (28, 2, "ne"))
    r.add("fig_tree", 21, 0)
    r.add("monstera", 21, 7)

    # Sảnh lễ tân
    rug(7, 10, 4, 3)
    r.add("studio_door", 0, 11, True)
    r.wall("neon", 0, 8, True, 100)
    r.add("reception", 2, 10)
    r.swivels((3, 9, "sw"))
    r.add("fig_tree", 0, 8)
    r.add("sofa_iso", 8, 10)
    r.add("table_glass_round_1", 8, 12)
    r.add("beanbag", 10, 11)
    r.add("monstera", 0, 13)

    # Khu chung
    t = r.add("meeting_table", 17, 9)
    for x, y, facing in ((16, 9, "se"), (16, 11, "se"), (19, 10, "nw"), (19, 11, "nw")):
        r.use(t, x, y, facing)
    r.on(t, "coffee_mug", 0.6, 1.5)
    r.swivels((16, 9, "se"), (16, 10, "se"), (16, 11, "se"), (19, 9, "nw"), (19, 10, "nw"), (19, 11, "nw"))
    r.add("planter", 18, 13)
    r.add("fig_tree", 20, 8)
    r.add("monstera", 12, 13)

    # Khu tập trung
    for x in (22, 24, 26):
        for y in (8, 11):
            r.add("study_booth", x, y)
            r.swivels((x, y + 1, "ne"))
    r.add("monstera", 28, 13)

    # Bếp chung
    r.add("fridge", 0, 14)
    r.add("stove_counter", 0, 15)
    r.add("trash_bin", 3, 14)
    r.add("coffee_bar", 6, 14)
    r.add("water_cooler", 8, 14, True)
    r.add("vending_machine", 9, 14, True)
    for x, y in ((2, 18), (6, 18)):
        r.add("table_glass_round_1", x, y)
        r.shells(("coral", x - 1, y, "se"), ("yellow", x, y - 1, "sw"), ("coral", x + 1, y, "nw"), ("yellow", x, y + 1, "ne"))
    r.add("monstera", 0, 20)
    r.add("fig_tree", 9, 20)

    # Khu giải trí
    r.add("ping_pong", 15, 16)
    r.add("arcade", 17, 14, True)
    r.add("arcade", 18, 14, True)
    r.add("vending_machine", 20, 14, True)
    r.add("beanbag", 11, 18, True)
    r.add("beanbag", 12, 18)
    r.add("table_glass_round_1", 12, 19)
    r.add("monstera", 10, 20)
    r.add("fig_tree", 20, 20)

    # Vườn trong nhà
    r.add("loveseat", 25, 16)
    r.add("table_glass_round_1", 25, 17)
    r.add("beanbag", 24, 18, True)
    r.add("watermelon_mat", 22, 19)
    r.add("planter", 24, 20)
    r.add("fig_tree", 28, 14)
    r.add("fig_tree", 21, 14)
    r.add("monstera", 28, 20)
    r.add("monstera", 21, 20)

    return layout(r, ["".join(row) for row in grid], "cream", walls=walls, locked=True, spawn=[4.5, 12.5],
                  zones=back_to_front(zones), roomName="Văn phòng tập đoàn", style="corp")


def back_to_front(zones):
    """Khu ở sau (gx, gy nhỏ hơn) đứng trước trong danh sách. Hai khu nằm ngang nhau thì không che nhau."""
    def behind(a, b):
        ax, ay = a["x"] + a["w"] <= b["x"], a["y"] + a["h"] <= b["y"]
        bx, by = b["x"] + b["w"] <= a["x"], b["y"] + b["h"] <= a["y"]
        return (ax or ay) and not (bx or by)

    left, out = list(zones), []
    while left:
        first = next((z for z in left if not any(behind(o, z) for o in left if o is not z)), None)
        assert first, "các khu che nhau thành vòng, không xếp lớp được"
        left.remove(first)
        out.append(first)
    return out


def main():
    data = {"default": default_room(), "personal": personal_room(), "mansion": mansion(), "office": office(), "corp": corp()}
    text = json.dumps(data, ensure_ascii=False, indent=1) + "\n"
    for path in ("server/layouts.json", "data/layouts.json"):
        (ROOT / path).parent.mkdir(exist_ok=True)
        (ROOT / path).write_text(text, encoding="utf-8")
    for name, room in data.items():
        print(name, len(room["items"]), "món,", len("".join(room["floorMap"]).replace(".", "")), "ô")


if __name__ == "__main__":
    main()
