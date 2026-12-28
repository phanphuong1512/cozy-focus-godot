class_name FaceCam
extends Node

# Webcam tùy chọn: cho biết còn ai ngồi trước máy không. Ảnh chỉ nằm trong bộ nhớ, không ghi ra đĩa, không gửi đi.
# Godot 4.7.2 chưa đọc được webcam trên Windows (camera_win.cpp còn rỗng) nên ở đó luôn là MISSING.

signal changed

enum { OFF, STARTING, ON, MISSING, BLOCKED }

const SCAN_SEC: int = 3
const LOOK_DOWN_MS: int = 5 * 60_000 # cúi viết bài: không thấy mặt nhưng còn động đậy

var status: int = OFF
var here: bool = true

var _feed: CameraFeed
var _tex: CameraTexture
var _finder: FaceFinder
var _timer: Timer
var _waited: int = 0
var _since_scan: int = 0
var _frame_ms: int = 0
var _task: int = -1
var _last: Image
var _face := Rect2i()
var _face_ms: int = 0


static func supported() -> bool:
	return OS.get_name() in ["macOS", "Linux"]


func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.timeout.connect(_step)
	add_child(_timer)


func _exit_tree() -> void:
	stop()


## Webcam đang gửi hình thì mới được dùng để ngừng tính giờ.
func watching() -> bool:
	return status == ON


func start() -> void:
	if status != OFF:
		return
	here = true
	_waited = 0
	_since_scan = 0
	_frame_ms = 0
	_face_ms = 0
	_last = null
	CameraServer.monitoring_feeds = true
	_set_status(STARTING)
	_timer.start()
	_step()


func stop() -> void:
	if status == OFF:
		return
	_timer.stop()
	_drop_feed()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	CameraServer.monitoring_feeds = false
	_last = null
	here = true
	_set_status(OFF)


func _drop_feed() -> void:
	if _feed != null:
		_feed.frame_changed.disconnect(_on_frame)
		_feed.feed_is_active = false
	_feed = null
	_tex = null


func _set_status(s: int) -> void:
	if s != status:
		status = s
		changed.emit()


func _on_frame() -> void:
	_frame_ms = Time.get_ticks_msec()


func _step() -> void:
	_waited += 1
	if _feed == null:
		var feeds := CameraServer.feeds()
		if feeds.is_empty():
			if _waited > 5:
				_set_status(MISSING)
			return
		_feed = feeds[0]
		_feed.frame_changed.connect(_on_frame)
		if not _feed.formats.is_empty():
			_feed.set_format(0, {})
	elif CameraServer.feeds().find(_feed) < 0: # rút webcam
		_drop_feed()
		here = true
		_set_status(MISSING)
		return
	if not _feed.feed_is_active:
		_feed.feed_is_active = true # macOS trả về thất bại cho tới khi người dùng bấm cho phép
	if _frame_ms == 0 or Time.get_ticks_msec() - _frame_ms > 8000:
		if status == ON or _waited > 20:
			here = true
			_set_status(BLOCKED)
		return
	_set_status(ON)
	_since_scan += 1
	if _since_scan >= SCAN_SEC and _task < 0:
		_since_scan = 0
		_grab()


func _grab() -> void:
	if _tex == null:
		_tex = CameraTexture.new()
		_tex.camera_feed_id = _feed.get_id()
		_tex.which_feed = CameraServer.FEED_RGBA_IMAGE if _feed.get_datatype() in [CameraFeed.FEED_RGB, CameraFeed.FEED_YCBCR] else CameraServer.FEED_Y_IMAGE
		_tex.camera_is_active = true
	# đọc thẳng từ card hình nên cửa sổ thu nhỏ vẫn chạy
	var img := RenderingServer.texture_2d_get(_tex.get_rid())
	if img == null or img.is_empty():
		return
	if _finder == null:
		_finder = FaceFinder.new()
	_task = WorkerThreadPool.add_task(_look.bind(img, _finder))


func _look(img: Image, finder: FaceFinder) -> void: # luồng phụ
	var small := FaceFinder.shrink(img)
	_seen.call_deferred(small, finder.find(small))


func _seen(img: Image, face: Rect2i) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if status == ON:
		judge(img, face, Time.get_ticks_msec())


## Còn ở đó nếu thấy mặt, hoặc vừa thấy mặt trong 5 phút và chỗ đó còn động đậy.
func judge(img: Image, face: Rect2i, now: int) -> void:
	if face.has_area():
		_face = face
		_face_ms = now
		here = true
	else:
		# cúi xuống thì đầu và vai vẫn ở quanh khung cũ
		var around := _face.grow(_face.size.x / 2)
		here = _face_ms > 0 and now - _face_ms < LOOK_DOWN_MS and FaceFinder.moved(_last, img, around)
	_last = img
