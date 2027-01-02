extends Node2D

signal zoom_changed(zoom_val: float)
signal hover_hint_changed(hint: String)
signal desk_changed(state: String) # xem desk_state

const BODY_R: float = 0.28 # nửa bề ngang người, tính theo ô
const DOOR_BASE_PX: float = 32.5 # DOOR_BASE trong tools/build_furniture.py x 1.25
const FLOOR_CELL: Vector2 = Vector2(400, 208) # khớp tools/build_floor.py
const SEE_RADIUS: Vector2 = Vector2(62, 84)
const SEE_THROUGH: String = "
shader_type canvas_item;
uniform vec2 center;
uniform vec2 radius = vec2(60.0, 80.0);
uniform float power = 0.0;
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float hole = 1.0 - smoothstep(0.55, 1.0, length((at - center) / radius));
	COLOR.a *= 1.0 - 0.84 * hole * power;
}"
const LIBRARY_LOOK: Dictionary = {
	"face": "res://sprites/tiles/shelf_wall.png", "rug": "rug", "glass": false,
	"wood": Color("#8a5a3c"), "line": Color("#2a1c17"), "metal": Color("#d6a24e"), "roof": Color("#6b4a3a"),
	"runner": Color("#3f5a45"), "post": Color("#3b2820"), "handrail": Color("#c9974a"),
	"void": Color("#17100e"), "haze": Color(1.0, 0.86, 0.74),
}
const OFFICE_LOOK: Dictionary = {
	"face": "res://sprites/tiles/facade.png", "rug": "rug_office", "glass": true,
	"wood": Color("#a08a74"), "line": Color("#33241f"), "metal": Color("#e6d8c0"), "roof": Color("#8a6a5a"),
	"runner": Color("#3d7f82"), "post": Color("#5a4a42"), "handrail": Color("#e6d8c0"),
	"void": Color("#211a20"), "haze": Color(1.5, 1.35, 1.35),
}
const CORP_LOOK: Dictionary = {
	"face": "res://sprites/tiles/tower.png", "window": "city_window", "rug": "rug_office", "glass": true,
	"wood": Color("#8b91a0"), "line": Color("#262a36"), "metal": Color("#e8ebee"), "roof": Color("#8a90a0"),
	"runner": Color("#3d7f82"), "post": Color("#4b5162"), "handrail": Color("#dfe4e8"),
	"void": Color("#121827"), "haze": Color(1.9, 2.0, 2.3),
}
const LOOKS: Dictionary = {"office": OFFICE_LOOK, "corp": CORP_LOOK} # theo `style` của layout
const AHEAD: Dictionary = {"se": Vector2(1, 0), "sw": Vector2(0, 1), "nw": Vector2(-1, 0), "ne": Vector2(0, -1)}
const NO_SEAT: Dictionary = {"desk": "", "back": 0.0, "pull": 0.0, "typing": false, "table_depth": -INF}
const HANDS_AT: float = 0.32 # từ người tới máy bao nhiêu ô thì hai bàn tay nằm trên bàn phím
const HELD_BOOK: Vector2 = Vector2(-17, -43) # tâm quyển sách để hai bàn tay của dáng ngồi nhìn từ sau giữ mép dưới
const TOP_INSET: float = 0.06 # mép mặt bàn lùi vào so với mép ô; bàn khác thì ghi `topInset`
const BODY_TO_TABLE: float = 0.2 # từ tâm người tới mép bàn khi đọc sách, sách tựa lên mặt bàn
const OWN_DEVICE: Dictionary = {true: 0.35, false: 0.27} # từ mép bàn tới giữa máy tự mang; true là người ngồi phía xa (đồ trên bàn vẽ dồn về phía xa)
const DEVICE_GAP: float = 0.45 # hai máy gần nhau hơn mức này thì chồng lên nhau
const TAKE_OUT_SEC: float = 0.5 # ngồi xuống bao lâu thì lấy máy ra
const ARMS: Rect2 = Rect2(86, 0, 94, 168) # phần tranh dáng ngồi nhìn từ trước nằm trên mặt bàn: đầu, hai tay
const RANK: float = 10000.0 # mỗi khu trong phòng nhiều tầng chiếm một khoảng độ sâu riêng
const STEP_PX: float = 20.0 # chênh cao hơn mức này thì không bước qua được
var _fit_zoom: float = 1.215 # mức 100%: vừa đủ thấy cả phòng, tính lại ở _fit_camera
var _fit_key: Array = []
var _cam_touched: bool = false # người chơi đã tự kéo phòng thì thôi tự căn giữa
var cam_zoom: float = 1.215
var cam_pan: Vector2 = Vector2.ZERO
var _current_loaded_room: String = ""

var _pressed_keys: Dictionary = {}
var _has_walk_target: bool = false
var _walk_target: Vector2 = Vector2.ZERO
var _path: Array[Vector2] = [] # các điểm còn lại sau _walk_target
var _seat_on_arrival: Array = [] # tham số cho GameStore.seat_at_item khi đi tới nơi
var _zones: Array = [] # xem tools/build_layouts.py; phòng thường thì rỗng
var _zone_of: Dictionary = {} # Vector2i -> vị trí trong _zones
var _blocked: Dictionary = {} # nửa ô bị đồ chiếm, Vector2i theo bước 0.5
var _solid_walls: Dictionary = {} # "L:x,y", "R:x,y" của tường ngăn mà người không đi xuyên được
var _see_through: Dictionary = {} # vật đang che nhân vật -> độ mờ 0..1
var _see_shader: Shader
var _chair_pull: Dictionary = {} # uid ghế -> đang được kéo về phía bàn bao nhiêu (điểm màn hình)
var _seat_views: Dictionary = {} # xem _seat_view
## Ghế của người chơi: "" là không ngồi bàn, "fixed" là bàn có sẵn máy, "own" là bàn trống tự bày,
## "full" là bàn trống nhưng chỗ trước mặt đã vướng máy của người khác nên đành đọc sách.
var desk_state: String = ""
var _nav: AStarGrid2D
var _nav_key: int = 0
var _is_panning: bool = false
var _pan_start: Vector2 = Vector2.ZERO
var _is_pointer_down_left: bool = false
var _has_hover_grid: bool = false
var _hover_grid: Dictionary = {"gx": 0.0, "gy": 0.0, "localX": 0.0, "localY": 0.0}
var _hovered_existing_item_uid: String = ""
var _last_preview_emit_ms: int = 0
var _current_hover_hint: String = ""

var _world_container: Node2D
var _far_library: _FarLibraryDrawer
var _backdrop_layer: _BackdropDrawer
var _hover_cursor: _HoverCursorDrawer
var _sort_layer: Node2D
var _light_layer: Node2D
var _night_tint: ColorRect
var _glow_container: Node2D
var _rain_layer: _RainDrawer
var _avatar_ui_layer: _AvatarUiDrawer

var _rendered_items: Array = [] # [{uid, sprite, item, depth}]
var _local_ghost_sprite: Sprite2D
var _remote_ghost_container: Node2D
var _avatar_visuals: Dictionary = {} # id -> {container, sprite, shadow, focus_ring, gx, gy, walk_phase, depth}
var _rain_drops: Array = []

var _last_layout_sig: String = ""
var _last_build_mode: bool = false

var _ui_font: Font


func _ready() -> void:
	_init_font()
	_build_scene_hierarchy()
	_init_rain_drops()
	GameStore.layout_changed.connect(_on_layout_or_state_changed)
	GameStore.state_changed.connect(_on_layout_or_state_changed)
	GameStore.screen_changed.connect(_on_screen_changed)
	_on_screen_changed(GameStore.current_screen)
	_rebuild_static_and_furniture()


func _init_font() -> void:
	_ui_font = GameData.ui_font(700)


func _build_scene_hierarchy() -> void:
	_far_library = _FarLibraryDrawer.new()
	_far_library.visible = false
	add_child(_far_library)

	_world_container = Node2D.new()
	_world_container.name = "WorldContainer"
	add_child(_world_container)

	_backdrop_layer = _BackdropDrawer.new()
	_backdrop_layer.name = "BackdropLayer"
	_world_container.add_child(_backdrop_layer)

	_sort_layer = Node2D.new()
	_sort_layer.name = "SortLayer"
	_world_container.add_child(_sort_layer)

	_hover_cursor = _HoverCursorDrawer.new()
	_hover_cursor.name = "HoverCursor"
	_world_container.add_child(_hover_cursor)

	_local_ghost_sprite = Sprite2D.new()
	_local_ghost_sprite.name = "LocalGhostSprite"
	_local_ghost_sprite.centered = false
	_local_ghost_sprite.modulate.a = 0.72
	_local_ghost_sprite.visible = false
	_local_ghost_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sort_layer.add_child(_local_ghost_sprite)

	_remote_ghost_container = Node2D.new()
	_remote_ghost_container.name = "RemoteGhostContainer"
	_sort_layer.add_child(_remote_ghost_container)

	_light_layer = Node2D.new()
	_light_layer.name = "LightLayer"
	_world_container.add_child(_light_layer)

	_night_tint = ColorRect.new()
	_night_tint.name = "NightTint"
	_night_tint.position = Vector2(-6000.0, -5000.0)
	_night_tint.size = Vector2(12000.0, 10000.0)
	_night_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_tint.visible = false
	_light_layer.add_child(_night_tint)

	_glow_container = Node2D.new()
	_glow_container.name = "GlowContainer"
	_light_layer.add_child(_glow_container)

	_rain_layer = _RainDrawer.new()
	_rain_layer.name = "RainLayer"
	_rain_layer.drops = _rain_drops
	_world_container.add_child(_rain_layer)

	_avatar_ui_layer = _AvatarUiDrawer.new()
	_avatar_ui_layer.name = "AvatarUiLayer"
	_avatar_ui_layer.ui_font = _ui_font
	_avatar_ui_layer.name_font = load(GameData.PIXEL_FONT_SMALL)
	_world_container.add_child(_avatar_ui_layer)


func _init_rain_drops() -> void:
	_rain_drops.clear()
	for i in range(70):
		_rain_drops.append({
			"x": (randf() - 0.5) * 1800.0,
			"y": (randf() - 0.5) * 1100.0,
			"len": 12.0 + randf() * 14.0,
			"speed": 520.0 + randf() * 240.0,
		})
	if _rain_layer != null:
		_rain_layer.drops = _rain_drops


func _on_screen_changed(screen: String) -> void:
	visible = (screen == "game")
	if visible:
		apply_saved_room_zoom()
	else:
		_pressed_keys.clear()
		_has_walk_target = false
		_is_panning = false
		_is_pointer_down_left = false


func _on_layout_or_state_changed() -> void:
	if visible and _current_loaded_room != GameStore.room_code:
		apply_saved_room_zoom()


func get_zoom_ratio() -> float:
	return cam_zoom / _fit_zoom


func zoom_by_ratio(delta_ratio: float) -> void:
	var current_ratio := get_zoom_ratio()
	var new_ratio := clampf(snappedf(current_ratio + delta_ratio, 0.05), 0.50, 2.00)
	apply_zoom_ratio(new_ratio, true)


func zoom_by(delta: float) -> void:
	zoom_by_ratio(delta)


func apply_zoom_ratio(new_ratio: float, save_pref: bool = true) -> void:
	var clamped := clampf(snappedf(new_ratio, 0.01), 0.50, 2.00)
	# giữ nguyên điểm đang ở giữa màn hình
	var vp := get_viewport_rect().size
	var anchor := Vector2(0.0, vp.y * 0.28)
	var next_zoom := _fit_zoom * clamped
	cam_pan = anchor - (anchor - cam_pan) * (next_zoom / cam_zoom)
	cam_zoom = next_zoom
	_update_camera_transform()
	zoom_changed.emit(clamped)
	if save_pref and not GameStore.room_code.is_empty():
		GameStore.set_room_zoom(GameStore.room_code, clamped)


func apply_saved_room_zoom() -> void:
	if GameStore.room_code.is_empty():
		return
	_current_loaded_room = GameStore.room_code
	_cam_touched = false
	_has_walk_target = false
	_index_layout()
	_fit_camera(GameStore.get_room_zoom(_current_loaded_room))


func reset_cam() -> void:
	_cam_touched = false
	_fit_camera(1.0)
	GameStore.set_room_zoom(GameStore.room_code, 1.0)


## Phóng và căn giữa để thấy trọn căn phòng giữa thanh trên và ô chat.
func _fit_camera(ratio: float) -> void:
	var vp := get_viewport_rect().size
	if not _zones.is_empty():
		# phòng lớn: mức 100% là vừa mắt quanh nhân vật, không phải thấy cả phòng
		_fit_zoom = clampf(minf(vp.x / 1100.0, vp.y / 720.0), 0.6, 2.4)
		cam_zoom = _fit_zoom * clampf(ratio, 0.5, 2.0)
		cam_pan = _follow_pan()
		_update_camera_transform()
		zoom_changed.emit(get_zoom_ratio())
		return
	var box := Rect2()
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	for gy in range(floor_map.size()):
		for gx in range(str(floor_map[gy]).length()):
			if _floor_at(floor_map, gx, gy) == ".":
				continue
			var top := GameData.grid_to_screen(float(gx), float(gy)) - Vector2(GameData.TILE_W * 0.5, GameData.WALL_HEIGHT)
			var cell := Rect2(top, Vector2(GameData.TILE_W, GameData.TILE_H + GameData.WALL_HEIGHT + 14.0))
			box = box.merge(cell) if box.has_area() else cell
	if not box.has_area() or vp.x < 1.0 or vp.y < 1.0:
		return
	# lúc trang trí, kho đồ chiếm phần dưới màn hình
	var area := Rect2(vp.x * 0.03, vp.y * 0.09, vp.x * 0.94, vp.y * (0.52 if GameStore.build_mode else 0.87))
	_fit_zoom = clampf(minf(area.size.x / box.size.x, area.size.y / box.size.y), 0.4, 3.0)
	cam_zoom = _fit_zoom
	cam_pan = area.get_center() - box.get_center() * cam_zoom - Vector2(vp.x * 0.5, vp.y * 0.22)
	apply_zoom_ratio(ratio, false)


## Độ dời để nhân vật của mình nằm giữa màn hình.
func _follow_pan() -> Vector2:
	var vp := get_viewport_rect().size
	var gx := float(GameStore.local_player.get("gx", 0.0))
	var gy := float(GameStore.local_player.get("gy", 0.0))
	var at := GameData.grid_to_screen(gx, gy) - Vector2(0, _height_at(gx, gy) + 40.0)
	return Vector2(0, vp.y * 0.28) - at * cam_zoom


func _follow_player(dt: float) -> void:
	if _zones.is_empty() or _is_panning:
		return
	if bool(GameStore.local_player.get("isMoving", false)):
		_cam_touched = false
	if not _cam_touched:
		cam_pan = cam_pan.lerp(_follow_pan(), 1.0 - exp(-5.0 * dt))


func _refit_if_needed() -> void:
	# đang trang trí thì không tự dời phòng mỗi lần thêm bớt ô sàn
	var floor_map: Variant = null if GameStore.build_mode else GameStore.layout.get("floorMap", [])
	var key := [get_viewport_rect().size, GameStore.build_mode, floor_map]
	if key == _fit_key:
		return
	_fit_key = key.duplicate(true)
	if not _cam_touched:
		_fit_camera(get_zoom_ratio())


func _set_hover_hint(hint: String) -> void:
	if _current_hover_hint != hint:
		_current_hover_hint = hint
		hover_hint_changed.emit(hint)


func _update_camera_transform() -> void:
	var vp := get_viewport_rect().size
	_world_container.scale = Vector2(cam_zoom, cam_zoom)
	_world_container.position = Vector2(vp.x * 0.5 + cam_pan.x, vp.y * 0.22 + cam_pan.y)
	_far_library.position = vp * 0.5 + cam_pan * 0.18 # xa hơn nên trôi chậm hơn


func _to_world_grid(screen_pos: Vector2) -> Dictionary:
	var local_x := (screen_pos.x - _world_container.position.x) / cam_zoom
	var local_y := (screen_pos.y - _world_container.position.y) / cam_zoom
	var g := GameData.screen_to_grid(local_x, local_y) if _zones.is_empty() else _pick_ground(local_x, local_y)
	return {
		"canvasX": screen_pos.x,
		"canvasY": screen_pos.y,
		"localX": local_x,
		"localY": local_y,
		"gx": g.x,
		"gy": g.y,
	}


func _is_wall_item_left(gx: float, gy: float, flipped: bool) -> bool:
	var has_custom := GameStore.layout.has("walls") and GameStore.layout["walls"] is Array
	var walls: Array = (GameStore.layout["walls"] as Array) if has_custom else []
	return GameData.is_wall_item_left_for_walls(gx, gy, flipped, walls, has_custom)


func _get_wall_item_cells(cat: Dictionary, gx: float, gy: float, flipped: bool) -> Array:
	var fp: Dictionary = cat.get("footprint", {"w": 1, "h": 1})
	var span := maxi(1, int(fp.get("w", 1)))
	var on_left := _is_wall_item_left(gx, gy, flipped)
	var ox := maxi(0, int(floor(gx)))
	var oy := maxi(0, int(floor(gy)))
	var cells: Array = []
	for i in range(span):
		if on_left:
			cells.append({"gx": ox, "gy": oy + i, "onLeftWall": true})
		else:
			cells.append({"gx": ox + i, "gy": oy, "onLeftWall": false})
	return cells


## Tường mà cửa gắn vào: "L", "R" hay "" nếu ô đó không có tường. Ô góc có cả hai thì theo loại cửa và phím xoay.
func _door_wall(cat: Dictionary, gx: float, gy: float, flipped: bool) -> String:
	var ox := int(floor(gx))
	var oy := int(floor(gy))
	var has_l := ox == 0
	var has_r := oy == 0
	if GameStore.layout.get("walls") is Array:
		var walls: Array = GameStore.layout["walls"]
		has_l = walls.has("L:%d,%d" % [ox, oy])
		has_r = walls.has("R:%d,%d" % [ox, oy])
	var wants_left := (str(cat.get("id", "")) == "main_door_t") != flipped
	if has_l and (wants_left or not has_r):
		return "L"
	return "R" if has_r else ""


# Phòng lưu từ bản cũ có cửa đứng giữa nhà: dời về ô sát tường gần nhất còn trống.
func _snap_door(gx: float, gy: float) -> Vector2:
	var at := Vector2(floorf(gx), floorf(gy))
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	var walls: Variant = GameStore.layout.get("walls")
	var cells: Array[Vector2] = []
	for y in range(floor_map.size()):
		for x in range(str(floor_map[y]).length()):
			var has_wall: bool = (walls.has("L:%d,%d" % [x, y]) or walls.has("R:%d,%d" % [x, y])) if walls is Array else (x == 0 or y == 0)
			if has_wall and _floor_at(floor_map, x, y) != ".":
				if Vector2(x, y) == at:
					return at
				cells.append(Vector2(x, y))
	var taken := {}
	for item in GameStore.layout.get("items", []):
		if not (item is Dictionary) or str(item.get("layer", "")) != "floor":
			continue
		var cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		if cat.is_empty() or bool(cat.get("walkable", false)):
			continue
		for c in GameData.get_item_occupied_cells(cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), bool(item.get("flipped", false))):
			for o in [Vector2(0.01, 0.01), Vector2(0.99, 0.01), Vector2(0.01, 0.99), Vector2(0.99, 0.99)]:
				taken[(Vector2(float(c["gx"]), float(c["gy"])) + o).floor()] = true
	var best := at
	var best_d := INF
	for c in cells:
		var d := c.distance_squared_to(at) + (1000.0 if taken.has(c) else 0.0)
		if d < best_d:
			best_d = d
			best = c
	return best


# Cửa nằm đúng trên cạnh ô giáp tường chứ không giữa ô, đóng hay mở đều cùng một khung ảnh.
func _door_placement(cat: Dictionary, gx: float, gy: float, flipped: bool) -> Dictionary:
	var cell := _snap_door(gx, gy)
	var ox := cell.x
	var oy := cell.y
	gx = ox
	gy = oy
	var side := _door_wall(cat, gx, gy, flipped)
	var on_left := side == "L" or (side.is_empty() and (str(cat.get("id", "")) == "main_door_t") != flipped)
	var mid := GameData.grid_to_screen(ox, oy + 0.5) if on_left else GameData.grid_to_screen(ox + 0.5, oy)
	return {
		"x": mid.x,
		"y": mid.y + DOOR_BASE_PX,
		"depth": (ox + oy) * 100.0 + 25.0,
		"flip": on_left,
	}


func _compute_sprite_placement(cat: Dictionary, gx: float, gy: float, flipped: bool, layer: String, elevation_px: float) -> Dictionary:
	if bool(cat.get("wallDoor", false)):
		return _door_placement(cat, gx, gy, flipped)
	if layer == "floor":
		var m := GameData.get_footprint_screen_metrics(cat, gx, gy, flipped)
		return {
			"x": float(m["spriteX"]),
			"y": float(m["spriteY"]) - elevation_px,
			"depth": float(m["depthScore"]),
		}
	if layer == "wall":
		var fp: Dictionary = cat.get("footprint", {"w": 1, "h": 1})
		var span := maxi(1, int(fp.get("w", 1)))
		var on_left := _is_wall_item_left(gx, gy, flipped)
		var ox := maxi(0, int(floor(gx)))
		var oy := maxi(0, int(floor(gy)))

		var row_h := GameData.WALL_HEIGHT / 3.0
		var base_span: Dictionary = cat.get("wallRowSpan", {"start": 1, "end": 1})
		var row_count := maxi(1, int(base_span.get("end", 1)) - int(base_span.get("start", 1)) + 1)
		var default_elev := float(cat.get("wallElevationPx", float(base_span.get("start", 1)) * row_h + 6.0))
		var raw_elev := elevation_px if elevation_px != 0.0 else default_elev
		var start_row := GameData.compute_wall_start_row(raw_elev, row_count)
		var y0 := float(start_row) * row_h
		var y1 := float(start_row + row_count) * row_h

		var p_start := GameData.grid_to_screen(float(ox), float(oy))
		var p_end := GameData.grid_to_screen(float(ox), float(oy + span)) if on_left else GameData.grid_to_screen(float(ox + span), float(oy))
		var box_center_x := (p_start.x + p_end.x) * 0.5
		var box_center_y := (p_start.y + p_end.y) * 0.5 - (y0 + y1) * 0.5

		var visual_h := 0.0
		var visual_w := 0.0
		var tex := GameData.get_texture(str(cat.get("sprite", "")))
		if tex != null:
			visual_h = float(tex.get_height()) * float(cat.get("scale", 1.0))
			visual_w = float(tex.get_width()) * float(cat.get("scale", 1.0))

		# Clamp wall item vertically within the wall bounds so it never sticks out above the wall top
		var wall_base_y := (p_start.y + p_end.y) * 0.5
		var wall_top_y := wall_base_y - GameData.WALL_HEIGHT + 4.0
		visual_h -= visual_w * 0.5 # ảnh đã nghiêng theo tường, phần nghiêng không tính vào chiều cao
		var item_top_y := box_center_y - visual_h * 0.5
		if item_top_y < wall_top_y:
			box_center_y = wall_top_y + visual_h * 0.5
		var wall_bot_y := wall_base_y - 8.0
		var item_bot_y := box_center_y + visual_h * 0.5
		if item_bot_y > wall_bot_y:
			box_center_y = wall_bot_y - visual_h * 0.5

		var max_span_gx := float(ox + (span - 1 if not on_left else 0))
		var max_span_gy := float(oy + (span - 1 if on_left else 0))
		var base_depth := (max_span_gx + max_span_gy + 0.5) * 100.0 + 10.0
		return {
			"x": box_center_x,
			"y": box_center_y + visual_h * 0.5 + visual_w * 0.25,
			"depth": base_depth,
			"flip": on_left,
		}
	var pos := GameData.grid_to_screen(gx, gy)
	var surf_visual_w := 0.0
	var surf_tex := GameData.get_texture(str(cat.get("sprite", "")))
	if surf_tex != null:
		surf_visual_w = float(surf_tex.get_width()) * float(cat.get("scale", 1.0))
	var surf_y_off := minf(12.0, surf_visual_w * 0.20)
	return {
		"x": pos.x,
		"y": pos.y - elevation_px + surf_y_off,
		"depth": (gx + gy) * 100.0,
	}


# ===================================================================
# NHIỀU ĐỘ CAO
# ===================================================================

func _index_layout() -> void:
	var layout := GameStore.layout
	_zones = layout["zones"] if layout.get("zones") is Array else []
	_zone_of.clear()
	for i in range(_zones.size()):
		var zone: Dictionary = _zones[i]
		for y in range(int(zone["y"]), int(zone["y"]) + int(zone["h"])):
			for x in range(int(zone["x"]), int(zone["x"]) + int(zone["w"])):
				_zone_of[Vector2i(x, y)] = i
	_solid_walls.clear()
	for zone in _zones:
		var inner: Dictionary = zone.get("inner", {})
		for side in inner:
			for i in range(str(inner[side]).length()):
				if str(inner[side])[i] != "-":
					var at := Vector2i(int(zone["x"]), int(zone["y"])) + (Vector2i(0, i) if side == "left" else Vector2i(i, 0))
					_solid_walls["%s:%d,%d" % ["L" if side == "left" else "R", at.x, at.y]] = true
	_blocked.clear()
	for item in layout.get("items", []):
		if not (item is Dictionary) or str(item.get("layer", "floor")) != "floor":
			continue
		var cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		# đi xuyên được ghế để tới chỗ ngồi
		if cat.is_empty() or bool(cat.get("walkable", false)) or bool(cat.get("wallDoor", false)) or not (cat.get("seatSlots", []) as Array).is_empty():
			continue
		for c in GameData.get_item_occupied_cells(cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), bool(item.get("flipped", false))):
			var at := Vector2i(roundi(float(c["gx"]) * 2.0), roundi(float(c["gy"]) * 2.0))
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_blocked[at + o] = true
	var key := hash([layout.get("floorMap", []), _zones, _blocked.keys(), _solid_walls.keys()])
	if key != _nav_key:
		_nav_key = key
		_nav = null


## Vật liệu của phòng có `zones` theo `style` trong layout; không có thì là thư viện gỗ.
func _look() -> Dictionary:
	return LOOKS.get(str(GameStore.layout.get("style", "")), LIBRARY_LOOK)


func _zone_index(gx: float, gy: float) -> int:
	return _zone_of.get(Vector2i(floori(gx), floori(gy)), -1)


static func _zone_height(zone: Dictionary, gx: float, gy: float) -> float:
	var top := float(zone["z"])
	if not zone.has("z2"):
		return top
	var t := (gx - float(zone["x"])) / float(zone["w"]) if str(zone["axis"]) == "x" else (gy - float(zone["y"])) / float(zone["h"])
	return lerpf(top, float(zone["z2"]), clampf(t, 0.0, 1.0))


func _height_at(gx: float, gy: float) -> float:
	var i := _zone_index(gx, gy)
	return _zone_height(_zones[i], gx, gy) if i >= 0 else 0.0


## Ô sàn nằm dưới con trỏ; khu ở trước che khu ở sau.
func _pick_ground(local_x: float, local_y: float) -> Vector2:
	for i in range(_zones.size() - 1, -1, -1):
		var zone: Dictionary = _zones[i]
		var h := float(zone["z"])
		var g := GameData.screen_to_grid(local_x, local_y + h)
		if zone.has("z2"):
			for _n in range(12):
				h = (h + _zone_height(zone, g.x, g.y)) * 0.5 # lấy trung bình để hội tụ trên dốc đứng
				g = GameData.screen_to_grid(local_x, local_y + h)
		if _zone_index(g.x, g.y) == i:
			return g
	return Vector2(-99, -99)


## Người đứng sát mép giữa hai khu thì thuộc khu phía trước, để sàn khu đó không đè lên chân.
func _avatar_zone(gx: float, gy: float) -> int:
	var best := _zone_index(gx, gy)
	var h := _height_at(gx, gy)
	for o in [Vector2(BODY_R, 0), Vector2(0, BODY_R), Vector2(BODY_R, BODY_R)]:
		var i := _zone_index(gx + o.x, gy + o.y)
		if i > best and absf(_height_at(gx + o.x, gy + o.y) - h) <= STEP_PX:
			best = i
	return best


func _item_zone(cat: Dictionary, item: Dictionary) -> int:
	var best := -1
	for c in GameData.get_item_occupied_cells(cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), bool(item.get("flipped", false))):
		best = maxi(best, _zone_index(float(c["gx"]), float(c["gy"])))
	return best


# ===================================================================
# TÌM ĐƯỜNG
# ===================================================================

func _line_clear(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 0.12))
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		if not _is_tile_navigable(p.x, p.y):
			return false
	return true


func _build_nav() -> void:
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	var cols := 0
	for row in floor_map:
		cols = maxi(cols, str(row).length())
	_nav = AStarGrid2D.new()
	_nav.region = Rect2i(0, 0, cols * 2 + 1, floor_map.size() * 2 + 1)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for y in range(_nav.region.size.y):
		for x in range(_nav.region.size.x):
			if not _is_tile_navigable(x * 0.5, y * 0.5):
				_nav.set_point_solid(Vector2i(x, y))


## Nút lưới gần nhất đi thẳng tới được; `strict` tắt khi đang kẹt trong đồ vật.
func _nearest_node(p: Vector2, strict: bool) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	var c := Vector2i((p * 2.0).round())
	for y in range(c.y - 3, c.y + 4):
		for x in range(c.x - 3, c.x + 4):
			var node := Vector2i(x, y)
			var d := p.distance_squared_to(Vector2(node) * 0.5)
			if d < best_d and _nav.is_in_boundsv(node) and not _nav.is_point_solid(node) and (not strict or _line_clear(p, Vector2(node) * 0.5)):
				best_d = d
				best = node
	return best


## Đi tới `target`, vòng qua đồ vật nếu cần. Trả về false khi không có đường.
func _walk_to(target: Vector2) -> bool:
	var from := Vector2(float(GameStore.local_player.get("gx", 0.0)), float(GameStore.local_player.get("gy", 0.0)))
	_path = [target]
	var found := _line_clear(from, target)
	if not found:
		if _nav == null:
			_build_nav()
		var a := _nearest_node(from, _is_tile_navigable(from.x, from.y))
		var b := _nearest_node(target, true)
		if a.x >= 0 and b.x >= 0:
			var ids := _nav.get_id_path(a, b)
			if not ids.is_empty():
				found = true
				var points: Array[Vector2] = []
				for id in ids:
					points.append(Vector2(id) * 0.5)
				points.append(target)
				# bỏ các điểm trung gian đi tắt được
				_path = [points[0]]
				var i := 0
				while i < points.size() - 1:
					var j := mini(i + 14, points.size() - 1)
					while j > i + 1 and not _line_clear(points[i], points[j]):
						j -= 1
					_path.append(points[j])
					i = j
				if _path.size() > 1 and _line_clear(from, _path[1]):
					_path.pop_front()
	_walk_target = _path.pop_front()
	_has_walk_target = true
	_seat_on_arrival = []
	return found


func _is_tile_walkable(gx: float, gy: float) -> bool:
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	var iy := int(floor(gy))
	var ix := int(floor(gx))
	if iy < 0 or iy >= floor_map.size():
		return false
	var row := str(floor_map[iy])
	if ix < 0 or ix >= row.length():
		return false
	return row[ix] != "."


## Người có bề ngang: khe hẹp hơn thân người (như giữa bàn và tường) thì không lách vào được.
func _is_tile_navigable(gx: float, gy: float) -> bool:
	var h := _height_at(gx, gy)
	for corner in [Vector2(-BODY_R, -BODY_R), Vector2(BODY_R, -BODY_R), Vector2(-BODY_R, BODY_R), Vector2(BODY_R, BODY_R)]:
		if not _is_point_free(gx + corner.x, gy + corner.y):
			return false
		if not _zones.is_empty() and absf(_height_at(gx + corner.x, gy + corner.y) - h) > STEP_PX:
			return false
	return _solid_walls.is_empty() or not _touches_wall(gx, gy)


## Thân người có chạm vào đoạn tường ngăn nào không.
func _touches_wall(gx: float, gy: float) -> bool:
	var line := Vector2i(roundi(gx), roundi(gy))
	if absf(gx - line.x) < BODY_R:
		for y in [floori(gy - BODY_R), floori(gy + BODY_R)]:
			if _solid_walls.has("L:%d,%d" % [line.x, y]):
				return true
	if absf(gy - line.y) < BODY_R:
		for x in [floori(gx - BODY_R), floori(gx + BODY_R)]:
			if _solid_walls.has("R:%d,%d" % [x, line.y]):
				return true
	return false


## Đang kẹt sẵn trong đồ vật (vừa bị đặt đồ lên, vừa đứng dậy) thì được đi tự do cho tới khi thoát ra.
func _can_step(cur_gx: float, cur_gy: float, gx: float, gy: float) -> bool:
	return _is_tile_navigable(gx, gy) or (not _is_tile_navigable(cur_gx, cur_gy) and _is_tile_walkable(gx, gy))


func _is_point_free(gx: float, gy: float) -> bool:
	return _is_tile_walkable(gx, gy) and not _blocked.has(Vector2i(floori(gx * 2.0), floori(gy * 2.0)))


func _find_surface_at_local(local_x: float, local_y: float) -> Dictionary:
	var items: Array = GameStore.layout.get("items", [])
	var best: Dictionary = {}
	var best_depth := -INF
	var best_gx := 0.0
	var best_gy := 0.0
	var best_cells: Array = []
	var best_elev := 0.0

	# 1. Direct sprite pick: if mouse hovers directly over the table's sprite, snap to its surface
	var picked := _pick_item_at_local(local_x, local_y)
	if not picked.is_empty():
		var p_cat := GameData.get_catalog_item(str(picked.get("catalogId", "")))
		if bool(p_cat.get("isSurface", false)) and str(picked.get("layer", "")) == "floor" and str(picked.get("uid", "")) != GameStore.moving_item_uid:
			var p_elev := float(p_cat.get("surfaceHeightPx", 40.0))
			var p_g := GameData.screen_to_grid(local_x, local_y + p_elev)
			var p_occupied := GameData.get_item_occupied_cells(p_cat, float(picked.get("gx", 0.0)), float(picked.get("gy", 0.0)), bool(picked.get("flipped", false)))
			return {
				"surface": picked,
				"gx": p_g.x,
				"gy": p_g.y,
				"elevationPx": p_elev,
				"surfaceCells": p_occupied,
			}

	# 2. Geometric elevated parallelogram test for all surface items
	for item in items:
		if not (item is Dictionary):
			continue
		if str(item.get("uid", "")) == GameStore.moving_item_uid:
			continue
		var cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		if cat.is_empty() or not bool(cat.get("isSurface", false)) or str(item.get("layer", "")) != "floor":
			continue
		var elev := float(cat.get("surfaceHeightPx", 40.0))
		var g := GameData.screen_to_grid(local_x, local_y + elev)
		var occupied := GameData.get_item_occupied_cells(cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), bool(item.get("flipped", false)))
		var hit := false
		for c in occupied:
			var cx := float(c["gx"])
			var cy := float(c["gy"])
			if g.x >= cx - 0.2 and g.x <= cx + 1.2 and g.y >= cy - 0.2 and g.y <= cy + 1.2:
				hit = true
				break
		if hit:
			var depth := (float(item.get("gx", 0.0)) + float(item.get("gy", 0.0))) * 100.0
			if depth >= best_depth:
				best_depth = depth
				best = item
				best_gx = g.x
				best_gy = g.y
				best_cells = occupied
				best_elev = elev

	if best.is_empty():
		return {}

	return {
		"surface": best,
		"gx": best_gx,
		"gy": best_gy,
		"elevationPx": best_elev,
		"surfaceCells": best_cells,
	}


func _pick_wall_cell_at_local(local_x: float, local_y: float) -> Dictionary:
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	var h_rows := floor_map.size()
	var w_cols := 0
	for r in floor_map:
		w_cols = maxi(w_cols, str(r).length())
	var row_h := GameData.WALL_HEIGHT / 3.0

	var candidates: Array = []
	if GameStore.layout.has("walls") and GameStore.layout["walls"] is Array:
		for w_key_val in GameStore.layout["walls"]:
			var w_key := str(w_key_val)
			var parts := w_key.split(":")
			if parts.size() < 2:
				continue
			var coords := parts[1].split(",")
			if coords.size() < 2:
				continue
			candidates.append({
				"gx": int(coords[0]),
				"gy": int(coords[1]),
				"isLeft": parts[0] == "L",
			})
	else:
		for gy in range(h_rows):
			candidates.append({"gx": 0, "gy": gy, "isLeft": true})
		for gx in range(w_cols):
			candidates.append({"gx": gx, "gy": 0, "isLeft": false})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (int(a["gx"]) + int(a["gy"])) > (int(b["gx"]) + int(b["gy"]))
	)

	for seg in candidates:
		var sx := float(seg["gx"])
		var sy := float(seg["gy"])
		var is_left := bool(seg["isLeft"])
		var p0 := GameData.grid_to_screen(sx, sy)
		var p1 := GameData.grid_to_screen(sx, sy + 1.0) if is_left else GameData.grid_to_screen(sx + 1.0, sy)
		var min_x := minf(p0.x, p1.x)
		var max_x := maxf(p0.x, p1.x)
		if local_x < min_x or local_x > max_x:
			continue
		var span_x := p1.x - p0.x
		var t := (local_x - p0.x) / span_x if span_x != 0.0 else 0.5
		var base_y := p0.y + t * (p1.y - p0.y)
		var height := base_y - local_y
		if height >= 0.0 and height <= GameData.WALL_HEIGHT:
			var row_idx := clampi(int(floor(height / row_h)), 0, 2)
			return {"gx": int(seg["gx"]), "gy": int(seg["gy"]), "isLeft": is_left, "rowIdx": row_idx, "t": t}
	return {}


func _compute_placement_target(gx: float, gy: float, catalog_id: String, flipped: bool, local_x: float, local_y: float) -> Dictionary:
	var cat := GameData.get_catalog_item(catalog_id)
	if cat.is_empty():
		return {}
	var floor_map: Array = GameStore.layout.get("floorMap", [])
	var h_rows := floor_map.size()
	var w_cols := 0
	for r in floor_map:
		w_cols = maxi(w_cols, str(r).length())

	var placement := str(cat.get("placement", "floor"))
	if placement == "surface":
		var surf_res := _find_surface_at_local(local_x, local_y)
		if not surf_res.is_empty():
			var surface: Dictionary = surf_res["surface"]
			var surface_cat := GameData.get_catalog_item(str(surface.get("catalogId", "")))
			var raw_gx := float(surf_res["gx"])
			var raw_gy := float(surf_res["gy"])
			var snap_gx := roundf(raw_gx * 4.0) / 4.0
			var snap_gy := roundf(raw_gy * 4.0) / 4.0
			var surface_cells: Array = surf_res["surfaceCells"]
			var min_cx := 999.0
			var max_cx := -999.0
			var min_cy := 999.0
			var max_cy := -999.0
			for c in surface_cells:
				min_cx = minf(min_cx, float(c["gx"]))
				max_cx = maxf(max_cx, float(c["gx"]) + 1.0)
				min_cy = minf(min_cy, float(c["gy"]))
				max_cy = maxf(max_cy, float(c["gy"]) + 1.0)
			snap_gx = clampf(snap_gx, min_cx + 0.15, max_cx - 0.15)
			snap_gy = clampf(snap_gy, min_cy + 0.15, max_cy - 0.15)
			return {
				"gx": snap_gx,
				"gy": snap_gy,
				"flipped": flipped,
				"layer": "surface",
				"parentSurfaceUid": str(surface.get("uid", "")),
				"elevationPx": float(surf_res["elevationPx"]),
				"valid": true,
				"hint": "Đặt lên mặt %s" % str(surface_cat.get("name", "bàn")),
				"cells": [{"gx": int(floor(snap_gx)), "gy": int(floor(snap_gy)), "valid": true}],
				"surfaceCells": surface_cells,
			}
		var snap_gx := roundf(gx * 4.0) / 4.0
		var snap_gy := roundf(gy * 4.0) / 4.0
		var cell_x := int(floor(snap_gx))
		var cell_y := int(floor(snap_gy))
		var in_bounds := (
			snap_gx >= 0.3
			and snap_gx <= float(w_cols) - 0.3
			and snap_gy >= 0.3
			and snap_gy <= float(h_rows) - 0.3
			and _is_tile_walkable(float(cell_x), float(cell_y))
		)
		return {
			"gx": snap_gx,
			"gy": snap_gy,
			"flipped": flipped,
			"layer": "floor",
			"parentSurfaceUid": "",
			"elevationPx": 0.0,
			"valid": in_bounds,
			"hint": "Đặt trên sàn (rê lên bàn hoặc quầy để đặt lên trên)" if in_bounds else "Ngoài phạm vi phòng",
			"cells": [{"gx": cell_x, "gy": cell_y, "valid": in_bounds}],
		}

	if placement == "wall":
		var fp: Dictionary = cat.get("footprint", {"w": 1, "h": 1})
		var span := maxi(1, int(fp.get("w", 1)))
		var row_h := GameData.WALL_HEIGHT / 3.0
		var base_span: Dictionary = cat.get("wallRowSpan", {"start": 1, "end": 1})
		var row_count := maxi(1, int(base_span.get("end", 1)) - int(base_span.get("start", 1)) + 1)

		var hit_wall := _pick_wall_cell_at_local(local_x, local_y)
		if not hit_wall.is_empty():
			var has_custom_walls := GameStore.layout.has("walls") and GameStore.layout["walls"] is Array
			var wall_set: Dictionary = {}
			if has_custom_walls:
				for wk in GameStore.layout["walls"]:
					wall_set[str(wk)] = true

			var attach_left := bool(hit_wall["isLeft"])
			var hit_gx := int(hit_wall["gx"])
			var hit_gy := int(hit_wall["gy"])
			var hit_t := float(hit_wall.get("t", 0.5))
			var origin_gx := hit_gx if attach_left else clampi(hit_gx, 0, maxi(0, w_cols - span))
			var origin_gy := clampi(hit_gy, 0, maxi(0, h_rows - span)) if attach_left else hit_gy
			var is_wall_ok := func(cx: int, cy: int) -> bool:
				if has_custom_walls:
					var key := ("L:%d,%d" % [cx, cy]) if attach_left else ("R:%d,%d" % [cx, cy])
					return wall_set.has(key)
				return cx >= 0 and cx < w_cols and cy >= 0 and cy < h_rows and _is_tile_walkable(float(cx), float(cy))

			if span > 1:
				if attach_left and origin_gy > 0:
					if (hit_t < 0.35 or not bool(is_wall_ok.call(origin_gx, origin_gy + span - 1))) and bool(is_wall_ok.call(origin_gx, origin_gy - 1)):
						origin_gy -= 1
				elif (not attach_left) and origin_gx > 0:
					if (hit_t < 0.35 or not bool(is_wall_ok.call(origin_gx + span - 1, origin_gy))) and bool(is_wall_ok.call(origin_gx - 1, origin_gy)):
						origin_gx -= 1

			var cells: Array = []
			var all_valid := true
			for i in range(span):
				var cx := origin_gx if attach_left else origin_gx + i
				var cy := origin_gy + i if attach_left else origin_gy
				var cell_valid := bool(is_wall_ok.call(cx, cy))
				if not cell_valid:
					all_valid = false
				cells.append({"gx": cx, "gy": cy, "valid": cell_valid})

			var start_row := clampi(int(hit_wall["rowIdx"]), 0, maxi(0, 3 - row_count))
			var elev_px := float(start_row) * row_h + 6.0
			return {
				"gx": float(origin_gx),
				"gy": float(origin_gy),
				"flipped": attach_left,
				"layer": "wall",
				"parentSurfaceUid": "",
				"elevationPx": elev_px,
				"valid": all_valid,
				"hint": ("Treo tường tầng %d (%d ô)" % [start_row + 1, span]) if all_valid else "Không đủ ô tường liền kề để treo đồ này",
				"cells": cells,
			}

		var ix := clampi(int(floor(gx)), 0, maxi(0, w_cols - 1))
		var iy := clampi(int(floor(gy)), 0, maxi(0, h_rows - 1))
		var attach_left_fb := (iy >= ix) if flipped else (ix <= iy)
		return {
			"gx": float(ix),
			"gy": float(iy),
			"flipped": attach_left_fb,
			"layer": "wall",
			"parentSurfaceUid": "",
			"elevationPx": float(base_span.get("start", 1)) * row_h + 6.0,
			"valid": false,
			"hint": "Hãy rê chuột trực tiếp lên ô tường muốn treo đồ",
			"cells": [{"gx": ix, "gy": iy, "valid": false}],
		}

	# Floor placement (0.5 subgrid: each 1x1 tile is divided into 2x2 sub-squares)
	var rel_cells := GameData.get_relative_footprint_cells(cat, flipped)
	var max_dx := 0
	var max_dy := 0
	for c in rel_cells:
		max_dx = maxi(max_dx, int(c["dx"]))
		max_dy = maxi(max_dy, int(c["dy"]))
	var origin_gx := snappedf(gx - float(max_dx + 1) * 0.5, 0.5)
	var origin_gy := snappedf(gy - float(max_dy + 1) * 0.5, 0.5)
	var is_door := bool(cat.get("wallDoor", false))
	if is_door:
		var cell := _snap_door(gx, gy)
		origin_gx = cell.x
		origin_gy = cell.y

	var solid_occupied: Dictionary = {}
	for item in GameStore.layout.get("items", []):
		if not (item is Dictionary):
			continue
		if str(item.get("uid", "")) == GameStore.moving_item_uid or str(item.get("layer", "")) != "floor":
			continue
		var other_cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		if other_cat.is_empty() or bool(other_cat.get("walkable", false)):
			continue
		for c in GameData.get_item_occupied_cells(other_cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), bool(item.get("flipped", false))):
			var osx := int(roundf(float(c["gx"]) * 2.0))
			var osy := int(roundf(float(c["gy"]) * 2.0))
			for sdy in range(2):
				for sdx in range(2):
					solid_occupied["%d,%d" % [osx + sdx, osy + sdy]] = true

	var cells: Array = []
	var all_valid := true
	var is_cat_walkable := bool(cat.get("walkable", false))
	for c in rel_cells:
		var cx := origin_gx + float(c["dx"])
		var cy := origin_gy + float(c["dy"])
		var has_floor := cx >= 0.0 and cx + 1.0 <= float(w_cols) and cy >= 0.0 and cy + 1.0 <= float(h_rows)
		if has_floor:
			has_floor = (
				_is_tile_walkable(cx + 0.25, cy + 0.25)
				and _is_tile_walkable(cx + 0.75, cy + 0.25)
				and _is_tile_walkable(cx + 0.25, cy + 0.75)
				and _is_tile_walkable(cx + 0.75, cy + 0.75)
			)
		var blocked := false
		if not is_cat_walkable:
			var sx := int(roundf(cx * 2.0))
			var sy := int(roundf(cy * 2.0))
			for sdy in range(2):
				for sdx in range(2):
					if solid_occupied.has("%d,%d" % [sx + sdx, sy + sdy]):
						blocked = true
						break
				if blocked:
					break
		var valid := has_floor and not blocked and not (is_door and _door_wall(cat, cx, cy, flipped).is_empty())
		if not valid:
			all_valid = false
		cells.append({"gx": cx, "gy": cy, "valid": valid})

	return {
		"gx": origin_gx,
		"gy": origin_gy,
		"flipped": flipped,
		"layer": "floor",
		"parentSurfaceUid": "",
		"elevationPx": 0.0,
		"valid": all_valid,
		"hint": ("Bấm để đặt (%d ô), R để xoay" % cells.size()) if all_valid else ("Cửa cần gắn vào ô sát tường" if is_door else "Chồng lên đồ khác hoặc ra ngoài sàn"),
		"cells": cells,
	}


func _pick_item_at_local(local_x: float, local_y: float) -> Dictionary:
	var loose := {} # trúng khung ảnh nhưng trượt nét vẽ: vẫn nhận, để món mảnh như đèn bàn dễ bấm
	var sorted := _rendered_items.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["depth"]) > float(b["depth"])
	)
	for meta in sorted:
		var spr: Sprite2D = meta["sprite"]
		if spr == null or spr.texture == null:
			continue
		var sz := spr.texture.get_size()
		var min_x := spr.position.x + spr.offset.x * spr.scale.x
		var max_x := min_x + sz.x * spr.scale.x
		var min_y := spr.position.y + spr.offset.y * spr.scale.y
		var max_y := min_y + sz.y * spr.scale.y
		if local_x >= min_x and local_x <= max_x and local_y >= min_y and local_y <= max_y:
			var img := GameData.get_image(meta["path"])
			var u := clampi(int((local_x - min_x) / spr.scale.x), 0, img.get_width() - 1)
			var v := clampi(int((local_y - min_y) / spr.scale.y), 0, img.get_height() - 1)
			if img.get_pixel(img.get_width() - 1 - u if spr.flip_h else u, v).a > 0.1:
				return meta["item"]
			if loose.is_empty() and not bool(GameData.get_catalog_item(str(meta["item"].get("catalogId", ""))).get("wallDoor", false)):
				loose = meta["item"]
	return loose


func _floor_at(floor_map: Array, gx: int, gy: int) -> String:
	if gy < 0 or gy >= floor_map.size():
		return "."
	var row := str(floor_map[gy])
	return row[gx] if gx >= 0 and gx < row.length() else "."


## Ảnh sàn là bảng 4×4 ô do tools/build_floor.py tạo ra.
func _add_floor_sprite(parent: Node2D, sheet: String, at: Vector2i, cell: Vector2i) -> void:
	var spr := Sprite2D.new()
	spr.texture = GameData.get_texture("res://sprites/tiles/%s.png" % sheet)
	spr.region_enabled = true
	spr.region_filter_clip_enabled = true
	spr.region_rect = Rect2(Vector2(cell) * FLOOR_CELL, FLOOR_CELL)
	spr.position = GameData.grid_to_screen(float(at.x) + 0.5, float(at.y) + 0.5)
	spr.scale = Vector2.ONE * GameData.ITEM_SCALE
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(spr)


func _build_zones() -> void:
	var look := _look()
	for i in range(_zones.size()):
		var zone: Dictionary = _zones[i]
		var node := _ZoneDrawer.new()
		node.room = self
		node.zone = zone
		node.look = _look()
		node.palette = GameData.WALL_PALETTES.get(str(zone.get("theme", "cream")), GameData.WALL_PALETTES["cream"])
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.set_meta("depth", i * RANK - 1000.0)
		_sort_layer.add_child(node)
		var runs: Array = node.inner_runs()
		if bool(zone.get("glassFront", false)):
			runs.append_array(node.front_runs())
		for run in runs:
			var wall := _PartitionDrawer.new()
			wall.setup(run, node.palette, look)
			wall.set_meta("depth", i * RANK + (8500.0 if run["front"] else -999.0))
			wall.set_meta("quad", wall.quad())
			_sort_layer.add_child(wall)
		if str(zone["floor"]) != "." and not bool(zone.get("glassFront", false)) and not bool(zone.get("openFront", false)):
			var rail := _RailDrawer.new()
			rail.segments = node.rails(true)
			rail.look = _look()
			rail.set_meta("depth", i * RANK + 8500.0)
			_sort_layer.add_child(rail)


func _rebuild_static_and_furniture() -> void:
	var layout := GameStore.layout
	if layout.is_empty():
		return

	# Clean old backdrop children
	for child in _backdrop_layer.get_children():
		_backdrop_layer.remove_child(child)
		child.queue_free()

	# Clean old furniture & wall segments from _sort_layer (keep ghosts & avatars)
	for child in _sort_layer.get_children():
		if child == _local_ghost_sprite or child == _remote_ghost_container:
			continue
		if child.has_meta("is_avatar"):
			continue
		_sort_layer.remove_child(child)
		child.queue_free()
	_rendered_items.clear()
	_see_through.clear()
	_seat_views.clear()

	# Clean old glows
	for child in _glow_container.get_children():
		_glow_container.remove_child(child)
		child.queue_free()

	_index_layout()
	_far_library.visible = not _zones.is_empty()
	_far_library.look = _look()
	_far_library.queue_redraw()
	# phòng có `zones` tự vẽ tường và sàn theo từng khu
	var floor_map: Array = layout.get("floorMap", []) if _zones.is_empty() else []
	var h_rows := floor_map.size()
	var w_cols := 0
	for r in floor_map:
		w_cols = maxi(w_cols, str(r).length())
	_build_zones()

	var wall_theme := str(layout.get("wallTheme", "lofi_purple"))
	var palette: Dictionary = GameData.WALL_PALETTES.get(wall_theme, GameData.WALL_PALETTES["lofi_purple"])

	_backdrop_layer.floor_map = floor_map
	_backdrop_layer.palette = palette
	_backdrop_layer.has_custom_walls = layout.has("walls") and layout["walls"] is Array and _zones.is_empty()
	_backdrop_layer.custom_walls = (layout["walls"] as Array) if _backdrop_layer.has_custom_walls else []
	_backdrop_layer.grid_w = w_cols
	_backdrop_layer.grid_h = h_rows
	_backdrop_layer.queue_redraw()

	# Custom interior wall segments inside _sort_layer
	if _backdrop_layer.has_custom_walls:
		for w_key_val in layout["walls"]:
			var w_key := str(w_key_val)
			var parts := w_key.split(":")
			if parts.size() < 2:
				continue
			var coords := parts[1].split(",")
			if coords.size() < 2:
				continue
			var sx := int(coords[0])
			var sy := int(coords[1])
			var is_left := (parts[0] == "L")
			# Perimeter back walls (behind tile has no floor) are rendered in _backdrop_layer
			var is_perimeter_back := (is_left and not _is_tile_walkable(float(sx - 1), float(sy))) or ((not is_left) and not _is_tile_walkable(float(sx), float(sy - 1)))
			if is_perimeter_back:
				continue
			var p0 := GameData.grid_to_screen(float(sx), float(sy))
			var p1 := GameData.grid_to_screen(float(sx), float(sy + 1)) if is_left else GameData.grid_to_screen(float(sx + 1), float(sy))
			var wg := _WallSegmentDrawer.new()
			wg.p0 = p0
			wg.p1 = p1
			wg.is_left = is_left
			wg.palette = palette
			var up := Vector2(0, GameData.WALL_HEIGHT)
			wg.set_meta("quad", PackedVector2Array([p0, p1, p1 - up, p0 - up]))
			wg.set_meta("depth", (float(sx) + float(sy) + 0.5) * 100.0 - 15.0)
			_sort_layer.add_child(wg)

	# Floor Tile Sprites in _backdrop_layer
	var tiles_container := Node2D.new()
	tiles_container.name = "TilesContainer"
	_backdrop_layer.add_child(tiles_container)

	# gỗ và gạch trước, thảm trải lên trên
	for gy in range(h_rows):
		for gx in range(w_cols):
			var tile := _floor_at(floor_map, gx, gy)
			if tile != ".":
				_add_floor_sprite(tiles_container, "tiles" if tile == "B" else "wood", Vector2i(gx, gy), Vector2i(gx % 4, gy % 4))
	for gy in range(h_rows):
		for gx in range(w_cols):
			if _floor_at(floor_map, gx, gy) != "C":
				continue
			var mask := 0
			if _floor_at(floor_map, gx - 1, gy) != "C": mask |= 1
			if _floor_at(floor_map, gx, gy - 1) != "C": mask |= 2
			if _floor_at(floor_map, gx + 1, gy) != "C": mask |= 4
			if _floor_at(floor_map, gx, gy + 1) != "C": mask |= 8
			_add_floor_sprite(tiles_container, "rug", Vector2i(gx, gy), Vector2i(mask % 4, mask / 4))

	if GameStore.build_mode:
		var grid := _BuildGridDrawer.new()
		grid.grid_w = w_cols
		grid.grid_h = h_rows
		_backdrop_layer.add_child(grid)

	# Placed Items
	var items: Array = layout.get("items", [])
	for item_val in items:
		if not (item_val is Dictionary):
			continue
		var item: Dictionary = item_val
		if GameStore.build_mode and GameStore.moving_item_uid == str(item.get("uid", "")):
			continue

		var cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		if cat.is_empty():
			continue

		var alt_sprite := str(cat.get("altSprite", ""))
		var sprite_path := alt_sprite if (bool(item.get("toggled", false)) and not alt_sprite.is_empty()) else str(cat.get("sprite", ""))
		var flipped := bool(item.get("flipped", false))
		var layer := str(item.get("layer", "floor"))
		var elev := float(item.get("elevationPx", 0.0))
		var parent := {}
		if layer == "surface":
			for p_val in items:
				if p_val is Dictionary and str(p_val.get("uid", "")) == str(item.get("parentSurfaceUid", "")):
					parent = p_val
					break
			# phòng cũ lưu độ cao theo ảnh cũ, nên lấy lại từ món đang kê bên dưới
			elev = float(GameData.get_catalog_item(str(parent.get("catalogId", ""))).get("surfaceHeightPx", elev))
		var placement_pos := _compute_sprite_placement(cat, float(item.get("gx", 0.0)), float(item.get("gy", 0.0)), flipped, layer, elev)
		var ground := 0.0
		var rank := 0.0
		if not _zones.is_empty():
			var base: Dictionary = item if parent.is_empty() else parent
			var zi := _item_zone(cat if parent.is_empty() else GameData.get_catalog_item(str(parent.get("catalogId", ""))), base)
			if zi >= 0:
				ground = float(_zones[zi]["z"])
				rank = zi * RANK
			placement_pos["y"] = float(placement_pos["y"]) - ground
			placement_pos["depth"] = float(placement_pos["depth"]) + rank

		var tex := GameData.get_texture(sprite_path)
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		if tex != null:
			var tsz := tex.get_size()
			spr.offset = Vector2(-tsz.x * 0.5, -tsz.y)
		spr.position = Vector2(float(placement_pos["x"]), float(placement_pos["y"]))
		if sprite_path == alt_sprite and cat.has("altOffset"): # ảnh mở rộng hơn ảnh đóng: giữ thân món đồ đứng yên
			var alt_off: Dictionary = cat["altOffset"]
			spr.position += Vector2(-float(alt_off["x"]) if flipped else float(alt_off["x"]), float(alt_off["y"]))
		var sc := float(cat.get("scale", 1.0))
		spr.scale = Vector2(sc, sc)
		spr.flip_h = bool(placement_pos.get("flip", flipped))
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

		var z_base := float(placement_pos["depth"])
		if bool(cat.get("walkable", false)):
			z_base -= 40.0
		elif layer == "surface":
			var parent_depth := float(placement_pos["depth"])
			var p_cat := GameData.get_catalog_item(str(parent.get("catalogId", "")))
			if not p_cat.is_empty():
				var pm := GameData.get_footprint_screen_metrics(p_cat, float(parent.get("gx", 0.0)), float(parent.get("gy", 0.0)), bool(parent.get("flipped", false)))
				parent_depth = float(pm["depthScore"]) + rank
			# đồ cùng một bàn: món gần mắt hơn vẽ sau
			var nearer := float(item.get("gx", 0.0)) + float(item.get("gy", 0.0)) - float(parent.get("gx", 0.0)) - float(parent.get("gy", 0.0))
			z_base = parent_depth + 35.0 + elev * 0.1 + nearer

			var shadow := _EllipseDrawer.new()
			var surf_center := GameData.grid_to_screen(float(item.get("gx", 0.0)), float(item.get("gy", 0.0)))
			shadow.position = Vector2(float(placement_pos["x"]), surf_center.y - elev - ground)
			shadow.rx = 22.0
			shadow.ry = 9.0
			shadow.color = Color("#090512", 0.35)
			shadow.set_meta("depth", z_base - 0.5)
			_sort_layer.add_child(shadow)
		elif layer != "wall":
			z_base += 15.0

		spr.set_meta("depth", z_base)
		if layer != "surface" and not bool(cat.get("walkable", false)):
			spr.set_meta("item_path", sprite_path)
			spr.set_meta("item_uid", str(item.get("uid", "")))
		_sort_layer.add_child(spr)
		spr.set_meta("home", spr.position)
		var nodes: Array = [spr]
		if cat.has("frontSprite"):
			# lưng ghế và tay vịn gần: vẽ đè lên người ngồi, người ngồi nằm giữa hai lớp
			var front: Sprite2D = spr.duplicate()
			front.texture = GameData.get_texture(str(cat["frontSprite"]))
			front.set_meta("depth", z_base + 2.0)
			front.set_meta("item_path", str(cat["frontSprite"]))
			front.set_meta("item_uid", str(item.get("uid", "")))
			_sort_layer.add_child(front)
			nodes.append(front)
		_rendered_items.append({
			"uid": str(item.get("uid", "")),
			"sprite": spr,
			"nodes": nodes,
			"path": sprite_path,
			"item": item,
			"depth": z_base,
		})

		# Light emitter glow
		if cat.has("lightEmitter") and cat["lightEmitter"] is Dictionary:
			var le: Dictionary = cat["lightEmitter"]
			var cid := str(cat.get("id", ""))
			var is_light_active := bool(item.get("toggled", false)) if (cid == "heat_lamp" or cid == "fridge") else true
			if is_light_active:
				var glow := Sprite2D.new()
				var gtex := GameData.get_glow_texture(int(le.get("color", 0xffffff)))
				glow.texture = gtex
				glow.centered = true
				glow.position = Vector2(float(placement_pos["x"]), float(placement_pos["y"]) + float(le.get("offsetY", -40.0)))
				var radius := float(le.get("radius", 100.0))
				var gsize := radius * 2.0
				if gtex != null:
					var gsz := gtex.get_size()
					glow.scale = Vector2(gsize / gsz.x, gsize / gsz.y)
				glow.modulate.a = float(le.get("intensity", 0.5)) * 0.22
				glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				_glow_container.add_child(glow)


func _compute_layout_signature() -> String:
	var layout := GameStore.layout
	var toggled_parts: PackedStringArray = []
	for item in layout.get("items", []):
		if item is Dictionary:
			toggled_parts.append("%s:%s:%s:%s:%s" % [
				str(item.get("uid", "")),
				str(item.get("gx", 0)),
				str(item.get("gy", 0)),
				str(item.get("flipped", false)),
				str(item.get("toggled", false)),
			])
	return "%s|%s|%d|%s|%s|%s|%d|%s|%s" % [
		str(layout.get("roomCode", "")),
		str(layout.get("style", "")),
		hash(layout.get("zones")),
		str(layout.get("wallTheme", "")),
		JSON.stringify(layout.get("floorMap", [])),
		JSON.stringify(layout.get("walls", [])),
		(layout.get("items", []) as Array).size(),
		";".join(toggled_parts),
		GameStore.moving_item_uid,
	]


func _is_text_input_focused() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _input(event: InputEvent) -> void:
	if GameStore.current_screen != "game":
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_is_pointer_down_left = false
			_is_panning = false
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed:
			var key_str := OS.get_keycode_string(ke.keycode).to_lower()
			_pressed_keys.erase(key_str)


func _unhandled_input(event: InputEvent) -> void:
	if GameStore.current_screen != "game":
		return
	if GameStore.show_room_modal or GameStore.show_profile_modal or GameStore.show_audio_mixer or StudyStore.panel_open:
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if _is_text_input_focused():
			return
		var key_str := OS.get_keycode_string(ke.keycode).to_lower()
		if ke.pressed and not ke.echo:
			_pressed_keys[key_str] = true
			if key_str == "b":
				GameStore.toggle_build_mode()
			elif key_str == "g" and not GameStore.build_mode:
				GameStore.sit_on_floor()
			elif key_str == "r" and GameStore.build_mode:
				GameStore.toggle_place_flipped()
			elif (ke.keycode == KEY_DELETE or ke.keycode == KEY_BACKSPACE) and GameStore.build_mode and not GameStore.moving_item_uid.is_empty():
				GameStore.remove_item(GameStore.moving_item_uid)
			elif ke.keycode == KEY_ESCAPE and GameStore.build_mode:
				if not GameStore.moving_item_uid.is_empty():
					GameStore.start_moving_item("")
				elif not GameStore.selected_catalog_id.is_empty():
					GameStore.select_catalog_item("")
				else:
					GameStore.toggle_build_mode(0)
		elif not ke.pressed:
			_pressed_keys.erase(key_str)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_by_ratio(0.05)
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_by_ratio(-0.05)
				return

			SoundEngine.unlock_audio()
			var coords := _to_world_grid(mb.position)

			# Middle click, Alt+Left, Space+Left, or Right click -> pan camera
			if (
				mb.button_index == MOUSE_BUTTON_MIDDLE
				or mb.button_index == MOUSE_BUTTON_RIGHT
				or (mb.button_index == MOUSE_BUTTON_LEFT and (mb.alt_pressed or _pressed_keys.has("space")))
			):
				_is_panning = true
				_pan_start = mb.position - cam_pan
				return

			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			_is_pointer_down_left = true
			_handle_left_click(coords)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_panning:
			cam_pan = mm.position - _pan_start
			_cam_touched = true
			return
		var coords := _to_world_grid(mm.position)
		_hover_grid = {
			"gx": float(coords["gx"]),
			"gy": float(coords["gy"]),
			"localX": float(coords["localX"]),
			"localY": float(coords["localY"]),
		}
		_has_hover_grid = true
		_handle_pointer_move(coords)


func _handle_left_click(coords: Dictionary) -> void:
	var gx := float(coords["gx"])
	var gy := float(coords["gy"])
	var local_x := float(coords["localX"])
	var local_y := float(coords["localY"])

	if GameStore.build_mode:
		if not GameStore.active_floor_brush.is_empty():
			GameStore.paint_tile(int(floor(gx)), int(floor(gy)), GameStore.active_floor_brush)
			return

		if not GameStore.active_wall_brush.is_empty():
			var floor_map: Array = GameStore.layout.get("floorMap", [])
			var h_rows := floor_map.size()
			var w_cols := 0
			for r in floor_map:
				w_cols = maxi(w_cols, str(r).length())
			var tx := int(floor(gx))
			var ty := int(floor(gy))
			if tx >= 0 and tx < w_cols and ty >= 0 and ty < h_rows:
				var frac_x := gx - float(tx)
				var frac_y := gy - float(ty)
				var is_left := (frac_y < frac_x) if GameStore.place_flipped else (frac_x <= frac_y)
				var wall_key := "%s:%d,%d" % ["L" if is_left else "R", tx, ty]
				GameStore.toggle_wall_segment(wall_key, GameStore.active_wall_brush)
			return

		var active_cat_id := ""
		if not GameStore.moving_item_uid.is_empty():
			for item in GameStore.layout.get("items", []):
				if item is Dictionary and str(item.get("uid", "")) == GameStore.moving_item_uid:
					active_cat_id = str(item.get("catalogId", ""))
					break
		else:
			active_cat_id = GameStore.selected_catalog_id

		if not active_cat_id.is_empty():
			var target := _compute_placement_target(gx, gy, active_cat_id, GameStore.place_flipped, local_x, local_y)
			if not target.is_empty() and bool(target.get("valid", false)):
				var existing: Dictionary = {}
				if not GameStore.moving_item_uid.is_empty():
					for item in GameStore.layout.get("items", []):
						if item is Dictionary and str(item.get("uid", "")) == GameStore.moving_item_uid:
							existing = item
							break
				var next_uid := str(existing.get("uid", ""))
				if next_uid.is_empty():
					next_uid = "item_%d_%s" % [GameStore.now_ms(), str(randi() % 10000)]
				var next_item := {
					"uid": next_uid,
					"catalogId": active_cat_id,
					"gx": target["gx"],
					"gy": target["gy"],
					"rotation": int(existing.get("rotation", 0)),
					"flipped": bool(target["flipped"]),
					"layer": str(target["layer"]),
					"elevationPx": target["elevationPx"],
					"toggled": bool(existing.get("toggled", false)),
				}
				if not str(target.get("parentSurfaceUid", "")).is_empty():
					next_item["parentSurfaceUid"] = target["parentSurfaceUid"]
				GameStore.place_or_update_item(next_item)
			else:
				GameStore.show_toast("Chưa đặt được ở đây")
			return

		var hit := _pick_item_at_local(local_x, local_y)
		if not hit.is_empty():
			GameStore.start_moving_item(str(hit.get("uid", "")))
		else:
			_is_panning = true
			_pan_start = Vector2(float(coords["canvasX"]), float(coords["canvasY"])) - cam_pan
		return

	# Normal play mode click
	var hit := _pick_item_at_local(local_x, local_y)
	if not hit.is_empty():
		var cat := GameData.get_catalog_item(str(hit.get("catalogId", "")))
		var seat_slots: Array = cat.get("seatSlots", [])
		if seat_slots.size() > 0:
			var free_slot: Dictionary = seat_slots[0]
			var hit_uid := str(hit.get("uid", ""))
			for slot in seat_slots:
				var taken := false
				for p_val in GameStore.players.values():
					if p_val is Dictionary:
						if str(p_val.get("id", "")) != GameStore.my_player_id and str(p_val.get("seatedOnItemUid", "")) == hit_uid and str(p_val.get("seatSlotId", "")) == str(slot.get("id", "")):
							taken = true
							break
				if not taken:
					free_slot = slot
					break
			var hit_flipped := bool(hit.get("flipped", false))
			var metrics := GameData.get_footprint_screen_metrics(cat, float(hit.get("gx", 0.0)), float(hit.get("gy", 0.0)), hit_flipped)
			var off_gx := float(free_slot.get("offsetGy", 0.0)) if hit_flipped else float(free_slot.get("offsetGx", 0.0))
			var off_gy := float(free_slot.get("offsetGx", 0.0)) if hit_flipped else float(free_slot.get("offsetGy", 0.0))
			var seat_gx := float(metrics["centroidGx"]) + off_gx
			var seat_gy := float(metrics["centroidGy"]) + off_gy
			var seat_facing := str(free_slot.get("facing", "se"))
			if hit_flipped:
				seat_facing = GameData.mirror_facing_direction(seat_facing)
			var seat := [hit_uid, str(free_slot.get("id", "")), seat_gx, seat_gy, str(free_slot.get("activity", "focus_desk")), seat_facing]
			# phòng lớn thì đi bộ tới ghế, phòng nhỏ ngồi luôn
			if not _zones.is_empty():
				_stand_up_if_seated()
				if _walk_to(Vector2(seat_gx, seat_gy)):
					_seat_on_arrival = seat
					return
			_has_walk_target = false
			GameStore.seat_at_item.callv(seat)
			return

		if not str(cat.get("altSprite", "")).is_empty():
			GameStore.toggle_item_interaction(str(hit.get("uid", "")))
			return

	if not _is_tile_navigable(gx, gy):
		# bấm sát tường hoặc sát đồ: đứng vào chỗ vừa người gần nhất trong ô
		gx = clampf(gx, floorf(gx) + BODY_R + 0.02, floorf(gx) + 0.98 - BODY_R)
		gy = clampf(gy, floorf(gy) + BODY_R + 0.02, floorf(gy) + 0.98 - BODY_R)
	if _is_tile_navigable(gx, gy):
		_stand_up_if_seated()
		_walk_to(Vector2(gx, gy))


func _stand_up_if_seated() -> void:
	if not str(GameStore.local_player.get("seatedOnItemUid", "")).is_empty() or str(GameStore.local_player.get("activity", "idle")) == "sit_floor":
		GameStore.stand_up()


func _handle_pointer_move(coords: Dictionary) -> void:
	var gx := float(coords["gx"])
	var gy := float(coords["gy"])
	var local_x := float(coords["localX"])
	var local_y := float(coords["localY"])

	if GameStore.build_mode:
		if _is_pointer_down_left and not GameStore.active_floor_brush.is_empty():
			GameStore.paint_tile(int(floor(gx)), int(floor(gy)), GameStore.active_floor_brush)

		var active_cat_id := ""
		if not GameStore.moving_item_uid.is_empty():
			for item in GameStore.layout.get("items", []):
				if item is Dictionary and str(item.get("uid", "")) == GameStore.moving_item_uid:
					active_cat_id = str(item.get("catalogId", ""))
					break
		else:
			active_cat_id = GameStore.selected_catalog_id

		if not active_cat_id.is_empty():
			_hovered_existing_item_uid = ""
			var target := _compute_placement_target(gx, gy, active_cat_id, GameStore.place_flipped, local_x, local_y)
			_set_hover_hint(str(target.get("hint", "")))
			var now_ticks := Time.get_ticks_msec()
			if not target.is_empty() and now_ticks - _last_preview_emit_ms > 85:
				_last_preview_emit_ms = now_ticks
				GameStore.emit_preview({
					"catalogId": active_cat_id,
					"gx": target["gx"],
					"gy": target["gy"],
					"flipped": target["flipped"],
					"elevationPx": target["elevationPx"],
					"layer": target["layer"],
				})
		else:
			var hit := _pick_item_at_local(local_x, local_y)
			_hovered_existing_item_uid = str(hit.get("uid", "")) if not hit.is_empty() else ""
			if not hit.is_empty():
				var cat := GameData.get_catalog_item(str(hit.get("catalogId", "")))
				_set_hover_hint("Bấm để di chuyển hoặc xóa: %s" % str(cat.get("name", "")))
			else:
				if not GameStore.active_floor_brush.is_empty():
					_set_hover_hint("Bấm hoặc kéo để lát sàn")
				else:
					_set_hover_hint("")
	else:
		_hovered_existing_item_uid = ""
		var hit := _pick_item_at_local(local_x, local_y)
		if not hit.is_empty():
			var cat := GameData.get_catalog_item(str(hit.get("catalogId", "")))
			var seats: Array = cat.get("seatSlots", [])
			if seats.size() > 0:
				_set_hover_hint("Bấm để ngồi: %s" % str(cat.get("name", "")))
			elif not str(cat.get("altSprite", "")).is_empty():
				_set_hover_hint("Bấm để bật hoặc mở: %s" % str(cat.get("name", "")))
			else:
				_set_hover_hint("")
		else:
			_set_hover_hint("")


func _process(delta: float) -> void:
	if GameStore.current_screen != "game":
		return
	var dt := minf(delta, 0.05)
	var now_ticks := Time.get_ticks_msec()
	var now_unix_ms := GameStore.now_ms()

	_refit_if_needed()
	_update_camera_transform()

	var sig := _compute_layout_signature()
	if sig != _last_layout_sig or GameStore.build_mode != _last_build_mode:
		_last_layout_sig = sig
		_last_build_mode = GameStore.build_mode
		_rebuild_static_and_furniture()

	_process_local_movement(dt)
	_follow_player(dt)
	_update_hover_cursor_and_ghost()
	_update_remote_ghosts()
	_update_avatars(dt, now_ticks, now_unix_ms)
	_update_see_through(dt)
	_sort_layer_children()
	_update_atmosphere_and_rain(dt)


func _process_local_movement(dt: float) -> void:
	if _is_text_input_focused() or GameStore.show_room_modal or GameStore.show_profile_modal or GameStore.show_audio_mixer or StudyStore.panel_open:
		return

	var dx := 0.0
	var dy := 0.0
	if _pressed_keys.has("w") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dy -= 1.0
	if _pressed_keys.has("s") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dy += 1.0
	if _pressed_keys.has("a") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dx -= 1.0
	if _pressed_keys.has("d") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dx += 1.0

	var is_running := Input.is_key_pressed(KEY_SHIFT)
	var speed := 3.8 if is_running else 2.3
	var cur := GameStore.local_player

	if dx != 0.0 or dy != 0.0:
		_has_walk_target = false
		_stand_up_if_seated()

		var length := sqrt(dx * dx + dy * dy)
		var ndx := dx / length
		var ndy := dy / length
		var d_gx := ndx * 0.5 + ndy
		var d_gy := ndy - ndx * 0.5
		var g_len := sqrt(d_gx * d_gx + d_gy * d_gy)
		if g_len == 0.0:
			g_len = 1.0

		var cur_gx := float(cur.get("gx", 4.5))
		var cur_gy := float(cur.get("gy", 5.5))
		var next_gx := cur_gx + (d_gx / g_len) * speed * dt
		var next_gy := cur_gy + (d_gy / g_len) * speed * dt

		var facing := "se"
		if ndy < 0.0:
			facing = "nw" if ndx <= 0.0 else "ne"
		else:
			facing = "sw" if ndx < 0.0 else "se"

		var next_nav := _can_step(cur_gx, cur_gy, next_gx, next_gy)
		var final_gx := cur_gx
		var final_gy := cur_gy
		if next_nav:
			final_gx = next_gx
			final_gy = next_gy
		else:
			# Furniture & wall sliding
			if _can_step(cur_gx, cur_gy, next_gx, cur_gy):
				final_gx = next_gx
			elif _can_step(cur_gx, cur_gy, cur_gx, next_gy):
				final_gy = next_gy

		var moved := (final_gx != cur_gx or final_gy != cur_gy)
		GameStore.move_local_player({
			"gx": final_gx,
			"gy": final_gy,
			"facing": facing,
			"isMoving": moved,
			"isRunning": is_running and moved,
		})

	elif _has_walk_target:
		var cur_gx := float(cur.get("gx", 4.5))
		var cur_gy := float(cur.get("gy", 5.5))
		var dg_x := _walk_target.x - cur_gx
		var dg_y := _walk_target.y - cur_gy
		var dist := sqrt(dg_x * dg_x + dg_y * dg_y)
		if dist < 0.08 and not _path.is_empty():
			_walk_target = _path.pop_front()
		elif dist < 0.08 and not _seat_on_arrival.is_empty():
			_has_walk_target = false
			GameStore.seat_at_item.callv(_seat_on_arrival)
		elif dist < 0.08:
			_has_walk_target = false
			GameStore.move_local_player({
				"gx": cur_gx,
				"gy": cur_gy,
				"facing": str(cur.get("facing", "se")),
				"isMoving": false,
				"isRunning": false,
			})
		else:
			var hurry := _path.size() > 2 or dist > 7.0 # đường xa thì chạy
			var step := minf(dist, (3.8 if hurry else speed) * dt)
			var step_gx := cur_gx + (dg_x / dist) * step
			var step_gy := cur_gy + (dg_y / dist) * step
			var screen_delta := GameData.grid_to_screen(dg_x, dg_y)
			var facing := "se"
			if screen_delta.y < 0.0:
				facing = "nw" if screen_delta.x <= 0.0 else "ne"
			else:
				facing = "sw" if screen_delta.x < 0.0 else "se"

			if _can_step(cur_gx, cur_gy, step_gx, step_gy):
				GameStore.move_local_player({
					"gx": step_gx,
					"gy": step_gy,
					"facing": facing,
					"isMoving": true,
					"isRunning": hurry,
				})
			else:
				_has_walk_target = false
				GameStore.move_local_player({
					"gx": cur_gx,
					"gy": cur_gy,
					"facing": facing,
					"isMoving": false,
					"isRunning": false,
				})
	elif bool(cur.get("isMoving", false)):
		GameStore.move_local_player({
			"gx": float(cur.get("gx", 4.5)),
			"gy": float(cur.get("gy", 5.5)),
			"facing": str(cur.get("facing", "se")),
			"isMoving": false,
			"isRunning": false,
		})


func _update_hover_cursor_and_ghost() -> void:
	var layout := GameStore.layout
	var floor_map: Array = layout.get("floorMap", [])
	var h_rows := floor_map.size()
	var w_cols := 0
	for r in floor_map:
		w_cols = maxi(w_cols, str(r).length())

	_hover_cursor.clear_state()
	_hover_cursor.grid_w = w_cols
	_hover_cursor.grid_h = h_rows
	_hover_cursor.has_custom_walls = layout.has("walls") and layout["walls"] is Array
	_hover_cursor.custom_walls = (layout["walls"] as Array) if _hover_cursor.has_custom_walls else []
	_hover_cursor.show_brush_wireframe = GameStore.build_mode and (not GameStore.active_floor_brush.is_empty() or not GameStore.active_wall_brush.is_empty())

	if GameStore.build_mode and _has_hover_grid:
		var gx := float(_hover_grid["gx"])
		var gy := float(_hover_grid["gy"])
		var local_x := float(_hover_grid["localX"])
		var local_y := float(_hover_grid["localY"])

		var active_cat_id := ""
		if not GameStore.moving_item_uid.is_empty():
			for item in layout.get("items", []):
				if item is Dictionary and str(item.get("uid", "")) == GameStore.moving_item_uid:
					active_cat_id = str(item.get("catalogId", ""))
					break
		else:
			active_cat_id = GameStore.selected_catalog_id

		if not GameStore.active_floor_brush.is_empty():
			var tx := int(floor(gx))
			var ty := int(floor(gy))
			if tx >= 0 and tx < w_cols and ty >= 0 and ty < h_rows:
				_hover_cursor.floor_brush_cell = Vector2i(tx, ty)
				_hover_cursor.has_floor_brush = true
				_hover_cursor.floor_brush_erase = (GameStore.active_floor_brush == ".")
			_local_ghost_sprite.visible = false
		elif not GameStore.active_wall_brush.is_empty():
			var tx := int(floor(gx))
			var ty := int(floor(gy))
			if tx >= 0 and tx < w_cols and ty >= 0 and ty < h_rows:
				var frac_x := gx - float(tx)
				var frac_y := gy - float(ty)
				var is_left := (frac_y < frac_x) if GameStore.place_flipped else (frac_x <= frac_y)
				_hover_cursor.has_wall_brush = true
				_hover_cursor.wall_brush_cell = Vector2i(tx, ty)
				_hover_cursor.wall_brush_left = is_left
				_hover_cursor.wall_brush_remove = (GameStore.active_wall_brush == "remove")
			_local_ghost_sprite.visible = false
		elif not active_cat_id.is_empty():
			var target := _compute_placement_target(gx, gy, active_cat_id, GameStore.place_flipped, local_x, local_y)
			var cat := GameData.get_catalog_item(active_cat_id)
			if not target.is_empty() and not cat.is_empty():
				var pos := _compute_sprite_placement(cat, float(target["gx"]), float(target["gy"]), bool(target["flipped"]), str(target["layer"]), float(target["elevationPx"]))
				var tex := GameData.get_texture(str(cat.get("sprite", "")))
				_local_ghost_sprite.texture = tex
				if tex != null:
					var tsz := tex.get_size()
					_local_ghost_sprite.offset = Vector2(-tsz.x * 0.5, -tsz.y)
				_local_ghost_sprite.position = Vector2(float(pos["x"]), float(pos["y"]))
				var sc := float(cat.get("scale", 1.0))
				_local_ghost_sprite.scale = Vector2(sc, sc)
				_local_ghost_sprite.flip_h = bool(pos.get("flip", target["flipped"]))
				var tint := Color("#86efac")
				if not bool(target["valid"]):
					tint = Color("#f87171")
				elif str(target["layer"]) == "surface":
					tint = Color("#7dd3fc")
				tint.a = 0.72
				_local_ghost_sprite.modulate = tint
				_local_ghost_sprite.set_meta("depth", float(pos["depth"]) + 80.0)
				_local_ghost_sprite.visible = true

				_hover_cursor.placement_target = target
				_hover_cursor.placement_cat = cat
				_hover_cursor.has_placement_target = true
		else:
			_local_ghost_sprite.visible = false
			if not _hovered_existing_item_uid.is_empty():
				for item in layout.get("items", []):
					if item is Dictionary and str(item.get("uid", "")) == _hovered_existing_item_uid:
						var hcat := GameData.get_catalog_item(str(item.get("catalogId", "")))
						if not hcat.is_empty():
							_hover_cursor.has_hovered_existing = true
							_hover_cursor.hovered_item = item
							_hover_cursor.hovered_cat = hcat
						break
	else:
		_local_ghost_sprite.visible = false

	_hover_cursor.queue_redraw()


func _update_remote_ghosts() -> void:
	for child in _remote_ghost_container.get_children():
		_remote_ghost_container.remove_child(child)
		child.queue_free()

	for preview_val in GameStore.ghost_previews.values():
		if not (preview_val is Dictionary):
			continue
		var preview: Dictionary = preview_val
		if str(preview.get("playerId", "")) == GameStore.my_player_id:
			continue
		var cat := GameData.get_catalog_item(str(preview.get("catalogId", "")))
		if cat.is_empty():
			continue
		var flipped := bool(preview.get("flipped", false))
		var layer := str(preview.get("layer", "floor"))
		var elev := float(preview.get("elevationPx", 0.0))
		var pos := _compute_sprite_placement(cat, float(preview.get("gx", 0.0)), float(preview.get("gy", 0.0)), flipped, layer, elev)
		var gspr := Sprite2D.new()
		var tex := GameData.get_texture(str(cat.get("sprite", "")))
		gspr.texture = tex
		gspr.centered = false
		if tex != null:
			var tsz := tex.get_size()
			gspr.offset = Vector2(-tsz.x * 0.5, -tsz.y)
		gspr.position = Vector2(float(pos["x"]), float(pos["y"]))
		var sc := float(cat.get("scale", 1.0))
		gspr.scale = Vector2(sc, sc)
		gspr.flip_h = bool(pos.get("flip", flipped))
		gspr.modulate = Color("#e8a856", 0.48)
		gspr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_remote_ghost_container.add_child(gspr)
		_remote_ghost_container.set_meta("depth", float(pos["depth"]) + 75.0)


func _seat_lift(item_uid: String, slot_id: String) -> float:
	for entry in _rendered_items:
		if entry["uid"] == item_uid:
			for slot in GameData.get_catalog_item(str(entry["item"].get("catalogId", ""))).get("seatSlots", []):
				if str(slot.get("id", "")) == slot_id:
					return float(slot.get("liftPx", 8.0))
	return 8.0


func _update_avatars(dt: float, now_ticks: int, now_unix_ms: int) -> void:
	var all_players := GameStore.players
	for id in _avatar_visuals.keys():
		if not all_players.has(id):
			var v: Dictionary = _avatar_visuals[id]
			var c: Node2D = v["container"]
			if c.get_parent() != null:
				c.get_parent().remove_child(c)
			c.queue_free()
			(v["arms"] as Node).queue_free()
			(v["device"] as Node).queue_free()
			_avatar_visuals.erase(id)

	var ui_draw_list: Array = []
	var pulled: Dictionary = {}
	var my_desk := ""

	for player_val in all_players.values():
		if not (player_val is Dictionary):
			continue
		var player: Dictionary = player_val
		var pid := str(player.get("id", ""))
		if pid.is_empty():
			continue

		if not _avatar_visuals.has(pid):
			var container := Node2D.new()
			container.set_meta("is_avatar", true)

			var shadow := _AvatarShadowDrawer.new()
			var focus_ring := _FocusRingDrawer.new()
			focus_ring.visible = false

			var spr := Sprite2D.new()
			spr.centered = false
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

			container.add_child(shadow)
			container.add_child(focus_ring)
			var book := Sprite2D.new() # nằm sau người, hai bàn tay vẽ đè lên
			book.texture = GameData.get_texture("res://sprites/character/held_book.png")
			book.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			book.scale = Vector2(GameData.ITEM_SCALE, GameData.ITEM_SCALE)
			container.add_child(book)
			var arms_spr := Sprite2D.new()
			arms_spr.centered = false
			arms_spr.region_enabled = true
			arms_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			arms_spr.visible = false
			arms_spr.set_meta("is_avatar", true) # để không bị xóa khi dựng lại phòng
			_sort_layer.add_child(arms_spr)
			var device := _DeskDevice.new()
			device.visible = false
			device.set_meta("is_avatar", true)
			_sort_layer.add_child(device)
			container.add_child(spr)
			_sort_layer.add_child(container)

			_avatar_visuals[pid] = {
				"container": container,
				"sprite": spr,
				"book": book,
				"arms": arms_spr,
				"device": device,
				"shadow": shadow,
				"focus_ring": focus_ring,
				"gx": float(player.get("gx", 4.5)),
				"gy": float(player.get("gy", 5.5)),
				"walk_phase": 0.0,
				"walking": false,
			}

		var vis: Dictionary = _avatar_visuals[pid]
		var lerp_rate := 1.0 if pid == GameStore.my_player_id else minf(1.0, dt * 14.0)
		var target_gx := float(player.get("gx", 4.5))
		var target_gy := float(player.get("gy", 5.5))
		vis["gx"] = float(vis["gx"]) + (target_gx - float(vis["gx"])) * lerp_rate
		vis["gy"] = float(vis["gy"]) + (target_gy - float(vis["gy"])) * lerp_rate

		var screen_pos := GameData.grid_to_screen(float(vis["gx"]), float(vis["gy"])) - Vector2(0, _height_at(float(vis["gx"]), float(vis["gy"])))
		var activity := str(player.get("activity", "idle"))
		var seat_offset_y := 0.0
		if not str(player.get("seatedOnItemUid", "")).is_empty():
			seat_offset_y = -_seat_lift(str(player["seatedOnItemUid"]), str(player.get("seatSlotId", "")))
		elif activity == "sit_floor":
			seat_offset_y = 2.0

		# ngồi vào bàn thì ghế và người trượt vào tới khi tay chạm bàn phím, hoặc sách tựa lên bàn;
		# chỉ là hình vẽ, ô ngồi không đổi
		var seat := _seat_view(player, str(player.get("deskItem", "laptop")))
		var device: _DeskDevice = vis["device"]
		var no_room: bool = seat.has("device") and not (device.at == seat["device"]) and _device_blocked(pid, seat["device"])
		if no_room:
			seat = _seat_view(player, "book")
		_show_device(device, seat, player, dt)
		if pid == GameStore.my_player_id:
			my_desk = "full" if no_room else str(seat["desk"])
		var ahead: Vector2 = AHEAD.get(str(player.get("facing", "se")), Vector2(1, 0))
		if float(seat["pull"]) > 0.0:
			var pull_uid := str(player["seatedOnItemUid"])
			var step := ahead * float(seat["pull"])
			pulled[pull_uid] = GameData.grid_to_screen(step.x, step.y)
			screen_pos += _chair_pull.get(pull_uid, Vector2.ZERO)
		var back := ahead * float(seat["back"])
		screen_pos -= GameData.grid_to_screen(back.x, back.y)
		var container: Node2D = vis["container"]
		container.position = Vector2(screen_pos.x, screen_pos.y + seat_offset_y)
		var depth := (float(vis["gx"]) + float(vis["gy"])) * 100.0 + 26.0
		if not _zones.is_empty():
			depth += maxi(0, _avatar_zone(float(vis["gx"]), float(vis["gy"]))) * RANK
		# người ngồi nằm giữa món đồ và lớp frontSprite của nó
		var seat_uid := str(player.get("seatedOnItemUid", ""))
		if not seat_uid.is_empty():
			for entry in _rendered_items:
				if entry["uid"] == seat_uid:
					depth = float(entry["depth"]) + 1.0
		container.set_meta("depth", depth)

		var is_moving := bool(player.get("isMoving", false))
		var is_running := bool(player.get("isRunning", false))
		if is_moving:
			if not bool(vis["walking"]):
				vis["walk_phase"] = 1.0 # bắt đầu từ khung gần dáng đứng nhất
			var before := int(vis["walk_phase"]) / 4
			vis["walk_phase"] = float(vis["walk_phase"]) + dt * (21.0 if is_running else 15.0)
			if pid == GameStore.my_player_id and int(vis["walk_phase"]) / 4 != before: # cứ 4 khung một chân chạm đất
				SoundEngine.play_sfx("step")
		else:
			vis["walk_phase"] = float(vis["walk_phase"]) + dt
		vis["walking"] = is_moving

		var phase := float(vis["walk_phase"])
		var resolved := GameData.resolve_character_frame(str(player.get("facing", "se")), activity, is_moving, int(phase), bool(seat["typing"]))
		var frame := str(resolved["frame"])
		var breath := 0
		if not is_moving:
			var own := phase + float(absi(pid.hash()) % 64) * 0.37 # mỗi người một nhịp, không gõ và thở đều răm rắp
			breath = roundi(1.0 - cos(own * 1.9))
			# gõ một tràng rồi ngừng tay nghĩ; từng bàn tay nhấc lên, người không co giãn theo
			if frame.begins_with("sit_typing") and not resolved.has("book") and device.out >= 1.0 and fmod(own, 5.2) < 3.7:
				frame += ["_1", "", "_2", "", "_1", "_2", "", "_2"][int(own * 9.0) % 8]
		var spr: Sprite2D = vis["sprite"]
		var tex := AvatarRenderer.get_texture(AvatarRenderer.config_of(player), frame, breath)
		spr.texture = tex
		if tex != null:
			var tsz := tex.get_size()
			spr.offset = Vector2(-tsz.x * 0.5, -tsz.y * 0.938)
		spr.flip_h = bool(resolved["flipX"])
		var book: Sprite2D = vis["book"]
		book.visible = resolved.has("book")
		book.flip_h = spr.flip_h
		book.position = Vector2(HELD_BOOK.x * (-1.0 if spr.flip_h else 1.0), HELD_BOOK.y)

		spr.scale = Vector2(0.48, 0.48) # nhún, thở, gõ phím đều nằm trong khung hình

		# người ngồi phía xa nằm sau bàn, nhưng hai tay và sách phải ở trên mặt bàn (dưới đồ đặt trên bàn)
		var arms: Sprite2D = vis["arms"]
		arms.visible = float(seat["table_depth"]) > depth and (frame.begins_with("sit_typing_se") or frame == "sit_read_se")
		if arms.visible:
			arms.texture = tex
			arms.region_rect = ARMS
			arms.flip_h = spr.flip_h
			arms.scale = spr.scale
			arms.position = container.position
			arms.offset = Vector2((ARMS.position.x - tex.get_width() * 0.5) if not spr.flip_h else (tex.get_width() * 0.5 - ARMS.end.x), spr.offset.y)
			arms.set_meta("depth", float(seat["table_depth"]) + 20.0)

		var focus_ring: Node2D = vis["focus_ring"]
		focus_ring.visible = activity == "focus_desk" and seat_uid.is_empty()
		(vis["shadow"] as Node2D).visible = seat_uid.is_empty()
		if focus_ring.visible:
			var pulse := 1.0 + sin(float(now_ticks) / 300.0) * 0.08
			focus_ring.scale = Vector2(pulse, pulse)

		ui_draw_list.append({
			"pos": Vector2(screen_pos.x, screen_pos.y + seat_offset_y - 118.0),
			"player": player,
			"now_ms": now_unix_ms,
		})

	if my_desk != desk_state:
		desk_state = my_desk
		desk_changed.emit(desk_state)

	for uid in pulled:
		if not _chair_pull.has(uid):
			_chair_pull[uid] = Vector2.ZERO
	for uid in _chair_pull.keys():
		_chair_pull[uid] = (_chair_pull[uid] as Vector2).lerp(pulled.get(uid, Vector2.ZERO), minf(1.0, dt * 9.0))
		if not pulled.has(uid) and (_chair_pull[uid] as Vector2).length() < 0.3:
			_chair_pull[uid] = Vector2.ZERO
		for entry in _rendered_items:
			if entry["uid"] == uid:
				for node in entry["nodes"]:
					node.position = (node.get_meta("home") as Vector2) + _chair_pull[uid]
		if not pulled.has(uid) and _chair_pull[uid] == Vector2.ZERO:
			_chair_pull.erase(uid)

	# phòng thu nhỏ thì thẻ tên vẫn giữ cỡ đọc được
	var px_scale := cam_zoom * float(get_window().size.y) / get_viewport_rect().size.y
	var tag_scale := maxf(1.0, 1.0 / px_scale)
	_avatar_ui_layer.scale = Vector2.ONE * tag_scale
	for entry in ui_draw_list:
		entry["pos"] = ((entry["pos"] as Vector2) - Vector2(0, 10.0 * (tag_scale - 1.0))) / tag_scale # lớn lên phía trên, không che mặt
	_avatar_ui_layer.items = ui_draw_list
	_avatar_ui_layer.queue_redraw()


## Cách vẽ người đang ngồi, tính một lần cho mỗi ghế rồi nhớ tới lần dựng lại phòng:
## `back`: hông lùi vào lòng ghế mấy ô; `pull`: ghế trượt về phía bàn mấy ô; `table_depth`: độ sâu của bàn trước mặt;
## `typing`: trước mặt có máy quay về phía mình không (`typing` trong CATALOG_ITEMS là hướng nhìn của người dùng
## máy đó khi chưa lật, "any" là hướng nào cũng được); `desk`: xem desk_state.
## Bàn không có sẵn máy thì `thing` (khóa của DESK_THINGS) quyết định: `device` là chỗ đặt máy tự mang, `sprite` là ảnh của nó.
func _seat_view(player: Dictionary, thing: String) -> Dictionary:
	var uid := str(player.get("seatedOnItemUid", ""))
	if uid.is_empty():
		return NO_SEAT
	var facing := str(player.get("facing", "se"))
	var key := "%s:%s:%s:%s" % [uid, player.get("seatSlotId", ""), facing, thing]
	if _seat_views.has(key):
		return _seat_views[key]
	var view := NO_SEAT.duplicate()
	_seat_views[key] = view
	for entry in _rendered_items:
		if entry["uid"] == uid:
			for slot in GameData.get_catalog_item(str(entry["item"].get("catalogId", ""))).get("seatSlots", []):
				if str(slot["id"]) == str(player.get("seatSlotId", "")):
					view["back"] = float(slot.get("back", 0.0))
	if str(player.get("activity", "")) != "focus_desk":
		return view
	var ahead: Vector2 = AHEAD.get(facing, Vector2(1, 0))
	var seat := Vector2(float(player.get("gx", 0.0)), float(player.get("gy", 0.0)))
	var device := INF
	var edge := INF
	for entry in _rendered_items:
		var item: Dictionary = entry["item"]
		var cat := GameData.get_catalog_item(str(item.get("catalogId", "")))
		var on_floor := str(item.get("layer", "floor")) == "floor"
		var user := str(cat.get("typing", ""))
		if bool(item.get("flipped", false)):
			user = GameData.mirror_facing_direction(user)
		var for_me := user == "any" or (user == facing and not user.is_empty())
		var is_table := on_floor and (cat.has("topInset") or float(cat.get("surfaceHeightPx", 0.0)) == GameData.TABLE_PX)
		if not for_me and not is_table:
			continue
		var spots: Array = [Vector2(float(item["gx"]), float(item["gy"]))]
		if on_floor:
			spots = GameData.get_item_occupied_cells(cat, float(item["gx"]), float(item["gy"]), bool(item.get("flipped", false))).map(func(c): return Vector2(float(c["gx"]) + 0.5, float(c["gy"]) + 0.5))
		for spot in spots:
			var d: Vector2 = spot - seat
			var far := d.dot(ahead)
			if far < 0.2 or far > 1.5 or absf(d.cross(ahead)) > 0.6:
				continue
			if for_me:
				device = minf(device, far)
			if is_table and far - 0.5 + float(cat.get("topInset", TOP_INSET)) < edge:
				edge = far - 0.5 + float(cat.get("topInset", TOP_INSET))
				view["table_depth"] = float(entry["depth"])
				view["table_sum"] = float(item["gx"]) + float(item["gy"])
	if device < INF:
		view["desk"] = "fixed"
		if thing == "book":
			device = INF
	elif edge < INF:
		view["desk"] = "own"
		var art: Dictionary = GameData.DESK_THINGS.get(thing, GameData.DESK_THINGS["laptop"])
		if art.has("sprite"):
			var far_side := facing in ["se", "sw"]
			device = edge + float(OWN_DEVICE[far_side])
			view["device"] = seat + ahead * device
			view["sprite"] = art["back" if far_side else "sprite"]
	view["typing"] = device < INF
	var body := minf(device - HANDS_AT, edge - BODY_TO_TABLE * 0.25) if device < INF else edge - BODY_TO_TABLE
	if body < INF:
		view["pull"] = clampf(body + float(view["back"]), 0.0, 0.8)
	return view


func _device_blocked(pid: String, at: Vector2) -> bool:
	for id in _avatar_visuals:
		var other: _DeskDevice = _avatar_visuals[id]["device"]
		if id != pid and other.at is Vector2 and (other.at as Vector2).distance_to(at) < DEVICE_GAP:
			return true
	return false


## Máy tự mang: ngồi yên một lát mới lấy ra đặt lên bàn, đứng dậy thì cất. Đổi món thì lấy món mới ra.
func _show_device(device: _DeskDevice, seat: Dictionary, player: Dictionary, dt: float) -> void:
	if not seat.has("device"):
		device.at = null
		device.out = 1.0 # máy có sẵn trên bàn thì gõ ngay
		device.visible = false
		return
	var at: Vector2 = seat["device"]
	if device.at != at or device.path != str(seat["sprite"]):
		device.out = -TAKE_OUT_SEC * 4.0 if device.at != at else 0.0
		device.at = at
		device.put(str(seat["sprite"]), str(player.get("facing", "se")) in ["sw", "ne"])
	device.out = minf(1.0, device.out + dt * 4.0)
	var pos := _compute_sprite_placement({"sprite": device.path, "scale": GameData.ITEM_SCALE}, at.x, at.y, false, "surface", GameData.TABLE_PX)
	var shown := clampf(device.out, 0.0, 1.0)
	device.visible = shown > 0.0
	device.modulate.a = shown
	device.position = Vector2(float(pos["x"]), float(pos["y"]) - _height_at(float(player.get("gx", 0.0)), float(player.get("gy", 0.0))) - 10.0 * (1.0 - shown) * (1.0 - shown))
	device.set_meta("depth", float(seat["table_depth"]) + 24.0 + at.x + at.y - float(seat["table_sum"])) # như đồ đặt trên bàn


# ===================================================================
# NHÌN XUYÊN
# ===================================================================

## Tường hay đồ cao đứng trước nhân vật của mình thì mờ dần đúng quanh người, đi khỏi thì hiện lại.
func _update_see_through(dt: float) -> void:
	var vis: Dictionary = _avatar_visuals.get(GameStore.my_player_id, {})
	var hiding: Array = []
	var center := Vector2.ZERO
	if not vis.is_empty() and not GameStore.build_mode:
		var body: Node2D = vis["container"]
		center = body.position - Vector2(0, 50)
		hiding = _nodes_hiding(center, float(body.get_meta("depth")), str(GameStore.local_player.get("seatedOnItemUid", "")))
	for node in hiding:
		if not _see_through.has(node):
			if _see_shader == null:
				_see_shader = Shader.new()
				_see_shader.code = SEE_THROUGH
			var mat := ShaderMaterial.new()
			mat.shader = _see_shader
			node.material = mat
			_see_through[node] = 0.0
	for node in _see_through.keys():
		var power := move_toward(float(_see_through[node]), 1.0 if node in hiding else 0.0, dt * 4.0)
		_see_through[node] = power
		if power <= 0.0:
			node.material = null
			_see_through.erase(node)
			continue
		var mat: ShaderMaterial = node.material
		mat.set_shader_parameter("power", smoothstep(0.0, 1.0, power))
		if not vis.is_empty():
			mat.set_shader_parameter("center", _sort_layer.get_global_transform() * center)
			mat.set_shader_parameter("radius", SEE_RADIUS * _sort_layer.get_global_transform().get_scale())


func _nodes_hiding(center: Vector2, depth: float, seat_uid: String) -> Array:
	var out: Array = []
	for node in _sort_layer.get_children():
		if float(node.get_meta("depth", 0.0)) <= depth:
			continue
		if node.has_meta("quad"):
			for k in range(9): # tâm và tám điểm quanh người: kịp mờ trước khi mặt bị che
				var p := center + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 8.0) * Vector2(30, 48))
				if Geometry2D.is_point_in_polygon(p, node.get_meta("quad")):
					out.append(node)
					break
		elif node.has_meta("item_path") and node.get_meta("item_uid") != seat_uid:
			var spr := node as Sprite2D
			var img := GameData.get_image(node.get_meta("item_path"))
			if img == null:
				continue
			var box := Rect2(spr.position + spr.offset * spr.scale, Vector2(img.get_size()) * spr.scale)
			var covered := 0
			for x in [-14.0, 0.0, 14.0]:
				for y in [-34.0, -14.0, 10.0]: # tóc, mặt, ngực; che mỗi chân thì thôi
					var p: Vector2 = center + Vector2(x, y)
					if box.has_point(p):
						var px := Vector2i((p - box.position) / spr.scale)
						if spr.flip_h:
							px.x = img.get_width() - 1 - px.x
						if img.get_pixelv(px.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).a > 0.1:
							covered += 1
			if covered >= 3:
				out.append(node)
	return out


func _sort_layer_children() -> void:
	var children := _sort_layer.get_children()
	if children.size() <= 1:
		return
	children.sort_custom(func(a: Node, b: Node) -> bool:
		var da := float(a.get_meta("depth")) if a.has_meta("depth") else 0.0
		var db := float(b.get_meta("depth")) if b.has_meta("depth") else 0.0
		return da < db
	)
	for i in range(children.size()):
		if _sort_layer.get_child(i) != children[i]:
			_sort_layer.move_child(children[i], i)


func _update_atmosphere_and_rain(dt: float) -> void:
	var mode := str(GameStore.layout.get("lightingMode", "day"))
	if mode == "night":
		_night_tint.color = Color("#0b071c", 0.36)
		_night_tint.visible = true
		_glow_container.visible = true
	elif mode == "sunset":
		_night_tint.color = Color("#f59e0b", 0.10)
		_night_tint.visible = true
		_glow_container.visible = true
	else:
		_night_tint.visible = false
		_glow_container.visible = false

	var rain_enabled := bool(GameStore.layout.get("rainEnabled", false))
	_rain_layer.enabled = rain_enabled
	if rain_enabled:
		if not _zones.is_empty():
			_rain_layer.position = (get_viewport_rect().size * 0.5 - _world_container.position) / cam_zoom
		for drop in _rain_drops:
			var spd := float(drop["speed"])
			drop["x"] = float(drop["x"]) - spd * 0.25 * dt
			drop["y"] = float(drop["y"]) + spd * dt
			if float(drop["y"]) > 650.0 or float(drop["x"]) < -1000.0:
				drop["y"] = -450.0 - randf() * 200.0
				drop["x"] = (randf() - 0.3) * 1800.0
	_rain_layer.queue_redraw()


# ===================================================================
# INTERNAL HELPER DRAWER NODES
# ===================================================================

## Tường sơn trơn, chân tường ốp gỗ. Mỗi lần vẽ một ô, các ô liền nhau không lộ mối nối.
class _WallPainter extends Node2D:
	const PANEL_H: float = 60.0
	var palette: Dictionary = {}

	func _draw_wall(p0: Vector2, p1: Vector2, is_left: bool) -> void:
		var paint: Color = palette.get("left" if is_left else "right", Color("#d6c7b2"))
		var trim: Color = palette.get("trim", Color("#efe5d6"))
		var base: Color = palette.get("base", Color("#8f7e6a"))
		var panel := paint.lerp(base, 0.42)
		_band(p0, p1, PANEL_H, GameData.WALL_HEIGHT, paint)
		_band(p0, p1, 0.0, PANEL_H, panel)
		for i in range(4):
			var q := p0.lerp(p1, (float(i) + 0.5) / 4.0)
			draw_line(q - Vector2(0, 11), q - Vector2(0, PANEL_H - 5.0), panel.darkened(0.16), 1.25)
			draw_line(q - Vector2(-1.25, 11), q - Vector2(-1.25, PANEL_H - 5.0), panel.lightened(0.12), 1.25)
		_band(p0, p1, 0.0, 10.0, base)
		_band(p0, p1, 10.0, 11.25, base.lightened(0.2))
		_band(p0, p1, PANEL_H - 5.0, PANEL_H, base.lerp(paint, 0.25))
		_band(p0, p1, PANEL_H, PANEL_H + 1.25, trim)
		_band(p0, p1, GameData.WALL_HEIGHT - 7.0, GameData.WALL_HEIGHT - 2.5, paint.darkened(0.09))
		_band(p0, p1, GameData.WALL_HEIGHT - 2.5, GameData.WALL_HEIGHT + 2.5, trim)

	func _band(p0: Vector2, p1: Vector2, low: float, high: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			p0 - Vector2(0, low), p1 - Vector2(0, low), p1 - Vector2(0, high), p0 - Vector2(0, high),
		]), color)


class _BackdropDrawer extends _WallPainter:
	var floor_map: Array = []
	var has_custom_walls: bool = false
	var custom_walls: Array = []
	var grid_w: int = 10
	var grid_h: int = 10

	func _has_floor_tile(gx: int, gy: int) -> bool:
		if gy < 0 or gy >= floor_map.size():
			return false
		var r := str(floor_map[gy])
		if gx < 0 or gx >= r.length():
			return false
		return r[gx] != "."

	func _draw() -> void:
		if floor_map.is_empty():
			return

		# Back walls
		if not has_custom_walls:
			for gy in range(grid_h):
				_draw_wall(GameData.grid_to_screen(0.0, float(gy)), GameData.grid_to_screen(0.0, float(gy + 1)), true)
			for gx in range(grid_w):
				_draw_wall(GameData.grid_to_screen(float(gx), 0.0), GameData.grid_to_screen(float(gx + 1), 0.0), false)
		else:
			var back_segs: Array = []
			for wk_val in custom_walls:
				var wk := str(wk_val)
				var parts := wk.split(":")
				if parts.size() < 2:
					continue
				var coords := parts[1].split(",")
				if coords.size() < 2:
					continue
				var sx := int(coords[0])
				var sy := int(coords[1])
				var is_left := (parts[0] == "L")
				var is_perimeter_back := (is_left and not _has_floor_tile(sx - 1, sy)) or ((not is_left) and not _has_floor_tile(sx, sy - 1))
				if is_perimeter_back:
					back_segs.append({"sx": sx, "sy": sy, "is_left": is_left})
			back_segs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return (int(a["sx"]) + int(a["sy"])) < (int(b["sx"]) + int(b["sy"]))
			)
			for seg in back_segs:
				var sx := int(seg["sx"])
				var sy := int(seg["sy"])
				var is_left := bool(seg["is_left"])
				var p0 := GameData.grid_to_screen(float(sx), float(sy))
				var p1 := GameData.grid_to_screen(float(sx), float(sy + 1)) if is_left else GameData.grid_to_screen(float(sx + 1), float(sy))
				_draw_wall(p0, p1, is_left)

		# 3D Diorama Floor Slab
		for gy in range(grid_h):
			var row := str(floor_map[gy])
			for gx in range(grid_w):
				var tile := row[gx] if gx < row.length() else "."
				if tile == ".":
					continue
				var c_right := GameData.grid_to_screen(float(gx + 1), float(gy))
				var c_bot := GameData.grid_to_screen(float(gx + 1), float(gy + 1))
				var c_left := GameData.grid_to_screen(float(gx), float(gy + 1))

				var has_down_left := false
				if gy + 1 < floor_map.size():
					var nr := str(floor_map[gy + 1])
					has_down_left = gx < nr.length() and nr[gx] != "."
				var has_down_right := (gx + 1 < row.length() and row[gx + 1] != ".")

				if not has_down_left:
					draw_colored_polygon(
						PackedVector2Array([c_left, c_bot, c_bot + Vector2(0, 14), c_left + Vector2(0, 14)]),
						Color("#261b15")
					)
				if not has_down_right:
					draw_colored_polygon(
						PackedVector2Array([c_bot, c_right, c_right + Vector2(0, 14), c_bot + Vector2(0, 14)]),
						Color("#33241c")
					)


## Một khu của phòng nhiều tầng: tường sau, mặt sàn hoặc bậc thang, và vách kệ sách phía trước.
class _ZoneDrawer extends _WallPainter:
	const VOID_DROP: float = 315.0 # vách trông ra khoảng không thì tối dần rồi mất
	var room: Node2D
	var look: Dictionary = {}
	var zone: Dictionary = {}
	var x0: int
	var y0: int
	var w: int
	var h: int
	var z: float

	func _setup() -> void:
		x0 = int(zone["x"])
		y0 = int(zone["y"])
		w = int(zone["w"])
		h = int(zone["h"])
		z = float(zone["z"])

	func _draw() -> void:
		_setup()
		var shelf := GameData.get_texture(look["face"])
		var front := GameData.get_texture("res://sprites/tiles/%s.png" % zone["face"]) if zone.has("face") else shelf
		_draw_back_walls(shelf)
		if zone.has("z2"):
			_draw_stairs()
			_draw_rails(rails(false))
			return
		_draw_floor()
		_draw_rails(rails(false))
		for i in range(w):
			_front_face(front, Vector2(x0 + i, y0 + h), Vector2(x0 + i + 1, y0 + h), Vector2(0, 0.1), i, 0.62)
		for i in range(h):
			_front_face(shelf, Vector2(x0 + w, y0 + i), Vector2(x0 + w, y0 + i + 1), Vector2(0.1, 0), i + 1, 0.9)

	func _at(g: Vector2, height: float) -> Vector2:
		return GameData.grid_to_screen(g.x, g.y) - Vector2(0, height)

	## Độ cao ngay ngoài mép; -INF là khoảng không.
	func _beyond(mid: Vector2) -> float:
		return room._height_at(mid.x, mid.y) if room._zone_index(mid.x, mid.y) >= 0 else -INF

	func _own(mid: Vector2) -> float:
		return room._zone_height(zone, mid.x, mid.y)

	func _draw_floor() -> void:
		var tint := Color(str(zone.get("tint", "#ffffff")))
		var floor_map: Array = GameStore.layout.get("floorMap", [])
		if str(zone["floor"]) == ".":
			tint = look["roof"]
		var size := FLOOR_CELL * GameData.ITEM_SCALE
		for pass_rug in [false, true]:
			for y in range(y0, y0 + h):
				for x in range(x0, x0 + w):
					var tile: String = room._floor_at(floor_map, x, y)
					var cell := Vector2(x % 4, y % 4)
					var sheet := "tiles" if tile == "B" else str(zone.get("sheet", "wood"))
					if pass_rug:
						if tile != "C":
							continue
						sheet = str(look["rug"])
						var mask := 0
						for k in range(4):
							var o: Vector2i = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)][k]
							if room._floor_at(floor_map, x + o.x, y + o.y) != "C":
								mask |= 1 << k
						cell = Vector2(mask % 4, mask / 4)
					var mid := _at(Vector2(x + 0.5, y + 0.5), z)
					draw_texture_rect_region(GameData.get_texture("res://sprites/tiles/%s.png" % sheet), Rect2(mid - size * 0.5, size), Rect2(cell * FLOOR_CELL, FLOOR_CELL), Color.WHITE if pass_rug else tint)

	## Mảng kệ sách nghiêng: a cao hơn b nửa ô. Ảnh có 4 cột ô và 6 ngăn, mỗi ngăn cao 45.
	func _shelf(tex: Texture2D, a: Vector2, b: Vector2, col: int, height: float, top_color: Color, bottom_color: Color) -> void:
		var done := 0.0
		while done < height - 0.5:
			var part := minf(height - done, 270.0)
			var size := tex.get_size()
			var u := float(col % 4) * 192.0
			var uv := PackedVector2Array()
			for p in [Vector2(u, u * 0.5), Vector2(u + 192.0, u * 0.5 + 96.0), Vector2(u + 192.0, u * 0.5 + 96.0 + part * 3.2), Vector2(u, u * 0.5 + part * 3.2)]:
				uv.append(p / size)
			var c0 := top_color.lerp(bottom_color, done / height)
			var c1 := top_color.lerp(bottom_color, (done + part) / height)
			var d := Vector2(0, done)
			draw_polygon(PackedVector2Array([a + d, b + d, b + d + Vector2(0, part), a + d + Vector2(0, part)]), PackedColorArray([c0, c0, c1, c1]), uv, tex)
			done += part

	func _front_face(tex: Texture2D, g0: Vector2, g1: Vector2, out: Vector2, col: int, light: float) -> void:
		var below := _beyond((g0 + g1) * 0.5 + out)
		if below >= z:
			return
		var a := _at(g0, z)
		var b := _at(g1, z)
		var drop := z - below
		var wood: Color = look["wood"]
		var lit := Color(light, light, light)
		var dark := lit.darkened(0.55)
		if is_inf(below):
			drop = float(zone.get("slab", zone.get("drop", VOID_DROP)))
			dark = Color(look["void"], 0.0)
		if zone.has("slab"):
			_band(a, b, -minf(drop, 40.0), 0.0, wood * lit * 0.62)
		else:
			_shelf(tex, a, b, col, drop, lit, dark)
		# mép sàn và nẹp đồng
		_band(a, b, -9.0, 0.0, wood * lit)
		_band(a, b, -10.5, -9.0, look["line"])
		_band(a, b, -2.5, 0.0, look["metal"] * lit)

	func _draw_back_walls(shelf: Texture2D) -> void:
		var wood: Color = look["wood"]
		for side in ["left", "right"]:
			var plan := str(zone.get(side, ""))
			for i in range(plan.length()):
				if plan[i] == "-":
					continue
				var g0 := Vector2(x0, y0 + i) if side == "left" else Vector2(x0 + i, y0)
				var g1 := g0 + (Vector2(0, 1) if side == "left" else Vector2(1, 0))
				var a := _at(g0, z)
				var b := _at(g1, z)
				var up := Vector2(0, GameData.WALL_HEIGHT)
				var light := 1.0 if side == "left" else 0.84
				var lit := Color(light, light, light)
				if plan[i] == "P":
					_draw_wall(a, b, side == "left")
				elif plan[i] == "W" or plan[i] == "G":
					var window := GameData.get_texture("res://sprites/tiles/%s.png" % ("window_wall" if plan[i] == "W" else look.get("window", "loft_window")))
					var uv := PackedVector2Array()
					for p in [Vector2(0, 0), Vector2(192, 96), Vector2(192, 720), Vector2(0, 624)]:
						uv.append(p / window.get_size())
					draw_polygon(PackedVector2Array([a - up, b - up, b, a]), PackedColorArray([lit]), uv, window)
				else:
					_shelf(shelf, a - Vector2(0, 180), b - Vector2(0, 180), i, 180.0, lit, lit.darkened(0.12))
					_band(a, b, 180.0, 195.0, wood * lit)
					_band(a, b, 178.0, 180.0, look["line"])
					_band(a, b, 192.0, 195.0, look["metal"] * lit)
					_band(a, b, 0.0, 5.0, wood * lit * 0.6)

	func _draw_stairs() -> void:
		var along_x := str(zone["axis"]) == "x"
		var length := w if along_x else h
		var width := h if along_x else w
		var steps := length * 4
		var low := float(zone["z2"])
		var rise := (z - low) / float(steps)
		var wood: Color = (look["wood"] as Color).lightened(0.12)
		var runner: Color = look["runner"]
		var pt := func(l: float, c: float, height: float) -> Vector2:
			return _at(Vector2(x0 + l, y0 + c) if along_x else Vector2(x0 + c, y0 + l), height)
		var riser_light := 0.72 if along_x else 0.52
		for k in range(steps):
			var l0 := k * 0.25
			var l1 := l0 + 0.25
			var top := z - rise * (k + 0.5)
			var next := maxf(low, top - rise) if k < steps - 1 else low
			# sườn cầu thang nhìn từ phía trước
			var side_col: Color = look["wood"] * (0.42 if along_x else 0.6)
			side_col.a = 1.0
			var slope := (z - low) / float(length)
			draw_colored_polygon(PackedVector2Array([pt.call(l0, width, top), pt.call(l1, width, top), pt.call(l1, width, z - slope * l1 - 26.0), pt.call(l0, width, z - slope * l0 - 26.0)]), side_col)
			for band in [[0.0, float(width), wood], [0.22, width - 0.22, runner]]:
				var c0: float = band[0]
				var c1: float = band[1]
				var col: Color = band[2]
				draw_colored_polygon(PackedVector2Array([pt.call(l0, c0, top), pt.call(l0, c1, top), pt.call(l1, c1, top), pt.call(l1, c0, top)]), col)
				var face := col * riser_light
				face.a = 1.0
				draw_colored_polygon(PackedVector2Array([pt.call(l1, c0, top), pt.call(l1, c1, top), pt.call(l1, c1, next), pt.call(l1, c0, next)]), face)
				draw_line(pt.call(l1, c0, top), pt.call(l1, c1, top), col.lightened(0.28), 1.5)
		if is_inf(_beyond(Vector2(x0 + w + 0.1, y0 + h * 0.5) if along_x else Vector2(x0 + w * 0.5, y0 + h + 0.1))):
			_band(pt.call(length, 0, low), pt.call(length, width, low), -26.0, 0.0, (look["wood"] as Color).darkened(0.5))

	## Lan can ở các mép có thể rơi xuống; `front` là hai mép phía trước, vẽ đè lên người trong khu.
	func rails(front: bool) -> Array:
		_setup()
		var out: Array = []
		if str(zone["floor"]) == ".":
			return out
		var edges: Array = []
		for i in range(w):
			var y := float(y0 + h) if front else float(y0)
			edges.append([Vector2(x0 + i, y), Vector2(x0 + i + 1, y), Vector2(0, 0.1 if front else -0.1), "right", i])
		for i in range(h):
			var x := float(x0 + w) if front else float(x0)
			edges.append([Vector2(x, y0 + i), Vector2(x, y0 + i + 1), Vector2(0.1 if front else -0.1, 0), "left", i])
		for e in edges:
			var plan := str(zone.get(e[3], ""))
			if not front and int(e[4]) < plan.length() and plan[e[4]] != "-":
				continue
			var mid: Vector2 = (e[0] + e[1]) * 0.5
			if _beyond(mid + e[2]) < _own(mid) - STEP_PX:
				out.append([_at(e[0], _own(e[0])), _at(e[1], _own(e[1]))])
		return out

	## Tường ngăn với khu phía sau, gộp các ô liền nhau cùng loại thành một dải.
	func inner_runs() -> Array:
		_setup()
		var inner: Dictionary = zone.get("inner", {})
		var out: Array = []
		for side in ["left", "right"]:
			var plan := str(inner.get(side, ""))
			var i := 0
			while i < plan.length():
				var n := i
				while n < plan.length() and plan[n] == plan[i]:
					n += 1
				if plan[i] != "-":
					var step := Vector2(0, 1) if side == "left" else Vector2(1, 0)
					out.append({"from": Vector2(x0, y0) + step * i, "step": step, "cells": n - i, "kind": plan[i], "front": false, "z": z})
				i = n
		return out

	## Vách kính bao ở hai mép trước của tòa nhà.
	func front_runs() -> Array:
		_setup()
		var out: Array = []
		for e in [[Vector2(x0, y0 + h), Vector2(1, 0), w, Vector2(0.5, 0.1)], [Vector2(x0 + w, y0), Vector2(0, 1), h, Vector2(0.1, 0.5)]]:
			if is_inf(_beyond((e[0] as Vector2) + (e[3] as Vector2))):
				out.append({"from": e[0], "step": e[1], "cells": e[2], "kind": "front", "front": true, "z": z})
		return out

	func _draw_rails(segments: Array) -> void:
		_RailDrawer.paint(self, segments, look)


## Một dải tường ngăn thấp hơn tường bao, có bề dày. Là nút riêng để mờ đi khi che nhân vật.
class _PartitionDrawer extends _WallPainter:
	const HEIGHT: float = 118.0
	const FRONT_HEIGHT: float = 96.0
	const THICK: float = 0.12 # bề dày, tính theo ô, lùi về phía sau
	var run: Dictionary = {}
	var look: Dictionary = {}

	func setup(p_run: Dictionary, p_palette: Dictionary, p_look: Dictionary) -> void:
		run = p_run
		palette = p_palette
		look = p_look

	func _at(cells: float, back: float = 0.0) -> Vector2:
		var step: Vector2 = run["step"]
		var g: Vector2 = run["from"] + step * cells - Vector2(step.y, step.x) * back
		return GameData.grid_to_screen(g.x, g.y) - Vector2(0, float(run["z"]))

	func _height() -> float:
		return FRONT_HEIGHT if run["front"] else HEIGHT

	func quad() -> PackedVector2Array:
		var up := Vector2(0, _height())
		var n := float(run["cells"])
		return PackedVector2Array([_at(0), _at(n), _at(n) - up, _at(0) - up])

	func _draw() -> void:
		var n := int(run["cells"])
		var is_left := (run["step"] as Vector2).y > 0.0
		var a := _at(0)
		var b := _at(n)
		var top := _height()
		var trim: Color = palette.get("trim", Color("#efe5d6"))
		var steel: Color = look["post"]
		if run["kind"] == "p":
			var paint: Color = palette["left" if is_left else "right"]
			var base: Color = palette["base"]
			_band(a, b, 10.0, 46.0, paint.lerp(base, 0.42))
			_band(a, b, 0.0, 10.0, base)
			_band(a, b, 46.0, 49.0, trim)
			_band(a, b, 49.0, top, paint)
			_cap(top, trim, paint.darkened(0.22))
			return
		var glass := Color("#a9d6e4", 0.20 if is_left else 0.27)
		var knee := 5.0 if run["front"] else 24.0 # vách trong có chân tường đặc
		_band(a, b, 0.0, knee, steel if run["front"] else (palette["left" if is_left else "right"] as Color).darkened(0.12))
		_band(a, b, knee, top - 4.0, glass)
		for i in range(n + 1):
			var p := _at(i)
			draw_line(p - Vector2(0, knee), p - Vector2(0, top - 4.0), steel, 2.5)
			if i < n:
				var q := _at(i + 1)
				draw_line(p.lerp(q, 0.18) - Vector2(0, knee + 12.0), p.lerp(q, 0.5) - Vector2(0, top - 16.0), Color(1, 1, 1, 0.22), 3.0)
				draw_line(p.lerp(q, 0.3) - Vector2(0, knee + 10.0), p.lerp(q, 0.62) - Vector2(0, top - 18.0), Color(1, 1, 1, 0.14), 1.5)
		_band(a, b, top - 4.0, top, steel)
		_cap(top, look["handrail"], steel)

	## Mặt trên và đầu tường, cho thấy tường có bề dày.
	func _cap(top: float, top_color: Color, end_color: Color) -> void:
		var n := float(run["cells"])
		var up := Vector2(0, top)
		draw_colored_polygon(PackedVector2Array([_at(0) - up, _at(n) - up, _at(n, THICK) - up, _at(0, THICK) - up]), top_color)
		draw_colored_polygon(PackedVector2Array([_at(n), _at(n, THICK), _at(n, THICK) - up, _at(n) - up]), end_color)


class _RailDrawer extends Node2D:
	var segments: Array = []
	var look: Dictionary = {}

	func _draw() -> void:
		paint(self, segments, look)

	static func paint(on: CanvasItem, list: Array, style: Dictionary) -> void:
		var post: Color = style["post"]
		var brass: Color = style["handrail"]
		if style["glass"]: # vách kính thấp, tay vịn thép
			for s in list:
				var a: Vector2 = s[0]
				var b: Vector2 = s[1]
				on.draw_colored_polygon(PackedVector2Array([a - Vector2(0, 3), b - Vector2(0, 3), b - Vector2(0, 31), a - Vector2(0, 31)]), Color("#bfe3ec", 0.26))
				on.draw_line(a.lerp(b, 0.22) - Vector2(0, 7), a.lerp(b, 0.42) - Vector2(0, 27), Color("#ffffff", 0.3), 2.0)
				for p in [a, b]:
					on.draw_line(p, p - Vector2(0, 32), post, 2.5)
				on.draw_line(a - Vector2(0, 32), b - Vector2(0, 32), post, 4.5)
				on.draw_line(a - Vector2(0, 33.2), b - Vector2(0, 33.2), brass, 2.0)
			return
		for s in list:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			for i in range(5):
				var p := a.lerp(b, i / 4.0)
				on.draw_line(p, p - Vector2(0, 32), post, 3.0 if i % 4 == 0 else 1.5)
			on.draw_line(a - Vector2(0, 5), b - Vector2(0, 5), post, 2.0)
			on.draw_line(a - Vector2(0, 31.5), b - Vector2(0, 31.5), post, 5.5)
			on.draw_line(a - Vector2(0, 33), b - Vector2(0, 33), brass, 2.5)


## Các tháp sách (hoặc tòa nhà) ở rất xa, mờ trong bóng tối, sau phòng nhiều tầng.
class _FarLibraryDrawer extends Node2D:
	var look: Dictionary = LIBRARY_LOOK

	func _draw() -> void:
		var night: Color = look["void"]
		var haze: Color = look["haze"]
		draw_rect(Rect2(-6000, -4000, 12000, 8000), night)
		var tex := GameData.get_texture(look["face"])
		var size := tex.get_size()
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for depth in range(3): # xa trước, gần sau
			var k := 0.35 + depth * 0.15
			var shade := 0.05 + depth * 0.03
			for i in range(15):
				var x := (i - 7) * (330.0 + depth * 90.0) + rng.randf_range(-120, 120)
				var y := rng.randf_range(-900, 500)
				var lw := rng.randi_range(1, 2)
				var rw := rng.randi_range(1, 2)
				var base := Vector2(x, y)
				for face in [[Vector2(-1, -0.5), lw, 0.75], [Vector2(1, -0.5), rw, 1.0]]:
					var step: Vector2 = face[0] * 60.0 * k
					for c in range(face[1]):
						var near := base + step * c
						var far := near + step
						# ảnh thấp dần sang phải: cạnh xa là mép trái của ảnh
						for part in range(5):
							var c0: Color = haze * shade * face[2] * (1.0 - part / 5.0)
							var c1: Color = haze * shade * face[2] * (1.0 - (part + 1) / 5.0)
							c0 = night + c0
							c1 = night + c1
							c0.a = 1.0
							c1.a = 1.0
							var dy := Vector2(0, 270.0 * k)
							var u := float(c % 4) * 192.0
							var uv := PackedVector2Array([Vector2(u, u * 0.5) / size, Vector2(u + 192.0, u * 0.5 + 96.0) / size, Vector2(u + 192.0, u * 0.5 + 960.0) / size, Vector2(u, u * 0.5 + 864.0) / size])
							draw_polygon(PackedVector2Array([far + dy * part, near + dy * part, near + dy * (part + 1), far + dy * (part + 1)]), PackedColorArray([c0, c0, c1, c1]), uv, tex)
				var top := PackedVector2Array([base, base + Vector2(60, -30) * k * rw, base + Vector2(60, -30) * k * rw + Vector2(-60, -30) * k * lw, base + Vector2(-60, -30) * k * lw])
				draw_colored_polygon(top, night + Color(0.045, 0.03, 0.02) * (0.5 + depth * 0.25))
		for i in range(60):
			var p := Vector2(rng.randf_range(-2600, 2600), rng.randf_range(-1400, 1400))
			draw_circle(p, rng.randf_range(1.0, 2.4), Color(1.0, 0.78, 0.45, rng.randf_range(0.10, 0.4)))


class _BuildGridDrawer extends Node2D:
	var grid_w: int = 0
	var grid_h: int = 0

	func _draw() -> void:
		var col := Color("#fff1d6", 0.3)
		for x in range(grid_w + 1):
			draw_line(GameData.grid_to_screen(float(x), 0.0), GameData.grid_to_screen(float(x), float(grid_h)), col, 1.0, true)
		for y in range(grid_h + 1):
			draw_line(GameData.grid_to_screen(0.0, float(y)), GameData.grid_to_screen(float(grid_w), float(y)), col, 1.0, true)


class _WallSegmentDrawer extends _WallPainter:
	var p0: Vector2
	var p1: Vector2
	var is_left: bool = false

	func _draw() -> void:
		_draw_wall(p0, p1, is_left)


class _HoverCursorDrawer extends Node2D:
	var grid_w: int = 10
	var grid_h: int = 10
	var has_custom_walls: bool = false
	var custom_walls: Array = []
	var show_brush_wireframe: bool = false
	var has_floor_brush: bool = false
	var floor_brush_cell: Vector2i = Vector2i.ZERO
	var floor_brush_erase: bool = false
	var has_wall_brush: bool = false
	var wall_brush_cell: Vector2i = Vector2i.ZERO
	var wall_brush_left: bool = false
	var wall_brush_remove: bool = false
	var has_placement_target: bool = false
	var placement_target: Dictionary = {}
	var placement_cat: Dictionary = {}
	var has_hovered_existing: bool = false
	var hovered_item: Dictionary = {}
	var hovered_cat: Dictionary = {}

	func clear_state() -> void:
		has_floor_brush = false
		has_wall_brush = false
		has_placement_target = false
		has_hovered_existing = false

	func _draw() -> void:
		if show_brush_wireframe:
			var wc := Color("#e8a856", 0.16)
			for gy in range(grid_h + 1):
				draw_line(GameData.grid_to_screen(0.0, float(gy)), GameData.grid_to_screen(float(grid_w), float(gy)), wc, 1.0, true)
			for gx in range(grid_w + 1):
				draw_line(GameData.grid_to_screen(float(gx), 0.0), GameData.grid_to_screen(float(gx), float(grid_h)), wc, 1.0, true)

		if has_floor_brush:
			var tx := float(floor_brush_cell.x)
			var ty := float(floor_brush_cell.y)
			var pts := PackedVector2Array([
				GameData.grid_to_screen(tx, ty),
				GameData.grid_to_screen(tx + 1.0, ty),
				GameData.grid_to_screen(tx + 1.0, ty + 1.0),
				GameData.grid_to_screen(tx, ty + 1.0),
			])
			draw_colored_polygon(pts, Color("#fb7185" if floor_brush_erase else "#38bdf8", 0.35))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, 0.9), 2.0, true)
		elif has_wall_brush:
			var tx := float(wall_brush_cell.x)
			var ty := float(wall_brush_cell.y)
			var p0 := GameData.grid_to_screen(tx, ty)
			var p1 := GameData.grid_to_screen(tx, ty + 1.0) if wall_brush_left else GameData.grid_to_screen(tx + 1.0, ty)
			var row_h := GameData.WALL_HEIGHT / 3.0
			var fill_c := Color("#fb7185" if wall_brush_remove else "#a78bfa", 0.42)
			for r in range(3):
				var y0 := float(r) * row_h
				var y1 := float(r + 1) * row_h
				var pts := PackedVector2Array([
					Vector2(p0.x, p0.y - y0),
					Vector2(p1.x, p1.y - y0),
					Vector2(p1.x, p1.y - y1),
					Vector2(p0.x, p0.y - y1),
				])
				draw_colored_polygon(pts, fill_c)
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1, 1, 1, 0.85), 1.5, true)
		elif has_placement_target:
			var layer := str(placement_target.get("layer", "floor"))
			var cells: Array = placement_target.get("cells", [])
			if layer == "surface":
				var gx := float(placement_target["gx"])
				var gy := float(placement_target["gy"])
				var e_y := float(placement_target.get("elevationPx", 0.0))
				var surf_cells: Array = placement_target.get("surfaceCells", [])

				# 1. Glowing tabletop boundary & grid lines for the parent table
				for c in surf_cells:
					var cx := float(c["gx"])
					var cy := float(c["gy"])
					var p_top := GameData.grid_to_screen(cx, cy) - Vector2(0, e_y)
					var p_right := GameData.grid_to_screen(cx + 1.0, cy) - Vector2(0, e_y)
					var p_bot := GameData.grid_to_screen(cx + 1.0, cy + 1.0) - Vector2(0, e_y)
					var p_left := GameData.grid_to_screen(cx, cy + 1.0) - Vector2(0, e_y)
					var cell_pts := PackedVector2Array([p_top, p_right, p_bot, p_left])
					draw_colored_polygon(cell_pts, Color("#38bdf8", 0.22))
					draw_polyline(PackedVector2Array([p_top, p_right, p_bot, p_left, p_top]), Color("#7dd3fc", 0.75), 1.5, true)

				# 2. Glowing target snap diamond on the tabletop
				var r := 0.28
				var p0 := GameData.grid_to_screen(gx, gy - r) - Vector2(0, e_y)
				var p1 := GameData.grid_to_screen(gx + r, gy) - Vector2(0, e_y)
				var p2 := GameData.grid_to_screen(gx, gy + r) - Vector2(0, e_y)
				var p3 := GameData.grid_to_screen(gx - r, gy) - Vector2(0, e_y)
				var diamond := PackedVector2Array([p0, p1, p2, p3])
				draw_colored_polygon(diamond, Color("#0284c7", 0.55))
				draw_polyline(PackedVector2Array([p0, p1, p2, p3, p0]), Color("#ffffff", 0.95), 2.0, true)

				# Center target dot
				var center_pt := GameData.grid_to_screen(gx, gy) - Vector2(0, e_y)
				draw_circle(center_pt, 2.5, Color("#fef08a"))
			elif layer == "wall":
				var flipped := bool(placement_target.get("flipped", false))
				var gx := float(placement_target["gx"])
				var gy := float(placement_target["gy"])
				var on_left := GameData.is_wall_item_left_for_walls(gx, gy, flipped, custom_walls, has_custom_walls)
				var row_h := GameData.WALL_HEIGHT / 3.0
				var base_span: Dictionary = placement_cat.get("wallRowSpan", {"start": 1, "end": 1})
				var row_count := maxi(1, int(base_span.get("end", 1)) - int(base_span.get("start", 1)) + 1)
				var start_row := GameData.compute_wall_start_row(float(placement_target.get("elevationPx", 0.0)), row_count)
				var end_row := start_row + row_count - 1
				var y0 := float(start_row) * row_h
				var y1 := float(end_row + 1) * row_h
				for c in cells:
					var cgx := float(c["gx"])
					var cgy := float(c["gy"])
					var valid := bool(c["valid"])
					var p0 := GameData.grid_to_screen(cgx, cgy)
					var p1 := GameData.grid_to_screen(cgx, cgy + 1.0) if on_left else GameData.grid_to_screen(cgx + 1.0, cgy)
					var pts := PackedVector2Array([
						Vector2(p0.x, p0.y - y0),
						Vector2(p1.x, p1.y - y0),
						Vector2(p1.x, p1.y - y1),
						Vector2(p0.x, p0.y - y1),
					])
					draw_colored_polygon(pts, Color("#22c55e" if valid else "#ef4444", 0.38 if valid else 0.5))
					draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color("#86efac" if valid else "#fca5a5", 0.95), 2.5, true)
			else:
				for c in cells:
					var cgx := float(c["gx"])
					var cgy := float(c["gy"])
					var valid := bool(c["valid"])
					var pts := PackedVector2Array([
						GameData.grid_to_screen(cgx, cgy),
						GameData.grid_to_screen(cgx + 1.0, cgy),
						GameData.grid_to_screen(cgx + 1.0, cgy + 1.0),
						GameData.grid_to_screen(cgx, cgy + 1.0),
					])
					draw_colored_polygon(pts, Color("#22c55e" if valid else "#ef4444", 0.38 if valid else 0.52))
					var sub_col := Color(1, 1, 1, 0.4) if valid else Color("#fca5a5", 0.4)
					draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), sub_col, 1.0, true)
					# Draw 2x2 sub-square cross lines inside each 1x1 preview cell
					draw_line(GameData.grid_to_screen(cgx + 0.5, cgy), GameData.grid_to_screen(cgx + 0.5, cgy + 1.0), sub_col, 1.0, true)
					draw_line(GameData.grid_to_screen(cgx, cgy + 0.5), GameData.grid_to_screen(cgx + 1.0, cgy + 0.5), sub_col, 1.0, true)
				var all_valid := bool(placement_target.get("valid", false))
				var edge_col := Color("#86efac" if all_valid else "#fca5a5", 0.95)
				for edge in GameData.get_footprint_boundary_edges(cells):
					draw_line(
						GameData.grid_to_screen(float(edge["x1"]), float(edge["y1"])),
						GameData.grid_to_screen(float(edge["x2"]), float(edge["y2"])),
						edge_col,
						3.0,
						true
					)
		elif has_hovered_existing:
			var layer := str(hovered_item.get("layer", "floor"))
			var gx := float(hovered_item.get("gx", 0.0))
			var gy := float(hovered_item.get("gy", 0.0))
			var flipped := bool(hovered_item.get("flipped", false))
			if layer == "wall":
				var fp: Dictionary = hovered_cat.get("footprint", {"w": 1, "h": 1})
				var span := maxi(1, int(fp.get("w", 1)))
				var ox := maxi(0, int(floor(gx)))
				var oy := maxi(0, int(floor(gy)))
				var on_left := GameData.is_wall_item_left_for_walls(gx, gy, flipped, custom_walls, has_custom_walls)
				var row_h := GameData.WALL_HEIGHT / 3.0
				var base_span: Dictionary = hovered_cat.get("wallRowSpan", {"start": 1, "end": 1})
				var row_count := maxi(1, int(base_span.get("end", 1)) - int(base_span.get("start", 1)) + 1)
				var elev := float(hovered_item.get("elevationPx", hovered_cat.get("wallElevationPx", 0.0)))
				var start_row := GameData.compute_wall_start_row(elev, row_count)
				var end_row := start_row + row_count - 1
				var y0 := float(start_row) * row_h
				var y1 := float(end_row + 1) * row_h
				for i in range(span):
					var cgx := float(ox if on_left else ox + i)
					var cgy := float(oy + i if on_left else oy)
					var p0 := GameData.grid_to_screen(cgx, cgy)
					var p1 := GameData.grid_to_screen(cgx, cgy + 1.0) if on_left else GameData.grid_to_screen(cgx + 1.0, cgy)
					var pts := PackedVector2Array([
						Vector2(p0.x, p0.y - y0),
						Vector2(p1.x, p1.y - y0),
						Vector2(p1.x, p1.y - y1),
						Vector2(p0.x, p0.y - y1),
					])
					draw_colored_polygon(pts, Color("#38bdf8", 0.28))
					draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color("#7dd3fc", 0.9), 2.5, true)
			elif layer != "surface":
				var cells := GameData.get_item_occupied_cells(hovered_cat, gx, gy, flipped)
				for c in cells:
					var cgx := float(c["gx"])
					var cgy := float(c["gy"])
					var pts := PackedVector2Array([
						GameData.grid_to_screen(cgx, cgy),
						GameData.grid_to_screen(cgx + 1.0, cgy),
						GameData.grid_to_screen(cgx + 1.0, cgy + 1.0),
						GameData.grid_to_screen(cgx, cgy + 1.0),
					])
					draw_colored_polygon(pts, Color("#38bdf8", 0.24))
				for edge in GameData.get_footprint_boundary_edges(cells):
					draw_line(
						GameData.grid_to_screen(float(edge["x1"]), float(edge["y1"])),
						GameData.grid_to_screen(float(edge["x2"]), float(edge["y2"])),
						Color("#7dd3fc", 0.9),
						2.5,
						true
					)


## Laptop hay tablet người chơi tự mang, đứng trên mặt bàn.
class _DeskDevice extends Node2D:
	var at: Variant = null # chỗ đặt trên lưới, null khi không bày gì
	var path: String = ""
	var out: float = 1.0 # dưới 0 là đang chờ, 0 tới 1 là đang lấy ra
	var _spr := Sprite2D.new()

	func _init() -> void:
		_spr.centered = false
		_spr.scale = Vector2.ONE * GameData.ITEM_SCALE
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_spr)

	func put(new_path: String, flipped: bool) -> void:
		path = new_path
		_spr.texture = GameData.get_texture(path)
		_spr.flip_h = flipped
		_spr.offset = Vector2(-_spr.texture.get_width() * 0.5, -_spr.texture.get_height())


class _EllipseDrawer extends Node2D:
	var rx: float = 20.0
	var ry: float = 8.0
	var color: Color = Color("#090512", 0.35)

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in range(24):
			var a := float(i) * TAU / 24.0
			pts.append(Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, color)


class _AvatarShadowDrawer extends Node2D:
	func _draw() -> void:
		var pts1 := PackedVector2Array()
		var pts2 := PackedVector2Array()
		for i in range(24):
			var a := float(i) * TAU / 24.0
			pts1.append(Vector2(cos(a) * 15.0, 1.0 + sin(a) * 6.5))
			pts2.append(Vector2(cos(a) * 11.0, 1.5 + sin(a) * 4.5))
		draw_colored_polygon(pts1, Color("#090512", 0.35))
		draw_colored_polygon(pts2, Color("#05020a", 0.45))


class _FocusRingDrawer extends Node2D:
	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in range(29):
			var a := float(i % 28) * TAU / 28.0
			pts.append(Vector2(cos(a) * 22.0, 1.0 + sin(a) * 10.0))
		draw_polyline(pts, Color("#f4b961", 0.80), 2.0, true)


class _RainDrawer extends Node2D:
	var enabled: bool = false
	var drops: Array = []

	func _draw() -> void:
		if not enabled:
			return
		var col := Color("#bae6fd", 0.28)
		for drop in drops:
			var x := float(drop["x"])
			var y := float(drop["y"])
			var l := float(drop["len"])
			draw_line(Vector2(x, y), Vector2(x - l * 0.25, y + l), col, 1.2, true)


class _AvatarUiDrawer extends Node2D:
	var ui_font: Font
	var name_font: Font
	var items: Array = []

	func _draw_rounded_rect(rect: Rect2, radius: float, fill_col: Color, border_col: Color = Color.TRANSPARENT, border_w: float = 0.0) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill_col
		sb.set_corner_radius_all(int(radius))
		sb.corner_detail = 1
		sb.anti_aliasing = false
		if border_w > 0.0:
			sb.border_color = border_col
			sb.set_border_width_all(int(ceil(border_w)))
		draw_style_box(sb, rect)

	func _draw() -> void:
		if ui_font == null:
			ui_font = ThemeDB.fallback_font
		# Hai người ngồi sát nhau: thẻ tên phải nằm trên dòng trạng thái của người bên cạnh.
		for entry in items:
			var base: Vector2 = entry["pos"]
			var player: Dictionary = entry["player"]
			# 1. Status pill
			var st := str(player.get("statusText", ""))
			if not st.is_empty():
				var st_size := name_font.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
				var st_w := st_size.x + 16.0
				_draw_rounded_rect(Rect2(base.x - st_w * 0.5, base.y - 36.0, st_w, 19.0), 4.0, Color("#36271f", 0.90), Color("#78553d", 0.75), 1.0)
				draw_string(name_font, Vector2(base.x - st_size.x * 0.5, base.y - 22.0), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#fde09b"))

		for entry in items:
			var base: Vector2 = entry["pos"]
			var player: Dictionary = entry["player"]
			# 2. Nameplate
			var pname := str(player.get("name", "Người chơi"))
			var nsize := name_font.get_string_size(pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			var badge_w := maxf(64.0, nsize.x + 18.0)
			var border_c := Color.from_string(str(player.get("tintColor", "#e8a856")), Color("#e8a856"))
			_draw_rounded_rect(Rect2(base.x - badge_w * 0.5, base.y - 12.0, badge_w, 22.0), 4.0, Color("#261b15", 0.92), border_c, 2.0)
			draw_string(name_font, Vector2(base.x - nsize.x * 0.5, base.y + 4.0), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff6e8"))

		for entry in items:
			var base: Vector2 = entry["pos"]
			var player: Dictionary = entry["player"]
			var now_ms := int(entry["now_ms"])
			var emote_y := base.y - 71.0

			# 3. Chat Bubble
			var bubble: Variant = player.get("chatBubble")
			if bubble is Dictionary and int((bubble as Dictionary).get("expiresAt", 0)) > now_ms:
				var text := str((bubble as Dictionary).get("text", ""))
				var para := TextParagraph.new()
				para.width = 175.0
				para.alignment = HORIZONTAL_ALIGNMENT_CENTER
				para.break_flags = TextServer.BREAK_WORD_BOUND | TextServer.BREAK_MANDATORY
				para.add_string(text, ui_font, 12)
				var psize := para.get_size()
				# thu hẹp tới khi sắp đổi số dòng, để dòng cuối không còn mỗi một chữ
				var line_count := para.get_line_count()
				while line_count > 1 and para.width > 60.0:
					para.width -= 6.0
					if para.get_line_count() > line_count:
						para.width += 6.0
						break
					psize = para.get_size()
				var cw := maxf(52.0, psize.x + 20.0)
				var ch := psize.y + 14.0
				var box_y := base.y - 49.0 - ch + 5.0
				emote_y = box_y - 30.0
				_draw_rounded_rect(Rect2(base.x - cw * 0.5, box_y, cw, ch), 5.0, Color("#fbf2e3", 0.97), Color("#c48244"), 2.0)
				para.draw(get_canvas_item(), Vector2(base.x - para.width * 0.5, box_y + 7.0), Color("#261912"))

			# 4. Floating Pixel Reaction Bubble
			var emote: Variant = player.get("emote")
			if emote is Dictionary and int((emote as Dictionary).get("expiresAt", 0)) > now_ms:
				var rem := float(int((emote as Dictionary).get("expiresAt", 0)) - now_ms)
				var float_offset := ((2600.0 - rem) / 2600.0) * 28.0
				var icon := str((emote as Dictionary).get("icon", "❤️"))
				var rtex := PixelIcons.get_reaction_texture(icon)
				_draw_rounded_rect(Rect2(base.x - 16.0, emote_y - 5.0 - float_offset, 32.0, 30.0), 5.0, Color("#fbf2e3", 0.96), Color("#c48244"), 2.0)
				if rtex != null:
					draw_texture_rect(rtex, Rect2(base.x - 10.0, emote_y - float_offset, 20.0, 20.0), false)
