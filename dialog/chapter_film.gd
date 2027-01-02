extends CanvasLayer
## Owned by the current stage. A skipped reel completes exactly like its final frame.
signal finished
signal shot_changed(index: int, shot: String)
const SCRIPT := preload("chapter_script.gd")
const VOID_ART_PATH := "res://dialog/void_art.gd"
const PAINTER_PATH := "res://dialog/chapter_art.gd"
const THEME := preload("res://ui/pixel_theme.gd")
const FONT := preload("res://ui/ui_fonts.gd").BODY
const BOLD := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-SemiBold.ttf")
const Faces := preload("portraits/story_faces.gd")
const LETTERS_PER_SECOND := 32.0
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
var _hint := Label.new()
var _portrait := TextureRect.new()
var _portrait_sheets: Dictionary[String, Texture2D] = {}
var _letter_time := 0.0
var _frame := Control.new()
var _shade := ColorRect.new()
var _skip := Button.new()
var _sound := AudioStreamPlayer.new()
var _art: Control
var _closed := false
var _owns_pause := false
var _actor: Player
var _sound_index := 0


func play(stage: Stage, chapter: String, custom_view: Control = null, rows: Array = [], painter: Control = null) -> void:
	name = "ChapterFilm"
	layer = 111
	process_mode = Node.PROCESS_MODE_ALWAYS
	key = chapter
	_rows = SCRIPT.SCENES[key] if rows.is_empty() else rows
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
	_frame.size = Vector2(480, 270)
	var picture := Control.new()
	picture.size = Vector2(480, 160)
	picture.clip_contents = true
	_frame.add_child(picture)
	if custom_view != null:
		picture.add_child(custom_view)
		custom_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		_art = painter
		if _art == null:
			var art_script: Script = load(VOID_ART_PATH if key.begins_with("void_") or key == "book_betrayal" else PAINTER_PATH)
			_art = art_script.new()
		picture.add_child(_art)
		_art.set_process(false)
	_frame.draw.connect(_draw_trim)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait.position = Vector2(5, 159)
	_portrait.size = Vector2(108, 108)
	_frame.add_child(_portrait)
	_label(_speaker, 171, 18, 11, Color("ffda93"))
	_speaker.add_theme_font_override("font", BOLD)
	_label(_subtitle, 195, 47, 13, Color("fff8e8"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_label(_hint, 248, 16, 9, Color("e7c38d"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_shade.color = Color.BLACK
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip.name = "SkipFilm"
	style_skip(_skip)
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
	_frame.scale = Vector2.ONE * minf(size.x / _frame.size.x, size.y / _frame.size.y)
	_frame.position = (size - _frame.size * _frame.scale) * 0.5
	_skip.size = _skip.get_combined_minimum_size()
	_skip.position = Vector2(size.x - _skip.size.x - 8, 8)


static func style_skip(button: Button) -> void:
	THEME.style_button(button, 5)
	button.text = "Bỏ qua"
	button.tooltip_text = "Bỏ qua cả cảnh (Esc)" if not DisplayServer.is_touchscreen_available() else ""
	button.add_theme_font_override("font", BOLD)
	button.add_theme_font_size_override("font_size", 11)
	button.custom_minimum_size = Vector2(68, 36 if DisplayServer.is_touchscreen_available() else 27)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _draw_trim() -> void:
	_frame.draw_rect(Rect2(0, 160, 480, 1), Color("9b754a"))
	if _subtitle.text.is_empty():
		return
	var origin := _speaker.position + Vector2(0, 19)
	_frame.draw_line(origin, Vector2(458, origin.y), Color("453348"))
	_frame.draw_line(origin, origin + Vector2(32, 0), _speaker.get_theme_color("font_color"))


func _label(label: Label, y: int, h: int, points: int, color: Color) -> void:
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
	var speaker: String = cue[1]
	_speaker.text = speaker
	_speaker.add_theme_color_override("font_color", Color("8de4ff") if speaker == SCRIPT.GIRL else Color("ffda93"))
	var mood: int = cue[4] if cue.size() > 4 else SCRIPT.Mood.CALM
	var portrait := Faces.current(speaker, mood)
	if portrait != null:
		# Keep Godot's resource cache warm across speaker changes, only for this reel.
		_portrait_sheets[speaker] = portrait.atlas
	_portrait.texture = portrait
	_portrait.visible = portrait != null
	for label: Label in [_speaker, _subtitle]:
		label.position.x = 119 if _portrait.visible else 22
		label.size.x = 458 - label.position.x
	_frame.queue_redraw()
	_subtitle.text = cue[2]
	_subtitle.visible_characters = 0
	_letter_time = 0.0
	_hint.visible = not _subtitle.text.is_empty()
	_hint.text = "Chạm để hiện hết" if DisplayServer.is_touchscreen_available() else "Nhấp để hiện hết"
	if shot != cue[0]:
		shot = cue[0]
		shot_index += 1
		_sound_index = 0
		since_cut = 0
		shot_changed.emit(shot_index, shot)
	if _art:
		_art.speaking = speaker == SCRIPT.BOOK
		_art.surprised = speaker == SCRIPT.GIRL and mood == SCRIPT.Mood.SURPRISED
		_art.shot = shot


func _reveal() -> void:
	_subtitle.visible_characters = -1
	_hint.text = "Tiếp tục   ▸" if line < _rows.size() - 1 else "Kết thúc   ▸"
	if _art:
		_art.speaking = false


func _process(delta: float) -> void:
	if _closed:
		return
	time += delta
	since_cut += delta
	if _subtitle.text.is_empty():
		_remaining -= delta
		if _remaining <= 0:
			_next()
			if _closed:
				return
	elif _subtitle.visible_characters >= 0:
		_letter_time += delta
		var letters := int(_letter_time * LETTERS_PER_SECOND)
		if letters >= _subtitle.text.length():
			_reveal()
		else:
			_subtitle.visible_characters = letters
	_shade.modulate.a = clampf(1.0 - time / 0.25, 0, 1)
	if _art:
		_art.show_frame(time, since_cut)
		if (shot == "knock" or shot.begins_with("knock_")) and _sound_index < 3 and since_cut >= [0.4, 0.82, 1.74][_sound_index]:
			_play_sound(TAP, 0.7 if _sound_index == 2 else 1.0)
		elif shot == "bridge" and _sound_index < 8 and since_cut > 0.4 + _sound_index * 0.53:
			_play_sound(TAP, 0.55 + 0.09 * (_sound_index % 2))
		elif shot == "answer" and _sound_index < _art.TAPS.size() and since_cut >= _art.TAPS[_sound_index]:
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
	if _closed:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_finish()
		return
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed or _skip.get_global_rect().has_point(event.position):
			return
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
	elif event is InputEventScreenTouch:
		if not event.pressed or event.index != 0 or event.canceled or event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _skip.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			_finish()
			return
	elif not event.is_action_pressed("dialogic_default_action") and not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	if not _subtitle.text.is_empty() and _subtitle.visible_characters >= 0:
		_reveal()
	else:
		_next()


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
	# A follow-up reel may start before this node leaves the stage.
	name = "ClosedFilm"
	finished.emit()
	queue_free()


func _release() -> void:
	_portrait_sheets.clear()
	_portrait.texture = null
	if is_instance_valid(_actor):
		_actor.finish_talk()
		_actor = null
	if _owns_pause:
		get_tree().paused = false
		_owns_pause = false


func _exit_tree() -> void:
	_release()
