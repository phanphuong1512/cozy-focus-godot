extends Node

const TILE_W: float = 120.0
const TILE_H: float = 60.0
const WALL_HEIGHT: float = 195.0
const TABLE_PX: float = 40.0 # mặt bàn nào kê ghế được cũng cao đúng bằng này (DESK trong tools/furniture_models.py), vì dáng ngồi chỉ có một cỡ
const LOW_TABLE_PX: float = 22.0 # bàn trà trước sofa

## Món người chơi tự lấy ra khi ngồi vào bàn trống. `sprite` là nhìn thấy màn hình (người ngồi phía gần), `back` là từ sau.
const DESK_THINGS: Dictionary = {
	"laptop": {"name": "Laptop", "sprite": "res://sprites/workspace/laptops.png", "back": "res://sprites/workspace/laptop_back.png"},
	"tablet": {"name": "Tablet", "sprite": "res://sprites/workspace/tablet.png", "back": "res://sprites/workspace/tablet_back.png"},
	"book": {"name": "Sách"}, # cầm trên tay, không đặt lên bàn
}

const SERVER_URL: String = "https://cozy-focus-server.onrender.com"
const GOOGLE_CLIENT_ID: String = "743759840913-cr689blpjcct1t6cb6e6cibjusdgavc7.apps.googleusercontent.com"

const WALL_PALETTES: Dictionary = {
	"lofi_purple": {
		"left": Color("#3b2c59"),
		"right": Color("#2e2147"),
		"trim": Color("#523e7a"),
		"base": Color("#1e1530"),
	},
	"cream": {
		"left": Color("#d6c7b2"),
		"right": Color("#c2b19a"),
		"trim": Color("#efe5d6"),
		"base": Color("#8f7e6a"),
	},
	"sage": {
		"left": Color("#6b8c7c"),
		"right": Color("#567365"),
		"trim": Color("#8fb0a0"),
		"base": Color("#3a4f45"),
	},
	"brick": {
		"left": Color("#8f4f49"),
		"right": Color("#733c37"),
		"trim": Color("#b36c64"),
		"base": Color("#4a2522"),
	},
	# các màu dưới chỉ dùng trong hai phòng chung
	"loft": {
		"left": Color("#dcdad5"),
		"right": Color("#c4c2be"),
		"trim": Color("#f2f0ea"),
		"base": Color("#6d7384"),
	},
	"concrete": {
		"left": Color("#bdb8af"),
		"right": Color("#a9a49c"),
		"trim": Color("#d8d3c8"),
		"base": Color("#8a857d"),
	},
	"teal": {
		"left": Color("#4f8788"),
		"right": Color("#417173"),
		"trim": Color("#d9d3c0"),
		"base": Color("#38444f"),
	},
	"forest": {
		"left": Color("#4a6350"),
		"right": Color("#3c5243"),
		"trim": Color("#c9974a"),
		"base": Color("#4b3024"),
	},
	"navy": {
		"left": Color("#4a5a73"),
		"right": Color("#3b4a61"),
		"trim": Color("#c9974a"),
		"base": Color("#4b3024"),
	},
}

# Các phòng chung bày sẵn, phải khớp SHARED_ROOMS trong server/rooms.js. Sảnh dựng danh sách từ đây:
# `art` là tranh trong sprites/menu/, `about` là một câu ngắn.
const SHARED_ROOMS: Dictionary = {
	"GENERAL": {"template": "mansion", "name": "Thư viện chung", "art": "card_shared", "about": "Ngồi học giữa những kệ sách nhiều tầng."},
	"STARTUP-OFFICE": {"template": "office", "name": "Văn phòng startup", "art": "card_office", "about": "Xưởng nhỏ bừa bộn, cả nhóm quanh một bàn lớn."},
	"BIG-CORP": {"template": "corp", "name": "Văn phòng tập đoàn", "art": "card_corp", "about": "Cả một tầng tháp kính, đủ phòng họp, bếp và khu giải trí."},
}

# Các đĩa nhạc. `file` là tên trong sounds/ (dựng bằng tools/build_audio.py), tranh ở sprites/music/ theo `id`.
const ALBUMS: Array = [
	{"id": "lofi", "name": "Quán quen lúc khuya", "about": "Lo-fi chậm với đàn điện và trống nhẹ", "tracks": [
		{"file": "music_1", "name": "Cà phê còn ấm", "by": "Rhodes, vibraphone"},
		{"file": "music_2", "name": "Bàn cạnh cửa sổ", "by": "Rhodes, guitar dây nylon"},
		{"file": "music_3", "name": "Trang vở mới", "by": "Rhodes, kalimba"},
	]},
	{"id": "rain", "name": "Phố mưa", "about": "Piano một mình, không có trống", "tracks": [
		{"file": "rain_1", "name": "Mái hiên", "by": "Piano"},
		{"file": "rain_2", "name": "Chuyến xe cuối", "by": "Piano"},
		{"file": "rain_3", "name": "Hộp nhạc cũ", "by": "Piano, hộp nhạc"},
	]},
	{"id": "cloud", "name": "Trên mây", "about": "Nền ngân dài, gần như không có nhịp, hợp lúc cần tập trung sâu", "tracks": [
		{"file": "cloud_1", "name": "Trôi", "by": "Synth pad, celesta"},
		{"file": "cloud_2", "name": "Khinh khí cầu", "by": "Synth pad, sáo"},
		{"file": "cloud_3", "name": "Trăng non", "by": "Synth pad, kalimba"},
	]},
	{"id": "city", "name": "Đèn thành phố", "about": "Nhịp đều và nhanh hơn, cho lúc cần tỉnh táo", "tracks": [
		{"file": "city_1", "name": "Tàu trên cao", "by": "Guitar điện, synth bass"},
		{"file": "city_2", "name": "Tầng hai mươi", "by": "Vibraphone, synth bass"},
		{"file": "city_3", "name": "Tan làm", "by": "Guitar dây thép, synth bass"},
	]},
]

const DEFAULT_AVATAR: Dictionary = {
	"skinTone": "#f6cdb2", "hair": "messy", "hairColor": "#2f2a33", "eyes": "round", "eyeColor": "#3a2a2a",
	"mouth": "soft", "glasses": "none", "top": "knit", "topColor": "#e9dcc3",
	"bottom": "slim", "bottomColor": "#2f2c36", "shoeColor": "#2c2830",
}

# Thứ tự ở đây là thứ tự thẻ trong bảng nhân vật. Món mới phải có ảnh do tools/build_avatar.py dựng.
const AVATAR_PARTS: Array = [
	{"key": "skin", "label": "Da", "colorKey": "skinTone", "colors": ["#fbe0cc", "#f6cdb2", "#e8b48c", "#d79a6c", "#b87a50", "#96603c", "#74472c", "#573423"]},
	{"key": "hair", "label": "Tóc", "crop": "avatar", "options": {
		"messy": "Rối", "part": "Rẽ ngôi", "bob": "Bob", "long": "Dài thẳng",
	}, "colorKey": "hairColor", "colors": ["#2f2a33", "#4a2c22", "#6b3d24", "#9a5a34", "#c98d4b", "#e8c675", "#b0adb4", "#e8e2e0", "#d98a9c", "#a78bd0", "#4a68b0", "#5da583", "#b5403c"]},
	{"key": "eyes", "label": "Mắt", "crop": "avatar", "options": {"round": "Tròn", "sparkle": "Long lanh", "smile": "Cười"}, "colorKey": "eyeColor", "colors": ["#3a2a2a", "#6b4430", "#a8703a", "#5c8a5a", "#4a7fb0", "#7a6ab0", "#8a8f98", "#b0484a"]},
	{"key": "mouth", "label": "Miệng", "crop": "avatar", "options": {"soft": "Bình thường", "sweet": "Mỉm cười", "grin": "Cười tươi"}},
	{"key": "glasses", "label": "Kính", "crop": "avatar", "options": {"none": "Không kính", "round": "Kính tròn"}},
	{"key": "top", "label": "Áo", "crop": "outfit", "options": {"knit": "Áo len", "sweater": "Áo nỉ", "cardigan": "Cardigan"}, "colorKey": "topColor", "colors": ["#f4f1ec", "#e9dcc3", "#e79aa6", "#c9694f", "#d99a45", "#8fa888", "#6fa3c4", "#8f7cb8", "#39436a", "#4a4650", "#2c2a32"]},
	{"key": "bottom", "label": "Quần", "crop": "outfit", "options": {"slim": "Quần ôm", "jogger": "Quần jogger", "skirt": "Chân váy"}, "colorKey": "bottomColor", "colors": ["#2f2c36", "#4a5470", "#6d8fae", "#55555c", "#6d7b58", "#8a6248", "#c4a888", "#d9d4cc", "#a34e4a", "#7d6a94"]},
	{"key": "shoes", "label": "Giày", "colorKey": "shoeColor", "colors": ["#e6e2e6", "#2c2830", "#5a3a2c", "#c9694f", "#d99a45", "#7f9c7c", "#5f8cb5", "#d98a9c"]},
]

# 12 nhân vật vẽ sẵn của các bản tới 1.0.30. Người chưa cập nhật game vẫn gửi các tên này và cũng chỉ vẽ được chúng.
const LEGACY_AVATARS: Dictionary = {
	"c1": {},
	"c2": {"hair": "part", "hairColor": "#6b3d24", "eyeColor": "#6b4430", "top": "sweater"},
	"c3": {"hair": "part", "hairColor": "#e8c675", "glasses": "round"},
	"c4": {"hair": "long", "eyes": "sparkle"},
	"c5": {"hair": "bob", "hairColor": "#9a5a34", "eyeColor": "#6b4430"},
	"c6": {"hair": "bob", "hairColor": "#c98d4b", "eyeColor": "#6b4430", "glasses": "round", "shoeColor": "#5a3a2c"},
	"c7": {"hair": "messy", "hairColor": "#a78bd0", "eyeColor": "#7a6ab0", "top": "sweater", "topColor": "#8fa888", "bottom": "jogger", "bottomColor": "#c4a888", "shoeColor": "#e6e2e6"},
	"c8": {"hair": "messy", "hairColor": "#6b3d24", "eyes": "smile", "mouth": "grin", "glasses": "round", "top": "cardigan", "topColor": "#d99a45", "bottomColor": "#4a5470", "shoeColor": "#5a3a2c"},
	"c9": {"hair": "part", "hairColor": "#b0adb4", "mouth": "sweet", "top": "cardigan", "topColor": "#39436a", "bottom": "jogger", "bottomColor": "#55555c", "shoeColor": "#e6e2e6"},
	"c10": {"hair": "long", "hairColor": "#9a5a34", "eyes": "sparkle", "mouth": "sweet", "top": "sweater", "topColor": "#e79aa6", "bottom": "skirt", "shoeColor": "#e6e2e6"},
	"c11": {"hair": "long", "hairColor": "#d98a9c", "eyeColor": "#6b4430", "mouth": "sweet", "glasses": "round", "top": "cardigan", "topColor": "#c9694f", "bottom": "jogger", "bottomColor": "#c4a888", "shoeColor": "#5a3a2c"},
	"c12": {"hair": "bob", "hairColor": "#4a68b0", "skinTone": "#e8b48c", "eyes": "smile", "mouth": "grin", "top": "cardigan", "topColor": "#6fa3c4", "bottom": "jogger", "bottomColor": "#6d7b58", "shoeColor": "#e6e2e6"},
}

# Avatar tự tạo lưu từ bản trước 1.0.17 chỉ có tên kiểu tóc.
const LEGACY_HAIR_LOOKS: Dictionary = {
	"girl_long": "c4", "long": "c4", "girl_ponytail": "c10", "ponytail": "c10",
	"girl_bob": "c5", "bob": "c5", "bun": "c6", "spiky": "c3", "short": "c2", "none": "c1",
}

# Kiểu tóc nào thì bản game cũ thấy nhân vật nào.
const HAIR_TO_LEGACY: Dictionary = {"messy": "c1", "part": "c2", "bob": "c5", "long": "c4"}

# mọi ảnh đồ do tools/build_furniture.py xuất ra ở cùng cỡ pixel
const CATALOG_REV: int = 2 # tăng cùng CATALOG_REV trong server/rooms.js khi layout mẫu dùng món mà bản đã phát hành chưa có
const ITEM_SCALE: float = 0.3125

const CATALOG_ITEMS: Array = [
	# ===================================================================
	# 1. PHÒNG KHÁCH & CẤU TRÚC (LIVING ROOM & ENTRYWAY)
	# ===================================================================
	{
		"id": "main_door_b",
		"name": "Cửa chính (tường phải)",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/interior/main_door_closed.png",
		"altSprite": "res://sprites/interior/main_door_open.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallDoor": true,
		"description": "Gắn sát tường. Bấm để mở hoặc đóng.",
	},
	{
		"id": "main_door_t",
		"name": "Cửa chính (tường trái)",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/interior/main_door_closed.png",
		"altSprite": "res://sprites/interior/main_door_open.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallDoor": true,
		"description": "Gắn sát tường. Bấm để mở hoặc đóng.",
	},
	{
		"id": "sofa_iso",
		"name": "Sofa nỉ góc nghiêng",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/sofa_iso.png",
		"footprint": {"w": 2, "h": 1},
		"footprintCells": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
		],
		"frontSprite": "res://sprites/living_room/sofa_iso_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "sofa_1", "offsetGx": -0.45, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
			{"id": "sofa_2", "offsetGx": 0.3, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Ghế sofa 2 người ngồi chill cùng nhau.",
	},
	{
		"id": "sofa_straight",
		"name": "Sofa nỉ màu rêu",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/sofa_straight.png",
		"footprint": {"w": 2, "h": 1},
		"frontSprite": "res://sprites/living_room/sofa_straight_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "sofa_s1", "offsetGx": -0.45, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
			{"id": "sofa_s2", "offsetGx": 0.3, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Ghế sofa ngang êm ái cho góc phòng khách.",
	},
	{
		"id": "table_glass_round_1",
		"name": "Bàn kính tròn",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/table_glass_round_1.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"description": "Bàn kính cao bằng bàn học: có thể đặt đồ trang trí nhỏ lên mặt bàn!",
	},
	{
		"id": "table_glass_round_2",
		"name": "Bàn kính thấp",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/table_glass_round_2.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": LOW_TABLE_PX,
		"description": "Bàn trà thấp đặt được đồ decor lên trên.",
	},
	{
		"id": "cabinet_tall",
		"name": "Tủ đồ cao",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/cabinet_tall.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 129,
		"description": "Tủ đứng chứa đồ phòng khách.",
	},
	{
		"id": "cabinet_shoes",
		"name": "Kệ giày sảnh vào",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/cabinet_shoes.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 40,
		"description": "Kệ giày nhỏ gọn cạnh cửa ra vào.",
	},
	{
		"id": "metal_shelf",
		"name": "Kệ sắt đứng",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/metal_shelf.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 42,
		"description": "Kệ khung sắt đa năng để cây và phụ kiện.",
	},
	{
		"id": "watermelon_mat",
		"name": "Thảm dưa hấu",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/watermelon_mat.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"walkable": true,
		"seatSlots": [
			{"id": "mat_1", "offsetGx": 0, "offsetGy": 0, "activity": "sit_floor", "facing": "se"},
		],
		"description": "Thảm tròn dưa hấu êm ái — có thể đi lên hoặc ngồi chill.",
	},
	{
		"id": "altar",
		"name": "Bàn thờ ấm cúng",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/living_room/altar.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 56,
		"lightEmitter": {"color": 0xffb347, "radius": 110, "intensity": 0.65, "offsetY": -50},
		"description": "Bàn thờ trang nghiêm tỏa ánh sáng ấm ban đêm.",
	},
	{
		"id": "window_curtains",
		"name": "Cửa sổ rèm vải",
		"category": "living_room",
		"placement": "wall",
		"sprite": "res://sprites/living_room/window_curtains.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 68,
		"wallRowSpan": {"start": 1, "end": 2},
		"lightEmitter": {"color": 0x93c5fd, "radius": 150, "intensity": 0.45, "offsetY": -65},
		"description": "Cửa sổ lớn có rèm trang trí treo tường.",
	},
	{
		"id": "sunburst_clock",
		"name": "Đồng hồ mặt trời",
		"category": "living_room",
		"placement": "wall",
		"sprite": "res://sprites/living_room/sunburst_clock.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 75,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Đồng hồ treo tường trang trí vintage.",
	},

	# ===================================================================
	# 2. GÓC HỌC TẬP & LÀM VIỆC (WORKSPACE / CO-FOCUS)
	# ===================================================================
	{
		"id": "double_desk",
		"name": "Bàn làm việc gỗ",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/workspace/double_desk.png",
		"footprint": {"w": 1, "h": 2},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"lightEmitter": {"color": 0xffd166, "radius": 180, "intensity": 0.55, "offsetY": -65},
		"description": "Bàn làm việc gỗ rộng rãi — đặt laptop, màn hình, đèn lên mặt bàn!",
	},
	{
		"id": "chair_front",
		"name": "Ghế công thái học (hướng bàn)",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/workspace/chair_front.png",
		"footprint": {"w": 1, "h": 1},
		"frontSprite": "res://sprites/workspace/chair_front_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "chair_f1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "back": -0.02, "activity": "focus_desk", "facing": "nw"},
		],
		"description": "Ghế công thái học quay hướng bàn — bấm vào để vào trạng thái Focus!",
	},
	{
		"id": "chair_side",
		"name": "Ghế công thái học (góc nghiêng)",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/workspace/chair_side.png",
		"footprint": {"w": 1, "h": 1},
		"frontSprite": "res://sprites/workspace/chair_side_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "chair_s1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "back": -0.02, "activity": "focus_desk", "facing": "ne"},
		],
		"description": "Ghế công thái học góc nghiêng.",
	},
	{
		"id": "chair_back",
		"name": "Ghế công thái học (hướng ngoài)",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/workspace/chair_back.png",
		"footprint": {"w": 1, "h": 1},
		"frontSprite": "res://sprites/workspace/chair_back_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "chair_b1", "offsetGx": 0, "offsetGy": 0, "liftPx": -7, "back": 0.13, "activity": "focus_desk", "facing": "se"},
		],
		"description": "Ghế công thái học quay mặt về phía camera.",
	},
	{
		"id": "monitors",
		"typing": "nw",
		"name": "Màn hình kép setup",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/monitors.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0x7dd3fc, "radius": 130, "intensity": 0.7, "offsetY": -22},
		"description": "Đặt lên mặt bàn — tỏa ánh sáng màn hình dịu nhẹ ban đêm.",
	},
	{
		"id": "laptops",
		"typing": "nw",
		"name": "Laptop học bài",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/laptops.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xbae6fd, "radius": 110, "intensity": 0.65, "offsetY": -18},
		"description": "Laptop đặt trên bàn làm việc hoặc bàn trà.",
	},
	{
		"id": "laptop_back",
		"typing": "se",
		"name": "Laptop (nhìn từ sau)",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/laptop_back.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xbae6fd, "radius": 110, "intensity": 0.65, "offsetY": -18},
		"description": "Cho người ngồi phía bên kia bàn, quay mặt về phía bạn.",
	},
	{
		"id": "mouse_keyboards",
		"typing": "any",
		"name": "Bộ bàn phím cơ và chuột",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/mouse_keyboards.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Phụ kiện gõ phím ASMR đặt lên mặt bàn.",
	},
	{
		"id": "desk_lamp",
		"name": "Đèn bàn học cổ điển",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/desk_lamp.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd166, "radius": 135, "intensity": 0.75, "offsetY": -24},
		"description": "Đèn bàn học ánh sáng vàng ấm dịu mắt.",
	},
	{
		"id": "drawing_tablet",
		"typing": "any",
		"name": "Bảng vẽ đồ họa và bút",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/drawing_tablet.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Bảng vẽ kỹ thuật số và bút cảm ứng đặt lên mặt bàn.",
	},
	{
		"id": "coffee_mug",
		"name": "Cốc cà phê nóng",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/coffee_mug.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Cốc cà phê ấm nóng bốc khói nhẹ giúp tỉnh táo.",
	},
	{
		"id": "pen_holder",
		"name": "Ống đựng bút và kéo",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/pen_holder.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Ống da đựng bút chì, bút màu và kéo văn phòng.",
	},
	{
		"id": "desk_plant",
		"name": "Chậu cây mini để bàn",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/desk_plant.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chậu cây xanh nhỏ mang lại cảm giác thư giãn khi học.",
	},
	{
		"id": "book_stack",
		"name": "Chồng sách học tập",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/book_stack.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chồng sách bìa cứng xếp ngay ngắn trên góc bàn.",
	},
	{
		"id": "open_book",
		"name": "Sách mở ghi chép",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/open_book.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Cuốn sách đang mở sẵn để đọc và ghi chú.",
	},
	{
		"id": "sticky_notes",
		"name": "Giấy note và sổ tay",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/sticky_notes.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Giấy ghi chú nhắc việc và sổ tay nhỏ đặt mặt bàn.",
	},
	{
		"id": "desk_clock",
		"name": "Đồng hồ bàn và trà",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/desk_clock.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đồng hồ gỗ để bàn kèm tách trà nhỏ xinh.",
	},
	{
		"id": "desk_bunny",
		"name": "Thỏ trắng để bàn",
		"category": "workspace",
		"placement": "surface",
		"sprite": "res://sprites/workspace/desk_bunny.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chú thỏ trắng nhỏ dễ thương ngồi bầu bạn trên bàn.",
	},
	{
		"id": "ac_unit",
		"name": "Điều hòa treo tường",
		"category": "workspace",
		"placement": "wall",
		"sprite": "res://sprites/workspace/ac_unit.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 136,
		"wallRowSpan": {"start": 2, "end": 2},
		"description": "Máy lạnh treo tường 2 ô phía trên bàn làm việc.",
	},
	{
		"id": "pegboard",
		"name": "Bảng pegboard treo đồ",
		"category": "workspace",
		"placement": "wall",
		"sprite": "res://sprites/workspace/pegboard.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 72,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Bảng gỗ treo tường đựng tai nghe, note, bút.",
	},
	{
		"id": "wire_grid",
		"name": "Khung lưới ảnh kỷ niệm",
		"category": "workspace",
		"placement": "wall",
		"sprite": "res://sprites/workspace/wire_grid.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 75,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Khung lưới sắt kẹp ảnh polaroid và đèn dây.",
	},
	{
		"id": "hanging_decor",
		"name": "Dây đèn và đồ treo tường",
		"category": "workspace",
		"placement": "wall",
		"sprite": "res://sprites/workspace/hanging_decor.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 132,
		"wallRowSpan": {"start": 2, "end": 2},
		"lightEmitter": {"color": 0xfde047, "radius": 140, "intensity": 0.6, "offsetY": -30},
		"description": "Dây đèn led & phụ kiện trang trí tường cực chill.",
	},

	# ===================================================================
	# 3. NHÀ BẾP (KITCHEN)
	# ===================================================================
	{
		"id": "fridge",
		"name": "Tủ lạnh hai cánh",
		"category": "kitchen",
		"placement": "floor",
		"sprite": "res://sprites/kitchen/fridge_closed.png",
		"altSprite": "res://sprites/kitchen/fridge_open.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"altOffset": {"x": 33.0, "y": 0.0},
		"lightEmitter": {"color": 0xe0f2fe, "radius": 120, "intensity": 0.5, "offsetY": -55},
		"description": "Tủ lạnh đồ ăn vặt (Bấm để mở/đóng cửa tủ).",
	},
	{
		"id": "l_counter",
		"name": "Quầy bếp chữ L",
		"category": "kitchen",
		"placement": "floor",
		"sprite": "res://sprites/kitchen/l_counter.png",
		"footprint": {"w": 3, "h": 2},
		"footprintCells": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 2, "dy": 0},
			{"dx": 0, "dy": 1},
		],
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 48,
		"description": "Quầy bếp dài chữ L đặt được nồi, bình nước và đồ bếp lên trên.",
	},
	{
		"id": "stove_counter",
		"name": "Bếp nấu ăn",
		"category": "kitchen",
		"placement": "floor",
		"sprite": "res://sprites/kitchen/stove_counter.png",
		"footprint": {"w": 1, "h": 2},
		"footprintCells": [
			{"dx": 0, "dy": 0},
			{"dx": 0, "dy": 1},
		],
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 46,
		"lightEmitter": {"color": 0xfb923c, "radius": 100, "intensity": 0.55, "offsetY": -40},
		"description": "Bếp nấu đồ ăn ấm nóng cho những buổi đêm học bài.",
	},
	{
		"id": "upper_cabinets",
		"name": "Tủ bếp treo trên",
		"category": "kitchen",
		"placement": "wall",
		"sprite": "res://sprites/kitchen/upper_cabinets.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 80,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Hệ tủ bếp treo tường gọn gàng.",
	},
	{
		"id": "window_kitchen",
		"name": "Cửa sổ bếp",
		"category": "kitchen",
		"placement": "wall",
		"sprite": "res://sprites/kitchen/window_closed.png",
		"altSprite": "res://sprites/kitchen/window_half_open.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 68,
		"wallRowSpan": {"start": 1, "end": 2},
		"lightEmitter": {"color": 0x93c5fd, "radius": 130, "intensity": 0.4, "offsetY": -50},
		"description": "Cửa sổ bếp có thể bấm để mở hé đón gió.",
	},
	{
		"id": "kitchen_props",
		"name": "Bộ nồi và dụng cụ bếp",
		"category": "kitchen",
		"placement": "surface",
		"sprite": "res://sprites/kitchen/kitchen_props.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đặt lên mặt quầy bếp chữ L hoặc bếp nấu.",
	},

	# ===================================================================
	# 4. PHÒNG TẮM (BATHROOM)
	# ===================================================================
	{
		"id": "bathroom_door",
		"name": "Cửa phòng tắm",
		"category": "bathroom",
		"placement": "floor",
		"sprite": "res://sprites/bathroom/bathroom_door_closed.png",
		"altSprite": "res://sprites/bathroom/bathroom_door_open.png",
		"wallDoor": true,
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Cửa kính mờ, gắn sát tường. Bấm để mở hoặc đóng.",
	},
	{
		"id": "glass_partition",
		"name": "Vách kính phòng tắm",
		"category": "bathroom",
		"placement": "floor",
		"sprite": "res://sprites/bathroom/glass_partition.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Vách kính hiện đại chia khu vực khô/ướt.",
	},
	{
		"id": "vanity",
		"name": "Tủ lavabo và gương",
		"category": "bathroom",
		"placement": "floor",
		"sprite": "res://sprites/bathroom/vanity.png",
		"altSprite": "res://sprites/bathroom/vanity_soap.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": 42,
		"lightEmitter": {"color": 0xfef08a, "radius": 120, "intensity": 0.55, "offsetY": -80},
		"description": "Tủ rửa mặt kèm gương có đèn led ấm.",
	},
	{
		"id": "toilet",
		"name": "Bồn cầu thông minh",
		"category": "bathroom",
		"placement": "floor",
		"sprite": "res://sprites/bathroom/toilet_closed.png",
		"altSprite": "res://sprites/bathroom/toilet_open.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Bấm để đóng/mở nắp bồn cầu.",
	},
	{
		"id": "shower_set",
		"name": "Bộ vòi sen tắm",
		"category": "bathroom",
		"placement": "wall",
		"sprite": "res://sprites/bathroom/shower_set.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 20,
		"wallRowSpan": {"start": 0, "end": 1},
		"description": "Vòi sen cây gắn tường phòng tắm.",
	},
	{
		"id": "heat_lamp",
		"name": "Đèn sưởi nhà tắm",
		"category": "bathroom",
		"placement": "wall",
		"sprite": "res://sprites/bathroom/heat_lamp_off.png",
		"altSprite": "res://sprites/bathroom/heat_lamp_on.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 136,
		"wallRowSpan": {"start": 2, "end": 2},
		"lightEmitter": {"color": 0xfdba74, "radius": 160, "intensity": 0.85, "offsetY": -40},
		"description": "Đèn sưởi ấm áp (Bấm để bật/tắt đèn!).",
	},
	{
		"id": "trash_bin",
		"name": "Thùng rác nhỏ",
		"category": "bathroom",
		"placement": "floor",
		"sprite": "res://sprites/bathroom/trash_bin.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Thùng rác gọn gàng cho phòng tắm hoặc bàn học.",
	},

	# ===================================================================
	# 5. ĐỒ TRANG TRÍ ĐỂ BÀN / SURFACE PROPS (KIỂU GOGH & PLAY TOGETHER)
	# ===================================================================
	{
		"id": "prop_bunny_heart",
		"name": "Thỏ bông ôm tim",
		"category": "decor",
		"placement": "surface",
		"sprite": "res://sprites/character/prop_bunny_heart.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xf472b6, "radius": 85, "intensity": 0.45, "offsetY": -16},
		"description": "Thỏ bông siêu dễ thương đặt lên bàn học hoặc bàn trà.",
	},
	{
		"id": "prop_gift_box",
		"name": "Hộp quà nơ đỏ",
		"category": "decor",
		"placement": "surface",
		"sprite": "res://sprites/character/prop_gift_box.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Hộp quà kỷ niệm nhỏ xinh đặt trên bàn hoặc kệ.",
	},
	{
		"id": "prop_phone",
		"name": "Điện thoại nhắn tin",
		"category": "decor",
		"placement": "surface",
		"sprite": "res://sprites/character/prop_phone.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0x93c5fd, "radius": 75, "intensity": 0.5, "offsetY": -12},
		"description": "Điện thoại phát sáng đặt bên cạnh laptop.",
	},
	{
		"id": "prop_glasses",
		"name": "Kính mắt gọng trong",
		"category": "decor",
		"placement": "surface",
		"sprite": "res://sprites/character/prop_glasses.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Cặp kính đặt trên bàn lúc nghỉ giải lao.",
	},
	{
		"id": "sneakers",
		"name": "Đôi giày thể thao",
		"category": "decor",
		"placement": "floor",
		"sprite": "res://sprites/living_room/sneakers.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"walkable": true,
		"description": "Đôi sneakers đặt ngay ngắn cạnh thảm cửa ra vào.",
	},
	{
		"id": "floor_clutter",
		"name": "Đồ tiện ích góc phòng",
		"category": "decor",
		"placement": "floor",
		"sprite": "res://sprites/workspace/floor_clutter.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Hộp đựng đồ, sách vở và phụ kiện decor góc phòng.",
	},
	{
		"id": "bookcase",
		"name": "Kệ sách gỗ óc chó",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/bookcase.png",
		"footprint": {"w": 1, "h": 2},
		"scale": ITEM_SCALE,
		"description": "Kệ sách cao đầy ắp sách, đặt sát tường.",
	},
	{
		"id": "armchair",
		"name": "Ghế bành da",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/armchair.png",
		"footprint": {"w": 1, "h": 1},
		"frontSprite": "res://sprites/library/armchair_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "arm_1", "offsetGx": 0, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Ghế bành da nâu để đọc sách.",
	},
	{
		"id": "loveseat",
		"name": "Sofa nhung xanh",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/loveseat.png",
		"footprint": {"w": 2, "h": 1},
		"frontSprite": "res://sprites/library/loveseat_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "love_1", "offsetGx": -0.42, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
			{"id": "love_2", "offsetGx": 0.34, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Sofa nhung cho hai người.",
	},
	{
		"id": "reading_table",
		"name": "Bàn đọc sách dài",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/library/reading_table.png",
		"footprint": {"w": 1, "h": 2},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"lightEmitter": {"color": 0xffd166, "radius": 170, "intensity": 0.4, "offsetY": -60},
		"description": "Bàn gỗ dày cho bốn người học chung.",
	},
	{
		"id": "study_table",
		"topInset": 0.25,
		"name": "Bàn học đôi",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/library/study_table.png",
		"footprint": {"w": 2, "h": 2},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"lightEmitter": {"color": 0xffd166, "radius": 170, "intensity": 0.4, "offsetY": -60},
		"description": "Mặt bàn sâu, hai người ngồi đối diện đều đặt được laptop.",
	},
	{
		"id": "study_chair",
		"name": "Ghế gỗ đệm xanh",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/library/study_chair.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "study_1", "offsetGx": 0, "offsetGy": 0, "liftPx": -7, "back": 0.13, "activity": "focus_desk", "facing": "sw"},
		],
		"description": "Ghế gỗ, bấm để ngồi học.",
	},
	{
		"id": "study_chair_back",
		"name": "Ghế gỗ đệm xanh (lưng)",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/library/study_chair_back.png",
		"footprint": {"w": 1, "h": 1},
		"frontSprite": "res://sprites/library/study_chair_back_front.png",
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "study_b1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "back": -0.02, "activity": "focus_desk", "facing": "nw"},
		],
		"description": "Ghế gỗ quay lưng ra ngoài, bấm để ngồi học.",
	},
	{
		"id": "study_booth",
		"topInset": 0.06,
		"name": "Bàn học có vách ngăn",
		"category": "workspace",
		"placement": "floor",
		"sprite": "res://sprites/library/study_booth.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd166, "radius": 110, "intensity": 0.6, "offsetY": -70},
		"description": "Bàn riêng có vách nỉ và đèn, hợp để tập trung.",
	},
	{
		"id": "round_table",
		"name": "Bàn tròn gỗ",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/round_table.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"description": "Bàn tròn cho hai người, đặt được đồ nhỏ lên trên.",
	},
	{
		"id": "coffee_bar",
		"name": "Quầy cà phê",
		"category": "kitchen",
		"placement": "floor",
		"sprite": "res://sprites/library/coffee_bar.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd9a0, "radius": 150, "intensity": 0.45, "offsetY": -80},
		"description": "Quầy có máy pha cà phê và tủ bánh.",
	},
	{
		"id": "fireplace",
		"name": "Lò sưởi đá",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/fireplace.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xff9a4d, "radius": 230, "intensity": 0.9, "offsetY": -40},
		"description": "Lò sưởi ấm áp cho góc nghỉ.",
	},
	{
		"id": "floor_lamp",
		"name": "Đèn đứng chao vải",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/floor_lamp.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd9a0, "radius": 170, "intensity": 0.8, "offsetY": -105},
		"description": "Đèn đứng ánh vàng dịu.",
	},
	{
		"id": "fig_tree",
		"name": "Cây bàng Singapore",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/fig_tree.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Cây cao trong chậu gốm.",
	},
	{
		"id": "monstera",
		"name": "Chậu trầu bà lá xẻ",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/monstera.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chậu cây lá xẻ trong giỏ mây.",
	},
	{
		"id": "planter",
		"name": "Bồn cây dài",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/planter.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Bồn gỗ trồng cây, hợp để ngăn khu.",
	},
	{
		"id": "pouf",
		"name": "Đệm ngồi tròn",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/pouf.png",
		"frontSprite": "res://sprites/library/pouf_front.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "pouf_1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "activity": "chill_sofa", "facing": "ne"},
		],
		"description": "Đệm tròn thấp, bấm để ngồi.",
	},
	{
		"id": "globe",
		"name": "Quả địa cầu cổ",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/globe.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Quả địa cầu trên chân gỗ.",
	},
	{
		"id": "grandfather_clock",
		"name": "Đồng hồ cây",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/grandfather_clock.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đồng hồ quả lắc cao, đặt sát tường.",
	},
	{
		"id": "ladder",
		"name": "Thang thư viện",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/ladder.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Thang gỗ có bánh xe để lấy sách trên cao.",
	},
	{
		"id": "book_pile",
		"name": "Chồng sách cũ",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/book_pile.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Mấy chồng sách để dưới sàn.",
	},
	{
		"id": "telescope",
		"name": "Kính thiên văn",
		"category": "living_room",
		"placement": "floor",
		"sprite": "res://sprites/library/telescope.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Kính thiên văn bằng đồng.",
	},
	# ===================================================================
	# 6. VĂN PHÒNG STARTUP (dựng khối trong tools/furniture_models.py)
	# ===================================================================
	{
		"id": "office_desk",
		"name": "Bàn văn phòng vách nỉ",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/office_desk.png",
		"footprint": {"w": 1, "h": 2},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"description": "Bàn hai chỗ có vách nỉ và hộc tủ.",
	},
	{
		"id": "monitor",
		"typing": "nw",
		"name": "Màn hình đơn",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/monitor.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0x8fb8ff, "radius": 70, "intensity": 0.4, "offsetY": -20},
		"description": "Màn hình đang mở mã nguồn.",
	},
	{
		"id": "meeting_table",
		"topInset": 0.25,
		"name": "Bàn họp lớn",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/meeting_table.png",
		"footprint": {"w": 2, "h": 3},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": TABLE_PX,
		"description": "Bàn họp cho cả nhóm.",
	},
	{
		"id": "reception",
		"typing": "any",
		"name": "Quầy lễ tân",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/reception.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Quầy đón khách ốp gỗ.",
	},
	{
		"id": "beanbag",
		"name": "Ghế lười",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/beanbag.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "bean_1", "offsetGx": 0, "offsetGy": 0, "liftPx": -7, "back": 0.12, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Ghế lười êm, bấm để ngả lưng.",
	},
	{
		"id": "ping_pong",
		"name": "Bàn bóng bàn",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/ping_pong.png",
		"footprint": {"w": 2, "h": 3},
		"scale": ITEM_SCALE,
		"description": "Giờ nghỉ làm một ván.",
	},
	{
		"id": "arcade",
		"name": "Máy điện tử thùng",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/arcade.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xff9ad0, "radius": 90, "intensity": 0.5, "offsetY": -60},
		"description": "Máy chơi game kiểu cũ.",
	},
	{
		"id": "vending_machine",
		"name": "Máy bán nước",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/vending_machine.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd9c0, "radius": 100, "intensity": 0.5, "offsetY": -55},
		"description": "Nước mát và đồ ăn vặt.",
	},
	{
		"id": "water_cooler",
		"name": "Cây nước",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/water_cooler.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Nơi mọi câu chuyện bắt đầu.",
	},
	{
		"id": "server_rack",
		"name": "Tủ máy chủ",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/server_rack.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0x7af0b0, "radius": 80, "intensity": 0.4, "offsetY": -45},
		"description": "Đèn nháy cả ngày lẫn đêm.",
	},
	{
		"id": "printer",
		"name": "Máy in",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/printer.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Máy in đặt trên tủ hồ sơ.",
	},
	{
		"id": "whiteboard",
		"name": "Bảng trắng",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/whiteboard.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 72,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Sơ đồ và ý tưởng của cả nhóm.",
	},
	{
		"id": "kanban",
		"name": "Bảng công việc",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/kanban.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 72,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Việc cần làm, đang làm và đã xong.",
	},
	{
		"id": "tv_chart",
		"name": "Màn hình số liệu",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/tv_chart.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 72,
		"wallRowSpan": {"start": 1, "end": 1},
		"lightEmitter": {"color": 0x8fb8ff, "radius": 90, "intensity": 0.4, "offsetY": -20},
		"description": "Biểu đồ tăng trưởng.",
	},
	{
		"id": "neon",
		"name": "Đèn neon tên lửa",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/neon.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 100,
		"wallRowSpan": {"start": 1, "end": 1},
		"lightEmitter": {"color": 0xff8fc0, "radius": 130, "intensity": 0.6, "offsetY": -25},
		"description": "Đèn neon hình tên lửa và tia chớp.",
	},
	{
		"id": "record_player",
		"name": "Máy hát đĩa và loa",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/record_player.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đĩa than xếp đầy hộc tủ.",
	},
	{
		"id": "cubby",
		"name": "Kệ hộc bừa bộn",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/cubby.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Sách, thùng giấy, ấm đun và một con rô bốt.",
	},
	{
		"id": "boxes",
		"name": "Thùng các-tông",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/boxes.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chuyển nhà từ năm ngoái, chưa ai dỡ.",
	},
	{
		"id": "pc_tower",
		"name": "Thùng máy tính",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/pc_tower.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xb08cff, "radius": 60, "intensity": 0.4, "offsetY": -20},
		"description": "Đèn xanh tím, ổ cắm kéo dài.",
	},
	{
		"id": "bicycle",
		"name": "Xe đạp",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/bicycle.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Giỏ xe để vừa một chiếc áo khoác.",
	},
	{
		"id": "duck",
		"name": "Vịt cao su khổng lồ",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/duck.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Kẹt việc thì kể cho vịt nghe.",
	},
	{
		"id": "skateboard",
		"name": "Ván trượt",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/skateboard.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"walkable": true,
		"description": "Không ai nhận là của mình.",
	},
	{
		"id": "paper_balls",
		"name": "Sọt giấy vo",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/paper_balls.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"walkable": true,
		"description": "Ném trượt cũng không sao.",
	},
	{
		"id": "snacks",
		"name": "Đồ ăn vặt",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/snacks.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Mì ly, chuối, nước ngọt và bánh.",
	},
	{
		"id": "paper_mess",
		"name": "Giấy tờ bừa bộn",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/paper_mess.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Ý tưởng hay nằm đâu đó trong này.",
	},
	{
		"id": "headphones",
		"name": "Tai nghe",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/headphones.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đeo vào là tập trung.",
	},
	{
		"id": "neon_name",
		"name": "Đèn neon deskmates",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/neon_name.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 128,
		"wallRowSpan": {"start": 1, "end": 1},
		"lightEmitter": {"color": 0xff9a7a, "radius": 140, "intensity": 0.6, "offsetY": -25},
		"description": "Tên của cả nhóm, sáng cả đêm.",
	},
	{
		"id": "posters",
		"name": "Tranh ảnh dán tường",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/posters.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 80,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Mỗi người dán một tấm.",
	},
	{
		"id": "bunting",
		"name": "Dây cờ",
		"category": "office",
		"placement": "wall",
		"sprite": "res://sprites/office/bunting.png",
		"footprint": {"w": 3, "h": 1},
		"scale": ITEM_SCALE,
		"wallElevationPx": 150,
		"wallRowSpan": {"start": 1, "end": 1},
		"description": "Còn lại từ một buổi sinh nhật.",
	},
	{
		"id": "shell_yellow",
		"name": "Ghế nhựa vàng",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/shell_yellow.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "shell_yellow_1", "offsetGx": 0, "offsetGy": 0, "liftPx": -7, "back": 0.13, "activity": "focus_desk", "facing": "sw"},
		],
		"description": "Ghế nhựa đúc chân gỗ, bấm để ngồi.",
	},
	{
		"id": "shell_yellow_back",
		"name": "Ghế nhựa vàng (lưng)",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/shell_yellow_back.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"frontSprite": "res://sprites/office/shell_yellow_back_front.png",
		"seatSlots": [
			{"id": "shell_yellow_b1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "back": -0.02, "activity": "focus_desk", "facing": "nw"},
		],
		"description": "Ghế nhựa quay lưng ra ngoài, bấm để ngồi.",
	},
	{
		"id": "shell_coral",
		"name": "Ghế nhựa cam",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/shell_coral.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "shell_coral_1", "offsetGx": 0, "offsetGy": 0, "liftPx": -7, "back": 0.13, "activity": "focus_desk", "facing": "sw"},
		],
		"description": "Ghế nhựa đúc chân gỗ, bấm để ngồi.",
	},
	{
		"id": "shell_coral_back",
		"name": "Ghế nhựa cam (lưng)",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/shell_coral_back.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"frontSprite": "res://sprites/office/shell_coral_back_front.png",
		"seatSlots": [
			{"id": "shell_coral_b1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "back": -0.02, "activity": "focus_desk", "facing": "nw"},
		],
		"description": "Ghế nhựa quay lưng ra ngoài, bấm để ngồi.",
	},
	{
		"id": "couch",
		"name": "Sofa vàng mù tạt",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/couch.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"frontSprite": "res://sprites/office/couch_front.png",
		"seatSlots": [
			{"id": "couch_1", "offsetGx": -0.42, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
			{"id": "couch_2", "offsetGx": 0.34, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Sofa cũ mua lại, ngồi lún cả người.",
	},
	{
		"id": "lounge_chair",
		"name": "Ghế nệm đơn",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/lounge_chair.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"frontSprite": "res://sprites/office/lounge_chair_front.png",
		"seatSlots": [
			{"id": "lounge_1", "offsetGx": 0, "offsetGy": 0.15, "liftPx": -7, "activity": "chill_sofa", "facing": "sw"},
		],
		"description": "Ghế nệm một người.",
	},
	{
		"id": "stool",
		"name": "Đệm len tròn",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/stool.png",
		"frontSprite": "res://sprites/office/stool_front.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"seatSlots": [
			{"id": "stool_1", "offsetGx": 0, "offsetGy": 0, "liftPx": 6, "activity": "chill_sofa", "facing": "ne"},
		],
		"description": "Đệm đan len, bấm để ngồi.",
	},
	{
		"id": "crate_table",
		"name": "Bàn thùng gỗ",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/crate_table.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"isSurface": true,
		"surfaceHeightPx": LOW_TABLE_PX,
		"description": "Bàn trà đóng từ thùng gỗ.",
	},
	{
		"id": "pantry",
		"name": "Góc pha đồ uống",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/pantry.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Máy pha cà phê, đủ loại cốc và một hộp bánh vòng.",
	},
	{
		"id": "plant_shelf",
		"name": "Ghế băng kê cây",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/plant_shelf.png",
		"footprint": {"w": 2, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Chậu nào cũng là đồ tận dụng.",
	},
	{
		"id": "magazines",
		"name": "Chồng tạp chí",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/magazines.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Đọc dở từ mấy tháng trước.",
	},
	{
		"id": "paper_lamp",
		"name": "Đèn lồng giấy",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/paper_lamp.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffe2b0, "radius": 170, "intensity": 0.8, "offsetY": -85},
		"description": "Chụp giấy tròn trên chân ba.",
	},
	{
		"id": "arm_lamp",
		"name": "Đèn bàn tay gập",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/arm_lamp.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"lightEmitter": {"color": 0xffd98a, "radius": 135, "intensity": 0.7, "offsetY": -24},
		"description": "Kéo lại gần khi làm khuya.",
	},
	{
		"id": "paperbacks",
		"name": "Sách bìa mềm",
		"category": "office",
		"placement": "surface",
		"sprite": "res://sprites/office/paperbacks.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"description": "Vài cuốn chuyền tay nhau.",
	},
	{
		"id": "studio_door",
		"name": "Cửa khung thép",
		"category": "office",
		"placement": "floor",
		"sprite": "res://sprites/office/studio_door_closed.png",
		"altSprite": "res://sprites/office/studio_door_open.png",
		"footprint": {"w": 1, "h": 1},
		"scale": ITEM_SCALE,
		"wallDoor": true,
		"description": "Gắn sát tường. Bấm để mở hoặc đóng.",
	},
]

var CATALOG_MAP: Dictionary = {}
var _texture_cache: Dictionary = {}
var _image_cache: Dictionary = {}
var _templates: Dictionary = {}
var _glow_texture_cache: Dictionary = {}


func _init() -> void:
	for item in CATALOG_ITEMS:
		CATALOG_MAP[item["id"]] = item


func _ready() -> void:
	if CATALOG_MAP.is_empty():
		for item in CATALOG_ITEMS:
			CATALOG_MAP[item["id"]] = item


func to_res_path(p: String) -> String:
	if p.is_empty():
		return ""
	if p.begins_with("res://"):
		return p
	if p.begins_with("/"):
		return "res:/" + p
	return "res://" + p


func get_catalog_item(id: String) -> Dictionary:
	return CATALOG_MAP.get(id, {})


## Font đi kèm game (SIL OFL) nên máy nào cũng hiện chữ như nhau.
const PIXEL_FONT: String = "res://fonts/Handjet.ttf" # tiêu đề, nút lớn, đồng hồ
const PIXEL_FONT_SMALL: String = "res://fonts/VT323.ttf" # thẻ tên trên đầu nhân vật


func ui_font(weight: int, path := "res://fonts/Nunito.ttf") -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


func get_texture(path: String) -> Texture2D:
	var res_path := to_res_path(path)
	if res_path.is_empty():
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path]

	var tex: Texture2D = null
	var src_img := get_image(res_path)
	if src_img != null and not src_img.is_empty():
		var mip_img := src_img.duplicate() as Image
		mip_img.generate_mipmaps()
		tex = ImageTexture.create_from_image(mip_img)
	elif ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded

	if tex != null:
		_texture_cache[res_path] = tex
	return tex


func get_image(path: String) -> Image:
	var res_path := to_res_path(path)
	if res_path.is_empty():
		return null
	if _image_cache.has(res_path):
		return _image_cache[res_path]

	var img: Image = null
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		img = Image.load_from_file(abs_path)

	if (img == null or img.is_empty()) and ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			img = (loaded as Texture2D).get_image()

	if (img == null or img.is_empty()) and FileAccess.file_exists(res_path):
		var buf := FileAccess.get_file_as_bytes(res_path)
		if not buf.is_empty():
			var tmp := Image.new()
			if tmp.load_png_from_buffer(buf) == OK:
				img = tmp

	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		_image_cache[res_path] = img
	return img


func get_glow_texture(color_int: int) -> Texture2D:
	if _glow_texture_cache.has(color_int):
		return _glow_texture_cache[color_int]

	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := float((color_int >> 16) & 255) / 255.0
	var g := float((color_int >> 8) & 255) / 255.0
	var b := float(color_int & 255) / 255.0
	var center := float(size) * 0.5
	var max_radius := float(size) * 0.5

	for y in range(size):
		for x in range(size):
			var dx := float(x) + 0.5 - center
			var dy := float(y) + 0.5 - center
			var dist := sqrt(dx * dx + dy * dy)
			var t := clampf(dist / max_radius, 0.0, 1.0)
			var alpha: float = 0.0
			if t < 0.45:
				alpha = lerpf(0.85, 0.35, t / 0.45)
			else:
				alpha = lerpf(0.35, 0.0, (t - 0.45) / 0.55)
			img.set_pixel(x, y, Color(r, g, b, alpha))

	var tex := ImageTexture.create_from_image(img)
	_glow_texture_cache[color_int] = tex
	return tex


func color_from_int(color_int: int, alpha: float = 1.0) -> Color:
	var r := float((color_int >> 16) & 255) / 255.0
	var g := float((color_int >> 8) & 255) / 255.0
	var b := float(color_int & 255) / 255.0
	return Color(r, g, b, alpha)


func grid_to_screen(gx: float, gy: float) -> Vector2:
	return Vector2(
		(gx - gy) * (TILE_W * 0.5),
		(gx + gy) * (TILE_H * 0.5)
	)


func screen_to_grid(sx: float, sy: float) -> Vector2:
	var gx := (sx / (TILE_W * 0.5) + sy / (TILE_H * 0.5)) * 0.5
	var gy := (sy / (TILE_H * 0.5) - sx / (TILE_W * 0.5)) * 0.5
	return Vector2(gx, gy)


func get_relative_footprint_cells(cat: Dictionary, flipped: bool) -> Array:
	var base: Array = []
	var fp_cells: Array = cat.get("footprintCells", [])
	if fp_cells.size() > 0:
		for c in fp_cells:
			base.append({"dx": int(c["dx"]), "dy": int(c["dy"])})
	else:
		var fp: Dictionary = cat.get("footprint", {"w": 1, "h": 1})
		var w := maxi(1, int(fp.get("w", 1)))
		var h := maxi(1, int(fp.get("h", 1)))
		for dy in range(h):
			for dx in range(w):
				base.append({"dx": dx, "dy": dy})

	if not flipped:
		return base
	var mirrored: Array = []
	for c in base:
		mirrored.append({"dx": int(c["dy"]), "dy": int(c["dx"])})
	return mirrored


func get_item_occupied_cells(cat: Dictionary, origin_gx: float, origin_gy: float, flipped: bool) -> Array:
	var ox := snappedf(origin_gx, 0.5)
	var oy := snappedf(origin_gy, 0.5)
	var res: Array = []
	for c in get_relative_footprint_cells(cat, flipped):
		res.append({"gx": ox + float(c["dx"]), "gy": oy + float(c["dy"])})
	return res


func get_footprint_screen_metrics(cat: Dictionary, origin_gx: float, origin_gy: float, flipped: bool) -> Dictionary:
	var cells := get_item_occupied_cells(cat, origin_gx, origin_gy, flipped)
	if cat.has("seatSlots"): # ghế trong layout mẫu được đẩy lệch khỏi ô một chút cho sát bàn
		for cell in cells:
			cell["gx"] += origin_gx - snappedf(origin_gx, 0.5)
			cell["gy"] += origin_gy - snappedf(origin_gy, 0.5)
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	var sum_gx := 0.0
	var sum_gy := 0.0

	for cell in cells:
		var gx := float(cell["gx"])
		var gy := float(cell["gy"])
		sum_gx += gx + 0.5
		sum_gy += gy + 0.5
		var corners := [
			grid_to_screen(gx, gy),
			grid_to_screen(gx + 1.0, gy),
			grid_to_screen(gx + 1.0, gy + 1.0),
			grid_to_screen(gx, gy + 1.0),
		]
		for c in corners:
			if c.x < min_x: min_x = c.x
			if c.x > max_x: max_x = c.x
			if c.y < min_y: min_y = c.y
			if c.y > max_y: max_y = c.y

	var count := maxf(1.0, float(cells.size()))
	var centroid_gx := sum_gx / count
	var centroid_gy := sum_gy / count
	var off_x := float(cat.get("offsetX", 0.0))
	var off_y := float(cat.get("offsetY", 0.0))
	var center_x := (min_x + max_x) * 0.5
	var center_y := (min_y + max_y) * 0.5
	var visual_w := max_x - min_x
	var tex := get_texture(str(cat.get("sprite", "")))
	if tex != null:
		visual_w = float(tex.get_width()) * float(cat.get("scale", 1.0))
	var base_half_h := minf((max_y - min_y) * 0.5, visual_w * 0.25)

	return {
		"minX": min_x,
		"maxX": max_x,
		"minY": min_y,
		"maxY": max_y,
		"spriteX": center_x + (-off_x if flipped else off_x),
		"spriteY": center_y + base_half_h + off_y,
		"centroidGx": centroid_gx,
		"centroidGy": centroid_gy,
		"depthScore": (centroid_gx + centroid_gy) * 100.0,
	}


func compute_wall_start_row(elev_px: float, row_count: int) -> int:
	var row_h := WALL_HEIGHT / 3.0
	return clampi(int(floor((elev_px + 25.0) / row_h)), 0, maxi(0, 3 - row_count))


func is_wall_item_left_for_walls(gx: float, gy: float, flipped: bool, custom_walls: Array, has_custom_walls: bool) -> bool:
	var ox := maxi(0, int(floor(gx)))
	var oy := maxi(0, int(floor(gy)))
	if has_custom_walls:
		var has_l := custom_walls.has("L:%d,%d" % [ox, oy])
		var has_r := custom_walls.has("R:%d,%d" % [ox, oy])
		if has_l and not has_r:
			return true
		if has_r and not has_l:
			return false
		if has_l and has_r:
			return flipped
	if ox == 0 and oy > 0:
		return true
	if oy == 0 and ox > 0:
		return false
	return flipped


func get_footprint_boundary_edges(cells: Array) -> Array:
	var occupied: Dictionary = {}
	for c in cells:
		occupied["%.2f,%.2f" % [float(c["gx"]), float(c["gy"])]] = true
	var edges: Array = []

	for c in cells:
		var gx := float(c["gx"])
		var gy := float(c["gy"])
		if not occupied.has("%.2f,%.2f" % [gx, gy - 1.0]):
			edges.append({"x1": gx, "y1": gy, "x2": gx + 1.0, "y2": gy})
		if not occupied.has("%.2f,%.2f" % [gx + 1.0, gy]):
			edges.append({"x1": gx + 1.0, "y1": gy, "x2": gx + 1.0, "y2": gy + 1.0})
		if not occupied.has("%.2f,%.2f" % [gx, gy + 1.0]):
			edges.append({"x1": gx + 1.0, "y1": gy + 1.0, "x2": gx, "y2": gy + 1.0})
		if not occupied.has("%.2f,%.2f" % [gx - 1.0, gy]):
			edges.append({"x1": gx, "y1": gy + 1.0, "x2": gx, "y2": gy})
	return edges


func mirror_facing_direction(facing: String) -> String:
	match facing:
		"se": return "sw"
		"sw": return "se"
		"nw": return "ne"
		"ne": return "nw"
		"left": return "right"
		"right": return "left"
		_: return facing


func format_footprint_label(cat: Dictionary) -> String:
	var placement := str(cat.get("placement", "floor"))
	var fp: Dictionary = cat.get("footprint", {"w": 1, "h": 1})
	var w := int(fp.get("w", 1))
	var h := int(fp.get("h", 1))
	if placement == "surface":
		return "Để bàn"
	if placement == "wall":
		return "Tường %d ô" % w
	var fp_cells: Array = cat.get("footprintCells", [])
	if fp_cells.size() > 0 and fp_cells.size() != w * h:
		return "Chữ L, %d ô" % fp_cells.size()
	return "%d×%d ô" % [w, h]


func count_floor_tiles(floor_map: Array) -> int:
	var count := 0
	for row_val in floor_map:
		var row := str(row_val)
		for i in range(row.length()):
			if row[i] != ".":
				count += 1
	return count


func auto_generate_walls_from_floor(floor_map: Array, max_walls: int = 50) -> Array:
	var walls: Array = []
	var has_tile := func(gx: int, gy: int) -> bool:
		if gy < 0 or gy >= floor_map.size():
			return false
		var row := str(floor_map[gy])
		if gx < 0 or gx >= row.length():
			return false
		return row[gx] != "."

	for gy in range(floor_map.size()):
		var row := str(floor_map[gy])
		for gx in range(row.length()):
			if not has_tile.call(gx, gy):
				continue
			if not has_tile.call(gx - 1, gy) and walls.size() < max_walls:
				walls.append("L:%d,%d" % [gx, gy])
			if not has_tile.call(gx, gy - 1) and walls.size() < max_walls:
				walls.append("R:%d,%d" % [gx, gy])
	return walls


## Layout mẫu do tools/build_layouts.py dựng, cùng nội dung với server/layouts.json.
func _template(kind: String, room_code: String, host_id: String) -> Dictionary:
	if _templates.is_empty():
		_templates = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
	var layout: Dictionary = (_templates[kind] as Dictionary).duplicate(true)
	layout["roomCode"] = room_code
	layout["hostId"] = host_id
	return layout


func album_of(id: String) -> Dictionary:
	for album in ALBUMS:
		if album["id"] == id:
			return album
	return ALBUMS[0]


func track_of(album_id: String, index: int) -> Dictionary:
	var tracks: Array = album_of(album_id)["tracks"]
	return tracks[clampi(index, 0, tracks.size() - 1)]


func create_default_room_layout(room_code: String = "GENERAL", host_id: String = "host-local") -> Dictionary:
	if SHARED_ROOMS.has(room_code):
		return _template(str(SHARED_ROOMS[room_code]["template"]), room_code, host_id)
	var layout := _template("default", room_code, host_id)
	layout["roomName"] = "Căn Hộ Lo-Fi #%s" % room_code
	return layout


func create_personal_room_layout(room_code: String, owner_id: String = "host-local", owner_name: String = "Chủ phòng") -> Dictionary:
	var layout := _template("personal", room_code, owner_id)
	layout["roomName"] = "Phòng của %s" % owner_name
	layout["ownerUid"] = owner_id
	return layout


## Tên dáng trong bộ ảnh nhân vật, có lật ngang không, có cầm sách (`book`) không.
## `typing`: trước mặt có máy để gõ; không có thì đọc sách (ngồi bàn), đọc sách hoặc cầm cốc (ngồi nghỉ).
func resolve_character_frame(facing: String, activity: String, is_moving: bool, walk_frame: int, typing: bool = true) -> Dictionary:
	var north := facing in ["nw", "ne", "back"]
	var view := "nw" if north else "se"
	var flip := facing == "ne" if north else facing in ["sw", "left"]
	if activity in ["chill_sofa", "coffee"] or (activity == "focus_desk" and not typing):
		# nhìn từ sau thì chỉ có dáng đưa tay ra trước, nên cho cầm sách
		return {"frame": "sit_typing_nw", "flipX": flip, "book": true} if north else {"frame": "sit_read_se" if activity == "focus_desk" else "sit_chill_se", "flipX": flip}
	if activity == "sit_floor":
		return {"frame": "sit_floor_se", "flipX": facing in ["sw", "left"]}
	if activity == "focus_desk":
		return {"frame": "sit_typing_" + view, "flipX": flip}
	if is_moving:
		return {"frame": "walk_%s_%d" % [view, absi(walk_frame) % 8], "flipX": flip}
	return {"frame": "idle_" + view, "flipX": flip}
