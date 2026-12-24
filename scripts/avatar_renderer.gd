extends Node

# Avatar tự tạo = một nhân vật có sẵn được đổi màu tóc, da, áo, quần theo mask.png.
# mask.png và FRAMES do tools/build_characters.py tạo; thứ tự phải khớp.
const FRAMES: Array = [
	"idle_se", "idle_nw", "walk_se_0", "walk_se_1", "walk_se_2", "walk_se_3",
	"walk_nw_0", "walk_nw_1", "walk_nw_2", "walk_nw_3",
	"sit_typing_se", "sit_typing_nw", "sit_chill_se", "sit_floor_se", "avatar",
]
const PARTS: Array = ["", "hairColor", "skinTone", "topColor", "bottomColor"]
const CELL_W: int = 180

var _tex_cache: Dictionary = {}
var _part_lum: Dictionary = {}


func look_of(config: Dictionary) -> String:
	var base := str(config.get("base", ""))
	if GameData.is_iso_character(base) and base != "custom":
		return base
	# avatar lưu từ bản cũ chỉ có kiểu tóc
	return str(GameData.LEGACY_HAIR_LOOKS.get(str(config.get("hairStyle", "")), "c4"))


func get_custom_avatar_texture(frame: String, config: Dictionary) -> Texture2D:
	var look := look_of(config)
	var colors: Array = PARTS.map(func(part: String) -> String: return str(config.get(part, "original")))
	var key := "%s|%s|%s" % [look, frame, "|".join(colors)]
	if _tex_cache.has(key):
		return _tex_cache[key]

	var dir := "res://sprites/characters/%s/" % look
	var img := GameData.get_image(dir + frame + ".png").duplicate() as Image
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var mask := GameData.get_image(dir + "mask.png")
	var lums := _get_part_lums(look, mask)
	var x0 := FRAMES.find(frame) * CELL_W

	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var part := _part_at(mask, x0 + x, y)
			if part == 0 or not colors[part].begins_with("#"):
				continue
			var src := img.get_pixel(x, y)
			var shade := clampf(src.get_luminance() / float(lums[part]), 0.4, 1.35)
			var c := Color(str(colors[part])) * shade
			img.set_pixel(x, y, Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), src.a))

	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	if _tex_cache.size() > 350:
		_tex_cache.clear()
	_tex_cache[key] = tex
	return tex


func _part_at(mask: Image, x: int, y: int) -> int:
	return roundi(mask.get_pixel(x, y).r * 255.0 / 60.0)


# Độ sáng trung bình của từng vùng ở dáng đứng, để mọi dáng đổi màu cùng một mức.
func _get_part_lums(look: String, mask: Image) -> Array:
	if _part_lum.has(look):
		return _part_lum[look]
	var idle := GameData.get_image("res://sprites/characters/%s/idle_se.png" % look)
	var sums := [0.0, 0.0, 0.0, 0.0, 0.0]
	var counts := [0, 0, 0, 0, 0]
	for y in range(idle.get_height()):
		for x in range(CELL_W):
			var part := _part_at(mask, x, y)
			sums[part] += idle.get_pixel(x, y).get_luminance()
			counts[part] += 1
	for i in range(sums.size()):
		sums[i] = maxf(sums[i] / maxi(counts[i], 1), 0.05)
	_part_lum[look] = sums
	return sums
