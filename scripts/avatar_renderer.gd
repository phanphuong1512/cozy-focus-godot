extends Node

# Nhân vật = một thân người chung cộng các lớp tóc, mắt, áo, quần... do tools/build_avatar.py tách từ tranh pixel.
# Alpha trong ảnh lớp: 255 là màu cố định, 254 - n là vùng đổi màu số n trong rig "parts".
const DIR: String = "res://sprites/avatar/"
const W: int = 180
const H: int = 240
const PART_KEYS: Dictionary = {
	"skin": "skinTone", "hair": "hairColor", "eye": "eyeColor",
	"top": "topColor", "bottom": "bottomColor", "shoe": "shoeColor",
}
# khung cắt chân dung và khung cắt quần áo cho ô chọn món
const CROPS: Dictionary = {"avatar": Rect2i(18, 2, 140, 140), "outfit": Rect2i(30, 124, 116, 110), "face": Rect2i(36, 32, 104, 104)}

var _rig: Dictionary = {}
var _cells: Dictionary = {}
var _tex_cache: Dictionary = {}


func _ready() -> void:
	_rig = JSON.parse_string(FileAccess.get_file_as_string(DIR + "rig.json"))


## Cấu hình đầy đủ của một người chơi. Bản game cũ gửi một trong 12 nhân vật cũ (có thể kèm màu): đổi sang bộ gần giống nhất.
func config_of(player: Dictionary) -> Dictionary:
	var raw: Variant = player.get("customAvatar")
	var saved: Dictionary = raw if raw is Dictionary else {}
	var is_custom := str(player.get("outfit", "")) == "custom"
	if is_custom and str(saved.get("v", "")) == "2":
		return normalize(saved)
	var base := str(player.get("outfit", ""))
	if is_custom:
		base = str(saved.get("base", GameData.LEGACY_HAIR_LOOKS.get(str(saved.get("hairStyle", "")), "c4")))
	var cfg := normalize(GameData.LEGACY_AVATARS.get(base, GameData.LEGACY_AVATARS["c1"]))
	if is_custom:
		for key in ["hairColor", "skinTone", "topColor", "bottomColor"]:
			if str(saved.get(key, "")).is_valid_html_color():
				cfg[key] = str(saved[key])
	return cfg


## Dữ liệu tới từ người chơi khác, nên món lạ hay màu hỏng thì thay bằng mặc định.
func normalize(raw: Dictionary) -> Dictionary:
	var cfg := GameData.DEFAULT_AVATAR.duplicate()
	for part in GameData.AVATAR_PARTS:
		var key := str(part["key"])
		if part.has("options") and part["options"].has(str(raw.get(key, ""))):
			cfg[key] = str(raw[key])
		var ckey := str(part.get("colorKey", ""))
		if not ckey.is_empty() and str(raw.get(ckey, "")).is_valid_html_color():
			cfg[ckey] = str(raw[ckey])
	return cfg


## frame là tên dáng trong rig, hoặc tên một khung cắt trong CROPS.
func get_texture(cfg: Dictionary, frame: String) -> Texture2D:
	var key := frame + "|" + "|".join(cfg.values())
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img: Image
	if CROPS.has(frame):
		var crop: Rect2i = CROPS[frame]
		img = _compose(cfg, "idle_se").get_region(crop)
	else:
		img = _compose(cfg, frame)
	img.generate_mipmaps()
	if _tex_cache.size() > 400:
		_tex_cache.clear()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


## Khung có đuôi OVER là phần người vẽ đè lên đồ vật, bản đủ thì vẽ phía sau nó.
## Nhìn từ trước: đầu, thân, tay nằm trên mặt bàn, chân ở dưới bàn. Nhìn từ sau: bỏ ống chân, vì đệm ghế che nó.
const OVER: String = "_over"
const CLEAR: Color = Color(0, 0, 0, 0) # Color.TRANSPARENT là màu trắng, lọc ảnh sẽ lem thành vệt sáng ở mép cắt


func _compose(cfg: Dictionary, frame: String) -> Image:
	var over := frame.ends_with(OVER)
	frame = frame.trim_suffix(OVER)
	var i: int = maxi(0, (_rig["frames"] as Array).find(frame))
	var back := int(frame.contains("nw"))
	var off := Vector2i(int(_rig["head"][i][0]), int(_rig["head"][i][1]))
	var hair := "head/hair_" + str(cfg["hair"])
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_put(out, _cell(cfg, hair, back, 0), off)
	if back == 1 or not over:
		_put(out, _cell(cfg, "body/bottom_" + str(cfg["bottom"]), i, 0))
	_put(out, _cell(cfg, "body/top_" + str(cfg["top"]), i, 0))
	if over and back == 1: # cắt dọc mặt dưới đùi, viền lại chỗ tì lên đệm (đầu gối thò ra ngoài thì không)
		for x in range(0, 100):
			var cut := 201 + (x - 70) / 2 if x < 72 else 204 + (x - 72) / 5
			for y in range(cut - 1, cut + 1):
				if x >= 62 and out.get_pixel(x, y).a > 0.0:
					out.set_pixel(x, y, Color("#0f0a12"))
			out.fill_rect(Rect2i(x, cut + 1, 1, H - cut - 1), CLEAR)
	elif over: # gấu áo khuất sau mép bàn; mép chạy theo góc 2:1, tay thì ở ngoài vùng này
		for x in range(0, 91):
			var edge := 158 + (90 - x) / 2
			out.fill_rect(Rect2i(x, edge, 1, H - edge), CLEAR)
	_put(out, _cell(cfg, "head/skull", back, 0), off)
	_put(out, _cell(cfg, "head/eyes_" + str(cfg["eyes"]), back, 0), off)
	_put(out, _cell(cfg, "head/mouth_" + str(cfg["mouth"]), back, 0), off)
	_put(out, _cell(cfg, hair, back, 1), off)
	if str(cfg["glasses"]) != "none":
		_put(out, _cell(cfg, "head/glasses_" + str(cfg["glasses"]), back, 0), off)
	return out


func _put(dst: Image, cell: Dictionary, at := Vector2i.ZERO) -> void:
	if cell["img"] != null:
		dst.blend_rect(cell["img"], Rect2i(Vector2i.ZERO, cell["img"].get_size()), at + cell["at"])


## Một ô của ảnh lớp, đã đổi màu và cắt sát phần có hình ("at" là chỗ đặt lại trong khung).
func _cell(cfg: Dictionary, sheet: String, col: int, row: int) -> Dictionary:
	var lums: Dictionary = _rig["lum"].get(sheet, {})
	var key := "%s|%d|%d" % [sheet, col, row]
	for part in lums:
		key += "|" + str(cfg[PART_KEYS[part]])
	if _cells.has(key):
		return _cells[key]

	var img := GameData.get_image(DIR + sheet + ".png").get_region(Rect2i(col * W, row * H, W, H))
	img.convert(Image.FORMAT_RGBA8)
	var used := img.get_used_rect()
	if used.size == Vector2i.ZERO:
		_cells[key] = {"img": null, "at": Vector2i.ZERO}
		return _cells[key]
	img = img.get_region(used)
	var parts: Array = _rig["parts"]
	var tints := []
	for part in parts:
		tints.append(Color(str(cfg[PART_KEYS[part]])) / float(lums[part]) if lums.has(part) else null)
	var data := img.get_data()
	for p in range(0, data.size(), 4):
		var a := data[p + 3]
		if a == 0 or a == 255:
			continue
		data[p + 3] = 255
		var tint: Variant = tints[254 - a] if 254 - a < tints.size() else null
		if tint == null:
			continue
		# giữ nguyên đậm nhạt của nét vẽ, chỉ thay màu nền
		var lum := data[p] * 0.299 + data[p + 1] * 0.587 + data[p + 2] * 0.114
		data[p] = mini(255, int(tint.r * lum * 255.0))
		data[p + 1] = mini(255, int(tint.g * lum * 255.0))
		data[p + 2] = mini(255, int(tint.b * lum * 255.0))
	if _cells.size() > 900:
		_cells.clear()
	_cells[key] = {"img": Image.create_from_data(used.size.x, used.size.y, false, Image.FORMAT_RGBA8, data), "at": used.position}
	return _cells[key]
