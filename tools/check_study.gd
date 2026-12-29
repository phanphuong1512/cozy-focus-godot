# Kiểm lịch sử học, streak, số liệu, webcam và đồng bộ, không đụng dữ liệu thật của máy.
#   godot --headless --path . --script tools/check_study.gd
# Kiểm cả đồng bộ: chạy server cục bộ với SESSION_SECRET=check rồi thêm SERVER=http://127.0.0.1:3001
# Kiểm nhận mặt: thêm FACE=<ảnh có một mặt nhìn thẳng>
extends SceneTree

var st; var gs; var bad := 0
var t0: int

func ok(name: String, got, want) -> void:
	if str(got) != str(want):
		bad += 1
		print("SAI  %s: ra %s, cần %s" % [name, got, want])
	else:
		print("đúng %s" % name)

## Học n giây liền kể từ giờ hiện tại của đồng hồ giả.
func study(n: int) -> void:
	for i in n:
		st.fake_ms += 1000
		st.tick()

func at(day: String, hm: String) -> void:
	var local := Time.get_unix_time_from_datetime_string(day + "T" + hm + ":00")
	st.fake_ms = (local - int(Time.get_time_zone_from_system()["bias"]) * 60) * 1000

func fresh(k := "selfcheck") -> void:
	wipe(k); st._open = {}; st.load_key(k); st._profile_dirty = false; st._goal_day = ""

func wipe(k: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(st._path(k)))

func _init() -> void:
	await process_frame
	await process_frame
	st = root.get_node("StudyStore"); gs = root.get_node("GameStore")
	gs.set_process(false); gs._lobby_poll_timer.stop()
	var user = gs.user
	gs.user = {"uid": "guest_x", "isGuest": true}
	fresh()

	at("2026-03-10", "09:00"); study(12 * 60); st.close()
	ok("bỏ dở 12 phút vẫn ghi", [st.today_sec(), st.today_done()], [720, 0])
	study(40); st.close()
	ok("dưới 60 giây không ghi", st.today_sec(), 720)

	fresh(); at("2026-03-10", "23:50"); study(25 * 60); st.finish(1500)
	ok("qua nửa đêm", [st.day_sec("2026-03-10"), st.day_sec("2026-03-11"), st._done], [599, 901, 1])
	ok("phiên qua đêm chỉ là một lần thử", st.period("week", 0)["rate"], 1.0)

	fresh(); at("2026-03-10", "09:00")
	gs.pomodoro = {"mode": "focus", "isRunning": true, "remainingSec": 1500, "totalSec": 1500, "syncedWithRoom": true}
	for i in 480: st.fake_ms += 1000; gs.tick_pomodoro()
	gs._dispatch_socket_event("pomodoro:updated", {"mode": "focus", "isRunning": false, "remainingSec": 1019, "totalSec": 1500})
	ok("người khác tạm dừng: vẫn phiên cũ", st._open.is_empty(), false)
	gs._dispatch_socket_event("pomodoro:updated", {"mode": "focus", "isRunning": false, "remainingSec": 1500, "totalSec": 1500})
	ok("người khác đặt lại: 8 phút được ghi", [st._open.is_empty(), st.today_sec(), st.sessions.size()], [true, 480, 1])
	gs.pomodoro = {"mode": "focus", "isRunning": true, "remainingSec": 1500, "totalSec": 1500, "syncedWithRoom": true}
	for i in 1500: st.fake_ms += 1000; gs.tick_pomodoro()
	ok("hết phiên", [gs.pomodoro["mode"], st.today_done(), st.today_sec()], ["short_break", 1, 1980])
	for i in 100: gs.pomodoro["isRunning"] = true; gs.tick_pomodoro()
	ok("giờ nghỉ không tính", st.today_sec(), 1980)
	study(300); st.finish(1500)
	ok("vào lúc cuối phiên: ghi giờ, không tính phiên", [st.today_done(), st.today_sec()], [1, 2280])

	# giờ thật: khung hình thưa vẫn đếm đủ, máy ngủ thì đồng hồ trôi mà không cộng giờ học
	fresh(); at("2026-03-10", "09:00")
	gs.pomodoro = {"mode": "focus", "isRunning": true, "remainingSec": 1500, "totalSec": 1500, "syncedWithRoom": false}
	gs._clock_ms = 0; gs._run_clock(); gs._clock_ms -= 30_000; gs._run_clock()
	ok("đứng 30 giây", [gs.pomodoro["remainingSec"], st.today_sec()], [1470, 30])
	gs._run_clock(); ok("không đếm hai lần", gs.pomodoro["remainingSec"], 1470)
	gs._clock_ms -= 600_000; gs._run_clock()
	ok("máy ngủ 10 phút", [gs.pomodoro["remainingSec"], st.today_sec(), gs.pomodoro["isRunning"]], [870, 30, true])
	gs._clock_ms -= 1200_000; gs._run_clock(); gs._run_clock()
	ok("ngủ qua lúc hết phiên", [gs.pomodoro["mode"], gs.pomodoro["isRunning"], gs.pomodoro["remainingSec"], st.today_done()], ["short_break", false, 300, 0])
	fresh(); at("2026-03-10", "09:00"); study(1500); st.finish(1500); study(2280 - 1500)

	study(130); st._open["id"] = "crash"; var open = st._open.duplicate(); st._open = {}; st.load_key("selfcheck")
	ok("tắt đột ngột mất tối đa 60 giây", st.today_sec(), 2280 + 120)

	fresh()
	for d in ["2026-03-01", "2026-03-02", "2026-03-03", "2026-03-04", "2026-03-08", "2026-03-09"]:
		at(d, "09:00"); study(1500); st.finish(1500)
	at("2026-03-10", "08:00")
	ok("streak hôm nay chưa học", st.streak(), {"now": 2, "best": 4, "today": false})
	study(1499)
	ok("24:59 chưa đạt ngày", st.streak()["today"], false)
	study(1)
	ok("đúng 25 phút thì đạt", st.streak(), {"now": 3, "best": 4, "today": true})
	st.finish(1500); at("2026-03-12", "08:00")
	ok("bỏ một ngày", st.streak(), {"now": 0, "best": 4, "today": false})

	at("2026-03-11", "20:00") # thứ Tư; tuần từ 09
	st.subject = "Toán"; study(1500); st.finish(1500)
	var w = st.period("week", 0)
	ok("tuần", [w["start"], w["end"], w["total"], w["avg"], w["done"], w["bars"].size()], ["2026-03-09", "2026-03-15", 4500, 1500, 3, 7])
	ok("so với ba ngày đầu tuần trước", w["diff"], 4500 - 1500 * 3)
	ok("tuần trước lấy đủ", [st.period("week", 1)["total"], st.period("week", 2)["has_prev"]], [6000, false])
	ok("giờ và môn", [w["hours"][20], w["subjects"]], [1500, {"": 3000, "Toán": 1500}])
	ok("tháng và năm", [st.period("month", 0)["bars"].size(), st.period("month", 2)["start"], st.period("year", 0)["bars"][2]["sec"], st.period("year", 0)["bars"].size()], [31, "2026-01-01", 12000, 12])
	ok("cấp độ", [st.level_of(0), st.level_of(3599), st.level_of(3600), st.level_of(3 * 3600), st.level_start(3), st.level_of(st.level_start(20)), st.level_of(st.level_start(20) - 1)], [1, 1, 2, 3, 10800, 20, 19])

	fresh(); at("2026-03-10", "09:00"); st.goal_min = 25
	study(1499); ok("tin đạt mục tiêu", st.tick(), "Đạt mục tiêu 25 phút hôm nay!")
	study(1); ok("chỉ báo một lần", st.tick(), "")

	# webcam giả: chỉ đặt trạng thái, không mở thiết bị
	fresh(); st.cam.status = 2; st.cam.here = true
	study(300); st.cam.here = false; study(30); st.cam.here = true; study(1)
	ok("khuất 30 giây vẫn tính", st.today_sec(), 331)
	st.cam.here = false; study(60); ok("chờ một phút", [st.away, st.today_sec()], [false, 391])
	study(60); ok("vắng: trừ phút chờ", [st.away, st.today_sec()], [true, 331])
	st.cam.here = true; study(10); ok("quay lại", [st.away, st.today_sec()], [false, 341])
	st.close(); ok("phiên có webcam", st.sessions[-1]["cam"], true)
	st.cam.status = 0; study(100); st.close(); ok("không webcam vẫn tính đủ", [st.today_sec(), st.sessions[-1]["cam"]], [441, false])

	var a := Image.create(160, 120, false, Image.FORMAT_L8); a.fill(Color(.4, .4, .4))
	var b := a.duplicate(); b.fill_rect(Rect2i(60, 40, 20, 20), Color(.7, .7, .7))
	var c = st.cam
	c.judge(a, Rect2i(50, 30, 40, 40), 1000); ok("thấy mặt", c.here, true)
	c.judge(b, Rect2i(), 4000); ok("cúi xuống, còn động", c.here, true)
	c.judge(b, Rect2i(), 7000); ok("im lìm, không mặt", c.here, false)
	c.judge(a, Rect2i(), 1000 + 301000); ok("quá 5 phút không thấy mặt", c.here, false)
	c.here = true
	if OS.has_environment("FACE"):
		var finder = load("res://scripts/face_finder.gd").new()
		var img := Image.load_from_file(OS.get_environment("FACE"))
		var small: Image = finder.shrink(img)
		var ms := Time.get_ticks_msec()
		ok("tìm thấy mặt", finder.find(small).has_area(), true)
		print("     quét mất %d ms, ảnh %s" % [Time.get_ticks_msec() - ms, small.get_size()])
		small.rotate_180(); ok("ảnh lộn ngược không phải mặt", finder.find(small).has_area(), false)
		ok("tường trống không phải mặt", finder.find(a).has_area(), false)

	if OS.has_environment("SERVER"):
		await sync_checks()
	st._open = {}; wipe(st.key); wipe("selfcheck")
	gs.user = user
	print("\n%s" % ("XONG, tất cả đúng" if bad == 0 else "%d CHỖ SAI" % bad))
	quit(bad)

func login(uid: String) -> void:
	var mac := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, "check".to_utf8_buffer(), uid.to_utf8_buffer())
	gs.user = {"uid": uid, "isGuest": false, "token": uid + "." + Marshalls.raw_to_base64(mac).replace("+", "-").replace("/", "_").replace("=", "")}

func sync_checks() -> void:
	st.server_url = OS.get_environment("SERVER")
	st.fake_ms = 0
	var now: int = gs.now_ms()
	var uid := "check%d" % now
	gs.user = {"uid": "g", "isGuest": true}; fresh("selfguest")
	st.fake_ms = now - 7200_000; study(1500); st.finish(1500)
	login(uid)
	st.guest_key = "selfguest"
	var url = st.server_url
	st.server_url = "http://127.0.0.1:9"; fresh("selfa")
	st.fake_ms = now - 3600_000; study(1500); st.finish(1500)
	await create_timer(1).timeout
	ok("mất mạng: giữ lại chờ gửi", [st.sync_state, st._unsent().size()], ["offline", 1])
	st.server_url = url; st.set_bio("chào"); st.set_goal(60)
	while st.sync_state == "syncing": await process_frame
	ok("có mạng lại thì gửi", [st.sync_state, st._unsent().size(), st.sessions.size()], ["", 0, 1])
	fresh("selfb"); st._profile_dirty = true; await st.sync() # máy đã có nhân vật riêng, không được xóa lời giới thiệu
	ok("máy khác thấy đủ", [st.total_sec(), st.streak()["best"], st.bio, st.goal_min], [1500, 1, "chào", 60])
	st.fake_ms = now - 3000_000; study(600); st.close()
	while st.sync_state == "syncing": await process_frame
	ok("hai máy cùng giờ chỉ tính một", [st.sessions.size(), st.total_sec()], [1, 1500])
	gs.user = {"uid": "g", "isGuest": true}; st._switch_account()
	st.fake_ms = now - 200_000; study(100); login(uid); st.key = "selfguest"; st._switch_account()
	ok("đăng nhập giữa phiên không gửi giờ của khách", [st.key != "selfguest", st.guest_sec()], [true, 1600])
	st.key = "selfb"; st.load_key("selfb"); await st.sync()
	st.set_public(true)
	await st.load_board("all") # ngay sau khi bấm tham gia, như nút trên bảng
	ok("lên bảng xếp hạng", [st.board_state, int(st.board_data["me"]["sec"]), st.board_data["me"].has("uid")], ["", 1500, false])
	var card = await st.fetch_card(st.board_data["me"]["id"])
	ok("hồ sơ công khai khớp số trên máy", [int(card["total"]), int(card["done"]), int(card["streak"]), int(card["best"]), int(card["bestDay"])], st.my_card().values())
	ok("còn giờ lúc làm khách", st.guest_sec(), 1600)
	st.merge_guest()
	while st.sync_state == "syncing": await process_frame
	ok("gộp vào tài khoản", [st.total_sec(), st.guest_sec(), st._unsent().size()], [3100, 0, 0])
	gs.current_screen = "game"; gs.user["token"] = "x.y"; st._pulled = false; await st.sync()
	ok("token hỏng thì mời đăng nhập lại", st.sync_state, "login")
	login(uid); st.sync_state = ""; await st.delete_all()
	ok("xóa hết", [st.sessions.size(), (await st._call("/api/me"))["sessions"].size(), (await st.fetch_card(card["id"])).is_empty()], [0, 0, true])
	wipe(uid.sha256_text().left(16))
	for k in ["selfa", "selfb", "selfguest"]: wipe(k)
	await look_checks("look%d" % now)

## Máy mới: quên nhân vật và tài khoản, như vừa cài game.
func new_device(uid: String, look := {}) -> void:
	wipe(uid.sha256_text().left(16))
	gs.local_player.merge({"name": "Người chơi", "outfit": "c1", "customAvatar": {}}, true)
	gs.local_player.merge(look, true)
	gs.has_customized_character = gs.has_look(gs.local_player)
	st.key = ""

func enter(uid: String) -> void:
	login(uid); var u: Dictionary = gs.user.merged({"name": "An"})
	gs.login_with_user(u); st._switch_account()
	while st.sync_state == "syncing" or st._needs_sync(): await process_frame

func look_checks(uid: String) -> void:
	var saved: Variant = gs._load_json(gs.PROFILE_FILE, null); var me: Dictionary = gs.local_player.duplicate(true)
	var auth: Variant = gs._load_json(gs.AUTH_STORAGE_FILE, null)
	var hair := func(): return str(gs.local_player["customAvatar"].get("hair", ""))
	new_device("g"); gs.login_as_guest("Bình")
	ok("khách mới phải chọn nhân vật", [gs.show_profile_modal, gs.has_customized_character, gs.local_player["name"]], [true, false, "Bình"])
	new_device(uid); await enter(uid)
	ok("tài khoản mới phải chọn nhân vật", [gs.show_profile_modal, gs.local_player["name"], (await st._call("/api/me"))["profile"]], [true, "An", null])
	gs.update_local_profile({"name": "An", "outfit": "custom", "customAvatar": {"v": "2", "hair": "long"}}); gs.set_show_profile_modal(false)
	while st.sync_state == "syncing" or st._needs_sync(): await process_frame
	new_device(uid); await enter(uid)
	ok("máy mới lấy lại nhân vật, không hỏi lại", [gs.show_profile_modal, hair.call()], [false, "long"])
	new_device(uid, {"outfit": "custom", "customAvatar": {"v": "2", "hair": "bob"}}); await enter(uid)
	ok("nhân vật lúc làm khách không đè tài khoản", [hair.call(), (await st._call("/api/me"))["profile"]["data"]["customAvatar"]["hair"]], ["long", "long"])
	var elsewhere := func(h: String, n: String): await st._call("/api/me/profile", HTTPClient.METHOD_POST, {"name": n, "outfit": "custom", "tintColor": "#e8a856", "customAvatar": {"v": "2", "hair": h}, "bio": "", "goal": 100, "public": false})
	var again := func():
		st._refreshed_ms = -st.REFRESH_MS; st.refresh()
		while st.sync_state == "syncing" or st._needs_sync(): await process_frame
	await elsewhere.call("part", "An 2"); gs.show_profile_modal = true; await again.call()
	ok("máy khác đổi nhân vật thì máy này theo", [hair.call(), gs.local_player["name"], gs.show_profile_modal, st._profile_dirty], ["part", "An 2", true, false])
	var url = st.server_url; st.server_url = "http://127.0.0.1:9"
	gs.update_local_profile({"customAvatar": {"v": "2", "hair": "bob"}})
	while st.sync_state == "syncing": await process_frame
	st.server_url = url; await again.call()
	ok("sửa lúc mất mạng không bị bản cũ đè", [hair.call(), (await st._call("/api/me"))["profile"]["data"]["customAvatar"]["hair"]], ["bob", "bob"])
	var other := uid + "b"
	new_device(other, {"outfit": "custom", "customAvatar": {"v": "2", "hair": "bob"}}); await enter(other)
	ok("tài khoản chưa có thì nhận nhân vật ở máy", (await st._call("/api/me"))["profile"]["data"]["customAvatar"]["hair"], "bob")
	for id in [uid, other]:
		login(id); await st._call("/api/me", HTTPClient.METHOD_DELETE); wipe(id.sha256_text().left(16))
	gs.local_player = me
	for f in [[gs.PROFILE_FILE, saved], [gs.AUTH_STORAGE_FILE, auth]]:
		if f[1] == null: DirAccess.remove_absolute(ProjectSettings.globalize_path(f[0]))
		else: gs._save_json(f[0], f[1])
