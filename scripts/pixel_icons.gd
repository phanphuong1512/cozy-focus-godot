extends Node

# Vẽ to rồi để mipmap thu lại, để icon hiện ở cỡ lẻ vẫn đều nét.
const SCALE: int = 6
const CELL: int = 24
const COLS: int = 10 # như COLS trong tools/build_icons.py
const SHEET: String = "res://sprites/ui/icons"

var _names: Array = []
var _sheet: Image
var _cache: Dictionary = {}

const COLORED_ICONS: Dictionary = {
	"tomato": {
		"palette": {
			"o": "#170f0b",
			"g": "#5ea85a",
			"h": "#90d484",
			"r": "#d95343",
			"l": "#f58a78",
			"d": "#9c3028",
		},
		"grid": [
			".......oo.......",
			".....oohhoo.....",
			"....ohggggho....",
			"...oooggggooo...",
			"..orrrrrrrrrro..",
			".orllrrrrrrrrro.",
			".orllrrrrrrrrdo.",
			"orrlrrrrrrrrrrdo",
			"orrrrrrrrrrrrrdo",
			"orrrrrrrrrrrrddo",
			".orrrrrrrrrdddo.",
			".oddddddddddddo.",
			"..oddddddddddo..",
			"...oooooooooo...",
			"................",
			"................",
		],
	},
	"google": {
		"palette": {
			"o": "#2c221d",
			"r": "#ea4335",
			"y": "#fbbc05",
			"g": "#34a853",
			"b": "#4285f4",
		},
		"grid": [
			"................",
			".....oooooo.....",
			"...oorrrrrroo...",
			"..orrrrrrrrrro..",
			".oyyyoooorrrro..",
			".oyyyo....ooo...",
			"oyyyyo..........",
			"oyyyyo..ooooooo.",
			"oyyyyo..obbbbbbo",
			".oyyyo....oooobo",
			".ogggo......obbo",
			"..ogggoo...obbbo",
			"...oggggggbbbbo.",
			"....oooggggboo..",
			"......oooooo....",
			"................",
		],
	},
}


func _ready() -> void:
	_names = JSON.parse_string(FileAccess.get_file_as_string(SHEET + ".json"))
	_sheet = (load(SHEET + ".png") as Texture2D).get_image()
	_sheet.convert(Image.FORMAT_RGBA8)


func get_icon(icon_name: String, tint: Color = Color("#f7ebd9")) -> ImageTexture:
	var key := "%s|%s" % [icon_name, tint.to_html(true)]
	if _cache.has(key):
		return _cache[key]
	var i := _names.find(icon_name)
	if i < 0:
		push_error("Không có icon " + icon_name)
		i = _names.find("sparkle")
	var img := _sheet.get_region(Rect2i(i % COLS * CELL, i / COLS * CELL, CELL, CELL))
	if tint != Color.WHITE:
		for y in range(CELL):
			for x in range(CELL):
				if img.get_pixel(x, y).a > 0.5:
					img.set_pixel(x, y, tint)
	return _store(key, img)


func _store(key: String, img: Image) -> ImageTexture:
	img.resize(img.get_width() * SCALE, img.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	img.generate_mipmaps()
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## Icon đã có màu sẵn.
func get_colored_icon(icon_name: String) -> ImageTexture:
	if not COLORED_ICONS.has(icon_name):
		return get_icon("sun_color" if icon_name == "sun" else icon_name, Color.WHITE)
	var key := "col|" + icon_name
	if _cache.has(key):
		return _cache[key]
	var spec: Dictionary = COLORED_ICONS[icon_name]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var ch := str(spec["grid"][y])[x]
			if ch != ".":
				img.set_pixel(x, y, Color(str(spec["palette"][ch])))
	return _store(key, img)


func get_reaction_texture(raw_emote: String) -> ImageTexture:
	match raw_emote:
		"❤️":
			return get_colored_icon("react_heart")
		"✨":
			return get_colored_icon("react_star")
		"🔥":
			return get_colored_icon("react_fire")
		"☕":
			return get_colored_icon("react_coffee")
		"👏":
			return get_colored_icon("react_clap")
		"💤":
			return get_colored_icon("react_zzz")
		_:
			return get_colored_icon("react_heart")
