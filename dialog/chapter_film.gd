extends CanvasLayer
## Owned by the current stage. A skipped reel completes exactly like its final frame.
signal finished
signal shot_changed(index: int, shot: String)
const SCRIPT := preload("chapter_script.gd")
const VOID_ART := preload("void_art.gd")
const PAINTER := preload("chapter_art.gd")
const THEME := preload("res://ui/arcana_theme.gd")
const FONT := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-SemiBold.ttf")
const TAP := preload("res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Chopping and Mining/chop 2.ogg")

var key: String
var shot := ""
var line := -1
var shot_index := -1
var time := 0.0
var since_cut := 0.0
var _remaining := 0.0
var _rows: Array
var _speaker := Label.new()
var _subtitle := Label.new()
var _frame := Control.new()
var _shade := ColorRect.new()
var _skip := Button.new()
var _sound := AudioStreamPlayer.new()
var _art: PAINTER
var _closed := false
var _owns_pause := false
var _actor: Player
var _sound_index := 0


func play(stage: Stage, chapter: String, custom_view: Control = null) -> void:
	name = "ChapterFilm"
	layer = 111
	process_mode = Node.PROCESS_MODE_ALWAYS
	key = chapter
	_rows = SCRIPT.SCENES[key]
	if not stage.player.is_talking:
		_actor = stage.player
		_actor.start_talk()
	_owns_pause = not stage.get_tree().paused
	stage.get_tree().paused = true
	stage.add_child(self)
	var background := ColorRect.new()
	background.color = Color("090817")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	background.add_child(_frame)
	_frame.size = Vector2(480, 260)
	var picture := Control.new()
	picture.size = Vector2(480, 160)
	picture.clip_contents = true
	_frame.add_child(picture)
	if custom_view != null:
		picture.add_child(custom_view)
		custom_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		_art = VOID_ART.new() if key.begins_with("void_") or key == "book_betrayal" else PAINTER.new()
		picture.add_child(_art)
		_art.set_process(false)
	_label(_speaker, 170, 21, 11, Color("efc77b"))
	_label(_subtitle, 194, 56, 14, Color("fff8e8"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shade.color = Color.BLACK
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip.name = "SkipFilm"
	_skip.text = "Bỏ qua" if DisplayServer.is_touchscreen_available() else "Bỏ qua  ·  Esc"
	_skip.add_theme_font_override("font", FONT)
	_skip.add_theme_font_size_override("font_size", 10)
	_skip.custom_minimum_size = Vector2(88, 26)
	_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	THEME.style_button(_skip, 7)
	_skip.pressed.connect(_finish)
	background.add_child(_skip)
	background.resized.connect(_layout)
	_layout()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	_sound.volume_db = -12.0
	add_child(_sound)
	_next()
	await finished


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	_frame.scale = Vector2.ONE * minf(size.x / 480.0, size.y / 260.0)
	_frame.position = (size - _frame.size * _frame.scale) * 0.5
	_skip.size = _skip.get_combined_minimum_size()
	_skip.position = Vector2(size.x - _skip.size.x - 8, 8)


func _label(label: Label, y: int, h: int, points: int, color: Color) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.position = Vector2(22, y)
	label.size = Vector2(436, h)
	_frame.add_child(label)


func _next() -> void:
	line += 1
	if line >= _rows.size():
		_finish()
		return
	var cue: Array = _rows[line]
	_remaining = cue[3]
	_speaker.text = str(cue[1]).to_upper()
	_subtitle.text = cue[2]
	if shot != cue[0]:
		shot = cue[0]
		shot_index += 1
		_sound_index = 0
		since_cut = 0
		shot_changed.emit(shot_index, shot)
	if _art:
		_art.speaking = cue[1] == SCRIPT.BOOK
		_art.shot = shot


func _process(delta: float) -> void:
	if _closed:
		return
	time += delta
	since_cut += delta
	_remaining -= delta
	if _remaining <= 0:
		_next()
		if _closed:
			return
	var fade := clampf(1.0 - time / 0.36, 0, 1)
	if line == _rows.size() - 1:
		fade = maxf(fade, 1.0 - _remaining / 0.38)
	_shade.modulate.a = fade
	_subtitle.modulate.a = clampf((float(_rows[line][3]) - _remaining) * 6.0, 0, 1)
	if _art:
		_art.elapsed = since_cut
		_art.clock = time
		_art.queue_redraw()
		if shot == "knock" and _sound_index < 3 and since_cut >= [0.4, 0.82, 1.74][_sound_index]:
			_play_sound(TAP, 0.7 if _sound_index == 2 else 1.0)
		elif shot == "bridge" and _sound_index < 8 and since_cut > 0.4 + _sound_index * 0.53:
			_play_sound(TAP, 0.55 + 0.09 * (_sound_index % 2))
		elif shot == "answer" and _sound_index < VOID_ART.TAPS.size() and since_cut >= VOID_ART.TAPS[_sound_index]:
			_play_sound(TAP, 1.0 if _sound_index < 3 else 0.67)
		elif shot in ["stamp", "snap", "snatch"] and _sound_index == 0 and since_cut >= 0.72:
			_play_sound(TAP, 0.55 if shot == "snatch" else 0.83)
		elif shot == "blackout" and _sound_index == 0 and since_cut >= 0.55:
			_play_sound(_bell(), 0.69)
		elif shot == "bell" and _sound_index == 0 and since_cut >= 1.35:
			_play_sound(_bell(), 1.0)
		elif shot == "latch" and _sound_index == 0 and since_cut > 0.28:
			_play_sound(TAP, 0.53)


# One bronze bell strike as the foundations land.
func _bell() -> AudioStreamWAV:
	var bell := AudioStreamWAV.new()
	bell.mix_rate = 22050
	bell.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(bell.mix_rate * 4)
	for i in bell.mix_rate * 2:
		var t := float(i) / bell.mix_rate
		var wave := sin(TAU * 420 * t) + 0.5 * sin(TAU * 843 * t)
		wave += (0.36 * sin(TAU * 1113 * t) + 0.22 * sin(TAU * 1710 * t)) * exp(-6 * t)
		samples.encode_s16(i * 2, int(15000 * wave * minf(1, t * 500) * exp(-3.6 * t)))
	bell.data = samples
	return bell


func _play_sound(stream: AudioStream, pitch: float) -> void:
	_sound_index += 1
	_sound.stream = stream
	_sound.pitch_scale = pitch
	_sound.play()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _closed:
		return
	_closed = true
	_skip.disabled = true
	_complete.call_deferred()


func _complete() -> void:
	if not is_inside_tree():
		return
	hide()
	_release()
	finished.emit()
	queue_free()


func _release() -> void:
	if is_instance_valid(_actor):
		_actor.finish_talk()
		_actor = null
	if _owns_pause:
		get_tree().paused = false
		_owns_pause = false


func _exit_tree() -> void:
	_release()
