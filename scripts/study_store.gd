extends Node

# Lịch sử học, streak, hồ sơ và bảng xếp hạng. GameStore gọi vào khi đồng hồ đổi; giao diện chỉ đọc.
# Khách chỉ lưu trên máy. Người đăng nhập Google được gửi lên server (server/study.js).

signal study_changed
signal board_changed

const STREAK_SEC: int = 25 * 60 # một ngày đạt từ mức này; khớp STREAK_SEC trong server/store.js
const MIN_SEC: int = 60 # bỏ dở ngắn hơn mức này thì không ghi
const AWAY_SEC: int = 60
const SAVE_SEC: int = 60
const BATCH: int = 200 # MAX_BATCH trong server/study.js
const DAY: int = 86400

const BADGES: Array = [
	{"icon": "timer", "name": "Khởi động", "need": "Học đủ 1 giờ", "key": "total", "goal": 3600},
	{"icon": "book", "name": "Mười giờ", "need": "Học đủ 10 giờ", "key": "total", "goal": 36000},
	{"icon": "lamp", "name": "Đèn khuya", "need": "Học đủ 50 giờ", "key": "total", "goal": 180000},
	{"icon": "crown", "name": "Trăm giờ", "need": "Học đủ 100 giờ", "key": "total", "goal": 360000},
	{"icon": "check", "name": "Phiên đầu tiên", "need": "Xong 1 phiên Pomodoro", "key": "done", "goal": 1},
	{"icon": "checklist", "name": "Đều tay", "need": "Xong 50 phiên Pomodoro", "key": "done", "goal": 50},
	{"icon": "trophy", "name": "Hai trăm phiên", "need": "Xong 200 phiên Pomodoro", "key": "done", "goal": 200},
	{"icon": "fire", "name": "Ba ngày liền", "need": "Streak 3 ngày", "key": "best", "goal": 3},
	{"icon": "fire", "name": "Một tuần liền", "need": "Streak 7 ngày", "key": "best", "goal": 7},
	{"icon": "fire", "name": "Một tháng liền", "need": "Streak 30 ngày", "key": "best", "goal": 30},
	{"icon": "sun", "name": "Ngày chăm chỉ", "need": "Học 3 giờ trong một ngày", "key": "bestDay", "goal": 10800},
	{"icon": "sparkle", "name": "Ngày để đời", "need": "Học 6 giờ trong một ngày", "key": "bestDay", "goal": 21600},
]

var sessions: Array = [] # {id, day, hour, sec, done, cam, subject, endedAt, sent, bad}
var bio: String = ""
var goal_min: int = 100
var is_public: bool = false
var subject: String = ""
var use_cam: bool = false
var away: bool = false
var cam: FaceCam

var sync_state: String = "" # "", "syncing", "offline", "login"
var board: String = "week"
var board_data: Dictionary = {}
var board_state: String = "" # "", "loading", "error"

var panel_open: bool = false # bảng Học tập đang mở: phòng không nhận phím và chuột
var key: String = "" # tên file: khách dùng chung một file, mỗi tài khoản một file
var guest_key: String = "guest" # ba biến này chỉ để tools/check_study.gd chỉnh
var fake_ms: int = 0
var server_url: String = GameData.SERVER_URL

var _open: Dictionary = {}
var _pending_away: int = 0
var _goal_day: String = ""
var _profile_dirty: bool = false
const REFRESH_MS := 5000
var _refreshed_ms: int = -REFRESH_MS
var _fresh: bool = false # tài khoản lần đầu vào máy này: nhân vật trên server được ưu tiên
var _edited: Array = [] # bio, goal, public vừa sửa trên máy này; phần còn lại theo server
var _pulled: bool = false
var _sync_again: bool = false
var _day_sec: Dictionary = {}
var _total: int = 0
var _done: int = 0


func _ready() -> void:
	cam = FaceCam.new()
	add_child(cam)
	cam.changed.connect(_on_cam_changed)
	GameStore.auth_changed.connect(_switch_account)
	GameStore.pomodoro_updated.connect(_drive_cam)
	var t := Timer.new()
	t.wait_time = 60.0
	t.autostart = true
	t.timeout.connect(func(): if _needs_sync(): sync())
	add_child(t)
	_switch_account.call_deferred()


func _exit_tree() -> void:
	close()


# ===================================================================
# NGÀY GIỜ
# ===================================================================

func _now() -> int:
	return fake_ms if fake_ms > 0 else GameStore.now_ms()


func _local(ms: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(ms / 1000 + int(Time.get_time_zone_from_system()["bias"]) * 60)


func _day_of(ms: int) -> String:
	var d := _local(ms)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


func today() -> String:
	return _day_of(_now())


static func add_days(day: String, n: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(day) + n * DAY)


static func days_between(a: String, b: String) -> int:
	return int((Time.get_unix_time_from_datetime_string(b) - Time.get_unix_time_from_datetime_string(a)) / DAY)


## 0 là thứ Hai.
static func weekday(day: String) -> int:
	return (int(Time.get_datetime_dict_from_datetime_string(day, true)["weekday"]) + 6) % 7


# ===================================================================
# GHI PHIÊN HỌC (GameStore gọi)
# ===================================================================

## Một giây đồng hồ Focus vừa chạy. Trả về tin mừng (lên cấp, đạt mục tiêu) nếu có.
func tick() -> String:
	var now := _now()
	var day := _day_of(now)
	if not _open.is_empty() and str(_open["day"]) != day: # qua nửa đêm: cắt đôi, đoạn sau nhớ phần đã học để xét đủ phiên
		var before := int(_open["before"]) + int(_open["sec"])
		var id := str(_open["id"])
		_commit(false, true)
		_begin(now, before, id + "-b")
	if _open.is_empty():
		_begin(now, 0, GameStore._random_id(16))
	if not _count_second():
		return ""
	var news := ""
	var old_total := total_sec()
	_open["sec"] = int(_open["sec"]) + 1
	_open["endedAt"] = now
	if cam.watching():
		_open["cam_sec"] = int(_open["cam_sec"]) + 1
	if int(_open["sec"]) % SAVE_SEC == 0:
		save()
		study_changed.emit()
	if level_of(old_total + 1) > level_of(old_total):
		news = "Bạn vừa lên cấp %d!" % level_of(old_total + 1)
	if _goal_day != day and today_sec() >= goal_min * 60:
		_goal_day = day
		save()
		news = "Đạt mục tiêu %d phút hôm nay!" % goal_min
		study_changed.emit()
	return news


## Webcam đang bật mà không thấy ai quá một phút thì ngừng tính, trừ lại phút đã chờ.
func _count_second() -> bool:
	if not cam.watching() or cam.here:
		_pending_away = 0
		_set_away(false)
		return true
	if away:
		return false
	_pending_away += 1
	if _pending_away <= AWAY_SEC:
		return true
	for k in ["sec", "cam_sec"]:
		_open[k] = maxi(0, int(_open[k]) - AWAY_SEC)
	_set_away(true)
	return false


func _set_away(v: bool) -> void:
	if v != away:
		away = v
		study_changed.emit()


func _begin(now: int, before: int, id: String) -> void:
	_open = {
		"id": id, "day": _day_of(now), "hour": int(_local(now)["hour"]), "sec": 0, "cam_sec": 0,
		"before": before, "subject": subject, "endedAt": now,
	}


## Đồng hồ đếm về hết. Vào phòng lúc phiên sắp xong thì thời gian vẫn ghi nhưng không tính là một phiên.
func finish(total: int) -> void:
	if _open.is_empty():
		return
	var studied := int(_open["before"]) + int(_open["sec"])
	_commit(studied >= total * 0.8)
	sync()


## Phiên dừng giữa chừng: đặt lại, đổi chế độ, thoát, đổi tài khoản.
func close() -> void:
	if _open.is_empty():
		return
	_commit(false)
	sync()


## Đồng hồ vừa bị thay bằng đồng hồ của phòng. Tạm dừng hay lệch vài giây vẫn là phiên cũ.
func follow(old: Dictionary, new: Dictionary) -> void:
	if str(new.get("mode", "")) != "focus" or int(new.get("remainingSec", 0)) > int(old.get("remainingSec", 0)) + 5:
		close()


func _commit(done: bool, split: bool = false) -> void:
	var o := _open
	_open = {}
	_pending_away = 0
	_set_away(false)
	var sec := int(o["sec"])
	if sec > 0 and (done or split or sec + int(o["before"]) >= MIN_SEC):
		sessions.append({
			"id": o["id"], "day": o["day"], "hour": o["hour"], "sec": sec, "done": done,
			"cam": int(o["cam_sec"]) * 2 >= sec, "subject": o["subject"], "endedAt": o["endedAt"], "sent": false,
		})
	_recount()
	save()
	study_changed.emit()


# ===================================================================
# FILE TRÊN MÁY
# ===================================================================

func signed_in() -> bool:
	return not GameStore.user.is_empty() and not bool(GameStore.user.get("isGuest", true))


func _path(k: String) -> String:
	return "user://deskmates_study_%s.json" % k


func _switch_account() -> void:
	var next := str(GameStore.user.get("uid", "")).sha256_text().left(16) if signed_in() else guest_key
	if next == key:
		return
	if not key.is_empty() and not _open.is_empty():
		_commit(false) # chưa gửi: token lúc này đã là của tài khoản mới
	load_key(next)
	sync()


func load_key(k: String) -> void:
	key = k
	var d: Variant = GameStore._load_json(_path(k), {})
	var data: Dictionary = d if d is Dictionary else {}
	sessions = data.get("sessions", []) if data.get("sessions") is Array else []
	bio = str(data.get("bio", ""))
	goal_min = int(data.get("goal", 100))
	is_public = bool(data.get("public", false))
	subject = str(data.get("subject", ""))
	use_cam = bool(data.get("cam", false)) and FaceCam.supported()
	_goal_day = str(data.get("goalDay", ""))
	_fresh = bool(data.get("fresh", data.is_empty()))
	_profile_dirty = bool(data.get("dirty", false))
	_edited = data.get("edited", []) if data.get("edited") is Array else []
	_open = data.get("open", {}) if data.get("open") is Dictionary else {}
	_pulled = false
	sync_state = ""
	board_data = {}
	_recount()
	if not _open.is_empty(): # lần trước tắt đột ngột
		_commit(false)
	_drive_cam()
	study_changed.emit()


## Ghi ra file tạm rồi đổi tên: mất điện giữa chừng vẫn còn bản trước.
func save() -> void:
	var tmp := _path(key) + ".tmp"
	GameStore._save_json(tmp, {
		"sessions": sessions, "bio": bio, "goal": goal_min, "public": is_public, "subject": subject, "cam": use_cam,
		"goalDay": _goal_day, "dirty": _profile_dirty, "fresh": _fresh, "edited": _edited, "open": _open,
	})
	DirAccess.rename_absolute(tmp, _path(key))


func guest_sec() -> int:
	var n := 0
	if signed_in():
		for s in _guest_sessions():
			n += int(s.get("sec", 0))
	return n


func _guest_sessions() -> Array:
	var d: Variant = GameStore._load_json(_path(guest_key), {})
	return d["sessions"] if d is Dictionary and d.get("sessions") is Array else []


## Chuyển giờ học lúc làm khách trên máy này vào tài khoản.
func merge_guest() -> void:
	if not signed_in():
		return
	for s in _guest_sessions():
		s["sent"] = false
		sessions.append(s)
	sessions.sort_custom(func(a, b): return float(a["endedAt"]) < float(b["endedAt"]))
	_recount()
	save()
	var d: Dictionary = GameStore._load_json(_path(guest_key), {})
	d["sessions"] = []
	GameStore._save_json(_path(guest_key), d)
	study_changed.emit()
	sync()


# ===================================================================
# HỒ SƠ
# ===================================================================

func set_subject(s: String) -> void:
	subject = s.strip_edges().left(24)
	if not _open.is_empty() and int(_open["sec"]) < MIN_SEC:
		_open["subject"] = subject # vừa bấm giờ xong mới chọn môn
	save()
	study_changed.emit()


## Các môn đã dùng, mới nhất trước.
func recent_subjects(limit: int = 8) -> Array:
	var out: Array = []
	for i in range(sessions.size() - 1, -1, -1):
		var s := str(sessions[i].get("subject", ""))
		if not s.is_empty() and not out.has(s):
			out.append(s)
			if out.size() >= limit:
				break
	return out


func set_bio(text: String) -> void:
	bio = text.strip_edges().left(120)
	_edited.append("bio")
	_profile_edited()


func set_goal(minutes: int) -> void:
	goal_min = clampi(minutes, 25, 720)
	_edited.append("goal")
	_profile_edited()


func set_public(v: bool) -> void:
	is_public = v
	_edited.append("public")
	board_data = {}
	_profile_edited()


func set_use_cam(v: bool) -> void:
	use_cam = v
	save()
	_drive_cam()
	study_changed.emit()


## Hỏi lại server xem máy khác có vừa đổi nhân vật hay học thêm không.
func refresh() -> void:
	if not signed_in() or key == guest_key or sync_state == "login" or Time.get_ticks_msec() - _refreshed_ms < REFRESH_MS:
		return
	_refreshed_ms = Time.get_ticks_msec()
	_pulled = false
	sync()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN: # vừa chuyển từ máy hay tab khác sang
		refresh()


## Đang chờ xem tài khoản đã có nhân vật chưa.
func waiting_look() -> bool:
	return signed_in() and not _pulled and sync_state in ["", "syncing"]


## GameStore gọi khi tên hoặc nhân vật đổi.
func _profile_edited() -> void:
	_fresh = false
	_profile_dirty = true
	save()
	study_changed.emit()
	sync()


func delete_all() -> void:
	if signed_in():
		var res := await _call("/api/me", HTTPClient.METHOD_DELETE)
		if int(res.get("status", 0)) != 200:
			GameStore.show_toast("Chưa xóa được vì chưa kết nối máy chủ. Hãy thử lại.")
			return
	sessions = []
	_open = {}
	bio = ""
	is_public = false
	_profile_dirty = false
	_edited = []
	board_data = {}
	_goal_day = ""
	_recount()
	save()
	GameStore.show_toast("Đã xóa toàn bộ dữ liệu học")
	study_changed.emit()


# ===================================================================
# WEBCAM TÙY CHỌN
# ===================================================================

func _drive_cam() -> void:
	var p := GameStore.pomodoro
	if use_cam and bool(p.get("isRunning", false)) and str(p.get("mode", "")) == "focus":
		cam.start()
	else:
		cam.stop()


func _on_cam_changed() -> void:
	if cam.status == FaceCam.MISSING:
		GameStore.show_toast("Không tìm thấy webcam, giờ học vẫn được tính")
	elif cam.status == FaceCam.BLOCKED:
		GameStore.show_toast("Webcam không gửi hình, giờ học vẫn được tính")
	study_changed.emit()


# ===================================================================
# SỐ LIỆU
# ===================================================================

func _recount() -> void:
	_day_sec = {}
	_total = 0
	_done = 0
	for s in sessions:
		var sec := int(s.get("sec", 0))
		var d := str(s.get("day", ""))
		_day_sec[d] = int(_day_sec.get(d, 0)) + sec
		_total += sec
		_done += 1 if bool(s.get("done", false)) else 0


func day_sec(day: String) -> int:
	return int(_day_sec.get(day, 0)) + (int(_open["sec"]) if not _open.is_empty() and str(_open["day"]) == day else 0)


func today_sec() -> int:
	return day_sec(today())


func today_done() -> int:
	var d := today()
	var n := 0
	for i in range(sessions.size() - 1, -1, -1):
		if str(sessions[i]["day"]) == d and bool(sessions[i].get("done", false)):
			n += 1
	return n


func total_sec() -> int:
	return _total + (int(_open["sec"]) if not _open.is_empty() else 0)


## Lên cấp n cần n(n-1)/2 giờ.
static func level_of(sec: float) -> int:
	return int((1.0 + sqrt(1.0 + 8.0 * sec / 3600.0)) / 2.0 + 1e-9)


static func level_start(level: int) -> int:
	return level * (level - 1) / 2 * 3600


## {now, best}: chuỗi kết thúc hôm nay hoặc hôm qua, và chuỗi dài nhất từng có.
func streak() -> Dictionary:
	var days: Array = _day_sec.keys()
	if not _open.is_empty() and not days.has(_open["day"]):
		days.append(_open["day"])
	days.sort()
	var run := 0
	var best := 0
	var last := ""
	for d in days:
		if day_sec(d) < STREAK_SEC:
			continue
		run = run + 1 if not last.is_empty() and days_between(last, d) == 1 else 1
		best = maxi(best, run)
		last = d
	var alive := not last.is_empty() and days_between(last, today()) <= 1
	return {"now": run if alive else 0, "best": best, "today": last == today()}


## Các con số cho hồ sơ, cùng tên với phản hồi /api/profile.
func my_card() -> Dictionary:
	var best_day := today_sec()
	for d in _day_sec:
		best_day = maxi(best_day, int(_day_sec[d]))
	var st := streak()
	return {"total": total_sec(), "done": _done, "streak": st["now"], "best": st["best"], "bestDay": best_day}


func first_day() -> String:
	var out := today()
	for d in _day_sec:
		if str(d) < out:
			out = d
	return out


## Số liệu một kỳ: kind là week, month, year; back là lùi mấy kỳ.
func period(kind: String, back: int) -> Dictionary:
	var start := _period_start(kind, back)
	var end := _period_start(kind, back - 1) # ngày đầu kỳ sau
	var bars: Array = []
	if kind == "year":
		for m in 12:
			bars.append({"day": "%s-%02d" % [start.left(4), m + 1], "sec": 0})
		for d in _all_days(start, end):
			bars[int(str(d).substr(5, 2)) - 1]["sec"] += day_sec(d)
	else:
		for i in days_between(start, end):
			var d := add_days(start, i)
			bars.append({"day": d, "sec": day_sec(d)})
	var total := 0
	for b in bars:
		total += int(b["sec"])
	var hours: Array = []
	hours.resize(24)
	hours.fill(0)
	var subjects := {}
	var done := 0
	var tries := 0
	for s in sessions:
		var d := str(s["day"])
		if d < start or d >= end:
			continue
		hours[int(s["hour"]) % 24] += int(s["sec"])
		var name := str(s.get("subject", ""))
		subjects[name] = int(subjects.get(name, 0)) + int(s["sec"])
		done += 1 if bool(s.get("done", false)) else 0
		tries += 0 if str(s["id"]).ends_with("-b") else 1 # nửa sau của phiên qua đêm
	# kỳ này chưa hết thì chỉ so với chừng ấy ngày đầu của kỳ trước
	var elapsed := clampi(days_between(start, today()) + 1, 1, days_between(start, end))
	var prev_start := _period_start(kind, back + 1)
	var prev_end := start if back > 0 else mini_day(add_days(prev_start, elapsed), start)
	var prev := 0
	for d in _all_days(prev_start, prev_end):
		prev += day_sec(d)
	var prev_any := prev > 0 or not _all_days(prev_start, start).is_empty()
	return {
		"start": start, "end": add_days(end, -1), "bars": bars, "total": total, "avg": total / elapsed,
		"done": done, "rate": float(done) / tries if tries > 0 else 0.0, "tries": tries,
		"diff": total - prev, "has_prev": prev_any, "hours": hours, "subjects": subjects,
	}


static func mini_day(a: String, b: String) -> String:
	return a if a < b else b


func _all_days(from: String, to: String) -> Array:
	var out: Array = _day_sec.keys().filter(func(d): return str(d) >= from and str(d) < to)
	if not _open.is_empty() and str(_open["day"]) >= from and str(_open["day"]) < to and not out.has(_open["day"]):
		out.append(_open["day"])
	return out


func _period_start(kind: String, back: int) -> String:
	var t := today()
	if kind == "week":
		return add_days(t, -weekday(t) - back * 7)
	if kind == "year":
		return "%04d-01-01" % (int(t.left(4)) - back)
	var m := int(t.left(4)) * 12 + int(t.substr(5, 2)) - 1 - back
	return "%04d-%02d-01" % [m / 12, m % 12 + 1]


# ===================================================================
# SERVER
# ===================================================================

func _call(path: String, method: int = HTTPClient.METHOD_GET, body: Variant = null) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 90.0 # máy chủ ngủ khi vắng, cần khoảng một phút để thức
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json"])
	var token := str(GameStore.user.get("token", ""))
	if signed_in() and not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var out := {}
	if http.request(server_url + path, headers, method, "" if body == null else JSON.stringify(body)) == OK:
		var r: Array = await http.request_completed
		var data: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[3].size() > 0 else null
		out = data if data is Dictionary else {}
		out["status"] = int(r[1])
	http.queue_free()
	return out


func _unsent() -> Array:
	return sessions.filter(func(s): return not bool(s.get("sent", false)) and not bool(s.get("bad", false)))


func _needs_sync() -> bool:
	return signed_in() and sync_state != "login" and (not _pulled or _profile_dirty or not _unsent().is_empty())


func _set_sync(s: String) -> void:
	if s != sync_state:
		sync_state = s
		study_changed.emit()
		if s == "login" and GameStore.current_screen == "lobby": # đang trong phòng thì đợi về sảnh
			GameStore.expire_session.call_deferred()


## Gửi phiên chưa gửi và hồ sơ vừa sửa; lần đầu sau khi đăng nhập thì lấy lịch sử về.
func sync() -> void:
	if not _needs_sync() or not is_inside_tree():
		return
	if sync_state == "syncing":
		_sync_again = true
		return
	if str(GameStore.user.get("token", "")).is_empty():
		_set_sync("login")
		return
	var k := key
	_set_sync("syncing")
	var state := await _sync_once(k)
	if k != key: # đã đổi tài khoản trong lúc chờ
		return
	_set_sync(state)
	if _sync_again:
		_sync_again = false
		if state.is_empty():
			sync()


func _sync_once(k: String) -> String:
	while true:
		var part := _unsent().slice(0, BATCH)
		if part.is_empty():
			break
		var res := await _call("/api/me/sessions", HTTPClient.METHOD_POST, {"sessions": part.map(_wire)})
		if k != key or int(res.get("status", 0)) != 200:
			return _failure(res)
		var ok: Array = res.get("accepted", [])
		var refused := {}
		for r in res.get("rejected", []):
			refused[str(r.get("id", ""))] = str(r.get("reason", ""))
		for s in part:
			var id := str(s["id"])
			if ok.has(id):
				s["sent"] = true
			elif refused.get(id) == "overlap":
				sessions.erase(s) # khung giờ này đã được tính từ máy khác
			else:
				s["bad"] = true # đồng hồ máy sai hoặc để quá 30 ngày: chỉ giữ trên máy này
		_recount()
		save()
	if not _pulled:
		var res := await _call("/api/me")
		if k != key or int(res.get("status", 0)) != 200:
			return _failure(res)
		_take_history(res)
	if _profile_dirty:
		_profile_dirty = false
		var sending := _edited
		_edited = []
		var p := GameStore.local_player
		var res := await _call("/api/me/profile", HTTPClient.METHOD_POST, {
			"name": p.get("name", ""), "outfit": p.get("outfit", ""), "tintColor": p.get("tintColor", ""),
			"customAvatar": p.get("customAvatar", {}), "bio": bio, "goal": goal_min, "public": is_public,
		})
		if k != key:
			return ""
		if int(res.get("status", 0)) != 200:
			_profile_dirty = true
			_edited.append_array(sending)
			save()
			return _failure(res)
		save()
	return ""


func _failure(res: Dictionary) -> String:
	return "login" if int(res.get("status", 0)) == 401 else "offline"


func _wire(s: Dictionary) -> Dictionary:
	var out := {}
	for f in ["id", "day", "hour", "sec", "done", "cam", "subject", "endedAt"]:
		out[f] = s.get(f)
	return out


func _take_history(res: Dictionary) -> void:
	_pulled = true
	var mine: Array = []
	var known := {}
	for s in res.get("sessions", []):
		s["sent"] = true
		known[str(s["id"])] = true
		mine.append(s)
	for s in sessions:
		if not bool(s.get("sent", false)) and not known.has(str(s["id"])):
			mine.append(s)
	mine.sort_custom(func(a, b): return float(a["endedAt"]) < float(b["endedAt"]))
	sessions = mine
	var p: Variant = res.get("profile")
	if p is Dictionary:
		var data: Dictionary = p.get("data", {})
		if not _edited.has("bio"):
			bio = str(data.get("bio", bio))
		if not _edited.has("goal"):
			goal_min = int(data.get("goal", goal_min))
		if not _edited.has("public"):
			is_public = bool(p.get("public", false))
		# nhân vật đi theo tài khoản: lấy bản trên server, trừ khi máy này vừa sửa mà chưa gửi
		if (not _profile_dirty or _fresh or not GameStore.has_customized_character) and GameStore.has_look(data):
			var first := not GameStore.has_customized_character
			var look := {}
			for f in ["name", "outfit", "tintColor", "customAvatar"]:
				if data.has(f) and data[f] != GameStore.local_player.get(f):
					look[f] = data[f]
			if not look.is_empty():
				GameStore.update_local_profile(look)
			if first: # đang bị hỏi chọn nhân vật; còn người tự mở bảng thì để yên
				GameStore.set_show_profile_modal(false)
			_profile_dirty = false
	if _fresh and GameStore.has_customized_character: # tài khoản chưa có nhân vật: gửi nhân vật ở máy này
		_profile_dirty = true
	_fresh = false
	_recount()
	save()
	study_changed.emit()


func load_board(which: String) -> void:
	board = which
	board_state = "loading"
	board_changed.emit()
	if _needs_sync():
		sync()
	while sync_state == "syncing": # vừa bấm tham gia: chờ server biết đã
		await study_changed
	if board != which:
		return
	var res := await _call("/api/leaderboard?board=" + which)
	if board != which:
		return
	board_state = "" if int(res.get("status", 0)) == 200 else "error"
	if board_state.is_empty():
		board_data = res
	board_changed.emit()


## Hồ sơ công khai của người khác; rỗng nếu họ không tham gia hoặc không có mạng.
func fetch_card(id: String) -> Dictionary:
	var res := await _call("/api/profile?id=" + id.uri_encode())
	return res if int(res.get("status", 0)) == 200 else {}
