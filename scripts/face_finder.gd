class_name FaceFinder
extends RefCounted

# Tìm mặt người trong ảnh xám bằng bộ cây quyết định pico (Nenad Markus, MIT, xem data/facefinder.txt).
# Chỉ cho biết có mặt ở đâu, không nhận ra là ai.

const HEIGHT: int = 120 # thu ảnh về chiều cao này trước khi tìm
const MIN_FACE: float = 24.0
const MIN_SCORE: float = 10.0

var _depth: int
var _trees: int
var _codes := PackedInt32Array()
var _leaves := PackedFloat32Array()
var _limits := PackedFloat32Array()


func _init() -> void:
	var b := FileAccess.get_file_as_bytes("res://data/facefinder.bin")
	_depth = b.decode_s32(8)
	_trees = b.decode_s32(12)
	var n := 1 << _depth
	var p := 16
	for t in _trees:
		_codes.append_array([0, 0, 0, 0])
		for i in 4 * n - 4:
			_codes.append(b.decode_s8(p + i))
		p += 4 * n - 4
		for i in n:
			_leaves.append(b.decode_float(p + 4 * i))
		_limits.append(b.decode_float(p + 4 * n))
		p += 4 * n + 4


## Ảnh xám cao HEIGHT, một byte mỗi điểm.
static func shrink(img: Image) -> Image:
	var small := img.duplicate() as Image
	if small.get_format() != Image.FORMAT_R8: # macOS đưa thẳng kênh sáng ở dạng R8
		small.convert(Image.FORMAT_L8)
	small.resize(maxi(1, roundi(float(HEIGHT) * small.get_width() / small.get_height())), HEIGHT, Image.INTERPOLATE_TRILINEAR)
	small.clear_mipmaps()
	return small


## Khung vuông quanh mặt rõ nhất, hoặc khung rỗng.
func find(img: Image) -> Rect2i:
	var px := img.get_data()
	var w := img.get_width()
	var h := img.get_height()
	var hits: Array[Vector4] = []
	var best := Vector4.ZERO
	var s := MIN_FACE
	while s <= h:
		var size := int(s)
		var step := maxi(size / 10, 1)
		var edge := size / 2 + 1
		for r in range(edge, h - edge + 1, step):
			for c in range(edge, w - edge + 1, step):
				var q := _score(r, c, size, px, w)
				if q > 0.0:
					hits.append(Vector4(c, r, size, q))
					if q > best.w:
						best = hits[-1]
		s *= 1.15
	# mặt thật được nhiều khung chồng nhau cùng nhận; nhận nhầm thường chỉ có một
	var total := 0.0
	for hit in hits:
		if absf(hit.x - best.x) < best.z * 0.5 and absf(hit.y - best.y) < best.z * 0.5:
			total += hit.w
	if total < MIN_SCORE:
		return Rect2i()
	return Rect2i(int(best.x - best.z / 2), int(best.y - best.z / 2), int(best.z), int(best.z))


func _score(r: int, c: int, s: int, px: PackedByteArray, w: int) -> float:
	r *= 256
	c *= 256
	var n := 1 << _depth
	var root := 0
	var sum := 0.0
	for t in _trees:
		var i := 1
		for d in _depth:
			var k := root + 4 * i
			var a := px[((r + _codes[k] * s) >> 8) * w + ((c + _codes[k + 1] * s) >> 8)]
			var b := px[((r + _codes[k + 2] * s) >> 8) * w + ((c + _codes[k + 3] * s) >> 8)]
			i = 2 * i + (1 if a <= b else 0)
		sum += _leaves[n * t + i - n]
		if sum <= _limits[t]:
			return -1.0
		root += 4 * n
	return sum - _limits[_trees - 1]


## Có gì động đậy trong khung giữa hai ảnh cùng cỡ không.
static func moved(before: Image, after: Image, area: Rect2i) -> bool:
	if before == null or before.get_size() != after.get_size():
		return false
	var box := area.intersection(Rect2i(Vector2i.ZERO, after.get_size()))
	if not box.has_area():
		return false
	var a := before.get_data()
	var b := after.get_data()
	var w := after.get_width()
	var changed := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if absi(a[y * w + x] - b[y * w + x]) > 14: # nhiễu của webcam nhỏ hơn mức này
				changed += 1
	return changed > box.get_area() * 0.04
