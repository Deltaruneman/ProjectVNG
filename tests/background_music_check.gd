extends Node
## Kiểm luồng nhạc nền và mix. Chạy headless với âm thanh giả:
##   godot --headless --audio-driver Dummy --path . res://tests/background_music_check.tscn
## Không ghi settings.cfg hay save thật. Chỉ kiểm logic (một track tại mỗi thời điểm, fade,
## resume, giữ im khi nạp scene); tiếng thật phải nghe bằng tai nghe.
const MUSIC := preload("res://scripts/autoload/background_music.gd")

var failures := 0
var _last_stream: AudioStream
var _hard_cuts := 0
var _bad_volume := 0
var _multi_players := 0
var _stream_changes: Array[String] = []

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	var bgm := BackgroundMusic
	# Mỗi lần player đổi sang bài khác, âm lượng phải đang ở mức im (không cắt đột ngột).
	if bgm.stream != _last_stream:
		if _last_stream != null and bgm.volume_db > BackgroundMusic.SILENT_DB + 1.0:
			_hard_cuts += 1
		_stream_changes.append(bgm.stream.resource_path.get_file() if bgm.stream else "none")
		_last_stream = bgm.stream
	if bgm.volume_db > 0.01:
		_bad_volume += 1
	# Chỉ BackgroundMusic phát nhạc nền; stinger là player phụ chỉ phát khi gặp boss.
	var playing := 0
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if node is AudioStreamPlayer and node.playing and node.stream in [
				MUSIC.DEFAULT_MUSIC, MUSIC.BASEMENT_MUSIC, MUSIC.BASEMENT_1_MUSIC,
				MUSIC.GARDEN_MUSIC, MUSIC.BATTLE_MUSIC]:
			playing += 1
	if playing > 1:
		_multi_players += 1

func _settled(stream: AudioStream) -> bool:
	var bgm := BackgroundMusic
	return bgm.stream == stream and bgm.playing and not bgm._paused_by_hold \
		and is_equal_approx(bgm.volume_db, bgm._gain_db(stream))

func _run() -> void:
	var bgm := BackgroundMusic
	GameManager._changing = false
	# The first unscaled delta can include project startup on a slow machine.
	# Start timing the fade after the initial frame has actually run.
	await get_tree().process_frame
	await get_tree().process_frame
	await wait(2.0)
	check(_settled(MUSIC.DEFAULT_MUSIC), "khởi động: nhạc map phát sau fade in")
	check(bgm.get_playback_position() > 0.5, "nhạc map đang chạy thật")

	# 1. Vào trận: map fade out rồi mới tới combat.
	var map_position := bgm.get_playback_position()
	bgm.enter_battle(false)
	await wait(0.25)
	check(bgm.stream == MUSIC.DEFAULT_MUSIC and bgm.volume_db < bgm._gain_db(MUSIC.DEFAULT_MUSIC) - 1.0, "vào trận: nhạc map đang fade out, combat chưa phát")
	await wait(0.7)
	check(bgm.stream == MUSIC.BATTLE_MUSIC and bgm.playing, "vào trận: sau fade out mới phát nhạc combat")
	await wait(1.2)
	check(_settled(MUSIC.BATTLE_MUSIC), "vào trận: combat fade in xong ở mức chuẩn")

	# 2. Nhiều wave trong cùng phòng: nhạc combat chạy liền.
	var battle_position := bgm.get_playback_position()
	bgm.enter_battle(false)
	await wait(1.0)
	check(bgm.stream == MUSIC.BATTLE_MUSIC and bgm.get_playback_position() > battle_position, "wave tiếp theo/phòng lồng nhau: combat không bị phát lại")
	bgm.exit_battle()
	await wait(0.5)
	check(bgm.stream == MUSIC.BATTLE_MUSIC and bgm.volume_db > -3.0, "còn một encounter chưa xong: combat vẫn phát")

	# 3. Clear phòng: combat fade out rồi map phát lại đúng chỗ cũ.
	bgm.exit_battle()
	await wait(0.25)
	check(bgm.stream == MUSIC.BATTLE_MUSIC and bgm.volume_db < -3.0, "clear: combat đang fade out")
	await wait(0.7)
	check(bgm.stream == MUSIC.DEFAULT_MUSIC, "clear: sau fade out phát lại nhạc map")
	check(bgm.get_playback_position() > map_position - 0.1, "clear: nhạc map tiếp tục từ vị trí trước trận (không về 0)")
	await wait(1.2)
	check(_settled(MUSIC.DEFAULT_MUSIC), "clear: nhạc map ổn định ở mức chuẩn")

	# 4. Rời trận khi mới bắt đầu fade out: không tắt hẳn, không phát lại từ đầu.
	var before_position := bgm.get_playback_position()
	bgm.enter_battle(false)
	await wait(0.2)
	bgm.exit_battle()
	await wait(1.5)
	check(_settled(MUSIC.DEFAULT_MUSIC), "ra trận giữa lúc fade out: nhạc map trở lại, không tắt")
	check(bgm.get_playback_position() > before_position, "ra trận giữa lúc fade out: nhạc map không bị phát lại từ đầu")

	# 5. Chết/respawn lúc đang fade vào combat.
	bgm.enter_battle(true)
	await wait(1.0)
	GameManager._changing = true # màn hình tải che game
	await wait(0.2)
	bgm._on_scene_changed() # scene mới, trạng thái trận bị xoá
	await wait(0.6)
	check(bgm._paused_by_hold and not bgm._stinger.playing, "đang nạp scene: nhạc giữ im và dừng stinger")
	GameManager._changing = false
	await wait(2.0)
	check(_settled(MUSIC.DEFAULT_MUSIC), "respawn: phát nhạc map, không còn combat")

	# 6. Đổi map lúc đang fade out: bài mới thay bài cũ, không phát chồng.
	bgm.enter_battle(false)
	await wait(0.3)
	bgm._battle_depth = 0 # scene bị dỡ giữa lúc fade
	GameManager._changing = true
	await wait(0.1)
	bgm._scene_music = MUSIC.GARDEN_MUSIC
	bgm._set_target(MUSIC.GARDEN_MUSIC)
	GameManager._changing = false
	await wait(2.4)
	check(_settled(MUSIC.GARDEN_MUSIC), "đổi map lúc đang fade: bài của map mới phát")

	# 7. Bấm vào/ra trận liên tục.
	bgm._scene_music = MUSIC.BASEMENT_MUSIC
	bgm._battle_depth = 0
	bgm._set_target(MUSIC.BASEMENT_MUSIC)
	await wait(2.0)
	for i in 24:
		bgm.enter_battle(i % 5 == 0)
		await wait(0.05 + 0.04 * (i % 4))
		bgm.exit_battle()
		await wait(0.03 + 0.05 * (i % 3))
	await wait(2.5)
	check(_settled(MUSIC.BASEMENT_MUSIC), "đổi trận liên tục: cuối cùng chỉ còn nhạc map ở mức chuẩn")

	check(_hard_cuts == 0, "mọi lần đổi bài đều diễn ra khi đã fade tới im (cắt đột ngột: %d)" % _hard_cuts)
	check(_multi_players == 0, "không có thời điểm nào hai track nhạc cùng phát (số frame: %d)" % _multi_players)
	check(_bad_volume == 0, "âm lượng player nhạc không vượt 0 dB (số frame: %d)" % _bad_volume)
	print("Đổi bài theo thứ tự: ", _stream_changes)

	# 8. Mix: bus Music hạ cố định, mức người chơi đã lưu giữ nguyên, Master có limiter.
	GameSettings.values.music = 0.5
	GameSettings.values.sfx = 1.0
	GameSettings.apply_audio()
	var music_index := AudioServer.get_bus_index("Music")
	var expected := linear_to_db(0.5) + GameSettings.BUS_TRIM_DB["Music"]
	check(is_equal_approx(AudioServer.get_bus_volume_db(music_index), expected), "bus Music = mức đã lưu cộng mức hạ cố định")
	check(is_equal_approx(GameSettings.values.music, 0.5), "giá trị lưu trong Settings không bị đổi")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("SFX")), 1.0), "bus SFX giữ nguyên")
	GameSettings._install_master_limiter()
	var limiters := 0
	for index in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter:
			limiters += 1
	check(limiters == 1, "Master có đúng một limiter (gọi lại không thêm)")

	print("FAILURES=", failures)
	get_tree().quit(1 if failures > 0 else 0)
