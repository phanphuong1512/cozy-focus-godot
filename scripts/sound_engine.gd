extends Node

## Nhạc tự chuyển sang bài khác; GameStore ghi lại để lần sau mở đúng chỗ.
signal track_advanced(track: int)

const MIX_RATE: int = 22050
const LOOP_SECONDS: float = 3.5
const MUSIC_GAP_SECONDS: float = 2.5
const FADE_SECONDS: float = 0.6

# tên -> [âm lượng, độ lệch cao độ ngẫu nhiên, số biến thể (0 = một file không đánh số)]
const SFX: Dictionary = {
	"step": [0.16, 1.05, 4],
	"sit": [0.40, 1.05, 0],
	"stand": [0.26, 1.05, 0],
	"place": [0.50, 1.06, 0],
	"remove": [0.35, 1.05, 0],
	"tile": [0.35, 1.08, 0],
	"switch": [0.35, 1.03, 0],
	"tap": [0.25, 1.03, 0],
	"chat": [0.28, 1.06, 0],
	"emote": [0.35, 1.10, 0],
	"message": [0.32, 1.0, 0],
	"join": [0.30, 1.0, 0],
	"leave": [0.24, 1.0, 0],
	"tick": [0.35, 1.02, 0],
	"timer_start": [0.42, 1.0, 0],
	"timer_end": [0.62, 1.0, 0],
	"crackle": [1.0, 1.12, 8],
	"key": [1.0, 1.04, 8],
	"key_space": [1.0, 1.04, 0],
}

var state: Dictionary = {
	"muted": false,
	"bgm": 0.45,
	"rain": 0.35,
	"fire": 0.0,
	"keyboard": 0.0,
	"wind": 0.15,
	"sfx": 0.7,
	"album": "lofi",
	"track": -1, # -1: chọn ngẫu nhiên lúc bắt đầu
	"paused": false,
	"shuffle": false,
	"repeat_one": false,
}

var _unlocked: bool = false
var _is_focusing_desk: bool = false

var _bgm_player: AudioStreamPlayer
var _sfx_players: Dictionary = {}
var _rain_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer

var _crackle_timer: Timer
var _keyboard_timer: Timer
var _music_timer: Timer
var _word_keys_left: int = 0
var _words_left: int = 0
var _fades: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_setup_audio_nodes()
	_generate_procedural_streams()
	_setup_timers()
	_apply_all_volumes()


func _setup_audio_nodes() -> void:
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new()) # mở hết các kênh cùng lúc sẽ vỡ tiếng
	_bgm_player = _add_player("BgmPlayer")
	_bgm_player.finished.connect(func(): _music_timer.start(MUSIC_GAP_SECONDS))
	_rain_player = _add_player("RainPlayer")
	_fire_player = _add_player("FirePlayer")
	_wind_player = _add_player("WindPlayer")

	for sfx_name in SFX.keys():
		var p := _add_player("Sfx_%s" % sfx_name)
		p.max_polyphony = 4
		var stream := AudioStreamRandomizer.new()
		stream.random_pitch = float(SFX[sfx_name][1])
		stream.random_volume_offset_db = 0.0
		var variants := int(SFX[sfx_name][2])
		if variants == 0:
			stream.add_stream(-1, load("res://sounds/%s.wav" % sfx_name))
		for i in range(variants):
			stream.add_stream(-1, load("res://sounds/%s_%d.wav" % [sfx_name, i + 1]))
		p.stream = stream
		_sfx_players[sfx_name] = p


func _add_player(node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	add_child(p)
	return p


func is_music_on() -> bool:
	return not bool(state["paused"]) and not bool(state["muted"]) and float(state["bgm"]) > 0.001


func play_track(album: String, track: int) -> void:
	state["album"] = album
	state["track"] = track
	_start_track()
	_apply_music()


## Số thứ tự bài kế tiếp trong đĩa, quay vòng ở cuối; đang trộn thì lấy bài bất kỳ khác bài này.
func next_index(step: int) -> int:
	var n: int = GameData.album_of(str(state["album"]))["tracks"].size()
	var i := int(state["track"])
	if bool(state["shuffle"]) and n > 1:
		return (i + _rng.randi_range(1, n - 1)) % n
	return posmod(i + step, n)


func music_position() -> float:
	return _bgm_player.get_playback_position()


func _start_track() -> void:
	_music_timer.stop()
	if int(state["track"]) < 0:
		state["track"] = _rng.randi() % int(GameData.album_of(str(state["album"]))["tracks"].size())
		track_advanced.emit(int(state["track"]))
	if _fades.has(_bgm_player):
		_fades[_bgm_player].kill()
	_bgm_player.volume_linear = 0.0
	_bgm_player.stream = load("res://sounds/%s.ogg" % GameData.track_of(str(state["album"]), int(state["track"]))["file"])
	_bgm_player.stream_paused = false
	_bgm_player.play()


func _on_music_gap_over() -> void:
	if not bool(state["repeat_one"]):
		state["track"] = next_index(1)
		track_advanced.emit(int(state["track"]))
	_start_track()
	_apply_music()


## Im thì tạm dừng chứ không dừng hẳn, để phát tiếp đúng chỗ đang nghe.
func _apply_music() -> void:
	if not _unlocked:
		return
	var vol := float(state["bgm"]) * 0.55 if is_music_on() else 0.0
	if vol > 0.0:
		if _bgm_player.stream == null:
			_start_track()
		_bgm_player.stream_paused = false
	if _fades.has(_bgm_player):
		_fades[_bgm_player].kill()
	var fade := create_tween()
	fade.tween_property(_bgm_player, "volume_linear", vol, FADE_SECONDS)
	if vol <= 0.0:
		fade.tween_callback(func(): _bgm_player.stream_paused = true)
	_fades[_bgm_player] = fade


func _samples_to_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var count := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var clamped := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav


func _crossfade_loop(samples: PackedFloat32Array) -> void:
	var n := samples.size()
	var fade := mini(int(MIX_RATE * 0.12), int(float(n) * 0.25))
	for i in range(fade):
		var t := float(i) / float(fade)
		samples[i] = samples[i] * t + samples[n - fade + i] * (1.0 - t)


func _generate_procedural_streams() -> void:
	var n := int(float(MIX_RATE) * LOOP_SECONDS)

	# 1. Rain (Filtered Pink Noise around ~1150 Hz)
	var rain := PackedFloat32Array()
	rain.resize(n)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var b3 := 0.0
	var b4 := 0.0
	var b5 := 0.0
	var b6 := 0.0
	var lp_r := 0.0
	var hp_r := 0.0
	var prev_in_r := 0.0
	var alpha_lp_r := 0.38
	var alpha_hp_r := 0.85
	for i in range(n):
		var white := _rng.randf_range(-1.0, 1.0)
		b0 = 0.99886 * b0 + white * 0.0555179
		b1 = 0.99332 * b1 + white * 0.0750759
		b2 = 0.96900 * b2 + white * 0.1538520
		b3 = 0.86650 * b3 + white * 0.3104856
		b4 = 0.55000 * b4 + white * 0.5329522
		b5 = -0.7616 * b5 - white * 0.0168980
		var pink := (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.06
		b6 = white * 0.115926
		hp_r = alpha_hp_r * (hp_r + pink - prev_in_r)
		prev_in_r = pink
		lp_r = lp_r + alpha_lp_r * (hp_r - lp_r)
		rain[i] = clampf(lp_r * 1.4, -0.95, 0.95)
	_crossfade_loop(rain)
	_rain_player.stream = _samples_to_wav(rain, true)

	# 2. Fireplace (Warm Low-Pass Brown Noise ~280 Hz)
	var fire := PackedFloat32Array()
	fire.resize(n)
	var last_out := 0.0
	var lp_f := 0.0
	var alpha_f := 0.075
	for i in range(n):
		var white := _rng.randf_range(-1.0, 1.0)
		last_out = (last_out + 0.02 * white) / 1.02
		var brown := last_out * 1.8
		lp_f = lp_f + alpha_f * (brown - lp_f)
		fire[i] = clampf(lp_f * 1.6, -0.95, 0.95)
	_crossfade_loop(fire)
	_fire_player.stream = _samples_to_wav(fire, true)

	# 3. Night Wind (LFO-Modulated Low-Pass Brown Noise)
	var wind := PackedFloat32Array()
	wind.resize(n)
	var last_w := 0.0
	var lp_w := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var white := _rng.randf_range(-1.0, 1.0)
		last_w = (last_w + 0.02 * white) / 1.02
		var lfo := 0.5 + 0.5 * sin(TAU * (1.0 / LOOP_SECONDS) * t)
		var alpha_w := lerpf(0.05, 0.14, lfo)
		lp_w = lp_w + alpha_w * (last_w * 1.6 - lp_w)
		wind[i] = clampf(lp_w * 1.35, -0.95, 0.95)
	_crossfade_loop(wind)
	_wind_player.stream = _samples_to_wav(wind, true)


func _setup_timers() -> void:
	_crackle_timer = Timer.new()
	_crackle_timer.wait_time = 0.18
	_crackle_timer.autostart = true
	_crackle_timer.timeout.connect(_on_crackle_tick)
	add_child(_crackle_timer)

	_keyboard_timer = Timer.new()
	_keyboard_timer.wait_time = 0.15
	_keyboard_timer.autostart = true
	_keyboard_timer.timeout.connect(_on_keyboard_tick)
	add_child(_keyboard_timer)

	_music_timer = Timer.new()
	_music_timer.one_shot = true
	_music_timer.timeout.connect(_on_music_gap_over)
	add_child(_music_timer)


func _on_crackle_tick() -> void:
	_crackle_timer.wait_time = _rng.randf_range(0.08, 0.9)
	var vol := float(state["fire"])
	if vol > 0.02 and _unlocked and not bool(state["muted"]):
		_play_at("crackle", vol * _rng.randf_range(0.08, 0.45))


# Gõ theo từ: vài phím liền nhau, phím cách, thỉnh thoảng dừng lại nghĩ.
func _on_keyboard_tick() -> void:
	var vol := float(state["keyboard"])
	if vol <= 0.02 or not _unlocked or bool(state["muted"]):
		_keyboard_timer.wait_time = 0.3
		return
	if _word_keys_left > 0:
		_word_keys_left -= 1
		_play_at("key", vol * _rng.randf_range(0.28, 0.45))
		_keyboard_timer.wait_time = _rng.randf_range(0.09, 0.19)
		return
	_play_at("key_space", vol * 0.45)
	_word_keys_left = _rng.randi_range(2, 7)
	_words_left -= 1
	_keyboard_timer.wait_time = _rng.randf_range(0.14, 0.26)
	if _words_left <= 0:
		_words_left = _rng.randi_range(3, 9)
		_keyboard_timer.wait_time = _rng.randf_range(0.7, 1.8) if _is_focusing_desk else _rng.randf_range(1.5, 4.5)


func unlock_audio() -> void:
	if _unlocked:
		return
	_unlocked = true
	_apply_all_volumes()


func apply_mixer_state(next_state: Dictionary) -> void:
	for k in state.keys():
		if next_state.has(k):
			state[k] = next_state[k]
	_apply_all_volumes()


func set_channel_volume(channel: String, vol: float) -> void:
	state[channel] = clampf(vol, 0.0, 1.0)
	_apply_all_volumes()


## Đổi một công tắc của máy nghe nhạc: paused, shuffle, repeat_one.
func set_music_flag(flag: String, on: bool) -> void:
	state[flag] = on
	_apply_music()


func set_master_mute(muted: bool) -> void:
	state["muted"] = muted
	_apply_all_volumes()


func set_focus_activity(focusing: bool) -> void:
	_is_focusing_desk = focusing


func _set_loop_player(player: AudioStreamPlayer, linear_vol: float) -> void:
	var audible := linear_vol > 0.001
	if not _unlocked or (not audible and not player.playing):
		return
	if not player.playing:
		player.volume_linear = 0.0
		player.play()
	if _fades.has(player):
		_fades[player].kill()
	var fade := create_tween()
	fade.tween_property(player, "volume_linear", linear_vol, FADE_SECONDS)
	if not audible:
		fade.tween_callback(player.stop)
	_fades[player] = fade


func _apply_all_volumes() -> void:
	var mute_factor := 0.0 if bool(state.get("muted", false)) else 1.0
	_apply_music()
	_set_loop_player(_rain_player, float(state.get("rain", 0.0)) * 0.55 * mute_factor)
	_set_loop_player(_fire_player, float(state.get("fire", 0.0)) * 0.70 * mute_factor)
	_set_loop_player(_wind_player, float(state.get("wind", 0.0)) * 0.35 * mute_factor)


func play_sfx(sfx_name: String) -> void:
	unlock_audio()
	var vol := float(state["sfx"])
	if vol > 0.0 and not bool(state["muted"]):
		_play_at(sfx_name, float(SFX[sfx_name][0]) * vol / 0.7)


func _play_at(sfx_name: String, linear_vol: float) -> void:
	var p: AudioStreamPlayer = _sfx_players[sfx_name]
	p.volume_linear = linear_vol
	p.play()
