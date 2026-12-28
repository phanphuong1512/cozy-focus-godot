class_name StudyPanel
extends Control

# Bảng Học tập: Hồ sơ, Thống kê, Xếp hạng. Chỉ đọc StudyStore; dùng lại nút, thẻ và màu của ui_manager.gd.

const WIDTH: float = 860.0
const TABS: Array = [["me", "Hồ sơ"], ["stats", "Thống kê"], ["board", "Xếp hạng"]]
const KINDS: Array = [["week", "Tuần"], ["month", "Tháng"], ["year", "Năm"]]
const BOARDS: Array = [["week", "Tuần này"], ["month", "Tháng này"], ["all", "Mọi lúc"], ["streak", "Streak"]]
const WEEKDAYS: Array = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
const RANK_TITLES: Array = ["Tân binh", "Chăm chỉ", "Miệt mài", "Bền bỉ", "Mọt sách", "Học giả"]

var ui # ui_manager.gd
var _tab: String = "me"
var _kind: String = "week"
var _back: int = 0
var _card: Dictionary = {} # hồ sơ người khác đang xem
var _card_loading: bool = false
var _confirm_delete: bool = false
var _dirty: bool = false

var _tab_btns: Dictionary = {}
var _title: Label
var _tabs_row: Control
var _back_btn: Button
var _sync_lbl: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _foot: VBoxContainer # đứng yên dưới phần cuộn


func setup(p_ui) -> void:
	ui = p_ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("#0c0704", 0.72)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ui._px_panel(ui.COL_PANEL, ui.COL_BORDER_WOOD, 22, 16, 7))
	center.add_child(card)
	var v := _col(card, 12)

	var hdr := _row(v, 10)
	_back_btn = ui._icon_btn(PixelIcons.get_icon("left", ui.COL_TEXT_GOLD), "Quay lại", ui.COL_BTN_WARM, ui.COL_BTN_WARM_HOV, Color.TRANSPARENT, 30, 16)
	_back_btn.pressed.connect(_leave_card)
	hdr.add_child(_back_btn)
	_title = ui._title("Học tập", 18)
	hdr.add_child(_title)
	_sync_lbl = ui._lbl("", 12, ui.COL_TEXT_MUTED)
	_sync_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sync_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hdr.add_child(_sync_lbl)
	var seg: HBoxContainer = ui._segments(hdr)
	_tabs_row = seg.get_parent()
	for t in TABS:
		var b: Button = ui._segment(t[1], show_tab.bind(t[0]))
		b.custom_minimum_size.x = 92
		seg.add_child(b)
		_tab_btns[t[0]] = b
	var close_b: Button = ui._icon_btn(PixelIcons.get_icon("close", ui.COL_TEXT_MUTED), "Đóng", Color.TRANSPARENT, ui.COL_BTN_GHOST_HOV, Color.TRANSPARENT, 28, 15)
	close_b.pressed.connect(close)
	hdr.add_child(close_b)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	var pad := MarginContainer.new() # chừa chỗ cho thanh cuộn
	pad.add_theme_constant_override("margin_right", 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pad)
	_body = _col(pad, 14)
	_foot = _col(v, 8)

	StudyStore.study_changed.connect(_refresh_soon)
	StudyStore.board_changed.connect(func(): if _tab == "board": _refresh_soon())
	resized.connect(_fit)


func open(tab: String = "me") -> void:
	_card = {}
	_card_loading = false
	_back = 0
	visible = true
	StudyStore.panel_open = true
	move_to_front()
	show_tab(tab)


## Hồ sơ công khai của người khác.
func open_card(id: String) -> void:
	if not visible:
		_tab = "" # mở thẳng từ phòng: quay lại là đóng
		visible = true
		StudyStore.panel_open = true
		move_to_front()
	_card = {}
	_card_loading = true
	_render()
	var res := await StudyStore.fetch_card(id)
	if not _card_loading:
		return
	_card_loading = false
	if res.is_empty():
		GameStore.show_toast("Chưa mở được hồ sơ này")
		_leave_card()
		return
	_card = res
	_render()


func close() -> void:
	visible = false
	StudyStore.panel_open = false
	_card = {}
	_card_loading = false
	_confirm_delete = false


func _leave_card() -> void:
	_card = {}
	_card_loading = false
	if _tab.is_empty():
		close()
	else:
		_render()


func show_tab(tab: String) -> void:
	_tab = tab
	_confirm_delete = false
	if tab == "board":
		StudyStore.load_board(StudyStore.board)
	_render()


func _fit() -> void:
	if _scroll != null:
		_scroll.custom_minimum_size = Vector2(minf(WIDTH, size.x - 70), clampf(size.y - 130 - _foot.get_combined_minimum_size().y, 200, 540))


## Hoãn tới cuối khung hình: ô đang gõ lưu lúc mất con trỏ, có khi ngay giữa lúc bảng đang vẽ lại.
func _refresh_soon() -> void:
	if visible and not _dirty:
		_dirty = true
		_refresh.call_deferred()


## Dữ liệu đổi: vẽ lại, trừ khi đang gõ dở trong bảng.
func _refresh() -> void:
	_dirty = false
	if not visible:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit and is_ancestor_of(f):
		_set_sync_text()
		return
	_render()


func _set_sync_text() -> void:
	_sync_lbl.text = {
		"syncing": "Đang đồng bộ...", "offline": "Chưa đồng bộ, sẽ thử lại", "login": "Đăng nhập lại để đồng bộ",
	}.get(StudyStore.sync_state, "") if StudyStore.signed_in() else ""


func _render() -> void:
	if not visible:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit and is_ancestor_of(f):
		f.release_focus()
	var at := _scroll.scroll_vertical
	for box in [_body, _foot]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var viewing := _card_loading or not _card.is_empty()
	_back_btn.visible = viewing
	_tabs_row.visible = not viewing
	_title.text = "Hồ sơ" if viewing else "Học tập"
	_set_sync_text()
	for t in _tab_btns:
		ui._set_segment(_tab_btns[t], t == _tab)
	if _card_loading:
		_note("Đang mở hồ sơ...")
	elif viewing:
		_render_person(_card, false)
		_render_badges(_card)
	elif _tab == "me":
		_render_me()
	elif _tab == "stats":
		_render_stats()
	else:
		_render_board()
	_fit()
	_fit.call_deferred() # chữ nhiều dòng ở chân bảng chỉ biết chiều cao sau khi xếp chỗ
	_scroll.set_deferred("scroll_vertical", at)


# ===================================================================
# HỒ SƠ
# ===================================================================

func _render_me() -> void:
	var c := StudyStore.my_card()
	var p := GameStore.local_player
	for k in ["name", "outfit", "tintColor", "customAvatar"]:
		c[k] = p.get(k)
	c["bio"] = StudyStore.bio

	if not StudyStore.signed_in():
		var box := _panel(_body)
		var r := _row(box, 12)
		var l: Label = ui._lbl("Giờ học chỉ nằm trong trình duyệt này và có thể bị xóa cùng dữ liệu duyệt web. Bản cài đăng nhập được Google để giữ lâu dài."
			if GameStore.on_web else "Bạn đang là khách nên giờ học chỉ nằm trên máy này. Đăng nhập Google để giữ khi đổi máy và lên bảng xếp hạng.", 13, ui.COL_TEXT_SUB, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		_login_button(r)
	elif StudyStore.guest_sec() > 0:
		var r := _row(_panel(_body), 12)
		var l: Label = ui._lbl("Máy này còn %s học lúc bạn làm khách." % hm(StudyStore.guest_sec()), 13, ui.COL_TEXT_SUB, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		_button(r, "Gộp vào tài khoản", StudyStore.merge_guest)

	_render_person(c, true)
	_render_goal()
	_render_badges(c)
	_render_settings()


func _render_person(c: Dictionary, mine: bool) -> void:
	var r := _row(_body, 16)
	var left := _panel(r)
	left.get_parent().custom_minimum_size.x = 236
	left.add_theme_constant_override("separation", 6)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 132)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = AvatarRenderer.get_texture(AvatarRenderer.config_of(c), "avatar")
	left.add_child(pic)
	var name_l: Label = ui._title(str(c.get("name", "Người học")), 17)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(name_l)
	var total := int(c.get("total", 0))
	var lv := StudyStore.level_of(total)
	var lo := StudyStore.level_start(lv)
	var hi := StudyStore.level_start(lv + 1)
	var lv_l: Label = ui._lbl("Cấp %d, %s" % [lv, RANK_TITLES[mini((lv - 1) / 4, RANK_TITLES.size() - 1)].to_lower()], 13, ui.COL_TEXT_GOLD)
	lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(lv_l)
	left.add_child(_bar(float(total - lo) / (hi - lo)))
	var next_l: Label = ui._lbl("Còn %s để lên cấp %d" % [hm(hi - total), lv + 1], 12, ui.COL_TEXT_MUTED)
	next_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(next_l)

	var right := _col(r, 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if mine:
		var bio_in: LineEdit = ui._input_box("Giới thiệu đôi dòng, ví dụ: ôn thi đại học", 120)
		bio_in.text = str(c.get("bio", ""))
		bio_in.text_submitted.connect(func(_t): bio_in.release_focus())
		bio_in.focus_exited.connect(func(): if bio_in.text.strip_edges() != StudyStore.bio: StudyStore.set_bio(bio_in.text))
		right.add_child(bio_in)
	elif not str(c.get("bio", "")).is_empty():
		right.add_child(ui._lbl(str(c["bio"]), 14, ui.COL_TEXT_SUB, true))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	right.add_child(g)
	_tile(g, "Tổng giờ học", hm(total))
	_tile(g, "Phiên hoàn thành", str(int(c.get("done", 0))))
	_tile(g, "Ngày học nhiều nhất", hm(int(c.get("bestDay", 0))))
	_tile(g, "Streak hiện tại", "%d ngày" % int(c.get("streak", 0)), "fire")
	_tile(g, "Streak dài nhất", "%d ngày" % int(c.get("best", 0)))
	if mine:
		_tile(g, "Bắt đầu từ", dmy(StudyStore.first_day()))
		var row := _row(right, 10)
		_button(row, "Đổi nhân vật", func(): close(); GameStore.set_show_profile_modal(true))
		var st := StudyStore.streak()
		if int(st["now"]) > 0 and not st["today"]:
			var l: Label = ui._lbl("Học đủ 25 phút hôm nay để giữ streak %d ngày." % st["now"], 13, ui.COL_AMBER_GLOW, true)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(l)


func _render_goal() -> void:
	var v := _panel(_body)
	var r := _row(v, 8)
	var now := StudyStore.today_sec()
	var goal := StudyStore.goal_min
	var l: Label = ui._lbl("Hôm nay %d/%d phút" % [now / 60, goal], 14, ui.COL_TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(ui._lbl("Mục tiêu mỗi ngày", 12, ui.COL_TEXT_SUB))
	for d in [-25, 25]:
		var b: Button = ui._icon_btn(PixelIcons.get_icon("minus" if d < 0 else "plus", ui.COL_TEXT), "Bớt 25 phút" if d < 0 else "Thêm 25 phút", ui.COL_BTN_WARM, ui.COL_BTN_WARM_HOV, Color.TRANSPARENT, 28, 13)
		b.disabled = goal <= 25 if d < 0 else goal >= 700
		b.pressed.connect(func(): StudyStore.set_goal(goal + d))
		r.add_child(b)
	v.add_child(_bar(float(now) / (goal * 60)))


func _render_badges(c: Dictionary) -> void:
	var have := 0
	for b in StudyStore.BADGES:
		have += 1 if int(c.get(b["key"], 0)) >= int(b["goal"]) else 0
	_heading("Huy hiệu %d/%d" % [have, StudyStore.BADGES.size()])
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_body.add_child(g)
	for b in StudyStore.BADGES:
		var value := int(c.get(b["key"], 0))
		var got := value >= int(b["goal"])
		var v := _panel(g, ui.COL_CARD if got else ui.COL_WELL)
		v.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 4)
		var r := _row(v, 8)
		r.add_child(ui._make_icon(PixelIcons.get_icon(b["icon"], ui.COL_AMBER_GLOW if got else ui.COL_TEXT_MUTED), 20))
		var n: Label = ui._lbl(b["name"], 13, ui.COL_TEXT if got else ui.COL_TEXT_SUB)
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(n)
		var need: Label = ui._lbl(b["need"], 12, ui.COL_TEXT_SUB if got else ui.COL_TEXT_MUTED, true)
		need.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(need)
		v.add_child(_bar(1.0 if got else float(value) / int(b["goal"])))


func _render_settings() -> void:
	_heading("Quyền riêng tư")
	var v := _panel(_body)
	if StudyStore.signed_in():
		var pub: CheckButton = ui._toggle_row("Tham gia bảng xếp hạng", "")
		pub.set_pressed_no_signal(StudyStore.is_public)
		pub.toggled.connect(StudyStore.set_public)
		v.add_child(pub)
		v.add_child(ui._lbl("Mọi người sẽ thấy tên, nhân vật, lời giới thiệu, tổng giờ, streak và huy hiệu của bạn. Môn học và lịch học từng ngày luôn riêng tư.", 12, ui.COL_TEXT_MUTED, true))
	if not GameStore.on_web:
		var cam: CheckButton = ui._toggle_row("Dùng webcam để tự giác hơn", "")
		cam.set_pressed_no_signal(StudyStore.use_cam)
		cam.disabled = not FaceCam.supported()
		cam.toggled.connect(StudyStore.set_use_cam)
		v.add_child(cam)
		v.add_child(ui._lbl(
			"Không bắt buộc. Khi bật, webcam mở lúc đồng hồ Học đang chạy; rời bàn quá một phút thì giờ ngừng được tính. Hình ảnh chỉ xử lý trên máy, không lưu, không gửi đi."
			if FaceCam.supported() else "Bản Windows chưa hỗ trợ webcam. Giờ học của bạn vẫn được tính bình thường.", 12, ui.COL_TEXT_MUTED, true))
	var r := _row(v, 10)
	var del: Button = ui._btn("Bấm lần nữa để xóa hết" if _confirm_delete else "Xóa dữ liệu học", ui.COL_DANGER if _confirm_delete else ui.COL_BTN_WARM, ui.COL_DANGER_HOVER, 4, Color.TRANSPARENT, 0, 14, 7, 12, ui.COL_TEXT)
	del.pressed.connect(_on_delete)
	r.add_child(del)


func _on_delete() -> void:
	if _confirm_delete:
		_confirm_delete = false
		StudyStore.delete_all()
		_render()
		return
	_confirm_delete = true
	_render()
	await get_tree().create_timer(3.0).timeout
	if _confirm_delete:
		_confirm_delete = false
		_refresh()


# ===================================================================
# THỐNG KÊ
# ===================================================================

func _render_stats() -> void:
	if StudyStore.total_sec() == 0:
		_note("Chưa có giờ học nào. Vào phòng, bấm Bắt đầu trên đồng hồ Pomodoro, và phiên đầu tiên của bạn sẽ hiện ở đây.")
		return
	var d := StudyStore.period(_kind, _back)
	var r := _row(_body, 8)
	var seg: HBoxContainer = ui._segments(r)
	for k in KINDS:
		var b: Button = ui._segment(k[1], func(): _kind = k[0]; _back = 0; _render())
		b.custom_minimum_size.x = 74
		ui._set_segment(b, k[0] == _kind)
		seg.add_child(b)
	var range_l: Label = ui._lbl(_period_name(d), 14, ui.COL_TEXT)
	range_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	range_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(range_l)
	for step in [1, -1]:
		var b: Button = ui._icon_btn(PixelIcons.get_icon("left" if step > 0 else "right", ui.COL_TEXT), "Kỳ trước" if step > 0 else "Kỳ sau", ui.COL_BTN_WARM, ui.COL_BTN_WARM_HOV, Color.TRANSPARENT, 30, 14)
		b.disabled = _back == 0 if step < 0 else str(d["start"]) <= StudyStore.first_day()
		b.pressed.connect(func(): _back += step; _render())
		r.add_child(b)

	var tiles := _row(_body, 10)
	var diff := int(d["diff"])
	var versus := ""
	if d["has_prev"] and absi(diff) >= 60:
		versus = "%s %s so với %s trước" % ["Hơn" if diff > 0 else "Kém", hm(absi(diff)), {"week": "tuần", "month": "tháng", "year": "năm"}[_kind]]
	_tile(tiles, "Tổng giờ học", hm(d["total"]), "", versus)
	_tile(tiles, "Trung bình mỗi ngày", hm(d["avg"]))
	_tile(tiles, "Phiên hoàn thành", str(d["done"]))
	_tile(tiles, "Tỉ lệ hoàn thành", "%d%%" % roundi(d["rate"] * 100) if d["tries"] > 0 else "Chưa có")

	_heading("Giờ học theo %s" % ("tháng" if _kind == "year" else "ngày"))
	var bars := _Bars.new()
	bars.font = ui._num_font
	for i in d["bars"].size():
		var day := str(d["bars"][i]["day"])
		var label: String = "Th%d" % (i + 1) if _kind == "year" else (WEEKDAYS[i] if _kind == "week" else (str(i + 1) if i % 5 == 0 or i == d["bars"].size() - 1 else ""))
		var full: String = "Tháng %d/%s" % [i + 1, day.left(4)] if _kind == "year" else "%s, %s" % [WEEKDAYS[StudyStore.weekday(day)], dmy(day)]
		bars.items.append([int(d["bars"][i]["sec"]), label, "%s: %s" % [full, hm(d["bars"][i]["sec"])]])
	bars.custom_minimum_size.y = 170
	_panel(_body).add_child(bars)

	_heading("26 tuần gần nhất")
	var heat := _Heat.new()
	heat.font = ui._num_font
	_panel(_body).add_child(heat)

	var two := _row(_body, 14)
	var lv := _col(two, 8)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(ui._lbl("Giờ bắt đầu trong ngày", 13, ui.COL_TEXT_SUB))
	var hours := _Bars.new()
	hours.font = ui._num_font
	hours.axis = false
	for h in 24:
		hours.items.append([int(d["hours"][h]), "%dh" % h if h % 6 == 0 else "", "Phiên bắt đầu %d:00 đến %d:59: %s" % [h, h, hm(d["hours"][h])]])
	hours.custom_minimum_size.y = 140
	_panel(lv).add_child(hours)

	var rv := _col(two, 8)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(ui._lbl("Theo môn", 13, ui.COL_TEXT_SUB))
	var sv := _panel(rv)
	sv.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var names: Array = d["subjects"].keys()
	names.sort_custom(func(a, b): return d["subjects"][a] > d["subjects"][b])
	if names.is_empty():
		sv.add_child(ui._lbl("Kỳ này chưa học phiên nào.", 13, ui.COL_TEXT_MUTED, true))
	var rest := 0
	for i in names.size():
		if i >= 4 and names.size() > 5:
			rest += int(d["subjects"][names[i]])
			continue
		_subject_row(sv, "Chưa đặt môn" if str(names[i]).is_empty() else str(names[i]), d["subjects"][names[i]], d["subjects"][names[0]])
	if rest > 0:
		_subject_row(sv, "%d môn khác" % (names.size() - 4), rest, maxi(rest, d["subjects"][names[0]]))


func _subject_row(parent: Container, text: String, sec: int, most: int) -> void:
	var v := _col(parent, 3)
	var r := _row(v, 8)
	var l: Label = ui._lbl(text, 13, ui.COL_TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	r.add_child(l)
	r.add_child(ui._num_lbl(hm(sec), 12, ui.COL_TEXT_SUB))
	v.add_child(_bar(float(sec) / maxi(most, 1)))


func _period_name(d: Dictionary) -> String:
	var s := str(d["start"])
	if _kind == "year":
		return "Năm " + s.left(4)
	if _kind == "month":
		return "Tháng %d/%s" % [int(s.substr(5, 2)), s.left(4)]
	return "%s đến %s" % [dmy(s), dmy(d["end"])]


# ===================================================================
# XẾP HẠNG
# ===================================================================

func _render_board() -> void:
	var seg: HBoxContainer = ui._segments(_body)
	for k in BOARDS:
		var b: Button = ui._segment(k[1], StudyStore.load_board.bind(k[0]))
		ui._set_segment(b, k[0] == StudyStore.board)
		seg.add_child(b)
	var data := StudyStore.board_data
	var fresh: bool = data.get("board", "") == StudyStore.board
	if StudyStore.board_state == "error":
		_note("Chưa tải được bảng xếp hạng. Máy chủ có thể đang thức dậy, thử lại sau một phút.")
		var r := _row(_body, 0)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		_button(r, "Thử lại", StudyStore.load_board.bind(StudyStore.board))
	elif not fresh:
		_note("Đang tải bảng xếp hạng...")
	elif (data.get("top", []) as Array).is_empty():
		_note("Chưa có ai trên bảng này. Bạn có thể là người đầu tiên.")
	else:
		var list := _col(_body, 6)
		var my_id := ""
		if data.get("me") is Dictionary:
			my_id = str(data["me"].get("id", ""))
		for row in data["top"]:
			_board_row(list, row, str(row.get("id", "")) == my_id)

	if not StudyStore.signed_in():
		var r := _row(_panel(_foot), 12)
		var l: Label = ui._lbl("Tải bản cài và đăng nhập Google để có tên trên bảng." if GameStore.on_web else "Đăng nhập Google để có tên trên bảng.", 13, ui.COL_TEXT_SUB, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		_login_button(r)
	elif not StudyStore.is_public:
		var r := _row(_panel(_foot), 12)
		var l: Label = ui._lbl("Bạn chưa tham gia. Khi tham gia, mọi người thấy tên, nhân vật, lời giới thiệu, tổng giờ, streak và huy hiệu của bạn.", 13, ui.COL_TEXT_SUB, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var b: Button = ui._btn("Tham gia", ui.COL_AMBER, ui.COL_AMBER_HOVER, 4, Color.TRANSPARENT, 0, 16, 8, 13, ui.COL_INK)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): StudyStore.set_public(true); StudyStore.load_board(StudyStore.board))
		r.add_child(b)
	elif fresh and data.get("me") is Dictionary:
		if int(data["me"].get("rank", 0)) > (data["top"] as Array).size():
			_board_row(_foot, data["me"], true)
	elif fresh:
		_foot.add_child(ui._lbl("Bạn chưa có %s trong bảng này." % ("streak" if StudyStore.board == "streak" else "giờ học"), 13, ui.COL_TEXT_MUTED))


func _board_row(parent: Container, row: Dictionary, me: bool) -> void:
	var b: Button = ui._btn("", ui.COL_ON if me else ui.COL_CARD, ui.COL_ON_HOV if me else ui.COL_BTN_WARM)
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = "Xem hồ sơ"
	b.pressed.connect(func(): open_card(str(row.get("id", ""))))
	parent.add_child(b)
	var r := HBoxContainer.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	r.offset_left = 14
	r.offset_right = -16
	r.offset_bottom = -8
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", 12)
	b.add_child(r)
	var rank := int(row.get("rank", 0))
	var rank_l: Label = ui._title(str(rank), 14, ui.COL_TEXT_GOLD if rank <= 3 else ui.COL_TEXT_SUB)
	rank_l.custom_minimum_size.x = 34
	r.add_child(rank_l)
	var face: TextureRect = ui._make_icon(AvatarRenderer.get_texture(AvatarRenderer.config_of(row), "face"), 32)
	r.add_child(face)
	var n: Label = ui._lbl(str(row.get("name", "")) + (" (Bạn)" if me else ""), 14, ui.COL_TEXT)
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(n)
	if bool(row.get("cam", false)):
		var cam: TextureRect = ui._make_icon(PixelIcons.get_icon("camera", ui.COL_SAGE_GLOW), 16)
		cam.tooltip_text = "Có dùng webcam khi học"
		cam.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(cam)
	r.add_child(ui._lbl("Cấp %d" % StudyStore.level_of(float(row.get("total", 0))), 12, ui.COL_TEXT_SUB))
	var by_streak := StudyStore.board == "streak"
	var other: Label = ui._num_lbl(hm(int(row.get("total", 0))) if by_streak else "%d ngày" % int(row.get("streak", 0)), 12, ui.COL_TEXT_SUB)
	other.custom_minimum_size.x = 84
	other.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	other.tooltip_text = "Tổng giờ" if by_streak else "Streak"
	if not by_streak:
		r.add_child(ui._make_icon(PixelIcons.get_icon("fire", ui.COL_AMBER_GLOW if int(row.get("streak", 0)) > 0 else ui.COL_TEXT_MUTED), 14))
		other.custom_minimum_size.x = 56
		other.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	r.add_child(other)
	var main: Label = ui._num_lbl("%d ngày" % int(row.get("streak", 0)) if by_streak else hm(int(row.get("sec", 0))), 14, ui.COL_TEXT_GOLD)
	main.custom_minimum_size.x = 104
	main.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(main)


# ===================================================================
# MẢNH GHÉP
# ===================================================================

## 5400 -> "1 giờ 30 phút"
static func hm(sec: Variant) -> String:
	var m := int(sec) / 60
	if m < 60:
		return "%d phút" % m
	return "%d giờ" % (m / 60) if m % 60 == 0 else "%d giờ %d phút" % [m / 60, m % 60] if m < 6000 else "%d giờ" % (m / 60)


static func dmy(day: String) -> String:
	return "%d/%d/%s" % [int(day.substr(8, 2)), int(day.substr(5, 2)), day.left(4)]


func _col(parent: Node, sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	parent.add_child(v)
	return v


func _row(parent: Node, sep: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	parent.add_child(h)
	return h


func _panel(parent: Node, bg: Color = Color("#1e1510", 0.94)) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._px_box(bg, 5, Color.TRANSPARENT, 0, 14, 10, 0, 0))
	parent.add_child(p)
	return _col(p, 8)


func _heading(text: String) -> void:
	_body.add_child(ui._title(text, 13))


func _note(text: String) -> void:
	var l: Label = ui._lbl(text, 14, ui.COL_TEXT_SUB, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 180
	_body.add_child(l)


func _button(parent: Node, text: String, on_press: Callable) -> void:
	var b: Button = ui._btn(text, ui.COL_BTN_WARM, ui.COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 14, 7, 13, ui.COL_TEXT)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	parent.add_child(b)


func _login_button(parent: Node) -> void:
	if GameStore.on_web:
		parent.add_child(ui._download_btn())
	else:
		_button(parent, "Đăng nhập", func(): close(); GameStore.logout())


func _tile(parent: Node, label: String, value: String, icon: String = "", note: String = "") -> void:
	var v := _panel(parent)
	v.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.add_child(ui._lbl(label, 12, ui.COL_TEXT_SUB))
	var r := _row(v, 6)
	if not icon.is_empty():
		r.add_child(ui._make_icon(PixelIcons.get_icon(icon, ui.COL_AMBER_GLOW), 18))
	r.add_child(ui._num_lbl(value, 18, ui.COL_TEXT))
	if not note.is_empty():
		v.add_child(ui._lbl(note, 12, ui.COL_TEXT_MUTED, true))


func _bar(ratio: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, 8)
	b.max_value = 1.0
	b.step = 0.0
	b.value = clampf(ratio, 0.0, 1.0)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", ui._px_box(Color("#3a2a20"), 2, Color.TRANSPARENT, 0, 0, 0, 0, 0))
	b.add_theme_stylebox_override("fill", ui._px_box(ui.COL_AMBER, 2, Color.TRANSPARENT, 0, 0, 0, 0, 0))
	return b


## Biểu đồ cột một màu; rê chuột vào cả dải của cột để xem số.
class _Bars extends Control:
	const BOTTOM := 20.0
	const INK := Color("#a89079")
	var items: Array = [] # [giây, nhãn trục, chú thích]
	var axis: bool = true
	var font: Font
	var _hot: int = -1

	func _init() -> void:
		mouse_exited.connect(func(): _hot = -1; queue_redraw())

	func _left() -> float:
		return 52.0 if axis else 0.0

	func _slot() -> float:
		return (size.x - _left()) / maxi(items.size(), 1)

	func _index(x: float) -> int:
		var i := floori((x - _left()) / _slot())
		return i if i >= 0 and i < items.size() else -1

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and _index(ev.position.x) != _hot:
			_hot = _index(ev.position.x)
			queue_redraw()

	func _get_tooltip(at: Vector2) -> String:
		var i := _index(at.x)
		return items[i][2] if i >= 0 else ""

	func _draw() -> void:
		var most := 0
		for it in items:
			most = maxi(most, it[0])
		var steps: Array = [15, 30, 60, 120, 180, 240, 360, 600, 1200, 1800, 3000, 6000, 12000, 30000] # phút giữa hai vạch
		var gap: int = steps[-1]
		for s in steps:
			if s * 60 * 3 >= most:
				gap = s
				break
		var top := float(gap * 60 * 3)
		var h := size.y - BOTTOM - 8
		var base := size.y - BOTTOM
		if axis:
			for k in 4:
				var y := base - h * k / 3.0
				draw_rect(Rect2(_left(), roundf(y), size.x - _left(), 1), Color("#593e2e", 0.55))
				var m := gap * k
				var text := "0" if m == 0 else ("%d phút" % m if gap < 60 else "%d giờ" % (m / 60))
				draw_string(font, Vector2(0, y + 5), text, HORIZONTAL_ALIGNMENT_RIGHT, _left() - 8, 11, INK)
		else:
			draw_rect(Rect2(0, base, size.x, 1), Color("#593e2e", 0.55))
		var w := minf(_slot() - 2, 34)
		for i in items.size():
			var mid := _left() + _slot() * (i + 0.5)
			var bh: float = h * items[i][0] / top
			if items[i][0] > 0:
				bh = maxf(bh, 2)
				draw_rect(Rect2(roundf(mid - w / 2), roundf(base - bh), roundf(w), roundf(bh)), Color("#f4c274") if i == _hot else Color("#d9843b"))
			if items[i][1] != "":
				draw_string(font, Vector2(mid - 30, size.y - 4), items[i][1], HORIZONTAL_ALIGNMENT_CENTER, 60, 11, INK)


## Lịch ô vuông: mỗi cột một tuần, càng sáng càng học nhiều.
class _Heat extends Control:
	const WEEKS := 26
	const LEFT := 32.0
	const TOP := 18.0
	const RAMP := [Color("#3a2a20"), Color("#6b4524"), Color("#a0632c"), Color("#d9843b"), Color("#f7cf86")]
	const LIMITS := [1, 25 * 60, 90 * 60, 180 * 60] # giây: có học, đủ streak, 1 giờ rưỡi, 3 giờ
	var font: Font
	var _first: String

	func _init() -> void:
		custom_minimum_size = Vector2(0, TOP + 7 * 18 + 26)
		var t := StudyStore.today()
		_first = StudyStore.add_days(t, -StudyStore.weekday(t) - (WEEKS - 1) * 7)

	func _pitch() -> Vector2:
		return Vector2((size.x - LEFT) / WEEKS, 18)

	func _day_at(p: Vector2) -> String:
		var c := ((p - Vector2(LEFT, TOP)) / _pitch()).floor()
		if c.x < 0 or c.x >= WEEKS or c.y < 0 or c.y > 6:
			return ""
		var d := StudyStore.add_days(_first, int(c.x) * 7 + int(c.y))
		return d if d <= StudyStore.today() else ""

	func _get_tooltip(at: Vector2) -> String:
		var d := _day_at(at)
		return "" if d.is_empty() else "%s, %s: %s" % [WEEKDAYS[StudyStore.weekday(d)], StudyPanel.dmy(d), StudyPanel.hm(StudyStore.day_sec(d))]

	func _color(sec: int) -> Color:
		var i := 0
		for l in LIMITS:
			i += 1 if sec >= l else 0
		return RAMP[i]

	func _draw() -> void:
		var ink := Color("#a89079")
		var pitch := _pitch()
		var today := StudyStore.today()
		var month := ""
		for i in WEEKS * 7:
			var d := StudyStore.add_days(_first, i)
			if d > today:
				break
			var at := Vector2(LEFT + (i / 7) * pitch.x, TOP + (i % 7) * pitch.y)
			if i % 7 == 0 and d.substr(5, 2) != month:
				month = d.substr(5, 2)
				if i / 7 < WEEKS - 1:
					draw_string(font, Vector2(at.x, 11), "Th%d" % int(month), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
			draw_rect(Rect2(at.round(), Vector2(floorf(pitch.x) - 2, 16)), _color(StudyStore.day_sec(d)))
		for r in [0, 2, 4, 6]:
			draw_string(font, Vector2(0, TOP + r * 18 + 13), WEEKDAYS[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		var y := TOP + 7 * 18 + 8
		var names := ["Không học", "Dưới 25 phút", "Từ 25 phút", "Từ 1 giờ rưỡi", "Từ 3 giờ"]
		var x := LEFT
		for i in RAMP.size():
			draw_rect(Rect2(x, y + 2, 14, 14), RAMP[i])
			draw_string(font, Vector2(x + 20, y + 13), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
			x += 20 + font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 18
