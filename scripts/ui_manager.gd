extends CanvasLayer

# ===================================================================
# LO-FI WARM PIXEL THEME PALETTE
# ===================================================================

const COL_BG_VOID: Color = Color("#1b130f")
const COL_PANEL: Color = Color("#2b1f18", 0.96)
const COL_CARD: Color = Color("#36271f", 0.97)
const COL_WELL: Color = Color("#1e1510", 0.94)
const COL_BORDER_DARK: Color = Color("#140c09")
const COL_BORDER_WOOD: Color = Color("#78553d")
const COL_BORDER_LIGHT: Color = Color("#a87b58")
const COL_AMBER: Color = Color("#d9843b")
const COL_AMBER_HOVER: Color = Color("#e89a50")
const COL_AMBER_GLOW: Color = Color("#f4c274")
const COL_CORAL: Color = Color("#c9624f")
const COL_CORAL_HOVER: Color = Color("#da7562")
const COL_SAGE: Color = Color("#69a86d")
const COL_SAGE_GLOW: Color = Color("#88d88c")
const COL_DANGER: Color = Color("#b84a45")
const COL_DANGER_HOVER: Color = Color("#cc5b55")
const COL_TEXT: Color = Color("#f7ebd9")
const COL_TEXT_SUB: Color = Color("#cfb89e")
const COL_TEXT_MUTED: Color = Color("#a89079")
const COL_TEXT_GOLD: Color = Color("#fde09b")
const COL_DIVIDER: Color = Color("#593e2e")
const COL_BTN_WARM: Color = Color("#4a3629")
const COL_BTN_WARM_HOV: Color = Color("#5d4535")
const COL_ON: Color = Color("#6a4724") # nền của thứ đang chọn, đang bật; hổ phách chỉ dành cho nút chính
const COL_ON_HOV: Color = Color("#7b552e")
const COL_INK: Color = Color("#1f130d")
const COL_BTN_GHOST_HOV: Color = Color("#f7ebd9", 0.12)

const TABS: Array = [
	{"id": "floor", "label": "Sàn, tường", "icon": "floor"},
	{"id": "workspace", "label": "Góc học", "icon": "desk"},
	{"id": "office", "label": "Văn phòng", "icon": "users"},
	{"id": "living_room", "label": "Phòng khách", "icon": "sofa"},
	{"id": "decor", "label": "Đồ để bàn", "icon": "lamp"},
	{"id": "kitchen", "label": "Bếp", "icon": "kitchen"},
	{"id": "bathroom", "label": "Phòng tắm", "icon": "bath"},
]

const FLOOR_BRUSHES: Array = [
	{"id": "W", "label": "Gỗ sồi", "color": "#c8955f", "desc": "Sàn gỗ"},
	{"id": "C", "label": "Thảm", "color": "#a95c43", "desc": "Lót chỗ ngồi"},
	{"id": "B", "label": "Gạch men", "color": "#e5d5c3", "desc": "Cho bếp, phòng tắm"},
	{"id": ".", "label": "Xóa ô", "color": "", "desc": "Bỏ ô sàn, tạo góc khuyết"},
]

const WALL_THEMES: Array = [
	{"id": "lofi_purple", "label": "Tím lo-fi", "color": "#4b3873"},
	{"id": "cream", "label": "Kem ấm", "color": "#d6c7b2"},
	{"id": "sage", "label": "Xanh xô thơm", "color": "#6b8c7c"},
	{"id": "brick", "label": "Gạch cổ điển", "color": "#8f4f49"},
]

const POMODORO_MODES: Array = [
	{"id": "focus", "label": "Học 25p"},
	{"id": "short_break", "label": "Nghỉ 5p"},
	{"id": "long_break", "label": "Nghỉ 15p"},
]

const REACTION_ITEMS: Array = [
	{"code": "❤️", "icon": "react_heart", "label": "Thả tim"},
	{"code": "✨", "icon": "react_star", "label": "Lấp lánh"},
	{"code": "🔥", "icon": "react_fire", "label": "Tập trung cao"},
	{"code": "☕", "icon": "react_coffee", "label": "Cà phê"},
	{"code": "👏", "icon": "react_clap", "label": "Giỏi lắm"},
	{"code": "💤", "icon": "react_zzz", "label": "Thư giãn"},
]

const TINT_COLORS: Array = ["#e8a856", "#d9735b", "#7fb37c", "#74a8d9", "#c97b97", "#b59ad9"]

const PREVIEW_TABS: Array = [
	{"id": "idle", "label": "Đứng"},
	{"id": "walking", "label": "Đi"},
	{"id": "focus_desk", "label": "Học"},
	{"id": "chill_sofa", "label": "Nghỉ"},
	{"id": "sit_floor", "label": "Bệt"},
]

const PREVIEW_FACINGS: Array = ["se", "sw", "nw", "ne"]

const RESET_LABEL: String = "Về phòng mẫu"
const MIN_UI_SCALE: float = 0.85

var room_node: Node2D = null

var _root: Control
var _ui_theme: Theme
const PIXEL_FONT_SCALE: float = 1.3 # font pixel nhỏ hơn Nunito ở cùng cỡ chữ
var _num_font: Font
var _title_font: FontVariation
var _pulse_time: float = 0.0

# Screens
var _login_root: Control
var _login_backdrop: _MenuBackdrop
var _lobby_root: Control
var _lobby_main: VBoxContainer
var _login_main: VBoxContainer
var _lobby_backdrop: _MenuBackdrop
var _game_hud: Control

# Login refs
var _login_error_box: PanelContainer
var _login_error_label: Label
var _login_google_btn: Button
var _login_waiting_box: PanelContainer
var _login_wait_dot: Panel
var _login_guest_btn: Button
var _login_guest_form: VBoxContainer
var _login_guest_input: LineEdit
var _show_guest_input: bool = false

# Lobby refs
var _lobby_user_name: Label
var _lobby_user_sub: Label
var _lobby_user_avatar: TextureRect
var _shared_badges: Dictionary = {} # mã phòng chung → [chấm, chữ]
var _shared_total: Label
var _shared_search: LineEdit
var _shared_grid: GridContainer
var _shared_none: Label
var _shared_sorted: bool = false
var _lobby_custom_room_input: LineEdit

# TopBar refs
const HUD_MARGIN: int = 16
const HUD_HEIGHT: int = 46
var _topbar: HBoxContainer # phòng và cửa sổ, ở giữa cạnh trên
var _clock_wrap: HBoxContainer # Pomodoro, góc trên phải
var _top_copy_btn: Button
const HUD_DOCK_HEIGHT: int = 46 # ô chat, thanh nhạc và thanh nút cùng một bề dày
const HUD_SIDE_WIDTH: int = 264 # chat, thanh nút và Pomodoro cùng bề ngang, để hai bên cân nhau
var _bottom_right: VBoxContainer
var _dock_tiles: HBoxContainer
var _desk_picker: HBoxContainer # laptop, tablet hay sách; chỉ hiện khi ngồi bàn
var _desk_btns: Dictionary = {}
var _scene_panel: PanelContainer
var _show_scene: bool = false
var _zoom_labels: Array[Label] = []
var _top_play_btn: Button
var _focus_toggle_btn: Button # mở hoặc thu hộp Pomodoro
var _top_progress: ProgressBar
var _mini_topbar_panel: PanelContainer
var _mini_status_dot: Panel
var _mini_room_label: Label
var _mini_timer_label: Label
var _mini_pin_btn: Button
var _top_room_pill: PanelContainer
var _top_status_dot: Panel
var _top_crown_icon: TextureRect
var _top_room_label: Label
var _top_conn_label: Label
var _top_count_label: Label
var _room_copy_btn: Button
var _copy_timer: Timer
var _is_copied_flash: bool = false
var _top_day_btn: Button
var _top_sunset_btn: Button
var _top_night_btn: Button
var _top_rain_btn: Button
var _top_decor_btn: Button
var _top_focus_btn: Button
var _top_pin_btn: Button
var _top_full_btn: Button
var _embedded_banner_btn: Button

# FocusPanel refs
var _focus_panel: PanelContainer # một khung duy nhất: hàng đồng hồ, bấm thì phình ra thân bên dưới
var _focus_clip: Control
var _focus_body: VBoxContainer
var _focus_open: bool = false
var _focus_t: float = 0.0 # 0 là thu gọn, 1 là mở hết
var _focus_tween: Tween
var _focus_reset_btn: Button
var _focus_pomo_count: Label
var _focus_pomo_box: HBoxContainer
var _focus_mode_btns: Dictionary = {}
var _focus_sync_btn: Button
var _todo_count_label: Label
var _todo_input: LineEdit
var _todo_list_vbox: VBoxContainer
var _todo_scroll: ScrollContainer

# BuildCatalogDock refs
var _build_dock: PanelContainer
var _build_tab_btns: Dictionary = {}
var _build_count_label: Label
var _build_hint_label: Label
var _build_moving_box: HBoxContainer
var _build_moving_label: Label
var _build_flip_btn: Button
var _build_floor_area: VBoxContainer
var _build_catalog_scroll: ScrollContainer
var _build_catalog_hbox: HBoxContainer
var _build_floor_brush_btns: Dictionary = {}
var _build_wall_add_btn: Button
var _build_wall_rem_btn: Button
var _build_floor_budget_label: Label
var _build_wall_budget_label: Label
var _build_wall_theme_btns: Dictionary = {}
var _build_reset_btn: Button

# Máy nghe nhạc
var _music: MusicPanel
var _player_wrap: HBoxContainer # máy nghe nhạc nhỏ, luôn ở giữa cạnh dưới
var _player: MusicPanel.Bar

# ChatBar refs
var _chat_pill: PanelContainer
var _chat_send_btn: Button
var _react_strip: PanelContainer
var _chat_log_panel: PanelContainer
var _chat_log_vbox: VBoxContainer
var _chat_sit_btn: Button
var _profile_tile: Button
var _scene_btn: Button
var _chat_input: LineEdit
var _show_chat_log: bool = true

# Zoom & Hover & Toast
var _bottom_left: VBoxContainer
var _zoom_pill: PanelContainer
var _hover_hint_wrap: HBoxContainer
var _hover_hint_pill: PanelContainer
var _hover_hint_label: Label
var _toast_wrap: HBoxContainer
var _toast_pill: PanelContainer
var _toast_label: Label

# Room Modal refs
var _room_modal: Control
var _room_modal_title: Label
var _room_modal_code: Label
var _room_modal_host_badge: PanelContainer
var _room_modal_count: Label
var _room_modal_guest_check: CheckButton
var _room_modal_input: LineEdit
var _room_modal_players_flow: HFlowContainer

# Profile Modal refs
var _profile_modal: Control
var _study: StudyPanel
var _lobby_streak: Label
var _today_label: Label
var _today_bar: ProgressBar
var _streak_label: Label
var _cam_icon: TextureRect
var _subject_input: LineEdit
var _subject_menu: PopupMenu
var _profile_title: Label
var _profile_close_btn: Button
var _profile_preview_tab_btns: Dictionary = {}
var _profile_preview_name: Label
var _profile_preview_badge: PanelContainer
var _profile_preview_tex: TextureRect
var _part_tab: String = "hair"
var _part_tab_btns: Dictionary = {}
var _part_pages: Dictionary = {}
var _part_option_btns: Dictionary = {}
var _profile_name_input: LineEdit
var _profile_part_btns: Dictionary = {}
var _profile_color_btns: Dictionary = {}
var _profile_submit_btn: Button

var _draft_name: String = "Người chơi"
var _draft_avatar: Dictionary = {}
var _draft_color: String = "#e8a856"
var _preview_tab: String = "idle"
var _facing_idx: int = 0
var _walk_frame: int = 0
var _walk_timer: Timer
var _was_profile_modal_open: bool = false
var _was_room_modal_open: bool = false

# Update Banner refs
var _update_banner: PanelContainer
var _server_banner: PanelContainer
var _server_title: Label
var _server_sub: Label
var _server_bar: ProgressBar
var _update_label: Label
var _update_install_btn: Button
var _update_close_btn: Button


func _ready() -> void:
	layer = 10
	_init_theme()
	_build_root()
	_build_login_screen()
	_build_lobby_screen()
	_build_game_hud()
	_build_room_modal()
	_music = MusicPanel.new()
	_root.add_child(_music)
	_music.setup(self)
	_study = StudyPanel.new()
	_root.add_child(_study)
	_study.setup(self)
	_build_profile_modal()
	_build_toast_banner()
	_build_embedded_banner()
	_build_update_banner()
	_build_server_banner()

	_walk_timer = Timer.new()
	_walk_timer.wait_time = 1.0 / 15.0
	_walk_timer.autostart = true
	_walk_timer.timeout.connect(_on_walk_preview_tick)
	add_child(_walk_timer)

	_copy_timer = Timer.new()
	_copy_timer.wait_time = 1.8
	_copy_timer.one_shot = true
	_copy_timer.timeout.connect(_on_copy_flash_timeout)
	add_child(_copy_timer)

	GameStore.state_changed.connect(_refresh_all)
	GameStore.layout_changed.connect(_refresh_all)
	GameStore.players_changed.connect(_refresh_all)
	GameStore.chat_updated.connect(_refresh_chat_log)
	GameStore.pomodoro_updated.connect(_refresh_pomodoro)
	GameStore.toast_shown.connect(_refresh_toast)
	GameStore.screen_changed.connect(func(_s): _refresh_all())
	GameStore.auth_changed.connect(_refresh_all)
	GameStore.lobby_stats_updated.connect(_refresh_lobby)
	GameStore.update_state_changed.connect(_refresh_update_banner)
	StudyStore.study_changed.connect(_refresh_study)
	get_viewport().size_changed.connect(_fit_ui_scale)
	_fit_ui_scale()

	_refresh_all()
	_refresh_chat_log()


func _process(delta: float) -> void:
	_pulse_time += delta
	var pulse_alpha := 0.78 + 0.22 * sin(_pulse_time * 3.8)

	if _login_root != null and _login_root.visible:
		if _login_backdrop != null:
			_login_backdrop.step(delta)
		if _login_wait_dot != null and _login_waiting_box != null and _login_waiting_box.visible:
			_login_wait_dot.modulate.a = pulse_alpha
	elif _lobby_root != null and _lobby_root.visible:
		if _lobby_backdrop != null:
			_lobby_backdrop.step(delta)
		for code in _shared_badges:
			_shared_badges[code][0].modulate.a = pulse_alpha
	elif _game_hud != null and _game_hud.visible:
		if _top_status_dot != null and _top_status_dot.visible:
			_top_status_dot.modulate.a = pulse_alpha
		if _mini_status_dot != null and _mini_status_dot.visible:
			_mini_status_dot.modulate.a = pulse_alpha


# Cửa sổ nhỏ (chế độ mini) co chữ tới mức không đọc được, nên lớp UI có cỡ tối thiểu.
func _fit_ui_scale() -> void:
	var view := get_viewport().get_visible_rect().size
	var px_per_unit := float(get_window().size.y) / view.y
	var k := maxf(1.0, MIN_UI_SCALE / px_per_unit)
	scale = Vector2(k, k)
	# dựng chữ đúng cỡ thật trên màn hình; mặc định chỉ tính độ co cửa sổ nên chữ ở mini bị nhòe
	get_viewport().oversampling_override = px_per_unit * k
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.size = view / k


func bind_room(room: Node2D) -> void:
	room_node = room
	if room_node != null:
		room_node.zoom_changed.connect(_on_zoom_changed)
		room_node.hover_hint_changed.connect(_on_hover_hint_changed)
		room_node.desk_changed.connect(func(_state: String): _refresh_desk_picker())
		if room_node.has_method("get_zoom_ratio"):
			_on_zoom_changed(room_node.get_zoom_ratio())


# ===================================================================
# THEME & TACTILE PIXEL UI PRIMITIVES
# ===================================================================

func _init_theme() -> void:
	_ui_theme = Theme.new()
	_ui_theme.default_font = GameData.ui_font(600)
	_title_font = GameData.ui_font(700, GameData.PIXEL_FONT)
	_title_font.spacing_glyph = 1
	_title_font.spacing_space = 2
	_num_font = GameData.ui_font(800)
	_ui_theme.set_font("font", "Button", _num_font)
	_ui_theme.default_font_size = 13

	# HSlider warm pixel styling
	_ui_theme.set_stylebox("slider", "HSlider", _px_box(Color("#150e0b"), 2, Color.TRANSPARENT, 0, 0, 4))
	_ui_theme.set_stylebox("grabber_area", "HSlider", _px_box(COL_AMBER, 2, Color.TRANSPARENT, 0, 0, 4))
	_ui_theme.set_stylebox("grabber_area_highlight", "HSlider", _px_box(COL_AMBER_HOVER, 2, Color.TRANSPARENT, 0, 0, 4))
	_ui_theme.set_icon("grabber", "HSlider", _make_slider_grabber(false))
	_ui_theme.set_icon("grabber_highlight", "HSlider", _make_slider_grabber(true))

	# Slim ScrollBar styling
	var sb_track := _px_box(Color("#18100c", 0.72), 3, Color.TRANSPARENT, 0, 4, 4)
	var sb_grab := _px_box(Color("#78553d", 0.85), 3, Color("#a87b58", 0.65), 1, 4, 4)
	var sb_grab_hov := _px_box(COL_AMBER, 3, COL_AMBER_GLOW, 1, 4, 4)
	for cls in ["VScrollBar", "HScrollBar"]:
		_ui_theme.set_stylebox("scroll", cls, sb_track)
		_ui_theme.set_stylebox("scroll_focus", cls, sb_track)
		_ui_theme.set_stylebox("grabber", cls, sb_grab)
		_ui_theme.set_stylebox("grabber_highlight", cls, sb_grab_hov)
		_ui_theme.set_stylebox("grabber_pressed", cls, sb_grab_hov)

	# CheckButton warm palette
	_ui_theme.set_color("font_color", "CheckButton", COL_TEXT)
	_ui_theme.set_color("font_hover_color", "CheckButton", COL_TEXT)
	_ui_theme.set_color("font_pressed_color", "CheckButton", COL_TEXT_GOLD)
	for sb_name in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_ui_theme.set_stylebox(sb_name, "CheckButton", StyleBoxEmpty.new())
	_ui_theme.set_icon("checked", "CheckButton", _make_toggle_icon(true))
	_ui_theme.set_icon("unchecked", "CheckButton", _make_toggle_icon(false))

	# Tooltip crisp pixel frame
	_ui_theme.set_stylebox("panel", "TooltipPanel", _px_box(Color("#1f1510", 0.97), 4, COL_BORDER_WOOD, 2, 10, 6, 3, 2))
	_ui_theme.set_color("font_color", "TooltipLabel", COL_TEXT)
	_ui_theme.set_font_size("font_size", "TooltipLabel", 12)


func _make_slider_grabber(highlight: bool) -> ImageTexture:
	var img := Image.create(16, 20, false, Image.FORMAT_RGBA8)
	_chamfer(img, Rect2i(0, 0, 16, 20), COL_BORDER_DARK)
	_chamfer(img, Rect2i(2, 2, 12, 16), COL_AMBER_GLOW.darkened(0.25))
	img.fill_rect(Rect2i(4, 2, 8, 2), Color.WHITE if highlight else COL_TEXT)
	img.fill_rect(Rect2i(2, 4, 12, 10), Color.WHITE if highlight else COL_TEXT)
	return ImageTexture.create_from_image(img)


func _make_toggle_icon(on: bool) -> ImageTexture:
	var img := Image.create(42, 24, false, Image.FORMAT_RGBA8)
	_chamfer(img, Rect2i(0, 0, 42, 24), COL_BORDER_DARK)
	_chamfer(img, Rect2i(2, 2, 38, 20), COL_SAGE if on else COL_BTN_WARM_HOV)
	var x := 22 if on else 4
	_chamfer(img, Rect2i(x, 4, 16, 16), COL_TEXT if on else COL_TEXT_SUB)
	return ImageTexture.create_from_image(img)


## Khối vuông vát góc hai điểm, cùng dáng với khung và nút.
func _chamfer(img: Image, rect: Rect2i, col: Color) -> void:
	img.fill_rect(rect.grow_individual(-2, 0, -2, 0), col)
	img.fill_rect(rect.grow_individual(0, -2, 0, -2), col)


func _px_box(bg: Color, radius: int = 5, border: Color = COL_BORDER_WOOD, bw: int = 2, pad_x: int = 12, pad_y: int = 8, bottom_bw: int = -1, shadow_y: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 1
	sb.anti_aliasing = false
	var effective_bottom := bw if bottom_bw < 0 else bottom_bw
	if bw > 0 or effective_bottom > 0:
		sb.border_color = border
		sb.border_width_left = bw
		sb.border_width_right = bw
		sb.border_width_top = bw
		sb.border_width_bottom = effective_bottom
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow_y > 0:
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, shadow_y)
		sb.shadow_color = Color("#0c0704", 0.55)
	return sb


func _px_panel(bg: Color = COL_PANEL, border: Color = COL_BORDER_WOOD, pad_x: int = 16, pad_y: int = 14, radius: int = 6) -> StyleBoxFlat:
	return _px_box(bg, radius, border, 2, pad_x, pad_y, 4, 3)


func _box(bg: Color, radius: int = 5, border: Color = Color.TRANSPARENT, border_w: int = 0, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	return _px_box(bg, radius, border, border_w, pad_x, pad_y, border_w, 0)


func _btn(text: String, bg: Color, hover_bg: Color, radius: int = 5, border: Color = Color.TRANSPARENT, border_w: int = 0, pad_x: int = 12, pad_y: int = 6, font_size: int = 12, font_col: Color = COL_TEXT, icon_tex: Texture2D = null, icon_size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# nút nhỏ dùng Nunito đậm cho dễ đọc, chỉ nút lớn mới dùng chữ pixel
	var eff_size := roundi(font_size * PIXEL_FONT_SCALE) if font_size > 13 else maxi(font_size + 1, 13)
	b.add_theme_font_size_override("font_size", eff_size)
	if icon_tex != null:
		b.icon = icon_tex
		b.add_theme_constant_override("icon_max_width", icon_size)
		b.add_theme_constant_override("h_separation", 6)
	if font_size > 13:
		b.add_theme_font_override("font", _title_font)
	_style_btn(b, bg, hover_bg, radius, border, border_w, pad_x, pad_y, font_col)
	return b


func _style_btn(b: Button, bg: Color, hover_bg: Color, radius: int = 5, border: Color = Color.TRANSPARENT, border_w: int = 0, pad_x: int = 10, pad_y: int = 6, font_col: Color = COL_TEXT) -> void:
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_color_override("font_disabled_color", COL_TEXT_MUTED)
	b.add_theme_stylebox_override("normal", _btn_box(bg, radius, border, border_w, pad_x, pad_y))
	b.add_theme_stylebox_override("hover", _btn_box(hover_bg, radius, border, border_w, pad_x, pad_y))
	b.add_theme_stylebox_override("pressed", _btn_box(hover_bg.darkened(0.12), radius, border, border_w, pad_x, pad_y, true))
	b.add_theme_stylebox_override("disabled", _btn_box(Color(bg.darkened(0.3), bg.a * 0.6), radius, Color.TRANSPARENT, 0, pad_x, pad_y))


## Mặt nút: phẳng, chỉ có gờ tối ở đáy như phím bấm. Viền (border) dành cho thứ đang chọn.
func _btn_box(bg: Color, radius: int, border: Color, border_w: int, pad_x: int, pad_y: int, down: bool = false) -> StyleBoxFlat:
	if bg.a <= 0.2:
		return _px_box(bg, radius, Color.TRANSPARENT, 0, pad_x, pad_y, 0, 0)
	if border.a > 0.01 and border_w > 0:
		return _px_box(bg, radius, border, border_w, pad_x, pad_y, border_w, 0)
	var sb := _px_box(bg, radius, bg.darkened(0.38), 0, pad_x, pad_y, 0 if down else 3, 0)
	# chữ nằm giữa phần mặt nút, và lún xuống khi bấm
	sb.content_margin_top = pad_y + (2 if down else 0)
	sb.content_margin_bottom = pad_y + (0 if down else 2)
	return sb


func _icon_btn(icon_tex: Texture2D, tooltip: String, bg: Color, hover_bg: Color, border: Color = Color.TRANSPARENT, size_px: int = 28, icon_size: int = 16) -> Button:
	var b := Button.new()
	b.text = ""
	b.icon = icon_tex
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(size_px, size_px)
	b.tooltip_text = tooltip
	b.add_theme_constant_override("icon_max_width", icon_size)
	var pad := 2 if size_px <= 22 else 4
	_style_btn(b, bg, hover_bg, 4, border, 1 if border.a > 0.01 else 0, pad, pad)
	return b


func _make_divider(vertical: bool = true, length: int = 18) -> ColorRect:
	var d := ColorRect.new()
	d.color = COL_DIVIDER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		d.custom_minimum_size = Vector2(2, length)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		d.custom_minimum_size = Vector2(0, 2)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return d


func _make_status_dot(diameter: int = 9) -> Panel:
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(diameter, diameter)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_status_dot(dot, COL_SAGE_GLOW)
	return dot


func _set_status_dot(dot: Panel, col: Color) -> void:
	if dot == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(999)
	sb.corner_detail = 8
	sb.anti_aliasing = true
	sb.set_border_width_all(1)
	sb.border_color = col.lightened(0.35)
	sb.shadow_size = 4
	sb.shadow_color = Color(col.r, col.g, col.b, 0.55)
	sb.shadow_offset = Vector2.ZERO
	dot.add_theme_stylebox_override("panel", sb)


func _make_icon(tex: Texture2D, sz: int = 16) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _input_box(placeholder: String, max_len: int = 48) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.max_length = max_len
	le.add_theme_font_size_override("font_size", 14)
	le.add_theme_color_override("font_color", COL_TEXT)
	le.add_theme_color_override("font_placeholder_color", COL_TEXT_MUTED)
	le.add_theme_color_override("caret_color", COL_AMBER_GLOW)
	le.add_theme_stylebox_override("normal", _px_box(COL_WELL, 4, Color("#4d3629"), 1, 10, 6, 2, 0))
	le.add_theme_stylebox_override("focus", _px_box(Color("#150e0b", 0.98), 4, COL_AMBER_GLOW, 2, 10, 6, 2, 0))
	return le


func _lbl(text: String, size: int = 12, col: Color = COL_TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var eff_size := maxi(size + 1, 13) if size <= 13 else size
	l.add_theme_font_size_override("font_size", eff_size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _title(text: String, size: int, col: Color = Color("#fff3dc")) -> Label:
	var l := _lbl(text, roundi(size * PIXEL_FONT_SCALE), col)
	l.add_theme_font_override("font", _title_font)
	return l


## Cho phép chọn nút bằng bàn phím (màn đăng nhập và sảnh; trong phòng phím dùng để di chuyển).
func _focusable(b: Button) -> void:
	b.focus_mode = Control.FOCUS_ALL
	var ring := _px_box(Color.TRANSPARENT, 6, COL_AMBER_GLOW, 2, 0, 0)
	ring.draw_center = false
	ring.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus", ring)


func _num_lbl(text: String, size: int = 12, col: Color = COL_TEXT) -> Label:
	var l := _lbl(text, size, col, false)
	l.add_theme_font_override("font", _num_font)
	return l


func _make_badge_pill(text: String, bg: Color, border: Color, text_col: Color, icon_tex: Texture2D = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _px_box(bg, 4, border, 1, 8, 3, 2, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if icon_tex != null:
		h.add_child(_make_icon(icon_tex, 13))
	var lbl := _lbl(text, 10, text_col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(lbl)
	return p


func _build_root() -> void:
	_root = Control.new()
	_root.name = "UIRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _ui_theme
	add_child(_root)


# ===================================================================
# 1. LOGIN SCREEN
# ===================================================================

func _build_login_screen() -> void:
	_login_root = Control.new()
	_login_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_login_root)

	_login_backdrop = _MenuBackdrop.new()
	_login_backdrop.show_room = true
	_login_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_login_root.add_child(_login_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_login_root.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(330, 0)
	vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	_login_main = vbox

	var logo := _make_icon(GameData.get_texture("res://icon.png"), 120)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vbox.add_child(logo)
	vbox.add_child(_title("Deskmates", 56))
	vbox.add_child(_lbl("Học cùng bạn bè trong một căn phòng ấm, hoặc yên tĩnh trong phòng của riêng mình.", 15, COL_TEXT_SUB, true))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(gap)

	# Error banner
	_login_error_box = PanelContainer.new()
	_login_error_box.add_theme_stylebox_override("panel", _px_box(Color("#4f1d1a"), 4, COL_DANGER_HOVER, 1, 12, 8, 2, 0))
	_login_error_box.visible = false
	vbox.add_child(_login_error_box)
	var err_h := HBoxContainer.new()
	err_h.add_theme_constant_override("separation", 8)
	_login_error_box.add_child(err_h)
	_login_error_label = _lbl("", 13, Color("#ffd4cf"), true)
	_login_error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	err_h.add_child(_login_error_label)
	var err_close := _icon_btn(PixelIcons.get_icon("close", Color("#ffd4cf")), "Đóng", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 24, 12)
	err_close.pressed.connect(func(): GameStore.clear_auth_error())
	err_h.add_child(err_close)

	# Màu nền, viền và logo theo quy chuẩn nút của Google
	_login_google_btn = _btn("Tiếp tục với Google", Color.WHITE, Color("#f2f2f2"), 5, Color("#c4c7c5"), 1, 16, 11, 15, Color("#1f1f1f"), GameData.get_texture("res://sprites/menu/google.svg"), 20)
	_login_google_btn.add_theme_constant_override("h_separation", 12)
	_login_google_btn.pressed.connect(func(): GameStore.start_google_login())
	_focusable(_login_google_btn)
	vbox.add_child(_login_google_btn)

	# Google waiting box
	_login_waiting_box = PanelContainer.new()
	_login_waiting_box.add_theme_stylebox_override("panel", _px_box(COL_CARD, 5, COL_AMBER, 2, 14, 12, 3, 0))
	_login_waiting_box.visible = false
	vbox.add_child(_login_waiting_box)
	var wait_v := VBoxContainer.new()
	wait_v.add_theme_constant_override("separation", 8)
	_login_waiting_box.add_child(wait_v)
	var w_hdr := HBoxContainer.new()
	w_hdr.add_theme_constant_override("separation", 8)
	wait_v.add_child(w_hdr)
	_login_wait_dot = _make_status_dot(9)
	_set_status_dot(_login_wait_dot, COL_AMBER_GLOW)
	w_hdr.add_child(_login_wait_dot)
	w_hdr.add_child(_lbl("Đang chờ bạn chọn tài khoản", 14, COL_TEXT_GOLD))
	wait_v.add_child(_lbl("Trình duyệt vừa mở trang đăng nhập Google. Chọn xong, quay lại đây là vào được ngay.", 13, COL_TEXT_SUB, true))
	var cancel_google := _btn("Hủy", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 12, 6, 12, COL_TEXT)
	cancel_google.pressed.connect(func(): GameStore.cancel_google_login())
	_focusable(cancel_google)
	wait_v.add_child(cancel_google)

	_login_guest_btn = _btn("Vào với tư cách khách", COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 16, 11, 15, COL_TEXT)
	_login_guest_btn.pressed.connect(func():
		_show_guest_input = true
		_refresh_login()
		_login_guest_input.grab_focus()
		_login_guest_input.select_all()
	)
	_focusable(_login_guest_btn)
	vbox.add_child(_login_guest_btn)

	# Guest input form
	_login_guest_form = VBoxContainer.new()
	_login_guest_form.add_theme_constant_override("separation", 8)
	_login_guest_form.visible = false
	vbox.add_child(_login_guest_form)
	_login_guest_form.add_child(_lbl("Mọi người sẽ gọi bạn là", 13, COL_TEXT_SUB))
	_login_guest_input = _input_box("Tên của bạn", 20)
	_login_guest_input.custom_minimum_size = Vector2(0, 40)
	_login_guest_input.text = "Khách"
	_login_guest_input.text_submitted.connect(func(txt: String): GameStore.login_as_guest(txt))
	_login_guest_form.add_child(_login_guest_input)
	var guest_btns := HBoxContainer.new()
	guest_btns.add_theme_constant_override("separation", 8)
	_login_guest_form.add_child(guest_btns)
	var go_btn := _btn("Vào sảnh", COL_AMBER, COL_AMBER_HOVER, 5, Color.TRANSPARENT, 0, 14, 9, 14, COL_INK)
	go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_btn.pressed.connect(func(): GameStore.login_as_guest(_login_guest_input.text))
	_focusable(go_btn)
	guest_btns.add_child(go_btn)
	var cancel_g := _btn("Hủy", COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 14, 9, 14, COL_TEXT_SUB)
	cancel_g.pressed.connect(func():
		_show_guest_input = false
		_refresh_login()
	)
	_focusable(cancel_g)
	guest_btns.add_child(cancel_g)

	if GameStore.on_web:
		vbox.add_child(_download_btn())
		vbox.add_child(_lbl("Đây là bản chơi thử trên trình duyệt. Bản cài có thêm cửa sổ mini và ghim trên cùng.", 12, COL_TEXT_SUB, true))
	vbox.add_child(_lbl("Phiên bản %s" % GameStore.app_version, 11, COL_TEXT_MUTED))


# ===================================================================
# 2. LOBBY SCREEN
# ===================================================================

## Chỉ có trên bản web.
func _download_btn() -> Button:
	var b := _btn("Tải bản cài", COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 16, 9, 14, COL_TEXT)
	b.tooltip_text = "Miễn phí cho Windows và macOS"
	b.pressed.connect(func(): OS.shell_open(GameStore.GITHUB_RELEASE_PAGE_URL))
	_focusable(b)
	return b


func _build_lobby_screen() -> void:
	_lobby_root = Control.new()
	_lobby_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_lobby_root)

	_lobby_backdrop = _MenuBackdrop.new()
	_lobby_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lobby_root.add_child(_lobby_backdrop)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lobby_root.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)

	var main_v := VBoxContainer.new()
	main_v.custom_minimum_size = Vector2(920, 0)
	main_v.add_theme_constant_override("separation", 20)
	center.add_child(main_v)
	_lobby_main = main_v

	# Lời chào và tài khoản
	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 14)
	main_v.add_child(h_row)

	var av_frame := PanelContainer.new()
	av_frame.add_theme_stylebox_override("panel", _px_box(COL_CARD, 5, COL_BORDER_WOOD, 2, 4, 4, 2, 0))
	h_row.add_child(av_frame)
	_lobby_user_avatar = TextureRect.new()
	_lobby_user_avatar.custom_minimum_size = Vector2(52, 52)
	_lobby_user_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lobby_user_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_frame.add_child(_lobby_user_avatar)

	var u_info := VBoxContainer.new()
	u_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	u_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	u_info.add_theme_constant_override("separation", -4)
	h_row.add_child(u_info)
	_lobby_user_name = _title("", 28)
	_lobby_user_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	u_info.add_child(_lobby_user_name)
	_lobby_user_sub = _lbl("", 13, COL_TEXT_SUB)
	u_info.add_child(_lobby_user_sub)

	_lobby_streak = _lbl("", 14, COL_TEXT_GOLD)
	_lobby_streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_row.add_child(_lobby_streak)
	for t in [["Hồ sơ", "me"], ["Xếp hạng", "board"]]:
		var sb := _btn(t[0], COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 14, 8, 13, COL_TEXT)
		sb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sb.pressed.connect(func(): _study.open(t[1]))
		_focusable(sb)
		h_row.add_child(sb)
	var outfit_btn := _btn("Đổi nhân vật", COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 14, 8, 13, COL_TEXT)
	outfit_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outfit_btn.pressed.connect(func(): GameStore.set_show_profile_modal(true))
	_focusable(outfit_btn)
	h_row.add_child(outfit_btn)
	var logout_btn := _btn("Đăng xuất", Color.TRANSPARENT, COL_BTN_GHOST_HOV, 5, Color.TRANSPARENT, 0, 12, 8, 13, COL_TEXT_SUB)
	logout_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logout_btn.pressed.connect(func(): GameStore.logout())
	_focusable(logout_btn)
	h_row.add_child(logout_btn)

	var on_join_pers := func():
		var uid := str(GameStore.user.get("uid", "MYROOM"))
		var regex := RegEx.new()
		regex.compile("[^a-zA-Z0-9]")
		var clean_uid := regex.sub(uid, "", true)
		if clean_uid.length() > 8:
			clean_uid = clean_uid.substr(clean_uid.length() - 8)
		clean_uid = clean_uid.to_upper()
		if clean_uid.is_empty():
			clean_uid = "MYROOM"
		GameStore.set_screen("game")
		GameStore.join_room("ROOM_%s" % clean_uid, true)

	# Mọi phòng chung nằm trong một khung cỡ cố định, phòng riêng ở bên phải
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 20)
	main_v.add_child(cards)
	_build_shared_list(cards)

	var pers_v := _lobby_room_card(cards, 1.0, "res://sprites/menu/card_personal.webp", on_join_pers)
	pers_v.add_child(_title("Phòng của tôi", 23))
	_lobby_card_text(pers_v, "Căn phòng riêng để bạn tự lát sàn và bày đồ.")
	var btn_pers := _btn("Vào phòng của tôi", COL_BTN_WARM_HOV, Color("#64493a"), 5, Color.TRANSPARENT, 0, 16, 11, 15, COL_TEXT)
	btn_pers.pressed.connect(on_join_pers)
	_focusable(btn_pers)
	pers_v.add_child(btn_pers)

	# Vào bằng mã phòng
	var j_row := HBoxContainer.new()
	j_row.add_theme_constant_override("separation", 10)
	main_v.add_child(j_row)
	j_row.add_child(_lbl("Bạn bè gửi mã phòng?", 14, COL_TEXT_SUB))
	_lobby_custom_room_input = _input_box("Nhập mã, ví dụ STUDY123", 24)
	_lobby_custom_room_input.custom_minimum_size = Vector2(230, 38)
	_lobby_custom_room_input.text_submitted.connect(func(txt: String): _join_custom_lobby_room(txt))
	j_row.add_child(_lobby_custom_room_input)
	var j_btn := _btn("Vào phòng", COL_BTN_WARM, COL_BTN_WARM_HOV, 5, Color.TRANSPARENT, 0, 16, 8, 13, COL_TEXT)
	j_btn.pressed.connect(func(): _join_custom_lobby_room(_lobby_custom_room_input.text))
	_focusable(j_btn)
	j_row.add_child(j_btn)
	var foot := _lbl("Phiên bản %s" % GameStore.app_version, 11, COL_TEXT_MUTED)
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	j_row.add_child(foot)
	if GameStore.on_web:
		j_row.add_child(_download_btn())


## Bảng "Server chung": lưới thẻ dựng từ SHARED_ROOMS, cuộn bên trong nên bao nhiêu phòng thì khung vẫn cỡ này.
func _build_shared_list(cards: Container) -> void:
	var many := GameData.SHARED_ROOMS.size() > 6
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 2.0
	panel.add_theme_stylebox_override("panel", _px_box(COL_CARD, 5, COL_BORDER_WOOD, 2, 12, 10, 2, 0))
	cards.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.custom_minimum_size = Vector2(0, 38)
	v.add_child(head)
	head.add_child(_title("Server chung", 23))
	_shared_total = _lbl("", 13, COL_TEXT_SUB)
	_shared_total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shared_total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_shared_total)
	_shared_search = _input_box("Tìm server", 30)
	_shared_search.custom_minimum_size = Vector2(190, 36)
	_shared_search.visible = many
	_shared_search.clear_button_enabled = true
	_shared_search.text_changed.connect(func(_t: String): _filter_shared())
	head.add_child(_shared_search)

	_shared_none = _lbl("Không có server nào tên như vậy.", 14, COL_TEXT_SUB)
	_shared_none.visible = false
	v.add_child(_shared_none)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	v.add_child(scroll)
	_shared_grid = GridContainer.new()
	_shared_grid.columns = 2
	_shared_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shared_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shared_grid.add_theme_constant_override("h_separation", 12)
	_shared_grid.add_theme_constant_override("v_separation", 12)
	var gap := MarginContainer.new() # chừa chỗ cho thanh cuộn
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.add_theme_constant_override("margin_right", 8 if GameData.SHARED_ROOMS.size() > 4 else 0)
	scroll.add_child(gap)
	gap.add_child(_shared_grid)
	for code in GameData.SHARED_ROOMS:
		_shared_card(code)


## Một phòng chung: tranh ở trên, tên và số người ở dưới. Bấm đâu trên thẻ cũng vào.
func _shared_card(code: String) -> void:
	var info: Dictionary = GameData.SHARED_ROOMS[code]
	var on_join := func():
		GameStore.set_screen("game")
		GameStore.join_room(code)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if GameData.SHARED_ROOMS.size() <= 4:
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# 5 phòng trở lên thì thẻ thấp hơn, để ló hàng sau cho biết còn cuộn được
	card.custom_minimum_size = Vector2(0, 150 if GameData.SHARED_ROOMS.size() <= 4 else 146)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = str(info["about"])
	card.set_meta("code", code)
	var norm := _px_box(Color("#3f2e24"), 5, COL_BORDER_WOOD, 2, 2, 2, 2, 0)
	var hov := _px_box(Color("#4a362a"), 5, COL_AMBER_GLOW, 2, 2, 2, 2, 0)
	card.add_theme_stylebox_override("panel", norm)
	card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hov))
	card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", norm))
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			on_join.call()
	)
	_shared_grid.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var art := TextureRect.new()
	art.texture = GameData.get_texture("res://sprites/menu/%s.webp" % info["art"])
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8 if side in ["top", "bottom"] else 12)
	v.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var label := _title(str(info["name"]), 19)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(label)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 7)
	status.custom_minimum_size = Vector2(0, 18)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(status)
	var dot := _make_status_dot(9)
	status.add_child(dot)
	var badge := _lbl("", 13, COL_TEXT_SUB)
	status.add_child(badge)
	_shared_badges[code] = [dot, badge]

	# ít phòng thì phòng đầu có nút hổ phách; nhiều phòng thì thứ tự đổi theo số người nên không nêu phòng nào
	var primary := _shared_badges.size() == 1 and not _shared_search.visible
	var b := _btn("Vào", COL_AMBER if primary else COL_BTN_WARM_HOV, COL_AMBER_HOVER if primary else Color("#64493a"), 5, Color.TRANSPARENT, 0, 16, 7, 14, COL_INK if primary else COL_TEXT)
	b.tooltip_text = "Vào %s" % info["name"]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_join)
	_focusable(b)
	row.add_child(b)


func _plain(text: String) -> String:
	if text.is_empty():
		return "" # strip_diacritics báo lỗi với chuỗi rỗng
	return TextServerManager.get_primary_interface().strip_diacritics(text.to_lower().replace("đ", "d"))


## Lọc theo ô tìm, gõ không dấu cũng ra.
func _filter_shared() -> void:
	var want := _plain(_shared_search.text.strip_edges())
	var found := false
	for card in _shared_grid.get_children():
		var info: Dictionary = GameData.SHARED_ROOMS[card.get_meta("code")]
		card.visible = want.is_empty() or _plain("%s %s" % [info["name"], info["about"]]).contains(want)
		found = found or card.visible
	_shared_none.visible = not found


## Nhiều phòng thì phòng đông lên trước. Chỉ xếp lúc vừa về sảnh, để thẻ không nhảy chỗ dưới con trỏ.
func _sort_shared() -> void:
	if not _shared_search.visible or GameStore.shared_counts.is_empty():
		return
	_shared_sorted = true
	var order: Array = GameData.SHARED_ROOMS.keys()
	var rank := {}
	for i in range(order.size()):
		rank[order[i]] = i - int(GameStore.shared_counts.get(order[i], 0)) * 1000
	var cards := _shared_grid.get_children()
	cards.sort_custom(func(a: Node, b: Node) -> bool: return rank[a.get_meta("code")] < rank[b.get_meta("code")])
	for i in range(cards.size()):
		_shared_grid.move_child(cards[i], i)


## Thẻ phòng: tranh tràn viền ở trên, chữ ở dưới. Bấm đâu trên thẻ cũng vào phòng. Trả về cột chứa chữ.
func _lobby_room_card(parent: Container, ratio: float, art_path: String, on_join: Callable) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = ratio
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var norm := _px_panel(COL_CARD, COL_BORDER_WOOD, 2, 2, 7)
	var hov := _px_panel(Color("#3f2e24"), COL_AMBER_GLOW, 2, 2, 7)
	card.add_theme_stylebox_override("panel", norm)
	card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hov))
	card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", norm))
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			on_join.call()
	)
	parent.add_child(card)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(outer)
	var art := TextureRect.new()
	art.texture = GameData.get_texture(art_path)
	art.custom_minimum_size = Vector2(0, 216)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(art)

	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	pad.add_theme_constant_override("margin_top", 10)
	outer.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(v)
	return v


func _lobby_card_text(parent: Container, text: String) -> void:
	var l := _lbl(text, 14, COL_TEXT_SUB, true)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, 48)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)


func _join_custom_lobby_room(raw: String) -> void:
	var clean := raw.strip_edges().to_upper().substr(0, 24)
	if clean.is_empty():
		return
	GameStore.set_screen("game")
	GameStore.join_room(clean)


# ===================================================================
# 3. GAME HUD
# ===================================================================

func _build_game_hud() -> void:
	_game_hud = Control.new()
	_game_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_game_hud)

	_build_topbar()
	_build_mini_topbar()
	_build_focus_panel()
	_build_catalog_dock()
	# hai cột dưới: mọi thứ mở thêm đều chồng lên trên trong cùng cột nên không đè nhau
	_bottom_left = _hud_column(Control.PRESET_BOTTOM_LEFT)
	_bottom_right = _hud_column(Control.PRESET_BOTTOM_RIGHT)
	_build_zoom_pill()
	_build_chat()
	_build_scene_panel()
	_build_desk_picker()
	_build_dock_tiles()
	_build_player()
	_build_hover_hint()
	_game_hud.resized.connect(_layout_bottom)
	_game_hud.resized.connect(_place_topbar)
	_game_hud.resized.connect(_update_focus_open)


func _build_topbar() -> void:
	# một thanh ở giữa: về sảnh, phòng, chép mã, cửa sổ; Pomodoro ở góc phải, thẳng mép trên với thanh này
	_topbar = HBoxContainer.new()
	_topbar.offset_top = HUD_MARGIN
	_topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_topbar.resized.connect(_place_topbar)
	_game_hud.add_child(_topbar)
	var room := _hud_group(_topbar)
	_clock_wrap = HBoxContainer.new()
	_clock_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, HUD_MARGIN)
	_clock_wrap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock_wrap.resized.connect(_place_topbar)
	_game_hud.add_child(_clock_wrap)
	_focus_panel = PanelContainer.new()
	_focus_panel.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 6, 4, 5))
	_clock_wrap.add_child(_focus_panel)
	var focus_v := VBoxContainer.new()
	focus_v.add_theme_constant_override("separation", 0)
	_focus_panel.add_child(focus_v)
	var clock := HBoxContainer.new()
	clock.custom_minimum_size = Vector2(HUD_SIDE_WIDTH - 12, HUD_HEIGHT - 8)
	clock.add_theme_constant_override("separation", 4)
	focus_v.add_child(clock)

	var lobby_btn := _icon_btn(PixelIcons.get_icon("home", COL_AMBER_GLOW), "Rời phòng, về sảnh", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 32, 18)
	lobby_btn.pressed.connect(func(): GameStore.leave_room_to_lobby())
	room.add_child(lobby_btn)
	room.add_child(_make_divider(true, 20))

	_top_room_pill = PanelContainer.new()
	var room_norm := _px_box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 8, 4, 0, 0)
	var room_hov := _px_box(COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 8, 4, 0, 0)
	_top_room_pill.add_theme_stylebox_override("panel", room_norm)
	_top_room_pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_top_room_pill.tooltip_text = "Thành viên, đổi phòng"
	_top_room_pill.mouse_entered.connect(func(): _top_room_pill.add_theme_stylebox_override("panel", room_hov))
	_top_room_pill.mouse_exited.connect(func(): _top_room_pill.add_theme_stylebox_override("panel", room_norm))
	_top_room_pill.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			GameStore.set_show_room_modal(true)
	)
	room.add_child(_top_room_pill)

	var rb_h := HBoxContainer.new()
	rb_h.add_theme_constant_override("separation", 7)
	rb_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_room_pill.add_child(rb_h)
	_top_status_dot = _make_status_dot(9)
	rb_h.add_child(_top_status_dot)
	_top_crown_icon = _make_icon(PixelIcons.get_colored_icon("crown"), 14)
	rb_h.add_child(_top_crown_icon)
	_top_room_label = _num_lbl("GENERAL", 13, Color("#fff3dc"))
	_top_room_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rb_h.add_child(_top_room_label)
	_top_conn_label = _lbl("Đang kết nối", 11, COL_AMBER_GLOW)
	_top_conn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rb_h.add_child(_top_conn_label)
	rb_h.add_child(_make_icon(PixelIcons.get_icon("users", COL_TEXT_SUB), 15))
	_top_count_label = _num_lbl("1", 12, COL_TEXT_SUB)
	_top_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rb_h.add_child(_top_count_label)
	_top_copy_btn = _btn("Chép mã", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 4, 12, COL_TEXT, PixelIcons.get_icon("copy", COL_AMBER_GLOW), 15)
	_top_copy_btn.custom_minimum_size.x = 100
	_top_copy_btn.tooltip_text = "Chép mã phòng để gửi cho bạn"
	_top_copy_btn.pressed.connect(_copy_room_code)
	room.add_child(_top_copy_btn)
	room.add_child(_make_divider(true, 20))

	# đồng hồ: bấm giờ ngay tại đây, bấm vào số để mở bảng Pomodoro
	_top_play_btn = _icon_btn(PixelIcons.get_icon("play", COL_INK), "Bắt đầu", COL_AMBER, COL_AMBER_HOVER, Color.TRANSPARENT, 32, 16)
	_top_play_btn.pressed.connect(_toggle_pomodoro)
	clock.add_child(_top_play_btn)
	var time_v := VBoxContainer.new()
	time_v.alignment = BoxContainer.ALIGNMENT_CENTER
	time_v.add_theme_constant_override("separation", 0)
	time_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock.add_child(time_v)
	var toggle_focus := func():
		var open := not _focus_open
		_set_popover(false, false)
		GameStore.set_show_focus_panel(open)
	_top_focus_btn = _btn("25:00", Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 8, 0, 17, Color("#fff3dc"))
	_top_focus_btn.custom_minimum_size.x = 84
	_top_focus_btn.tooltip_text = "Pomodoro và việc cần làm"
	_top_focus_btn.pressed.connect(toggle_focus)
	time_v.add_child(_top_focus_btn)
	_top_progress = ProgressBar.new()
	_top_progress.custom_minimum_size = Vector2(0, 3)
	_top_progress.show_percentage = false
	_top_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_progress.add_theme_stylebox_override("background", _px_box(COL_DIVIDER, 0, COL_DIVIDER, 0, 0, 0, 0, 0))
	_top_progress.add_theme_stylebox_override("fill", _px_box(COL_AMBER_GLOW, 0, COL_AMBER_GLOW, 0, 0, 0, 0, 0))
	time_v.add_child(_top_progress)
	_focus_toggle_btn = _btn("Thu gọn", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 8, 4, 12, COL_TEXT, PixelIcons.get_icon("up", COL_AMBER_GLOW), 14)
	_focus_toggle_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_focus_toggle_btn.custom_minimum_size.x = 92 # hai chữ dài ngắn khác nhau, giữ nút đứng yên một chỗ
	_focus_toggle_btn.pressed.connect(toggle_focus)
	clock.add_child(_focus_toggle_btn)

	_top_pin_btn = _icon_btn(PixelIcons.get_icon("pin", COL_TEXT_SUB), "Luôn hiện trên cùng", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 34, 18)
	_top_pin_btn.pressed.connect(func(): GameStore.toggle_always_on_top())
	_top_pin_btn.visible = not GameStore.on_web
	room.add_child(_top_pin_btn)
	var mini_btn := _icon_btn(PixelIcons.get_icon("mini", COL_TEXT_SUB), "Thu thành cửa sổ mini", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 34, 18)
	mini_btn.pressed.connect(func(): GameStore.toggle_mini_mode())
	mini_btn.visible = not GameStore.on_web
	room.add_child(mini_btn)
	_top_full_btn = _icon_btn(PixelIcons.get_icon("fullscreen", COL_TEXT_SUB), "Toàn màn hình (F11)", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 34, 18)
	_top_full_btn.pressed.connect(func(): GameStore.toggle_fullscreen())
	room.add_child(_top_full_btn)


## Giữa cạnh trên; cửa sổ hẹp thì nhích sang trái để không chạm Pomodoro.
func _place_topbar() -> void:
	var w := _topbar.size.x
	var limit := _game_hud.size.x - HUD_MARGIN - _clock_wrap.size.x - 8.0 - w
	_topbar.position.x = maxf(minf((_game_hud.size.x - w) * 0.5, limit), 8.0)


func _hud_column(corner: Control.LayoutPreset) -> VBoxContainer:
	var right := corner == Control.PRESET_BOTTOM_RIGHT
	var col := VBoxContainer.new()
	col.set_anchors_preset(corner)
	col.offset_left = 0 if right else HUD_MARGIN
	col.offset_right = -HUD_MARGIN if right else 0
	col.offset_bottom = -HUD_MARGIN
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_hud.add_child(col)
	return col


## Một khung gỗ, các nút bên trong để phẳng, không lồng thêm hộp.
func _hud_group(parent: Container, height: int = HUD_HEIGHT) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, height)
	panel.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 6, 4, 5))
	parent.add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	panel.add_child(h)
	return h


## Ô bấm có icon trên, chữ dưới; dùng cho thanh công cụ và bảng khung cảnh.
func _tile(text: String, icon_tex: Texture2D, tooltip: String, on_press: Callable) -> Button:
	var b := _btn(text, Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 4, 2, 11, COL_TEXT_SUB, icon_tex, 24)
	b.add_theme_constant_override("icon_max_width", 24)
	b.add_theme_constant_override("h_separation", 1)
	b.add_theme_font_size_override("font_size", 12)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = true # không thì ô tự cao thêm quá mức cần
	b.custom_minimum_size = Vector2(44, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = tooltip
	b.pressed.connect(on_press)
	return b


func _set_tile(b: Button, icon_name: String, active: bool, enabled: bool = true) -> void:
	_style_toggle(b, active, COL_TEXT_GOLD if active else (COL_TEXT_SUB if enabled else COL_TEXT_MUTED), 2)
	if not icon_name.is_empty():
		b.icon = PixelIcons.get_icon(icon_name, COL_TEXT_GOLD if active else (COL_AMBER_GLOW if enabled else COL_TEXT_MUTED))


func _style_toggle(b: Button, active: bool, font_col: Color = COL_TEXT_SUB, pad_y: int = 4, pad_x: int = 4) -> void:
	_style_btn(b, COL_ON if active else Color.TRANSPARENT, COL_ON_HOV if active else COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, pad_x, pad_y, font_col)


## Nhóm lựa chọn loại trừ nhau: một rãnh chìm, mục đang chọn nổi lên. Trả về hàng để thêm nút.
func _segments(parent: Container) -> HBoxContainer:
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", _px_box(COL_WELL, 5, Color.TRANSPARENT, 0, 3, 3, 0, 0))
	parent.add_child(well)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	well.add_child(row)
	return row


func _segment(text: String, on_press: Callable, icon_tex: Texture2D = null) -> Button:
	var b := _btn(text, Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 8, 4, 12, COL_TEXT_SUB, icon_tex, 16)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_press)
	return b


func _set_segment(b: Button, active: bool) -> void:
	_style_toggle(b, active, COL_TEXT_GOLD if active else COL_TEXT_SUB, 4, 8)


func _toggle_pomodoro() -> void:
	if bool(GameStore.pomodoro.get("isRunning", false)):
		GameStore.pause_pomodoro()
	else:
		GameStore.start_pomodoro()


func _set_popover(scene: bool, audio: bool) -> void:
	_show_scene = scene
	GameStore.set_show_audio_mixer(audio)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or GameStore.current_screen != "game":
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		if _study.visible:
			_study.close()
		elif GameStore.show_room_modal:
			GameStore.set_show_room_modal(false)
		elif GameStore.show_profile_modal and GameStore.has_customized_character:
			GameStore.set_show_profile_modal(false)
		elif _show_scene or GameStore.show_audio_mixer:
			_set_popover(false, false)
		else:
			return
		get_viewport().set_input_as_handled()
	elif (key == KEY_ENTER or key == KEY_KP_ENTER) and _chat_pill.is_visible_in_tree() and not _study.visible and not GameStore.show_room_modal and not GameStore.show_profile_modal:
		_chat_input.edit()
		get_viewport().set_input_as_handled()


func _build_mini_topbar() -> void:
	_mini_topbar_panel = PanelContainer.new()
	_mini_topbar_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_mini_topbar_panel.offset_left = 8
	_mini_topbar_panel.offset_right = -8
	_mini_topbar_panel.offset_top = 8
	_mini_topbar_panel.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 12, 6, 5))
	_mini_topbar_panel.visible = false
	_game_hud.add_child(_mini_topbar_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_mini_topbar_panel.add_child(h)

	_mini_status_dot = _make_status_dot(9)
	h.add_child(_mini_status_dot)

	_mini_room_label = _num_lbl("#GENERAL", 12, COL_TEXT)
	h.add_child(_mini_room_label)

	var timer_pill := PanelContainer.new()
	timer_pill.add_theme_stylebox_override("panel", _px_box(COL_WELL, 4, Color.TRANSPARENT, 0, 8, 2, 0, 0))
	h.add_child(timer_pill)
	_mini_timer_label = _num_lbl("25:00", 12, COL_TEXT_GOLD)
	timer_pill.add_child(_mini_timer_label)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)

	var audio_b := _icon_btn(PixelIcons.get_icon("headphones", COL_AMBER_GLOW), "Âm thanh", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 30, 17)
	audio_b.pressed.connect(func(): GameStore.set_show_audio_mixer(not GameStore.show_audio_mixer))
	h.add_child(audio_b)

	_mini_pin_btn = _icon_btn(PixelIcons.get_icon("pin", COL_TEXT_SUB), "Luôn hiện trên cùng", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 30, 17)
	_mini_pin_btn.pressed.connect(func(): GameStore.toggle_always_on_top())
	h.add_child(_mini_pin_btn)

	var max_b := _icon_btn(PixelIcons.get_icon("external", COL_TEXT_GOLD), "Mở lại cửa sổ lớn", COL_AMBER, COL_AMBER_HOVER, Color.TRANSPARENT, 30, 17)
	max_b.pressed.connect(func(): GameStore.toggle_mini_mode())
	h.add_child(max_b)


func _build_focus_panel() -> void:
	# thân bị cắt theo _focus_t nên khung phình ra, co lại chứ không mọc thêm hộp
	_focus_clip = Control.new()
	_focus_clip.clip_contents = true
	_focus_clip.visible = false
	_focus_panel.get_child(0).add_child(_focus_clip)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_right", 4)
	pad.custom_minimum_size.x = HUD_SIDE_WIDTH - 12
	_focus_clip.add_child(pad)
	pad.minimum_size_changed.connect(_fit_focus)
	pad.minimum_size_changed.connect(_update_focus_open)
	_focus_body = VBoxContainer.new()
	_focus_body.add_theme_constant_override("separation", 8)
	pad.add_child(_focus_body)
	var v := _focus_body

	var mode_row := _segments(v)
	for m in POMODORO_MODES:
		var mid := str(m["id"])
		var mb := _segment(str(m["label"]), func(): GameStore.switch_pomodoro_mode(mid))
		mode_row.add_child(mb)
		_focus_mode_btns[mid] = mb

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	v.add_child(act_row)
	_focus_reset_btn = _btn("Đặt lại", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 8, 5, 12, COL_TEXT, PixelIcons.get_icon("reset", COL_TEXT), 15)
	_focus_reset_btn.tooltip_text = "Đặt lại đồng hồ"
	_focus_reset_btn.pressed.connect(func(): GameStore.reset_pomodoro())
	_focus_sync_btn = _btn("Chạy chung", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 8, 5, 12, COL_TEXT, PixelIcons.get_icon("users", COL_TEXT_SUB), 16)
	_focus_sync_btn.pressed.connect(func(): GameStore.toggle_pomodoro_room_sync())
	for b in [_focus_reset_btn, _focus_sync_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_row.add_child(b)

	# Hôm nay và môn đang học
	var day_row := HBoxContainer.new()
	day_row.add_theme_constant_override("separation", 6)
	v.add_child(day_row)
	_today_label = _lbl("", 12, COL_TEXT)
	_today_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_today_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	day_row.add_child(_today_label)
	_cam_icon = _make_icon(PixelIcons.get_icon("camera", COL_SAGE_GLOW), 16)
	_cam_icon.tooltip_text = "Webcam đang mở"
	_cam_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	day_row.add_child(_cam_icon)
	_focus_pomo_box = HBoxContainer.new()
	_focus_pomo_box.add_theme_constant_override("separation", 4)
	_focus_pomo_box.tooltip_text = "Số phiên đã xong hôm nay"
	day_row.add_child(_focus_pomo_box)
	_focus_pomo_box.add_child(_make_icon(PixelIcons.get_colored_icon("tomato"), 16))
	_focus_pomo_count = _num_lbl("0", 12, COL_TEXT_GOLD)
	_focus_pomo_box.add_child(_focus_pomo_count)
	day_row.add_child(_make_icon(PixelIcons.get_icon("fire", COL_AMBER_GLOW), 14))
	_streak_label = _num_lbl("", 12, COL_TEXT_GOLD)
	_streak_label.mouse_filter = Control.MOUSE_FILTER_STOP
	day_row.add_child(_streak_label)
	_today_bar = ProgressBar.new()
	_today_bar.custom_minimum_size = Vector2(0, 6)
	_today_bar.show_percentage = false
	_today_bar.add_theme_stylebox_override("background", _px_box(Color("#150e0b"), 2, Color.TRANSPARENT, 0, 0, 0, 0, 0))
	_today_bar.add_theme_stylebox_override("fill", _px_box(COL_SAGE, 2, Color.TRANSPARENT, 0, 0, 0, 0, 0))
	v.add_child(_today_bar)
	var subj_row := HBoxContainer.new()
	subj_row.add_theme_constant_override("separation", 6)
	v.add_child(subj_row)
	_subject_input = _input_box("Đang học môn gì?", 24)
	_subject_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subject_input.text_submitted.connect(func(_t): _subject_input.release_focus())
	_subject_input.focus_exited.connect(func(): StudyStore.set_subject(_subject_input.text))
	subj_row.add_child(_subject_input)
	_subject_menu = PopupMenu.new()
	_subject_menu.index_pressed.connect(func(i: int): StudyStore.set_subject(_subject_menu.get_item_text(i)))
	add_child(_subject_menu)
	var subj_b := _icon_btn(PixelIcons.get_icon("book", COL_TEXT_GOLD), "Môn đã học gần đây", COL_BTN_WARM, COL_BTN_WARM_HOV, Color.TRANSPARENT, 34, 16)
	subj_b.pressed.connect(func():
		_subject_menu.clear()
		for name in StudyStore.recent_subjects():
			_subject_menu.add_item(name)
		if _subject_menu.item_count == 0:
			GameStore.show_toast("Các môn bạn đã học sẽ hiện ở đây")
			return
		_subject_menu.position = Vector2i(subj_b.get_screen_position()) + Vector2i(0, int(subj_b.size.y) + 4)
		_subject_menu.popup()
	)
	subj_row.add_child(subj_b)

	# Việc cần làm
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	v.add_child(add_row)
	_todo_input = _input_box("Thêm việc cần làm", 80)
	_todo_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_todo_input.text_submitted.connect(func(txt: String):
		if not txt.strip_edges().is_empty():
			GameStore.add_todo(txt)
			_todo_input.text = ""
	)
	add_row.add_child(_todo_input)
	_todo_count_label = _num_lbl("", 12, COL_TEXT_SUB)
	_todo_count_label.tooltip_text = "Việc đã xong"
	add_row.add_child(_todo_count_label)
	var add_b := _icon_btn(PixelIcons.get_icon("plus", COL_TEXT_GOLD), "Thêm việc", COL_BTN_WARM, COL_BTN_WARM_HOV, Color.TRANSPARENT, 34, 16)
	add_b.pressed.connect(func():
		if not _todo_input.text.strip_edges().is_empty():
			GameStore.add_todo(_todo_input.text)
			_todo_input.text = ""
	)
	add_row.add_child(add_b)

	_todo_scroll = ScrollContainer.new()
	_todo_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_todo_scroll)
	_todo_list_vbox = VBoxContainer.new()
	_todo_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_todo_list_vbox.add_theme_constant_override("separation", 6)
	_todo_scroll.add_child(_todo_list_vbox)
	# cao vừa đủ danh sách, tối đa bốn việc rồi mới cuộn
	_todo_list_vbox.minimum_size_changed.connect(_fit_todo_scroll)


## Mở hoặc thu hộp Pomodoro.
## Bảng Khung cảnh cũng ở bên phải: chỉ khi nó thật sự đè lên thì Pomodoro mới co lại, đóng bảng là phình ra.
func _update_focus_open() -> void:
	var idle := not GameStore.build_mode and not GameStore.mini_mode
	var open: bool = GameStore.show_focus_panel and idle
	if open and _show_scene:
		var scene_h: float = _scene_panel.get_combined_minimum_size().y + _bottom_right.get_theme_constant("separation")
		var free := _game_hud.size.y - 2.0 * HUD_MARGIN - HUD_DOCK_HEIGHT - scene_h - 4.0
		open = HUD_HEIGHT + (_focus_clip.get_child(0) as Control).get_combined_minimum_size().y <= free
	_set_focus_open(open)


func _set_focus_open(open: bool) -> void:
	if open == _focus_open:
		return
	_focus_open = open
	_focus_toggle_btn.text = "Thu gọn" if open else "Mở ra"
	_focus_toggle_btn.icon = PixelIcons.get_icon("up" if open else "down", COL_AMBER_GLOW)
	_focus_toggle_btn.tooltip_text = "Thu gọn hộp Pomodoro" if open else "Mở hộp Pomodoro và việc cần làm"
	if _focus_tween != null:
		_focus_tween.kill()
	_focus_tween = create_tween()
	_focus_tween.tween_method(func(t: float):
		_focus_t = t
		_fit_focus()
	, _focus_t, 1.0 if open else 0.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _fit_focus() -> void:
	var pad := _focus_clip.get_child(0) as Control
	var full := pad.get_combined_minimum_size()
	_focus_clip.visible = _focus_t > 0.0
	_focus_clip.custom_minimum_size = Vector2(0, full.y * _focus_t)
	pad.size = full


func _toggle_row(text: String, tooltip: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.tooltip_text = tooltip
	c.focus_mode = Control.FOCUS_NONE
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.add_theme_font_override("font", _ui_theme.default_font)
	c.add_theme_font_size_override("font_size", 14)
	return c


func _build_catalog_dock() -> void:
	var bottom_center := HBoxContainer.new()
	bottom_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_center.offset_bottom = -12
	bottom_center.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_center.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_hud.add_child(bottom_center)

	_build_dock = PanelContainer.new()
	_build_dock.custom_minimum_size = Vector2(880, 0)
	_build_dock.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 14, 12, 6))
	_build_dock.visible = false
	bottom_center.add_child(_build_dock)
	_build_dock.resized.connect(_layout_bottom)
	_build_dock.visibility_changed.connect(_layout_bottom)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	_build_dock.add_child(main_v)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	main_v.add_child(top_row)
	var tab_row := _segments(top_row)
	for t in TABS:
		var tid := str(t["id"])
		var tb := _segment(str(t["label"]), func(): GameStore.set_build_tab(tid), PixelIcons.get_icon(str(t["icon"]), COL_AMBER_GLOW))
		tb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tab_row.add_child(tb)
		_build_tab_btns[tid] = tb
	var top_gap := Control.new()
	top_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_gap)
	_build_flip_btn = _btn("Xoay (R)", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 12, 6, 12, COL_TEXT, PixelIcons.get_icon("rotate", COL_TEXT_SUB), 16)
	_build_flip_btn.pressed.connect(func(): GameStore.toggle_place_flipped())
	top_row.add_child(_build_flip_btn)
	var done_b := _btn("Xong", COL_AMBER, COL_AMBER_HOVER, 4, Color.TRANSPARENT, 0, 18, 6, 12, COL_INK)
	done_b.pressed.connect(func(): GameStore.toggle_build_mode(0))
	top_row.add_child(done_b)

	# Sàn và tường: mỗi hàng một việc, tên hàng ở bên trái
	_build_floor_area = VBoxContainer.new()
	_build_floor_area.custom_minimum_size = Vector2(0, 144)
	_build_floor_area.alignment = BoxContainer.ALIGNMENT_CENTER
	_build_floor_area.add_theme_constant_override("separation", 12)
	main_v.add_child(_build_floor_area)

	var floor_row := _build_tool_row("Lát sàn")
	for b in FLOOR_BRUSHES:
		var bid := str(b["id"])
		var tex: Texture2D = PixelIcons.get_icon("trash", Color("#ffa196")) if str(b["color"]).is_empty() else _make_swatch_icon(Color(str(b["color"])))
		_build_floor_brush_btns[bid] = _tool_btn(floor_row, str(b["label"]), str(b["desc"]), tex, func(): GameStore.set_active_floor_brush(bid))
	_build_floor_budget_label = _row_end(floor_row)
	_tool_btn(floor_row, "Mở rộng", "Thêm ô sàn quanh phòng", PixelIcons.get_icon("expand", COL_AMBER_GLOW), func(): GameStore.expand_floor_grid())
	_tool_btn(floor_row, "Thu gọn", "Bớt ô sàn ngoài rìa", PixelIcons.get_icon("shrink", COL_AMBER_GLOW), func(): GameStore.shrink_floor_grid())

	var wall_row := _build_tool_row("Tường")
	_build_wall_add_btn = _tool_btn(wall_row, "Dựng", "Bấm vào cạnh ô để dựng tường, R để xoay", PixelIcons.get_icon("wall_add", COL_AMBER_GLOW), func():
		GameStore.set_active_wall_brush("" if GameStore.active_wall_brush == "add" else "add"))
	_build_wall_rem_btn = _tool_btn(wall_row, "Gỡ", "Bấm vào tường để gỡ", PixelIcons.get_icon("wall_del", Color("#ffa196")), func():
		GameStore.set_active_wall_brush("" if GameStore.active_wall_brush == "remove" else "remove"))
	_tool_btn(wall_row, "Tự dựng quanh phòng", "Dựng tường theo mép sàn", null, func(): GameStore.auto_build_walls())
	_build_wall_budget_label = _row_end(wall_row)
	_build_reset_btn = _tool_btn(wall_row, RESET_LABEL, "Bỏ hết đồ đang bày và trở về phòng mẫu", PixelIcons.get_icon("reset", Color("#ffa196")), _on_reset_room_pressed)

	var theme_row := _build_tool_row("Màu tường")
	for wt in WALL_THEMES:
		var wid := str(wt["id"])
		_build_wall_theme_btns[wid] = _tool_btn(theme_row, str(wt["label"]), "", _make_swatch_icon(Color(str(wt["color"]))), func(): GameStore.set_wall_theme(wid))

	# Furniture catalog scroll
	_build_catalog_scroll = ScrollContainer.new()
	_build_catalog_scroll.custom_minimum_size = Vector2(0, 144)
	_build_catalog_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_v.add_child(_build_catalog_scroll)
	_build_catalog_hbox = HBoxContainer.new()
	_build_catalog_hbox.add_theme_constant_override("separation", 10)
	_build_catalog_scroll.add_child(_build_catalog_hbox)

	# chân kho: gợi ý bên trái, hoặc món đang di chuyển; số đồ bên phải
	var foot := HBoxContainer.new()
	foot.custom_minimum_size = Vector2(0, 30)
	foot.add_theme_constant_override("separation", 8)
	main_v.add_child(foot)
	_build_hint_label = _lbl("", 12, COL_TEXT_MUTED)
	foot.add_child(_build_hint_label)
	_build_moving_box = HBoxContainer.new()
	_build_moving_box.add_theme_constant_override("separation", 8)
	_build_moving_box.visible = false
	foot.add_child(_build_moving_box)
	_build_moving_label = _lbl("", 13, COL_TEXT_GOLD)
	_build_moving_box.add_child(_build_moving_label)
	var del_b := _btn("Xóa", COL_DANGER, COL_DANGER_HOVER, 4, Color.TRANSPARENT, 0, 10, 2, 12, Color("#fff7ed"), PixelIcons.get_icon("trash", Color("#fff7ed")), 15)
	del_b.pressed.connect(func(): GameStore.remove_item(GameStore.moving_item_uid))
	_build_moving_box.add_child(del_b)
	var cancel_m := _btn("Để lại chỗ cũ", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 2, 12, COL_TEXT)
	cancel_m.pressed.connect(func(): GameStore.start_moving_item(""))
	_build_moving_box.add_child(cancel_m)
	_build_count_label = _lbl("", 12, COL_TEXT_SUB)
	_build_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(_build_count_label)


func _build_tool_row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_build_floor_area.add_child(row)
	var l := _lbl(title, 13, COL_TEXT_SUB)
	l.custom_minimum_size.x = 76
	row.add_child(l)
	return row


func _tool_btn(row: HBoxContainer, text: String, tooltip: String, icon_tex: Texture2D, on_press: Callable) -> Button:
	var b := _btn(text, COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 5, 12, COL_TEXT, icon_tex, 18)
	b.tooltip_text = tooltip
	b.pressed.connect(on_press)
	row.add_child(b)
	return b


## Đẩy các nút thêm sau đó về mép phải; nhãn trả về ghi hạn mức còn lại (nếu phòng có).
func _row_end(row: HBoxContainer) -> Label:
	var l := _lbl("", 12, COL_TEXT_SUB)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(l)
	return l


# Đặt lại là mất hết đồ đang bày nên phải bấm hai lần.
func _on_reset_room_pressed() -> void:
	if _build_reset_btn.text == RESET_LABEL:
		_build_reset_btn.text = "Bấm lần nữa để đặt lại"
		get_tree().create_timer(3.0).timeout.connect(func(): _build_reset_btn.text = RESET_LABEL)
		return
	_build_reset_btn.text = RESET_LABEL
	GameStore.reset_default_room()


# Cạnh dưới: khi mở kho đồ thì mọi thứ dời lên trên kho; thanh nhạc ở giữa bớt nút, rồi hai bên co lại, cho vừa bề ngang.
func _layout_bottom() -> void:
	var base := maxf(_build_dock.size.y + 24.0 if _build_dock.visible else 0.0, HUD_MARGIN)
	var above_player := base + HUD_DOCK_HEIGHT + 16.0
	# tâm đĩa luôn trùng tâm thanh; đĩa to hơn thanh nên mép dưới cửa sổ cắt mất một phần nhỏ
	_player_wrap.offset_bottom = -base - (7.0 if GameStore.build_mode else 0.0)
	_hover_hint_wrap.offset_bottom = -above_player
	# cửa sổ mini không đủ ngang nên cụm zoom nằm trên thanh nhạc
	_bottom_left.offset_bottom = -(above_player if GameStore.mini_mode else base)
	# chỗ trống giữa hai bên, chừa mỗi phía một khe
	var side := HUD_MARGIN + (0 if GameStore.mini_mode else HUD_SIDE_WIDTH + 12)
	var free := 0.0 if GameStore.build_mode else _game_hud.size.x - 2.0 * side
	if free >= 505.0:
		_player.fit(112.0, floorf(minf(free - 445.0, 150.0)), true)
	else:
		_player.fit(88.0 if GameStore.build_mode else 104.0, floorf(minf(free - 312.0, 150.0)) if free >= 372.0 else 0.0, false)
	# đĩa nhô ra bên trái, nên dời thanh sang phải nửa phần nhô cho cả cụm nằm đúng giữa
	_player_wrap.offset_left = _player.disc.size.x * 0.12
	_player_wrap.offset_right = 0.0


func _make_swatch_icon(col: Color) -> ImageTexture:
	var s := 2
	var img := Image.create(12 * s, 12 * s, false, Image.FORMAT_RGBA8)
	var light := col.lightened(0.22)
	for y in range(12):
		for x in range(12):
			var c := COL_BORDER_DARK if (x == 0 or x == 11 or y == 0 or y == 11) else (light if y <= 2 else col)
			img.fill_rect(Rect2i(x * s, y * s, s, s), c)
	return ImageTexture.create_from_image(img)


## Bảng mở lên phía trên thanh công cụ, trả về [khung, thân, hàng tiêu đề].
func _popover(icon_name: String, title: String) -> Array:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(HUD_SIDE_WIDTH, 0)
	panel.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 5, 10, 5))
	panel.visible = false
	_bottom_right.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	hdr.add_child(_make_icon(PixelIcons.get_icon(icon_name, COL_AMBER_GLOW), 16))
	var t := _title(title, 14)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(t)
	var close_b := _icon_btn(PixelIcons.get_icon("close", COL_TEXT_MUTED), "Đóng (Esc)", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 28, 14)
	close_b.pressed.connect(func(): _set_popover(false, false))
	hdr.add_child(close_b)
	return [panel, v, hdr]


func _build_scene_panel() -> void:
	var pop := _popover("scene", "Khung cảnh")
	_scene_panel = pop[0]
	var v: VBoxContainer = pop[1]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	v.add_child(row)
	_top_day_btn = _tile("Ban ngày", null, "", func(): GameStore.set_lighting_mode("day"))
	_top_sunset_btn = _tile("Hoàng hôn", null, "", func(): GameStore.set_lighting_mode("sunset"))
	_top_night_btn = _tile("Ban đêm", null, "", func(): GameStore.set_lighting_mode("night"))
	_top_rain_btn = _tile("Mưa", null, "Bật hoặc tắt mưa", func(): GameStore.toggle_rain())
	for b in [_top_day_btn, _top_sunset_btn, _top_night_btn]:
		row.add_child(b)
	row.add_child(_make_divider(true, 36))
	row.add_child(_top_rain_btn)
	v.add_child(_make_divider(false))
	var zoom_row := HBoxContainer.new()
	zoom_row.add_theme_constant_override("separation", 4)
	v.add_child(zoom_row)
	var l := _lbl("Thu phóng", 12, COL_TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.tooltip_text = "Lăn chuột để thu phóng, kéo chuột phải để dời phòng"
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	zoom_row.add_child(l)
	_add_zoom_controls(zoom_row)


func _build_desk_picker() -> void:
	_desk_picker = _hud_group(_bottom_right, 0)
	var panel: Control = _desk_picker.get_parent()
	panel.custom_minimum_size.x = HUD_SIDE_WIDTH
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := _segments(_desk_picker)
	(row.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in GameData.DESK_THINGS:
		var b := _segment(str(GameData.DESK_THINGS[id]["name"]), func(): GameStore.set_desk_item(id))
		b.tooltip_text = "Món bày trước mặt khi ngồi bàn"
		row.add_child(b)
		_desk_btns[id] = b


func _refresh_desk_picker() -> void:
	var state := str(room_node.desk_state) if room_node != null else ""
	(_desk_picker.get_parent() as Control).visible = not state.is_empty() and not GameStore.build_mode and not GameStore.mini_mode
	# bàn có sẵn máy thì chỉ còn dùng máy đó hay đọc sách
	var fixed := state == "fixed"
	_desk_btns["laptop"].text = "Máy tính" if fixed else "Laptop"
	_desk_btns["tablet"].visible = not fixed
	for id in _desk_btns:
		var b: Button = _desk_btns[id]
		_set_segment(b, id == GameStore.desk_item or (fixed and id == "laptop" and GameStore.desk_item == "tablet"))
		b.tooltip_text = "Bàn nhỏ, người đối diện đã bày máy nên bạn tạm đọc sách" if state == "full" and id != "book" else "Món bày trước mặt khi ngồi bàn"


func _build_dock_tiles() -> void:
	_dock_tiles = _hud_group(_bottom_right, HUD_DOCK_HEIGHT)
	(_dock_tiles.get_parent() as Control).custom_minimum_size.x = HUD_SIDE_WIDTH
	(_dock_tiles.get_parent() as Control).add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 6, 1, 5))
	(_dock_tiles.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_END # bảng phía trên rộng hơn cũng không nở theo mà đè lên thanh nhạc
	_profile_tile = _tile("Hồ sơ", null, "Giờ học, streak, xếp hạng, đổi nhân vật", func(): _study.open("me"))
	_dock_tiles.add_child(_profile_tile)
	_chat_sit_btn = _tile("Ngồi", null, "Ngồi xuống sàn (G)", func(): GameStore.sit_on_floor())
	_dock_tiles.add_child(_chat_sit_btn)
	_scene_btn = _tile("Khung cảnh", null, "Ánh sáng, mưa, thu phóng", func(): _set_popover(not _show_scene, false))
	_dock_tiles.add_child(_scene_btn)
	_top_decor_btn = _tile("Trang trí", null, "Bày biện căn phòng (B)", func(): GameStore.toggle_build_mode())
	_dock_tiles.add_child(_top_decor_btn)
	for b in _dock_tiles.get_children():
		b.custom_minimum_size.y = 0
		b.add_theme_constant_override("icon_max_width", 20)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _build_player() -> void:
	_player_wrap = HBoxContainer.new()
	_player_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_player_wrap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_player_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_hud.add_child(_player_wrap)
	_player = MusicPanel.Bar.new()
	_player_wrap.add_child(_player)
	_player.setup(self, func():
		var ambient := not (_music.visible and _music._ambient)
		_set_popover(false, true)
		_music._show_tab(ambient)
	)
	_player.disc.mouse_filter = Control.MOUSE_FILTER_STOP
	_player.disc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_player.disc.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_set_popover(false, not GameStore.show_audio_mixer)
	)


func _refresh_player() -> void:
	_player.refresh(_music.visible and _music._ambient)
	var mix := GameStore.audio_mixer
	_player.disc.tooltip_text = ("%s\nBấm để đóng máy nghe nhạc" if _music.visible else "%s\nBấm để mở máy nghe nhạc") % GameData.track_of(str(mix.get("album", "lofi")), int(mix.get("track", 0)))["name"]


func _build_chat() -> void:
	_chat_log_panel = PanelContainer.new()
	_chat_log_panel.custom_minimum_size = Vector2(HUD_SIDE_WIDTH, 0)
	_chat_log_panel.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 12, 10, 5))
	_bottom_left.add_child(_chat_log_panel)
	var cl_scroll := ScrollContainer.new()
	cl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_chat_log_panel.add_child(cl_scroll)
	_chat_log_vbox = VBoxContainer.new()
	_chat_log_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_log_vbox.add_theme_constant_override("separation", 5)
	cl_scroll.add_child(_chat_log_vbox)
	# cao theo số tin, quá ngưỡng thì cuộn và luôn thấy tin mới nhất
	_chat_log_vbox.minimum_size_changed.connect(func():
		cl_scroll.custom_minimum_size.y = minf(_chat_log_vbox.get_combined_minimum_size().y, 150.0)
		await get_tree().process_frame
		cl_scroll.scroll_vertical = int(_chat_log_vbox.size.y)
	)

	var react_h := _hud_group(_bottom_left)
	_react_strip = react_h.get_parent()
	_react_strip.visible = false
	for r_item in REACTION_ITEMS:
		var r_code := str(r_item["code"])
		var rb := _icon_btn(PixelIcons.get_colored_icon(str(r_item["icon"])), str(r_item["label"]), Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 32, 20)
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.pressed.connect(func(): GameStore.send_emote(r_code))
		react_h.add_child(rb)

	var ch_h := _hud_group(_bottom_left, HUD_DOCK_HEIGHT)
	_chat_pill = ch_h.get_parent()
	_chat_pill.custom_minimum_size.x = HUD_SIDE_WIDTH
	_chat_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var log_b := _icon_btn(PixelIcons.get_icon("chat", COL_AMBER_GLOW), "Ẩn hoặc hiện lịch sử chat", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 36, 18)
	log_b.pressed.connect(func():
		_show_chat_log = not _show_chat_log
		_chat_log_panel.visible = _show_chat_log
		_style_toggle(log_b, _show_chat_log)
	)
	_style_toggle(log_b, _show_chat_log)
	ch_h.add_child(log_b)

	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "Enter để trò chuyện"
	_chat_input.max_length = 140
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.add_theme_font_size_override("font_size", 14)
	_chat_input.add_theme_color_override("font_color", COL_TEXT)
	_chat_input.add_theme_color_override("font_placeholder_color", COL_TEXT_MUTED)
	_chat_input.add_theme_color_override("caret_color", COL_AMBER_GLOW)
	_chat_input.add_theme_stylebox_override("normal", _px_box(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 4, 4, 0, 0))
	_chat_input.add_theme_stylebox_override("focus", _px_box(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 4, 4, 0, 0))
	_chat_input.text_submitted.connect(func(txt: String): _submit_chat(txt))
	ch_h.add_child(_chat_input)

	var react_b := _icon_btn(PixelIcons.get_icon("smile", COL_AMBER_GLOW), "Thả cảm xúc", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 36, 18)
	react_b.pressed.connect(func():
		_react_strip.visible = not _react_strip.visible
		_style_toggle(react_b, _react_strip.visible)
	)
	ch_h.add_child(react_b)
	_chat_send_btn = _icon_btn(PixelIcons.get_icon("send", COL_INK), "Gửi (Enter)", COL_AMBER, COL_AMBER_HOVER, Color.TRANSPARENT, 36, 17)
	_chat_send_btn.visible = false
	_chat_send_btn.pressed.connect(func(): _submit_chat(_chat_input.text))
	_chat_input.text_changed.connect(func(txt: String): _chat_send_btn.visible = not txt.strip_edges().is_empty())
	ch_h.add_child(_chat_send_btn)
	for b in ch_h.get_children():
		if b is Button:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _submit_chat(txt: String) -> void:
	if not txt.strip_edges().is_empty():
		GameStore.send_chat(txt)
		_chat_input.text = ""
		_chat_send_btn.visible = false
	_chat_input.release_focus()


# Chỉ hiện khi trang trí và ở cửa sổ mini; bình thường thu phóng nằm trong bảng khung cảnh.
func _build_zoom_pill() -> void:
	var h := _hud_group(_bottom_left)
	_zoom_pill = h.get_parent()
	_zoom_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add_zoom_controls(h)


func _add_zoom_controls(h: HBoxContainer) -> void:
	var z_out := _icon_btn(PixelIcons.get_icon("minus", COL_AMBER_GLOW), "Thu nhỏ", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 32, 16)
	z_out.pressed.connect(func():
		if room_node != null: room_node.zoom_by_ratio(-0.10)
	)
	h.add_child(z_out)
	var pct := _num_lbl("100%", 12, COL_TEXT)
	pct.custom_minimum_size = Vector2(46, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(pct)
	_zoom_labels.append(pct)
	var z_in := _icon_btn(PixelIcons.get_icon("plus", COL_AMBER_GLOW), "Phóng to", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 32, 16)
	z_in.pressed.connect(func():
		if room_node != null: room_node.zoom_by_ratio(0.10)
	)
	h.add_child(z_in)
	var rst := _btn("Về giữa", Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 8, 4, 11, COL_TEXT_SUB)
	rst.tooltip_text = "Thấy lại cả phòng (kéo chuột phải để dời)"
	rst.pressed.connect(func():
		if room_node != null: room_node.reset_cam()
	)
	h.add_child(rst)


func _build_hover_hint() -> void:
	_hover_hint_wrap = HBoxContainer.new()
	_hover_hint_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hover_hint_wrap.offset_bottom = -80
	_hover_hint_wrap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hover_hint_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	_hover_hint_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_hud.add_child(_hover_hint_wrap)

	_hover_hint_pill = PanelContainer.new()
	_hover_hint_pill.add_theme_stylebox_override("panel", _px_box(COL_PANEL, 4, COL_AMBER, 2, 14, 5, 3, 1))
	_hover_hint_pill.visible = false
	_hover_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_hint_wrap.add_child(_hover_hint_pill)

	_hover_hint_label = _lbl("", 12, COL_TEXT)
	_hover_hint_pill.add_child(_hover_hint_label)


# ===================================================================
# 4. ROOM & PROFILE MODALS
# ===================================================================

func _build_room_modal() -> void:
	_room_modal = Control.new()
	_room_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room_modal.visible = false
	_root.add_child(_room_modal)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("#0c0704", 0.68)
	_room_modal.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_room_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(470, 0)
	card.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 22, 18, 7))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	hdr.add_child(_make_icon(PixelIcons.get_icon("door", COL_AMBER_GLOW), 20))
	_room_modal_title = _title("", 18)
	hdr.add_child(_room_modal_title)
	_room_modal_host_badge = _make_badge_pill("Chủ phòng", COL_ON, Color.TRANSPARENT, COL_TEXT_GOLD, PixelIcons.get_colored_icon("crown"))
	_room_modal_host_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(_room_modal_host_badge)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var close_b := _icon_btn(PixelIcons.get_icon("close", COL_TEXT_MUTED), "Đóng", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 26, 14)
	close_b.pressed.connect(func(): GameStore.set_show_room_modal(false))
	hdr.add_child(close_b)

	# mời bạn: mã phòng và nút chép là việc chính của bảng này
	v.add_child(_lbl("Gửi mã này để mời bạn vào phòng", 13, COL_TEXT_SUB))
	var code_h := HBoxContainer.new()
	code_h.add_theme_constant_override("separation", 8)
	v.add_child(code_h)
	var code_box := PanelContainer.new()
	code_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_box.add_theme_stylebox_override("panel", _px_box(COL_WELL, 4, Color.TRANSPARENT, 0, 14, 4, 0, 0))
	code_h.add_child(code_box)
	_room_modal_code = _title("", 18, COL_AMBER_GLOW)
	_room_modal_code.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	code_box.add_child(_room_modal_code)
	_room_copy_btn = _btn("", COL_AMBER, COL_AMBER_HOVER, 4, Color.TRANSPARENT, 0, 14, 8, 13, COL_INK, PixelIcons.get_icon("copy", COL_INK), 18)
	_room_copy_btn.custom_minimum_size.x = 132
	_room_copy_btn.pressed.connect(_copy_room_code)
	code_h.add_child(_room_copy_btn)
	_refresh_copy_button_icon()

	_room_modal_count = _lbl("", 13, COL_TEXT_SUB)
	v.add_child(_room_modal_count)
	_room_modal_players_flow = HFlowContainer.new()
	_room_modal_players_flow.add_theme_constant_override("h_separation", 6)
	_room_modal_players_flow.add_theme_constant_override("v_separation", 6)
	v.add_child(_room_modal_players_flow)

	_room_modal_guest_check = _toggle_row("Cho khách cùng trang trí", "Khách được đặt, dời và xóa đồ trong phòng")
	_room_modal_guest_check.toggled.connect(func(pressed: bool): GameStore.set_allow_guest_build(pressed))
	v.add_child(_room_modal_guest_check)

	v.add_child(_make_divider(false))
	v.add_child(_lbl("Sang phòng khác, hoặc đặt mã mới để tạo phòng", 13, COL_TEXT_SUB))
	var join_h := HBoxContainer.new()
	join_h.add_theme_constant_override("separation", 8)
	v.add_child(join_h)
	var go := func(_txt = ""):
		if not _room_modal_input.text.strip_edges().is_empty():
			GameStore.join_room(_room_modal_input.text)
			GameStore.set_show_room_modal(false)
	_room_modal_input = _input_box("Nhập mã, ví dụ STUDY24", 16)
	_room_modal_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_modal_input.text_submitted.connect(go)
	join_h.add_child(_room_modal_input)
	var go_b := _btn("Vào phòng", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 14, 8, 13, COL_TEXT)
	go_b.custom_minimum_size.x = 132
	go_b.pressed.connect(go)
	join_h.add_child(go_b)


func _build_profile_modal() -> void:
	_profile_modal = Control.new()
	_profile_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_modal.visible = false
	_root.add_child(_profile_modal)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("#0c0704", 0.74)
	_profile_modal.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_profile_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 0)
	card.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_WOOD, 22, 18, 7))
	center.add_child(card)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 14)
	card.add_child(main_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	main_v.add_child(hdr)
	hdr.add_child(_make_icon(PixelIcons.get_icon("palette", COL_AMBER_GLOW), 22))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 2)
	hdr.add_child(hv)
	_profile_title = _title("Nhân vật", 18)
	hv.add_child(_profile_title)
	_profile_close_btn = _icon_btn(PixelIcons.get_icon("close", COL_TEXT_MUTED), "Đóng", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 28, 15)
	_profile_close_btn.pressed.connect(func(): GameStore.set_show_profile_modal(false))
	hdr.add_child(_profile_close_btn)

	# Body 2 columns
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	main_v.add_child(cols)

	# Left column: Warm Preview Stage
	var stage_panel := PanelContainer.new()
	stage_panel.custom_minimum_size = Vector2(292, 0)
	stage_panel.add_theme_stylebox_override("panel", _px_box(Color("#1e1510"), 5, Color.TRANSPARENT, 0, 10, 10, 0, 0))
	cols.add_child(stage_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	stage_panel.add_child(sv)

	var ptabs := _segments(sv)
	(ptabs.get_parent() as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	for pt in PREVIEW_TABS:
		var ptid := str(pt["id"])
		var b := _segment(str(pt["label"]), func():
			_preview_tab = ptid
			_update_profile_preview()
		)
		ptabs.add_child(b)
		_profile_preview_tab_btns[ptid] = b

	var stage_center := VBoxContainer.new()
	stage_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_center.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_center.add_theme_constant_override("separation", 6)
	sv.add_child(stage_center)

	var nb_center := CenterContainer.new()
	stage_center.add_child(nb_center)
	_profile_preview_badge = PanelContainer.new()
	_profile_preview_badge.add_theme_stylebox_override("panel", _px_box(Color("#1b130f", 0.94), 4, COL_AMBER_GLOW, 2, 10, 3, 2, 0))
	nb_center.add_child(_profile_preview_badge)
	_profile_preview_name = _lbl("Người chơi", 11, COL_TEXT)
	_profile_preview_badge.add_child(_profile_preview_name)

	_profile_preview_tex = TextureRect.new()
	_profile_preview_tex.custom_minimum_size = Vector2(180, 240)
	_profile_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_profile_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage_center.add_child(_profile_preview_tex)

	var stage_btns := HBoxContainer.new()
	stage_btns.add_theme_constant_override("separation", 8)
	sv.add_child(stage_btns)
	var rot_b := _btn("Xoay", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 6, 13, COL_TEXT)
	rot_b.pressed.connect(func():
		_facing_idx = (_facing_idx + 1) % PREVIEW_FACINGS.size()
		_update_profile_preview()
	)
	var rand_b := _btn("Ngẫu nhiên", COL_BTN_WARM, COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 6, 13, COL_TEXT)
	rand_b.pressed.connect(_randomize_avatar)
	for b in [rot_b, rand_b]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage_btns.add_child(b)

	# Right column: Skins + Custom Studio + Form
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	cols.add_child(right_v)

	var part_tabs := _segments(right_v)
	var page_box := MarginContainer.new() # các thẻ chồng cùng chỗ nên bảng không đổi cỡ khi chuyển thẻ
	right_v.add_child(page_box)
	for part in GameData.AVATAR_PARTS:
		var key := str(part["key"])
		var tab := _segment(str(part["label"]), func():
			_part_tab = key
			_refresh_profile_controls()
		)
		part_tabs.add_child(tab)
		_part_tab_btns[key] = tab
		_part_pages[key] = _build_part_page(part)
		page_box.add_child(_part_pages[key])

	right_v.add_child(_make_divider(false))

	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 14)
	right_v.add_child(foot_row)

	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.add_theme_constant_override("separation", 4)
	foot_row.add_child(nv)
	nv.add_child(_lbl("Tên hiển thị", 11, COL_TEXT_SUB))
	_profile_name_input = _input_box("Nhập tên của bạn", 24)
	_profile_name_input.text_changed.connect(func(txt: String):
		_draft_name = txt
		_update_profile_preview()
	)
	nv.add_child(_profile_name_input)

	var col_v := VBoxContainer.new()
	col_v.add_theme_constant_override("separation", 4)
	foot_row.add_child(col_v)
	col_v.add_child(_lbl("Màu thẻ tên", 11, COL_TEXT_SUB))
	var col_h := HBoxContainer.new()
	col_h.add_theme_constant_override("separation", 6)
	col_v.add_child(col_h)
	for c_hex in TINT_COLORS:
		var ch := str(c_hex)
		var cb := _btn("", Color(ch), Color(ch))
		cb.custom_minimum_size = Vector2(32, 34)
		cb.pressed.connect(func():
			_draft_color = ch
			_refresh_profile_controls()
		)
		col_h.add_child(cb)
		_profile_color_btns[ch] = cb

	_profile_submit_btn = _btn("Lưu", COL_AMBER, COL_AMBER_HOVER, 5, Color.TRANSPARENT, 0, 24, 6, 14, COL_INK)
	_profile_submit_btn.pressed.connect(_save_profile)
	_profile_submit_btn.size_flags_vertical = Control.SIZE_SHRINK_END
	foot_row.add_child(_profile_submit_btn)


## Một thẻ của bảng nhân vật: các món để chọn (xem trước ngay trên nhân vật của mình), rồi hàng màu.
func _build_part_page(part: Dictionary) -> Control:
	var key := str(part["key"])
	var page := VBoxContainer.new()
	page.custom_minimum_size = Vector2(486, 272)
	page.add_theme_constant_override("separation", 10)
	if part.has("options"):
		_part_option_btns[key] = {}
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		page.add_child(grid)
		for id in part["options"]:
			var b := _btn("", COL_WELL, COL_BTN_WARM_HOV)
			b.custom_minimum_size = Vector2(117, 132)
			b.tooltip_text = str(part["options"][id])
			b.pressed.connect(func():
				_draft_avatar[key] = id
				_refresh_profile_controls()
			)
			var pic := TextureRect.new()
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pic)
			grid.add_child(b)
			_part_option_btns[key][id] = b
	if part.has("colorKey"):
		var ckey := str(part["colorKey"])
		page.add_child(_lbl("Màu " + str(part["label"]).to_lower(), 11, COL_TEXT_SUB))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		page.add_child(row)
		_profile_part_btns[ckey] = {}
		for color in part["colors"]:
			var cb := _btn("", Color(color), Color(color))
			cb.custom_minimum_size = Vector2(38, 36)
			cb.pressed.connect(func():
				_draft_avatar[ckey] = color
				_refresh_profile_controls()
			)
			row.add_child(cb)
			_profile_part_btns[ckey][color] = cb
	return page


func _build_toast_banner() -> void:
	var wrap := HBoxContainer.new()
	_toast_wrap = wrap
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_toast_pill = PanelContainer.new()
	_toast_pill.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_AMBER_GLOW, 16, 8, 5))
	_toast_pill.visible = false
	_toast_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_toast_pill)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_pill.add_child(th)
	th.add_child(_make_icon(PixelIcons.get_icon("sparkle", COL_AMBER_GLOW), 14))
	_toast_label = _lbl("", 12, COL_TEXT)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.add_child(_toast_label)


func _build_embedded_banner() -> void:
	_embedded_banner_btn = _btn(
		"Mở toàn màn hình (F11)",
		COL_AMBER,
		COL_AMBER_HOVER,
		5,
		Color.TRANSPARENT,
		0,
		14,
		7,
		12,
		COL_INK,
		PixelIcons.get_icon("fullscreen", COL_INK),
		14
	)
	_embedded_banner_btn.anchor_left = 0.0
	_embedded_banner_btn.anchor_top = 1.0
	_embedded_banner_btn.anchor_bottom = 1.0
	_embedded_banner_btn.offset_left = 16
	_embedded_banner_btn.offset_bottom = -60
	_embedded_banner_btn.offset_top = -96
	_embedded_banner_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_embedded_banner_btn.tooltip_text = "Thoát chế độ nhúng nhỏ của Godot Editor sang cửa sổ Retina đầy đủ"
	_embedded_banner_btn.pressed.connect(func(): GameStore.toggle_fullscreen())
	_embedded_banner_btn.visible = GameStore.is_embedded_display()
	_root.add_child(_embedded_banner_btn)


func _build_update_banner() -> void:
	_update_banner = PanelContainer.new()
	_update_banner.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_update_banner.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_AMBER_GLOW, 10, 5, 5))
	_update_banner.visible = false
	_bottom_left.add_child(_update_banner)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_update_banner.add_child(h)
	h.add_child(_make_icon(PixelIcons.get_icon("download", COL_AMBER_GLOW), 14))
	_update_label = _lbl("", 11, COL_TEXT)
	h.add_child(_update_label)

	_update_install_btn = _btn("Cập nhật", COL_AMBER, COL_AMBER_HOVER, 4, Color.TRANSPARENT, 0, 10, 3, 11, COL_INK)
	_update_install_btn.pressed.connect(func(): GameStore.start_update_download_and_install())
	h.add_child(_update_install_btn)

	_update_close_btn = _icon_btn(PixelIcons.get_icon("close", COL_TEXT_MUTED), "Để sau", Color.TRANSPARENT, COL_BTN_GHOST_HOV, Color.TRANSPARENT, 24, 12)
	_update_close_btn.pressed.connect(func(): GameStore.dismiss_update())
	h.add_child(_update_close_btn)


func _build_server_banner() -> void:
	_server_banner = PanelContainer.new()
	_server_banner.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_server_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_server_banner.add_theme_stylebox_override("panel", _px_panel(COL_PANEL, COL_BORDER_LIGHT, 12, 8, 5))
	_server_banner.visible = false
	_bottom_left.add_child(_server_banner)
	_bottom_left.move_child(_server_banner, 0)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_server_banner.add_child(v)
	_server_title = _title("", 14)
	v.add_child(_server_title)
	_server_sub = _lbl("", 11, COL_TEXT_SUB)
	_server_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_server_sub.custom_minimum_size = Vector2(290, 0)
	v.add_child(_server_sub)
	_server_bar = ProgressBar.new()
	_server_bar.show_percentage = false
	_server_bar.custom_minimum_size = Vector2(0, 8)
	_server_bar.add_theme_stylebox_override("background", _px_box(COL_WELL, 2, COL_BORDER_DARK, 1, 0, 0, 0, 0))
	_server_bar.add_theme_stylebox_override("fill", _px_box(COL_AMBER, 2, COL_AMBER, 0, 0, 0, 0, 0))
	v.add_child(_server_bar)

	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(_refresh_server_banner)
	add_child(t)


# ===================================================================
# REFRESH LOGIC
# ===================================================================

func _refresh_all() -> void:
	var scr := GameStore.current_screen
	_login_root.visible = (scr == "login")
	_lobby_root.visible = (scr == "lobby")
	_music.visible = scr == "game" and GameStore.show_audio_mixer and not GameStore.build_mode
	# mở máy nghe nhạc thì vẫn là thanh nhạc này, chỉ nổi lên trên lớp mờ, không đổi chỗ
	if _music.visible != (_player_wrap.get_parent() == _music):
		_player_wrap.reparent(_music if _music.visible else _game_hud, false)
		if not _music.visible:
			_game_hud.move_child(_player_wrap, _hover_hint_wrap.get_index())
	_game_hud.visible = scr == "game" and not _music.visible # máy nghe nhạc phủ cả màn hình

	if scr == "login":
		_refresh_login()
	elif scr == "lobby":
		_refresh_lobby()
	elif scr == "game":
		_refresh_game_hud()
	if scr != "lobby":
		_shared_sorted = false # về sảnh thì xếp lại theo số người

	_refresh_room_modal()
	_refresh_profile_modal()
	if scr == "login" and _study.visible:
		_study.close()
	_refresh_toast(GameStore.toast_message)
	_refresh_update_banner()
	_refresh_server_banner()


# Thông báo nằm trong bố cục của từng màn hình nên không bao giờ đè lên nội dung.
func _refresh_update_banner() -> void:
	if _update_banner == null:
		return
	var has_err := not GameStore.update_error.is_empty()
	var in_game := GameStore.current_screen == "game"
	_update_banner.visible = (GameStore.update_downloading or has_err or (
		GameStore.update_available
		and not GameStore.latest_version.is_empty()
		and GameStore.update_dismissed_version != GameStore.latest_version
	)) and not (in_game and (GameStore.build_mode or GameStore.mini_mode))

	_dock_banner(_update_banner)

	if GameStore.update_downloading:
		_update_label.text = "Đang tải bản mới %d%%" % GameStore.update_progress_pct
	elif has_err:
		_update_label.text = "Cập nhật chưa thành công"
	else:
		_update_label.text = "Có bản mới %s" % GameStore.latest_version
	_update_banner.tooltip_text = GameStore.update_error if has_err else "App sẽ tự mở lại sau khi cập nhật"
	_update_install_btn.text = "Thử lại" if has_err else "Cập nhật"
	_update_install_btn.visible = not GameStore.update_downloading
	_update_close_btn.visible = not GameStore.update_downloading


func _dock_banner(banner: Control) -> void:
	var scr := GameStore.current_screen
	var slot: Container = _bottom_left if scr == "game" else (_lobby_main if scr == "lobby" else _login_main)
	if banner.get_parent() != slot:
		banner.reparent(slot, false)
		slot.move_child(banner, 0)


# Thanh tiến trình là ước lượng: máy chủ không báo được nó đã thức đến đâu.
func _refresh_server_banner() -> void:
	var wait := GameStore.server_wait_sec()
	var in_game := GameStore.current_screen == "game"
	_server_banner.visible = wait >= GameStore.SERVER_WAIT_NOTICE_SEC and not (in_game and (GameStore.build_mode or GameStore.show_audio_mixer))
	if not _server_banner.visible:
		return
	_dock_banner(_server_banner)
	_server_bar.visible = wait <= GameStore.SERVER_WAKE_SEC * 2.0
	_server_bar.value = 100.0 * (1.0 - exp(-2.2 * wait / GameStore.SERVER_WAKE_SEC))
	if not _server_bar.visible:
		_server_title.text = "Chưa kết nối được máy chủ"
		_server_sub.text = "Hãy kiểm tra mạng của bạn. Game vẫn đang tự thử lại."
	else:
		_server_title.text = "Máy chủ đang thức dậy"
		_server_sub.text = "Thường mất khoảng một phút. " + (
			"Bạn cứ đi lại và chạy Pomodoro, game sẽ tự nối vào phòng." if in_game
			else ("Bạn có thể vào phòng trước, game sẽ tự nối." if GameStore.current_screen == "lobby" else "Bạn cứ đăng nhập như bình thường.")
		)


func _refresh_login() -> void:
	if not GameStore.auth_error.is_empty():
		_login_error_box.visible = true
		_login_error_label.text = GameStore.auth_error
	else:
		_login_error_box.visible = false

	_login_google_btn.visible = not GameStore.is_waiting_google
	_login_waiting_box.visible = GameStore.is_waiting_google
	_login_guest_btn.visible = not _show_guest_input
	_login_guest_form.visible = _show_guest_input


func _refresh_lobby() -> void:
	if not _shared_sorted:
		_sort_shared()
	var u := GameStore.user
	var hour := int(Time.get_time_dict_from_system()["hour"])
	var part := "buổi sáng" if hour >= 5 and hour < 11 else ("buổi trưa" if hour >= 11 and hour < 13 else ("buổi chiều" if hour >= 13 and hour < 18 else "buổi tối"))
	_lobby_user_name.text = "Chào %s, %s" % [part, str(u.get("name", "Khách"))]
	_lobby_user_sub.text = "Bạn đang vào với tư cách khách" if bool(u.get("isGuest", true)) else str(u.get("email", ""))

	_lobby_user_avatar.texture = AvatarRenderer.get_texture(AvatarRenderer.config_of(GameStore.local_player), "avatar")

	var total := 0
	for code in _shared_badges:
		var n := int(GameStore.shared_counts.get(code, -1))
		total += maxi(n, 0)
		_shared_badges[code][0].visible = n > 0
		_shared_badges[code][1].text = "" if n < 0 else ("Đang trống" if n == 0 else "%d người đang học" % n)
	_shared_total.text = "%d người đang ở đây" % total if total > 0 else ""


func _copy_room_code() -> void:
	DisplayServer.clipboard_set(GameStore.room_code)
	_is_copied_flash = true
	_refresh_copy_button_icon()
	_copy_timer.start()


func _on_copy_flash_timeout() -> void:
	_is_copied_flash = false
	_refresh_copy_button_icon()


func _refresh_copy_button_icon() -> void:
	_room_copy_btn.text = "Đã chép" if _is_copied_flash else "Chép mã mời"
	_room_copy_btn.icon = PixelIcons.get_icon("check" if _is_copied_flash else "copy", COL_INK)
	_top_copy_btn.text = "Đã chép" if _is_copied_flash else "Chép mã"
	_top_copy_btn.icon = PixelIcons.get_icon("check" if _is_copied_flash else "copy", COL_SAGE_GLOW if _is_copied_flash else COL_AMBER_GLOW)


func _refresh_game_hud() -> void:
	var is_mini := GameStore.mini_mode
	_topbar.visible = not is_mini
	_clock_wrap.visible = not is_mini
	_mini_topbar_panel.visible = is_mini

	var rem := int(GameStore.pomodoro.get("remainingSec", 25 * 60))
	var mins := "%02d" % int(floor(float(rem) / 60.0))
	var secs := "%02d" % (rem % 60)
	var time_str := "%s:%s" % [mins, secs]

	var dot_col := COL_SAGE_GLOW if GameStore.connected else COL_AMBER_GLOW
	_set_status_dot(_top_status_dot, dot_col)
	_set_status_dot(_mini_status_dot, dot_col)
	_top_crown_icon.visible = GameStore.is_host
	_top_room_label.text = GameStore.room_name(GameStore.room_code)
	_top_room_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_top_room_label.custom_minimum_size.x = minf(ceilf(_top_room_label.get_theme_font("font").get_string_size(_top_room_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _top_room_label.get_theme_font_size("font_size")).x) + 1.0, 170.0)
	_top_room_label.tooltip_text = _top_room_label.text
	_mini_room_label.text = _top_room_label.text
	_topbar.reset_size() # thanh co lại khi tên phòng ngắn hơn
	_top_conn_label.visible = not GameStore.connected
	_top_count_label.text = "%d" % GameStore.players.size()
	_mini_timer_label.text = time_str
	_top_focus_btn.text = time_str

	var lmode := str(GameStore.layout.get("lightingMode", "day"))
	_set_tile(_top_day_btn, "", lmode == "day")
	_top_day_btn.icon = PixelIcons.get_colored_icon("sun")
	_set_tile(_top_sunset_btn, "sunset", lmode == "sunset")
	_set_tile(_top_night_btn, "moon", lmode == "night")
	_set_tile(_top_rain_btn, "rain", bool(GameStore.layout.get("rainEnabled", false)))

	if GameStore.build_mode:
		_show_scene = false
	var can_dec := GameStore.can_build()
	_set_tile(_top_decor_btn, "brush" if can_dec else "lock", false, can_dec)
	_top_decor_btn.visible = not bool(GameStore.layout.get("locked", false))
	_top_decor_btn.tooltip_text = "Bày biện căn phòng (B)" if can_dec else "Chỉ chủ phòng mới được trang trí"
	_set_tile(_scene_btn, "scene", _show_scene)
	_refresh_player()
	_style_toggle(_top_pin_btn, GameStore.always_on_top)
	_top_pin_btn.icon = PixelIcons.get_icon("pin", COL_TEXT_GOLD if GameStore.always_on_top else COL_TEXT_SUB)
	_style_toggle(_top_full_btn, GameStore.is_fullscreen)
	_top_full_btn.icon = PixelIcons.get_icon("fullscreen", COL_TEXT_GOLD if GameStore.is_fullscreen else COL_TEXT_SUB)

	_style_btn(_mini_pin_btn, COL_ON if GameStore.always_on_top else Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 4, 4)
	_mini_pin_btn.icon = PixelIcons.get_icon("pin", COL_TEXT_GOLD if GameStore.always_on_top else COL_TEXT_SUB)

	_build_dock.visible = GameStore.build_mode
	var idle := not GameStore.build_mode and not is_mini
	_scene_panel.visible = _show_scene and idle
	_update_focus_open()
	_focus_toggle_btn.visible = idle
	(_dock_tiles.get_parent() as Control).visible = idle
	_chat_pill.visible = idle
	_chat_log_panel.visible = _show_chat_log and idle
	if not idle:
		_react_strip.visible = false
	_zoom_pill.visible = GameStore.build_mode or is_mini
	_refresh_desk_picker()

	_layout_bottom()
	_refresh_pomodoro()
	_refresh_todos()
	_refresh_build_dock()
	_music.refresh()
	_refresh_chat_controls()


func _refresh_study() -> void:
	if _profile_modal.visible:
		_refresh_profile_modal()
	var st := StudyStore.streak()
	_lobby_streak.text = "Streak %d ngày" % st["now"]
	_lobby_streak.visible = int(st["now"]) > 0
	_streak_label.text = str(int(st["now"]))
	_streak_label.tooltip_text = "Streak %d ngày" % st["now"]
	if not _subject_input.has_focus():
		_subject_input.text = StudyStore.subject
	_refresh_today()


func _refresh_today() -> void:
	_today_label.text = "Không thấy bạn, đang ngừng tính giờ" if StudyStore.away else "Hôm nay %d/%d phút" % [StudyStore.today_sec() / 60, StudyStore.goal_min]
	_today_label.add_theme_color_override("font_color", COL_AMBER_GLOW if StudyStore.away else COL_TEXT)
	_today_bar.value = clampf(StudyStore.today_sec() / (StudyStore.goal_min * 0.6), 0.0, 100.0)
	_cam_icon.visible = StudyStore.cam.watching()


func _refresh_pomodoro() -> void:
	_refresh_today()
	var rem := int(GameStore.pomodoro.get("remainingSec", 25 * 60))
	var total := maxi(1, int(GameStore.pomodoro.get("totalSec", 25 * 60)))
	var mins := "%02d" % int(floor(float(rem) / 60.0))
	var secs := "%02d" % (rem % 60)
	var time_str := "%s:%s" % [mins, secs]
	_top_focus_btn.text = time_str
	_mini_timer_label.text = time_str
	_top_progress.value = clampf(float(total - rem) / float(total) * 100.0, 0.0, 100.0)
	_focus_pomo_count.text = str(StudyStore.today_done())
	_focus_pomo_box.visible = StudyStore.today_done() > 0

	var pmode := str(GameStore.pomodoro.get("mode", "focus"))
	for mid in _focus_mode_btns.keys():
		var b: Button = _focus_mode_btns[mid]
		_set_segment(b, str(mid) == pmode)

	var running := bool(GameStore.pomodoro.get("isRunning", false))
	_top_play_btn.tooltip_text = "Tạm dừng" if running else "Bắt đầu"
	_top_play_btn.icon = PixelIcons.get_icon("pause" if running else "play", COL_INK)
	var synced := bool(GameStore.pomodoro.get("syncedWithRoom", true))
	_focus_sync_btn.text = "Chạy chung" if synced else "Chạy riêng"
	_style_btn(_focus_sync_btn, COL_ON if synced else COL_BTN_WARM, COL_ON_HOV if synced else COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 8, 5, COL_TEXT_GOLD if synced else COL_TEXT)
	_focus_sync_btn.icon = PixelIcons.get_icon("users", COL_TEXT_GOLD if synced else COL_TEXT_SUB)
	_focus_sync_btn.tooltip_text = "Đang chạy chung với phòng. Bấm để chạy riêng." if synced else "Đang chạy riêng. Bấm để chạy chung với phòng."


func _fit_todo_scroll() -> void:
	var rows := _todo_list_vbox.get_children()
	var h := 0.0
	for i in range(mini(rows.size(), 4)):
		h += (rows[i] as Control).get_combined_minimum_size().y + (6.0 if i > 0 else 0.0)
	# màn hình thấp thì cuộn sớm hơn để bảng không đè lên thanh công cụ
	var rest := _focus_body.get_combined_minimum_size().y - _todo_scroll.custom_minimum_size.y
	var room_left := _root.size.y - 2.0 * HUD_MARGIN - HUD_HEIGHT - HUD_DOCK_HEIGHT - 28.0 - rest
	_todo_scroll.custom_minimum_size.y = minf(h, maxf(room_left, 70.0))


func _refresh_todos() -> void:
	for child in _todo_list_vbox.get_children():
		_todo_list_vbox.remove_child(child)
		child.queue_free()

	var done_count := 0
	for t in GameStore.todos:
		if t is Dictionary and bool(t.get("completed", false)):
			done_count += 1
	_todo_count_label.text = "%d/%d" % [done_count, GameStore.todos.size()] if not GameStore.todos.is_empty() else ""

	if GameStore.todos.is_empty():
		var empty_lbl := _lbl("Chưa có việc nào. Thêm rồi ghim lên nhân vật nhé!", 11, COL_TEXT_MUTED, true)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_todo_list_vbox.add_child(empty_lbl)
		return

	for t_val in GameStore.todos:
		if not (t_val is Dictionary):
			continue
		var todo: Dictionary = t_val
		var tid := str(todo.get("id", ""))
		var is_pinned := (GameStore.pinned_todo_id == tid)
		var is_done := bool(todo.get("completed", false))

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override(
			"panel",
			_px_box(
				COL_ON if is_pinned else COL_WELL,
				4,
				Color.TRANSPARENT,
				0,
				8,
				5,
				0,
				0
			)
		)
		_todo_list_vbox.add_child(row_panel)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 6)
		row_panel.add_child(rh)

		var chk := _icon_btn(
			PixelIcons.get_icon("check", Color("#162918")) if is_done else null,
			"Đánh dấu hoàn thành",
			COL_SAGE if is_done else Color("#18100c"),
			COL_SAGE_GLOW if is_done else COL_BTN_WARM_HOV,
			COL_SAGE_GLOW if is_done else COL_BORDER_LIGHT,
			22,
			14
		)
		chk.pressed.connect(func(): GameStore.toggle_todo(tid))
		rh.add_child(chk)

		var txt := _lbl(str(todo.get("text", "")), 13, COL_TEXT_MUTED if is_done else COL_TEXT)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		txt.tooltip_text = str(todo.get("text", ""))
		rh.add_child(txt)

		var pin_b := _icon_btn(
			PixelIcons.get_icon("pin", COL_TEXT_GOLD if is_pinned else COL_TEXT_MUTED),
			"Ghim lên nhân vật",
			Color.TRANSPARENT,
			COL_BTN_GHOST_HOV,
			Color.TRANSPARENT,
			26,
			16
		)
		pin_b.pressed.connect(func(): GameStore.pin_todo("" if is_pinned else tid))
		rh.add_child(pin_b)

		var del_b := _icon_btn(
			PixelIcons.get_icon("trash", COL_TEXT_MUTED),
			"Xóa công việc",
			Color.TRANSPARENT,
			Color("#632925"),
			Color.TRANSPARENT,
			26,
			16
		)
		del_b.pressed.connect(func(): GameStore.delete_todo(tid))
		rh.add_child(del_b)


func _refresh_build_dock() -> void:
	if not GameStore.build_mode:
		return

	for tid in _build_tab_btns.keys():
		_set_segment(_build_tab_btns[tid], str(tid) == GameStore.build_tab)

	var items: Array = GameStore.layout.get("items", [])
	var max_items := int(GameStore.layout.get("maxItems", 0))
	if max_items > 0:
		_build_count_label.text = "%d/%d món đang bày" % [items.size(), max_items]
	else:
		_build_count_label.text = "%d món đang bày" % items.size()

	var moving_item: Dictionary = {}
	if not GameStore.moving_item_uid.is_empty():
		for it in items:
			if it is Dictionary and str(it.get("uid", "")) == GameStore.moving_item_uid:
				moving_item = it
				break
	if not moving_item.is_empty():
		var mcat := GameData.get_catalog_item(str(moving_item.get("catalogId", "")))
		_build_moving_label.text = "Đang di chuyển: %s" % str(mcat.get("name", ""))
		_build_moving_box.visible = true
	else:
		_build_moving_box.visible = false
	_build_hint_label.visible = not _build_moving_box.visible
	_build_hint_label.text = "Kéo chuột trên phòng để tô sàn." if GameStore.build_tab == "floor" else ("Chọn món rồi đặt lên mặt bàn hoặc quầy." if GameStore.build_tab == "decor" else "Chọn món rồi bấm vào phòng để đặt. Bấm món đã đặt để dời hoặc xóa.")

	_set_tool(_build_flip_btn, GameStore.place_flipped)

	var is_floor := (GameStore.build_tab == "floor")
	_build_floor_area.visible = is_floor
	_build_catalog_scroll.visible = not is_floor

	if is_floor:
		for bid in _build_floor_brush_btns.keys():
			_set_tool(_build_floor_brush_btns[bid], GameStore.active_floor_brush == str(bid))
		_set_tool(_build_wall_add_btn, GameStore.active_wall_brush == "add")
		_set_tool(_build_wall_rem_btn, GameStore.active_wall_brush == "remove")

		var max_floor := int(GameStore.layout.get("maxFloorTiles", 0))
		if max_floor > 0:
			_build_floor_budget_label.text = "%d/%d ô" % [GameData.count_floor_tiles(GameStore.layout.get("floorMap", [])), max_floor]

		var max_wall := int(GameStore.layout.get("maxWallTiles", 0))
		if max_wall > 0:
			var wcount := (GameStore.layout["walls"] as Array).size() if GameStore.layout.get("walls") is Array else 0
			_build_wall_budget_label.text = "%d/%d đoạn" % [wcount, max_wall]

		var wtheme := str(GameStore.layout.get("wallTheme", "lofi_purple"))
		for wid in _build_wall_theme_btns.keys():
			_set_tool(_build_wall_theme_btns[wid], str(wid) == wtheme)
		_build_reset_btn.visible = GameStore.is_host
	else:
		_rebuild_catalog_cards()


func _set_tool(b: Button, active: bool) -> void:
	_style_btn(b, COL_ON if active else COL_BTN_WARM, COL_ON_HOV if active else COL_BTN_WARM_HOV, 4, Color.TRANSPARENT, 0, 10, 5, COL_TEXT_GOLD if active else COL_TEXT)
	b.add_theme_stylebox_override("normal", _btn_box(COL_ON if active else COL_BTN_WARM, 4, COL_AMBER_GLOW if active else Color.TRANSPARENT, 2 if active else 0, 10, 5 if not active else 6))


func _rebuild_catalog_cards() -> void:
	for child in _build_catalog_hbox.get_children():
		_build_catalog_hbox.remove_child(child)
		child.queue_free()

	var items: Array = GameStore.layout.get("items", [])
	var max_items := int(GameStore.layout.get("maxItems", 0))

	for cat in GameData.CATALOG_ITEMS:
		if str(cat.get("category", "")) != GameStore.build_tab:
			continue
		var cid := str(cat["id"])
		var is_sel := (GameStore.selected_catalog_id == cid)
		var is_at_limit := (max_items > 0 and items.size() >= max_items and not is_sel)

		var card_btn := _btn(
			"",
			COL_ON if is_sel else COL_WELL,
			COL_BTN_WARM_HOV,
			5,
			COL_AMBER_GLOW if is_sel else Color.TRANSPARENT,
			2 if is_sel else 0,
			8,
			8,
			11
		)
		card_btn.custom_minimum_size = Vector2(124, 132)
		card_btn.disabled = is_at_limit
		card_btn.tooltip_text = str(cat.get("description", ""))
		card_btn.pressed.connect(func(): GameStore.select_catalog_item("" if is_sel else cid))
		_build_catalog_hbox.add_child(card_btn)

		var cv := VBoxContainer.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		cv.add_theme_constant_override("separation", 2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(cv)

		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = GameData.get_texture(str(cat["sprite"]))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art := PanelContainer.new()
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_theme_stylebox_override("panel", _px_box(Color("#8a7259"), 3, Color.TRANSPARENT, 0, 5, 5))
		art.add_child(icon)
		cv.add_child(art)

		var nm := _lbl(str(cat["name"]), 12, COL_TEXT, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.max_lines_visible = 2
		nm.custom_minimum_size = Vector2(0, 36)
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cv.add_child(nm)

		var badge_txt := GameData.format_footprint_label(cat)
		var badge_col := COL_TEXT_SUB
		if str(cat.get("placement", "")) == "surface":
			badge_col = Color("#9fd4f5")
		elif str(cat.get("placement", "")) == "wall":
			badge_col = Color("#d8c2ff")
		elif (cat.get("seatSlots", []) as Array).size() > 0:
			badge_txt += " · ngồi được"
			badge_col = Color("#b6f2b9")
		elif bool(cat.get("isSurface", false)):
			badge_txt += " · mặt bàn"
			badge_col = COL_TEXT_GOLD
		var blbl := _lbl(badge_txt, 10, badge_col)
		blbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(blbl)


func _refresh_chat_controls() -> void:
	var is_sitting := str(GameStore.local_player.get("activity", "")) == "sit_floor" or not str(GameStore.local_player.get("seatedOnItemUid", "")).is_empty()
	_set_tile(_chat_sit_btn, "stand" if is_sitting else "sit", is_sitting)
	_chat_sit_btn.text = "Đứng dậy" if is_sitting else "Ngồi"
	_chat_sit_btn.tooltip_text = "Đứng dậy (G)" if is_sitting else "Ngồi xuống sàn (G)"
	_profile_tile.icon = AvatarRenderer.get_texture(AvatarRenderer.config_of(GameStore.local_player), "face")


func _refresh_chat_log() -> void:
	for child in _chat_log_vbox.get_children():
		_chat_log_vbox.remove_child(child)
		child.queue_free()
	if GameStore.chat_messages.is_empty():
		_chat_log_vbox.add_child(_lbl("Chưa có tin nhắn nào.", 13, COL_TEXT_MUTED, true))
		return
	for m in GameStore.chat_messages:
		if m is Dictionary:
			var rtb := RichTextLabel.new()
			rtb.fit_content = true
			rtb.scroll_active = false
			rtb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rtb.add_theme_font_size_override("normal_font_size", 14)
			var sender_col := Color.from_string(str(m.get("tintColor", "#e8a856")), COL_AMBER_GLOW)
			rtb.push_color(sender_col)
			rtb.add_text("%s: " % str(m.get("name", "")))
			rtb.pop()
			rtb.push_color(COL_TEXT)
			rtb.add_text(str(m.get("text", "")))
			rtb.pop()
			_chat_log_vbox.add_child(rtb)


func _refresh_room_modal() -> void:
	var open := GameStore.show_room_modal and GameStore.current_screen != "login"
	_room_modal.visible = open
	if not open:
		_was_room_modal_open = false
		return
	if not _was_room_modal_open:
		_was_room_modal_open = true
		_room_modal_input.text = ""

	_room_modal_title.text = GameStore.room_name(GameStore.room_code)
	_room_modal_code.text = GameStore.room_code
	_room_modal_host_badge.visible = GameStore.is_host
	_room_modal_count.text = "Đang trong phòng (%d)" % GameStore.players.size()
	_room_modal_guest_check.visible = GameStore.is_host and not bool(GameStore.layout.get("locked", false))
	_room_modal_guest_check.set_pressed_no_signal(bool(GameStore.layout.get("allowGuestBuild", false)))

	for child in _room_modal_players_flow.get_children():
		_room_modal_players_flow.remove_child(child)
		child.queue_free()

	for p_val in GameStore.players.values():
		if not (p_val is Dictionary):
			continue
		var p: Dictionary = p_val
		var pid := str(p.get("id", ""))
		var pill := PanelContainer.new()
		var bc := Color.from_string(str(p.get("tintColor", "#e8a856")), COL_AMBER_GLOW)
		pill.add_theme_stylebox_override("panel", _px_box(COL_WELL, 4, bc, 2, 10, 4, 2, 0))
		_room_modal_players_flow.add_child(pill)
		var ph := HBoxContainer.new()
		ph.add_theme_constant_override("separation", 6)
		pill.add_child(ph)
		var label_str := str(p.get("name", "Khách"))
		if pid == GameStore.my_player_id:
			label_str += " (Bạn)"
		var card_id := str(p.get("profileId", "")) if p.get("profileId") != null else ""
		if card_id.is_empty():
			ph.add_child(_lbl(label_str, 13, COL_TEXT))
		else:
			var name_b := _btn(label_str, Color.TRANSPARENT, COL_BTN_GHOST_HOV, 4, Color.TRANSPARENT, 0, 4, 0, 12, COL_TEXT_GOLD)
			name_b.tooltip_text = "Xem hồ sơ"
			name_b.pressed.connect(func():
				GameStore.set_show_room_modal(false)
				_study.open_card(card_id)
			)
			ph.add_child(name_b)
		if GameStore.is_host and pid != GameStore.my_player_id:
			var kick_b := _icon_btn(PixelIcons.get_icon("close", Color("#ffb6ad")), "Mời ra khỏi phòng", Color.TRANSPARENT, Color("#632925"), Color.TRANSPARENT, 20, 11)
			kick_b.pressed.connect(func(): GameStore.kick_player(pid))
			ph.add_child(kick_b)


func _refresh_profile_modal() -> void:
	var open := GameStore.show_profile_modal and GameStore.current_screen != "login"
	_profile_modal.visible = open
	if not open:
		_was_profile_modal_open = false
		return

	if not _was_profile_modal_open:
		_was_profile_modal_open = true
		_draft_name = str(GameStore.local_player.get("name", "Người chơi"))
		_draft_avatar = AvatarRenderer.config_of(GameStore.local_player)
		_draft_color = str(GameStore.local_player.get("tintColor", "#e8a856"))
		_profile_name_input.text = _draft_name

	_profile_title.text = "Nhân vật" if GameStore.has_customized_character else "Chọn nhân vật của bạn"
	_profile_close_btn.visible = GameStore.has_customized_character
	var waiting := not GameStore.has_customized_character and StudyStore.waiting_look()
	_profile_submit_btn.disabled = waiting
	_profile_submit_btn.text = "Đang tải..." if waiting else ("Lưu" if GameStore.has_customized_character else "Xong")
	_refresh_profile_controls()


func _refresh_profile_controls() -> void:
	for key in _part_pages:
		_part_pages[key].visible = key == _part_tab
		_set_segment(_part_tab_btns[key], key == _part_tab)
	for part in GameData.AVATAR_PARTS:
		if part["key"] == _part_tab and part.has("options"):
			for id in part["options"]:
				var act: bool = id == _draft_avatar[_part_tab]
				var b: Button = _part_option_btns[_part_tab][id]
				_style_btn(b, COL_ON if act else COL_WELL, COL_BTN_WARM_HOV, 5, COL_AMBER_GLOW if act else Color.TRANSPARENT, 2 if act else 0, 4, 4)
				var look := _draft_avatar.duplicate()
				look[_part_tab] = id
				(b.get_child(0) as TextureRect).texture = AvatarRenderer.get_texture(look, str(part["crop"]))
	for ckey in _profile_part_btns:
		for color in _profile_part_btns[ckey]:
			_style_swatch(_profile_part_btns[ckey][color], Color(color), color == _draft_avatar[ckey])
	for c_hex in _profile_color_btns.keys():
		_style_swatch(_profile_color_btns[c_hex], Color(c_hex), c_hex == _draft_color)

	_update_profile_preview()


func _style_swatch(b: Button, col: Color, active: bool) -> void:
	_style_btn(b, col, col.lightened(0.1), 4, Color("#fff3dc"), 3 if active else 0, 0, 0)


func _randomize_avatar() -> void:
	for part in GameData.AVATAR_PARTS:
		if part.has("options"):
			_draft_avatar[part["key"]] = part["options"].keys().pick_random()
		if part.has("colorKey"):
			_draft_avatar[part["colorKey"]] = part["colors"].pick_random()
	if randf() < 0.6:
		_draft_avatar["glasses"] = "none"
	_refresh_profile_controls()


func _on_walk_preview_tick() -> void:
	if not GameStore.show_profile_modal or _preview_tab != "walking":
		return
	_walk_frame = (_walk_frame + 1) % 8
	_update_profile_preview()


func _update_profile_preview() -> void:
	if not GameStore.show_profile_modal:
		return

	for ptid in _profile_preview_tab_btns.keys():
		var b: Button = _profile_preview_tab_btns[ptid]
		_set_segment(b, str(ptid) == _preview_tab)

	var clean_name := _draft_name.strip_edges()
	_profile_preview_name.text = clean_name if not clean_name.is_empty() else "Người chơi"
	_profile_preview_badge.add_theme_stylebox_override("panel", _px_box(Color("#1b130f", 0.94), 4, Color.from_string(_draft_color, COL_AMBER_GLOW), 2, 10, 3, 2, 0))

	var act_type := "idle" if _preview_tab == "walking" else _preview_tab
	var resolved := GameData.resolve_character_frame(PREVIEW_FACINGS[_facing_idx], act_type, _preview_tab == "walking", _walk_frame)
	_profile_preview_tex.texture = AvatarRenderer.get_texture(_draft_avatar, str(resolved["frame"]))
	_profile_preview_tex.flip_h = bool(resolved["flipX"])


func _save_profile() -> void:
	var clean_name := _profile_name_input.text.strip_edges()
	if clean_name.is_empty():
		clean_name = "Người chơi"
	# "base" để bản game cũ vẽ được nhân vật gần giống nhất
	var avatar := _draft_avatar.duplicate()
	avatar["v"] = "2"
	avatar["base"] = GameData.HAIR_TO_LEGACY[avatar["hair"]]
	GameStore.update_local_profile({
		"name": clean_name,
		"outfit": "custom",
		"customAvatar": avatar,
		"tintColor": _draft_color,
	})
	GameStore.set_show_profile_modal(false)


func _on_zoom_changed(z: float) -> void:
	for l in _zoom_labels:
		l.text = "%d%%" % roundi(z * 100.0)


func _on_hover_hint_changed(hint: String) -> void:
	_hover_hint_pill.visible = not hint.is_empty() and GameStore.current_screen == "game"
	_hover_hint_label.text = hint


func _refresh_toast(msg: String) -> void:
	_toast_pill.visible = not msg.is_empty()
	_toast_label.text = msg
	var under_topbar := GameStore.current_screen == "game" and not GameStore.show_room_modal and not GameStore.show_profile_modal
	_toast_wrap.offset_top = HUD_MARGIN + HUD_HEIGHT + 8 if under_topbar else 10
	if GameStore.mini_mode:
		_toast_wrap.offset_top = _root.size.y - 100


# ===================================================================
# LO-FI PIXEL MENU BACKDROP (Login & Lobby)
# ===================================================================

class _MenuBackdrop extends Control:
	# màu nền trong ảnh, để phần ngoài ảnh liền một màu
	const ROOM_BG := {"day": Color("#1b130f"), "sunset": Color("#31210e"), "night": Color("#150e13")}

	var show_room: bool = false
	var _light: String = ""
	var _room_tex: Texture2D = null
	var _motes: Array = []
	var _time: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in range(28):
			_motes.append({
				"rx": fmod(float(i * 37 + 13), 100.0) / 100.0,
				"ry": fmod(float(i * 53 + 7), 100.0) / 100.0,
				"sz": 2.0 if (i % 3 != 0) else 4.0,
				"speed": 0.008 + float(i % 5) * 0.003,
				"phase": float(i) * 0.7,
				"bright": (i % 4 == 0),
			})

	func step(dt: float) -> void:
		_time += dt
		if show_room:
			# căn phòng sáng tối theo giờ trên máy người chơi
			var hour := int(Time.get_time_dict_from_system()["hour"])
			var light := "day" if hour >= 6 and hour < 16 else ("sunset" if hour >= 16 and hour < 19 else "night")
			if light != _light:
				_light = light
				_room_tex = GameData.get_texture("res://sprites/menu/menu_%s.webp" % light)
		for m in _motes:
			m["ry"] = fmod(float(m["ry"]) - float(m["speed"]) * dt + 1.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 0.0 or sz.y <= 0.0:
			return
		# Deep warm espresso base
		draw_rect(Rect2(Vector2.ZERO, sz), Color("#1a120e"))

		# Subtle pixel grid / wallpaper diamonds (spaced 24px)
		var pat_col := Color("#231813")
		var step_px := 24
		var cols := int(ceil(sz.x / float(step_px)))
		var rows := int(ceil(sz.y / float(step_px)))
		for gy in range(rows):
			var py := float(gy * step_px)
			for gx in range(cols):
				var px := float(gx * step_px) + (12.0 if gy % 2 == 1 else 0.0)
				draw_rect(Rect2(px, py, 2.0, 2.0), pat_col)

		if _room_tex != null:
			var tsz := _room_tex.get_size()
			var k := maxf(sz.y / tsz.y, sz.x / tsz.x * 0.6)
			draw_rect(Rect2(Vector2.ZERO, sz), ROOM_BG[_light])
			draw_texture_rect(_room_tex, Rect2(Vector2(sz.x - tsz.x * k, (sz.y - tsz.y * k) * 0.5), tsz * k), false)
			# cửa sổ hẹp thì phòng lấn vào cột chữ, phủ tối dần từ mép trái
			var bg: Color = ROOM_BG[_light]
			draw_polygon([Vector2.ZERO, Vector2(400, 0), Vector2(400, sz.y), Vector2(0, sz.y)], [bg, bg, bg, bg].map(func(c): return Color(c, 0.86)))
			draw_polygon([Vector2(400, 0), Vector2(560, 0), Vector2(560, sz.y), Vector2(400, sz.y)], [Color(bg, 0.86), Color(bg, 0.0), Color(bg, 0.0), Color(bg, 0.86)])

		# Drifting warm amber pixel dust motes / fireflies
		for m in _motes:
			var mx := float(m["rx"]) * sz.x + sin(_time * 1.1 + float(m["phase"])) * 10.0
			var my := float(m["ry"]) * sz.y
			var msz := float(m["sz"])
			var alpha := 0.22 + 0.28 * (0.5 + 0.5 * sin(_time * 2.1 + float(m["phase"])))
			var col := Color("#fde09b", alpha) if bool(m["bright"]) else Color("#d9843b", alpha * 0.85)
			draw_rect(Rect2(floor(mx), floor(my), msz, msz), col)
