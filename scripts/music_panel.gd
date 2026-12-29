class_name MusicPanel
extends Control

# Máy nghe nhạc phủ lên phòng: cột đĩa, bìa và danh sách bài, tab tiếng nền, thanh phát có đĩa quay.
# Chỉ đọc state ở GameStore và SoundEngine; nút, thẻ và màu dùng lại của ui_manager.gd.

const AMBIENT: Array = [
	{"id": "rain", "label": "Mưa", "icon": "rain", "color": "#8ec5e8"},
	{"id": "fire", "label": "Lửa trại", "icon": "fire", "color": "#e88856"},
	{"id": "keyboard", "label": "Bàn phím cơ", "icon": "keyboard", "color": "#cfb89e"},
	{"id": "wind", "label": "Gió đêm", "icon": "wind", "color": "#94cfa0"},
	{"id": "sfx", "label": "Hiệu ứng trong game", "icon": "volume_on", "color": "#d9b3e0"},
]
const BLUR: String = "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		c += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * SCREEN_PIXEL_SIZE * 7.0, 2.5).rgb;
	}
	COLOR = vec4(mix(c / 8.0, vec3(0.07, 0.04, 0.03), 0.5), 1.0);
}"

var ui # ui_manager.gd
var _album: String = "" # đĩa đang xem, có thể khác đĩa đang phát
var _ambient: bool = false
var _compact: bool = false
var _shown: String = "" # danh sách bài đang dựng cho đĩa nào

var _margin: MarginContainer
var _now: Control
var _now_title: Label
var _now_sub: Label
var _discs: BoxContainer
var _disc_btns: Dictionary = {}
var _mid: BoxContainer
var _card: PanelContainer
var _banner: TextureRect
var _cover: Control
var _title: Label
var _sub: Label
var _music_page: VBoxContainer
var _ambient_page: ScrollContainer
var _play_btn: Button
var _rows: VBoxContainer
var _row_refs: Array = []
var _tab_music: Button
var _tab_ambient: Button
var _bar: Control
var _bar_disc: Disc
var _shuffle_btn: Button
var _prev_btn: Button
var _pause_btn: Button
var _next_btn: Button
var _repeat_btn: Button
var _mute_btn: Button
var _mixer_btn: Button
var _sliders: Dictionary = {}
var _pcts: Dictionary = {}


func setup(p_ui) -> void:
	ui = p_ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = BLUR
	back.material = mat
	back.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			GameStore.set_show_audio_mixer(false)
	)
	add_child(back)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(v)

	_build_now(v)
	_mid = BoxContainer.new()
	_mid.alignment = BoxContainer.ALIGNMENT_CENTER
	_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mid.add_theme_constant_override("separation", 22)
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_mid)
	_build_discs()
	_build_card()
	var tabs_wrap := HBoxContainer.new()
	tabs_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tabs_wrap)
	var seg: HBoxContainer = ui._segments(tabs_wrap)
	_tab_music = ui._segment("Nhạc", _show_tab.bind(false), PixelIcons.get_icon("music", ui.COL_AMBER_GLOW))
	_tab_ambient = ui._segment("Tiếng nền", _show_tab.bind(true), PixelIcons.get_icon("wind", ui.COL_AMBER_GLOW))
	for b in [_tab_music, _tab_ambient]:
		b.custom_minimum_size = Vector2(128, 32)
		seg.add_child(b)
	_build_bar(v)
	resized.connect(_fit)
	visibility_changed.connect(func():
		if visible:
			_album = str(GameStore.audio_mixer.get("album", "lofi"))
			_ambient = false
			_fit()
			refresh()
	)


func _build_now(v: Container) -> void:
	_now = VBoxContainer.new()
	_now.add_theme_constant_override("separation", 0)
	_now.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_now)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	_now.add_child(row)
	row.add_child(ui._make_icon(PixelIcons.get_icon("music", ui.COL_TEXT), 18))
	_now_title = ui._title("", 18)
	row.add_child(_now_title)
	row.add_child(Bars.new(ui.COL_TEXT_GOLD))
	_now_sub = ui._lbl("", 13, ui.COL_TEXT_SUB)
	_now_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_now.add_child(_now_sub)


func _build_discs() -> void:
	_discs = BoxContainer.new()
	_discs.alignment = BoxContainer.ALIGNMENT_CENTER
	_discs.add_theme_constant_override("separation", 14)
	_discs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.add_child(_discs)
	for album in GameData.ALBUMS:
		var id := str(album["id"])
		var slot := CenterContainer.new() # giữ chỗ cỡ lớn nhất để các đĩa khác không xê dịch
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_discs.add_child(slot)
		var d := Disc.new()
		d.tooltip_text = str(album["name"])
		d.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		d.set_album(id)
		d.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				_album = id
				_ambient = false
				refresh()
		)
		slot.add_child(d)
		_disc_btns[id] = d


func _build_card() -> void:
	_card = PanelContainer.new()
	var box: StyleBoxFlat = ui._px_panel(ui.COL_PANEL, ui.COL_BORDER_WOOD, 2, 2, 3)
	_card.add_theme_stylebox_override("panel", box)
	_mid.add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_card.add_child(v)

	_cover = Control.new()
	_cover.clip_contents = true
	v.add_child(_cover)
	_banner = TextureRect.new()
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(_banner)
	var shade := TextureRect.new() # tối dần về đáy để chữ nổi trên tranh
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.set_color(0, Color("#140c09", 0.0))
	ramp.gradient.set_color(1, Color("#140c09", 0.88))
	ramp.fill_from = Vector2(0, 0.25)
	ramp.fill_to = Vector2(0, 1)
	shade.texture = ramp
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(shade)
	var text := VBoxContainer.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	text.alignment = BoxContainer.ALIGNMENT_END
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(text)
	_title = ui._title("", 22)
	text.add_child(_title)
	_sub = ui._lbl("", 13, ui.COL_TEXT)
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(_sub)
	var close_b: Button = ui._icon_btn(PixelIcons.get_icon("close", ui.COL_TEXT), "Đóng (Esc)", ui.COL_PANEL, ui.COL_BTN_WARM_HOV, Color.TRANSPARENT, 32, 16)
	close_b.pressed.connect(func(): GameStore.set_show_audio_mixer(false))
	_cover.add_child(close_b)
	close_b.anchor_left = 1.0
	close_b.anchor_right = 1.0
	close_b.offset_left = -40
	close_b.offset_right = -8
	close_b.offset_top = 8
	close_b.offset_bottom = 40

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	v.add_child(pad)
	_music_page = VBoxContainer.new()
	_music_page.add_theme_constant_override("separation", 8)
	pad.add_child(_music_page)
	_play_btn = ui._btn("Phát đĩa này", ui.COL_AMBER, ui.COL_AMBER_HOVER, 5, Color.TRANSPARENT, 0, 22, 7, 14, ui.COL_INK, PixelIcons.get_icon("play", ui.COL_INK), 16)
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_play_btn.custom_minimum_size.x = 180
	_play_btn.pressed.connect(func():
		if _album == str(GameStore.audio_mixer.get("album", "")):
			GameStore.toggle_music()
		else:
			GameStore.play_track(_album, 0)
	)
	_music_page.add_child(_play_btn)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_music_page.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	scroll.add_child(_rows)

	_ambient_page = ScrollContainer.new()
	_ambient_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pad.add_child(_ambient_page)
	var av := VBoxContainer.new()
	av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av.add_theme_constant_override("separation", 12)
	_ambient_page.add_child(av)
	for ch in AMBIENT:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		av.add_child(r)
		r.add_child(ui._make_icon(PixelIcons.get_icon(str(ch["icon"]), Color(str(ch["color"]))), 20))
		var l: Label = ui._lbl(str(ch["label"]), 14, ui.COL_TEXT)
		l.custom_minimum_size.x = 150
		r.add_child(l)
		r.add_child(_slider(str(ch["id"])))
		var pct: Label = ui._num_lbl("0%", 12, ui.COL_TEXT_SUB)
		pct.custom_minimum_size.x = 44
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(pct)
		_pcts[ch["id"]] = pct


func _slider(channel: String) -> HSlider:
	var sl := HSlider.new()
	sl.max_value = 1.0
	sl.step = 0.02
	sl.focus_mode = Control.FOCUS_NONE
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(80, 24)
	sl.value_changed.connect(func(val: float): GameStore.set_channel_volume(channel, val))
	_sliders[channel] = sl
	return sl


func _build_bar(v: Container) -> void:
	var wrap := HBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(wrap)
	_bar = PanelContainer.new()
	wrap.add_child(_bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_bar.add_child(h)
	_shuffle_btn = _bar_btn(h, "shuffle", "Phát ngẫu nhiên", GameStore.toggle_shuffle)
	_prev_btn = _bar_btn(h, "prev", "Bài trước", GameStore.step_track.bind(-1))
	_pause_btn = _bar_btn(h, "pause", "Phát hoặc tạm dừng", GameStore.toggle_music, 44)
	_next_btn = _bar_btn(h, "next", "Bài sau", GameStore.step_track.bind(1))
	_repeat_btn = _bar_btn(h, "repeat_one", "Lặp lại một bài", GameStore.toggle_repeat_one)
	h.add_child(ui._make_divider(true, 24))
	_mute_btn = _bar_btn(h, "volume_on", "Tắt hoặc bật toàn bộ tiếng", GameStore.toggle_master_mute)
	var sl := _slider("bgm")
	sl.tooltip_text = "Âm lượng nhạc"
	h.add_child(sl)
	_mixer_btn = _bar_btn(h, "mixer", "Chỉnh tiếng nền", func(): _show_tab(not _ambient))
	_bar_disc = Disc.new()
	_bar_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_disc.lift = true
	_bar.add_child(_bar_disc)
	_bar_disc.top_level = true # đĩa to hơn thanh và nhô ra ngoài mép
	_bar.item_rect_changed.connect(_place_disc)


func _bar_btn(h: Container, icon_name: String, tip: String, on_press: Callable, px: int = 36) -> Button:
	var b: Button = ui._icon_btn(PixelIcons.get_icon(icon_name, ui.COL_TEXT), tip, Color.TRANSPARENT, ui.COL_BTN_GHOST_HOV, Color.TRANSPARENT, px, 20 if px < 40 else 24)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	h.add_child(b)
	return b


func _place_disc() -> void:
	var d := 84.0 if _compact else 124.0
	_bar_disc.size = Vector2(d, d)
	_bar_disc.global_position = _bar.global_position + Vector2(-d * 0.12, (_bar.size.y - d) * 0.5)


## Cửa sổ nhỏ hoặc mini: đĩa xếp hàng ngang phía trên, bỏ dòng đang phát và bớt nút.
func _fit() -> void:
	if not visible:
		return
	_compact = size.x < 760.0 or size.y < 560.0
	_now.visible = not _compact and size.y >= 640.0
	_mid.vertical = _compact
	_discs.vertical = not _compact
	_mid.add_theme_constant_override("separation", 8 if _compact else 22)
	for side in ["left", "right"]:
		_margin.add_theme_constant_override("margin_" + side, 10 if _compact else 40)
	_margin.add_theme_constant_override("margin_top", 10 if _compact else 22)
	_margin.add_theme_constant_override("margin_bottom", 22 if _compact else 48)
	_cover.custom_minimum_size.y = 58.0 if _compact else clampf(size.y * 0.2, 110.0, 180.0)
	_card.custom_minimum_size = Vector2.ZERO if _compact else Vector2(clampf(size.x * 0.54, 520.0, 820.0), minf(size.y - 280.0, _cover.custom_minimum_size.y + 262.0))
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL if _compact else Control.SIZE_SHRINK_CENTER
	_sub.visible = not _compact
	for b in [_shuffle_btn, _repeat_btn, _mute_btn]:
		b.visible = not _compact
	_sliders["bgm"].custom_minimum_size.x = 70.0 if _compact else 150.0
	_bar.add_theme_stylebox_override("panel", _bar_box())
	_shown = ""
	refresh()
	_place_disc.call_deferred()


func _bar_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = ui._px_panel(ui.COL_PANEL, ui.COL_BORDER_WOOD, 14, 8, 9)
	sb.content_margin_left = 84 if _compact else 124
	return sb


func _show_tab(ambient: bool) -> void:
	_ambient = ambient
	refresh()


func refresh() -> void:
	if not visible:
		return
	var mix: Dictionary = GameStore.audio_mixer
	var playing_id := str(mix.get("album", "lofi"))
	var playing := SoundEngine.is_music_on()
	var now := GameData.track_of(playing_id, int(mix.get("track", 0)))
	_now_title.text = str(now["name"])
	_now_sub.text = str(GameData.album_of(playing_id)["name"])

	var album := GameData.album_of(_album)
	_banner.texture = GameData.get_texture("res://sprites/music/%s_banner.png" % album["id"])
	_title.text = "Tiếng nền" if _ambient else str(album["name"])
	_sub.text = "Trộn thêm mưa, gió hay tiếng gõ phím vào nhạc" if _ambient else str(album["about"])
	_music_page.visible = not _ambient
	_ambient_page.visible = _ambient
	ui._set_segment(_tab_music, not _ambient)
	ui._set_segment(_tab_ambient, _ambient)

	for id in _disc_btns:
		var d: Disc = _disc_btns[id]
		var big: bool = id == _album and not _ambient
		var px := (46.0 if big else 34.0) if _compact else (104.0 if big else 68.0)
		d.custom_minimum_size = Vector2(px, px)
		(d.get_parent() as Control).custom_minimum_size = Vector2(46, 46) if _compact else Vector2(104, px)
		d.spinning = id == playing_id
		d.modulate.a = 1.0 if big or _ambient else 0.82

	var here := _album == playing_id
	_play_btn.text = ("Tạm dừng" if playing else "Phát tiếp") if here else "Phát đĩa này"
	_play_btn.icon = PixelIcons.get_icon("pause" if here and playing else "play", ui.COL_INK)
	if _shown != _album:
		_build_rows(album)
	for i in range(_row_refs.size()):
		var on: bool = here and i == int(mix.get("track", 0))
		var r: Array = _row_refs[i]
		ui._style_toggle(r[0], on, ui.COL_TEXT, 6, 10)
		r[1].visible = not on
		r[2].visible = on
		for l in [r[3], r[4]]:
			l.add_theme_color_override("font_color", ui.COL_TEXT_GOLD if on else (ui.COL_TEXT if l == r[3] else ui.COL_TEXT_SUB))

	_bar_disc.set_album(playing_id)
	_bar_disc.spinning = true
	_pause_btn.icon = PixelIcons.get_icon("pause" if playing else "play", ui.COL_TEXT)
	for pair in [[_shuffle_btn, "shuffle", bool(mix.get("shuffle", false))], [_repeat_btn, "repeat_one", bool(mix.get("repeat_one", false))], [_mixer_btn, "mixer", _ambient]]:
		ui._style_toggle(pair[0], pair[2])
		pair[0].icon = PixelIcons.get_icon(pair[1], ui.COL_TEXT_GOLD if pair[2] else ui.COL_TEXT_SUB)
	var muted := bool(mix.get("muted", false))
	_mute_btn.icon = PixelIcons.get_icon("volume_off" if muted else "volume_on", Color("#ffb6ad") if muted else ui.COL_TEXT)
	for id in _sliders:
		var val := float(mix.get(id, 0.0))
		_sliders[id].set_value_no_signal(val)
		if _pcts.has(id):
			_pcts[id].text = "%d%%" % roundi(val * 100.0)


func _build_rows(album: Dictionary) -> void:
	_shown = str(album["id"])
	_row_refs.clear()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	if not _compact:
		var head := MarginContainer.new()
		head.add_theme_constant_override("margin_left", 10)
		head.add_theme_constant_override("margin_right", 10)
		_rows.add_child(head)
		_cells(head, ui._lbl("#", 12, ui.COL_TEXT_MUTED), ui._lbl("Bài", 12, ui.COL_TEXT_MUTED), ui._lbl("Nhạc cụ", 12, ui.COL_TEXT_MUTED))
		_rows.add_child(ui._make_divider(false))
	for i in range(album["tracks"].size()):
		var track: Dictionary = album["tracks"][i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size.y = 34 if _compact else 40
		b.pressed.connect(GameStore.play_track.bind(str(album["id"]), i))
		_rows.add_child(b)
		var pad := MarginContainer.new()
		pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		pad.add_theme_constant_override("margin_left", 10)
		pad.add_theme_constant_override("margin_right", 10)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pad)
		var num: Label = ui._num_lbl(str(i + 1), 13, ui.COL_TEXT_SUB)
		var name_l: Label = ui._lbl(str(track["name"]), 15, ui.COL_TEXT)
		var inst: Label = ui._lbl(str(track["by"]), 14, ui.COL_TEXT_SUB)
		var lead := _cells(pad, num, name_l, inst)
		var bars := Bars.new(ui.COL_TEXT_GOLD)
		lead.add_child(bars)
		_row_refs.append([b, num, bars, name_l, inst])


func _cells(parent: Container, num: Label, name_l: Label, inst: Label) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	var lead := HBoxContainer.new()
	lead.custom_minimum_size.x = 38
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(lead)
	lead.add_child(num)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.size_flags_stretch_ratio = 1.4
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(name_l)
	inst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inst.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inst.visible = not _compact
	h.add_child(inst)
	return lead


## Đĩa nhạc; quay khi nhạc đang phát, chậm dần rồi đứng khi dừng.
class Disc extends Control:
	const SPEED: float = 1.15 # radian mỗi giây, khoảng 11 vòng/phút

	var spinning: bool = false
	var lift: bool = false # đổ bóng, cho đĩa lớn ở thanh phát
	var _tex: Texture2D
	var _angle: float = 0.0
	var _speed: float = 0.0

	func set_album(id: String) -> void:
		_tex = GameData.get_texture("res://sprites/music/%s_disc.png" % id)
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_speed = move_toward(_speed, SPEED if spinning and SoundEngine.is_music_on() else 0.0, delta * 1.6)
		if _speed > 0.0:
			_angle = fmod(_angle + _speed * delta, TAU)
			queue_redraw()

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		if lift:
			draw_circle(c + Vector2(0, 5), r + 1.0, Color("#0c0704", 0.45), true, -1.0, true)
		if _tex != null:
			draw_set_transform(c, _angle)
			draw_texture_rect(_tex, Rect2(-r, -r, r * 2.0, r * 2.0), false)
			draw_set_transform(Vector2.ZERO)
		# vệt sáng đứng yên trong khi mặt đĩa quay
		for side in [-0.9, PI - 0.9]:
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(side - 0.22) * r * 0.94, c + Vector2.from_angle(side) * r * 0.96, c + Vector2.from_angle(side + 0.22) * r * 0.94]), Color(1, 1, 1, 0.10))


## Bốn cột nhỏ nhảy theo nhạc, đứng yên khi tạm dừng.
class Bars extends Control:
	var _col: Color
	var _t: float = 0.0

	func _init(col: Color = Color.WHITE) -> void:
		_col = col
		custom_minimum_size = Vector2(18, 16)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if is_visible_in_tree() and SoundEngine.is_music_on():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		for i in range(4):
			var h := 4.0 + 10.0 * absf(sin(_t * (2.6 + i * 0.7) + i * 1.3))
			draw_rect(Rect2(i * 4.5, size.y - h - 1.0, 3.0, h), _col)
