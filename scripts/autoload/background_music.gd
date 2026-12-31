extends AudioStreamPlayer
## Một AudioStreamPlayer duy nhất giữ nhạc nền, nên tại mọi thời điểm chỉ có một track.
## Mọi lần đổi bài đều đi qua cùng một đường: fade out bài đang phát, rồi mới bắt đầu
## bài mới từ im lặng và fade in. Vì chỉ có một "bài mong muốn" (_target), các sự kiện đến
## chồng nhau (vào/ra trận, chết, đổi map lúc đang fade) không thể làm hai bài phát chồng
## hay làm tắt hẳn nhạc.

const DEFAULT_MUSIC = preload("res://assets/music/keys_to_the_keep.mp3")
const BASEMENT_MUSIC = preload("res://assets/music/Through_the_Gilded_Vaults.mp3")
const BASEMENT_1_MUSIC = preload("res://assets/music/once_upon_a_time_loop_fixed.mp3")
const GARDEN_MUSIC = preload("res://assets/music/fairy_adventure_loop_fixed.mp3")
const BATTLE_MUSIC = preload("res://assets/music/heartfelt-battle_fixed.mp3")
const BOSS_STINGER = preload("res://assets/music/heavy_concept_b_trimmed.mp3")

const CHRONOS_MUSIC = preload("res://assets/music/chronos_battle.ogg")
## Điểm quay lại khi lặp: bỏ qua đoạn mở đầu nhỏ tiếng.
const CHRONOS_LOOP_OFFSET := 13.665

const CASTLE_MUSIC = preload("res://assets/music/castle_theme.ogg")
const ORBIT_MUSIC = preload("res://assets/music/orbit_ambient.ogg")
const ORBIT_BOSS_MUSIC = preload("res://assets/music/orbit_boss_battle.ogg")
const SPACE_MUSIC = preload("res://assets/music/space_castle.ogg")

const REGENT_MUSIC = preload("res://assets/music/regent_battle.ogg")

const SILENT_DB := -60.0
## Fade out bài cũ rồi fade in bài mới khi vào hoặc ra trận.
const FADE_OUT_SECONDS := 0.6
const FADE_IN_SECONDS := 0.8
## Nhạc tắt nhanh hơn khi màn hình tải che game, để không còn phát trong lúc nạp.
const LOADING_FADE_OUT_SECONDS := 0.3
## Hai bài này nhạc to hơn các bài còn lại khoảng 3 LU và đỉnh sóng vượt 0 dBFS
## (đo bằng ffmpeg ebur128), nên hạ riêng cho đều với phần còn lại.
const LOUD_TRACK_TRIM_DB := -3.0

var _battle_depth := 0
var _resume_position := 0.0
var _pending_position := 0.0
var _scene_music: AudioStream = DEFAULT_MUSIC
## Bài nên đang phát theo trạng thái game (map hoặc combat).
var _target: AudioStream = DEFAULT_MUSIC
## Bài mà lần chuyển gần nhất đang hướng tới; null khi nhạc đang bị giữ im.
var _wanted: AudioStream
var _held := false
var _paused_by_hold := false
var _boss_stinger_pending := false
var _tween: Tween
var _stinger: AudioStreamPlayer
var _trace := false


func _ready() -> void:
	# The new tracks are imported with loop off; looping is turned on here.
	for track in [BASEMENT_1_MUSIC, GARDEN_MUSIC, BATTLE_MUSIC]:
		track.loop = true
	# Mỗi bài quay lại sau đoạn mở đầu (giây).
	for entry in [[CHRONOS_MUSIC, CHRONOS_LOOP_OFFSET], [CASTLE_MUSIC, 8.580], [ORBIT_MUSIC, 30.081], [ORBIT_BOSS_MUSIC, 4.818], [SPACE_MUSIC, 3.309], [REGENT_MUSIC, 16.312]]:
		entry[0].loop = true
		entry[0].loop_offset = entry[1]
	_trace = "--audio-trace" in OS.get_cmdline_user_args()
	volume_db = SILENT_DB
	_stinger = AudioStreamPlayer.new()
	_stinger.bus = bus
	_stinger.stream = BOSS_STINGER
	add_child(_stinger)
	get_tree().scene_changed.connect(_on_scene_changed)
	_update_music.call_deferred()


func _process(_delta: float) -> void:
	# Không phát nhạc trong lúc nạp scene: màn hình tải còn biên dịch shader và nạp
	# hiệu ứng chiến đấu, nên nhạc phát lúc đó dễ bị khựng.
	var changing: bool = GameManager.is_changing()
	if changing != _held:
		_held = changing
		_log("hold" if changing else "release")
		_sync()


func _on_scene_changed() -> void:
	_battle_depth = 0
	_resume_position = 0.0
	_pending_position = 0.0
	_update_music()


func is_in_battle() -> bool:
	return _battle_depth > 0


func enter_battle(is_boss := false, track: AudioStream = BATTLE_MUSIC) -> void:
	_battle_depth += 1
	_log("enter_battle depth=%d boss=%s" % [_battle_depth, is_boss])
	if is_boss:
		_boss_stinger_pending = true
	if _battle_depth == 1:
		if _is_audible() and stream == _scene_music:
			_resume_position = get_playback_position()
		_set_target(track)


func exit_battle() -> void:
	if _battle_depth <= 0:
		return
	_battle_depth -= 1
	_log("exit_battle depth=%d" % _battle_depth)
	if _battle_depth == 0:
		_pending_position = _resume_position
		_resume_position = 0.0
		_boss_stinger_pending = false
		_set_target(_scene_music)


func _update_music() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var next_stream: AudioStream = DEFAULT_MUSIC
	match scene.scene_file_path:
		"res://levels/level_1/basement_1.tscn":
			next_stream = BASEMENT_1_MUSIC
		"res://levels/level_1/basement_2.tscn", \
		"res://levels/level_1/basement_3.tscn", \
		"res://levels/level_1/basement_b3.tscn":
			next_stream = BASEMENT_MUSIC
		"res://levels/level_1/garden.tscn":
			next_stream = GARDEN_MUSIC
		"res://levels/level_1/castle.tscn", \
		"res://levels/level_1/castle_b2.tscn", \
		"res://levels/level_1/castle_summit.tscn":
			next_stream = CASTLE_MUSIC
		"res://levels/level_1/orbit.tscn", \
		"res://levels/level_1/orbit_foundry.tscn", \
		"res://levels/level_1/orbit_observatory.tscn", \
		"res://levels/level_1/orbit_sanctum.tscn":
			next_stream = ORBIT_MUSIC
		"res://levels/level_1/space_archive.tscn", \
		"res://levels/level_1/space_bastion.tscn", \
		"res://levels/level_1/space_castle.tscn", \
		"res://levels/level_1/space_throne.tscn":
			next_stream = SPACE_MUSIC

	_scene_music = next_stream
	if _battle_depth == 0:
		_set_target(next_stream)


func _set_target(next_stream: AudioStream) -> void:
	_target = next_stream
	_sync()


func _sync() -> void:
	var want: AudioStream = null if _held else _target
	if want == _wanted:
		return
	_wanted = want
	_transition(want)


func _is_audible() -> bool:
	return playing and not _paused_by_hold


func _gain_db(track: AudioStream) -> float:
	return LOUD_TRACK_TRIM_DB if track == DEFAULT_MUSIC or track == BASEMENT_MUSIC else 0.0


func _transition(want: AudioStream) -> void:
	if _tween != null:
		_tween.kill()
	var audible := _is_audible()
	if want == null and not audible:
		_tween = null
		return
	_tween = create_tween()
	_log("transition -> %s (audible=%s, current=%s)" % [_name_of(want), audible, _name_of(stream)])
	if want == null:
		_tween.tween_property(self, "volume_db", SILENT_DB, LOADING_FADE_OUT_SECONDS)
		_tween.tween_callback(_pause_for_hold)
		return
	if stream == want and (audible or _paused_by_hold):
		# Bài đã nằm trong player (đang phát, đang fade out dở hoặc đang tạm dừng):
		# chỉ đưa âm lượng lên lại, không phát lại từ đầu.
		_pending_position = 0.0
		if _paused_by_hold:
			_paused_by_hold = false
			stream_paused = false
		_tween.tween_property(self, "volume_db", _gain_db(want), FADE_IN_SECONDS)
		return
	if audible:
		_tween.tween_property(self, "volume_db", SILENT_DB, FADE_OUT_SECONDS)
	_tween.tween_callback(_start_track.bind(want))
	_tween.tween_property(self, "volume_db", _gain_db(want), FADE_IN_SECONDS)


func _start_track(track: AudioStream) -> void:
	var from_position := _pending_position if track == _scene_music else 0.0
	_pending_position = 0.0
	_paused_by_hold = false
	stream_paused = false
	volume_db = SILENT_DB
	stream = track
	play(from_position)
	_log("start %s from %.2f" % [_name_of(track), from_position])
	if track == BATTLE_MUSIC and _boss_stinger_pending:
		_boss_stinger_pending = false
		_stinger.play()


func _pause_for_hold() -> void:
	_paused_by_hold = true
	stream_paused = true
	_stinger.stop()
	_log("paused for hold")


func _name_of(track: AudioStream) -> String:
	return "silence" if track == null else track.resource_path.get_file()


func _log(message: String) -> void:
	if _trace:
		print("[BGM %.3f] %s" % [Time.get_ticks_msec() / 1000.0, message])
