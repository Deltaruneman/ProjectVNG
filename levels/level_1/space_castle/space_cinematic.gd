extends CanvasLayer
## The stage stays on its normal camera. Dialogic owns pause, input and pacing.
const Art := preload("space_art.gd")
const Book := preload("res://dialog/portraits/mentor_book.gd")
const Hero := preload("res://ui/the_unknow_visuals.gd")
const SKY := preload("space_horizons.png")
const LAST_PAGE := preload("res://assets/npc/expansion_v1/lost_courier/props/delivery_scroll.png")
const TAP := preload("res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Chopping and Mining/chop 2.ogg")
const KNOCKS := [0.45, 0.83, 1.21]
const ARRIVAL := "story_space_arrival_seen"
const PENDING := "story_space_farewell_pending"
const OPENING := ["space_dock", "space_fold", "space_knock", "space_warning"]
const ENDING := ["space_ashes", "space_return", "space_answer", "space_dawn"]
const GOLD := Color("ffe28b")
const ICE := Color("7deaff")
var _view := Control.new()
var _book := Book.frames()
var _king := Art.animation_frames(preload("regent.png"), 4)
var _monster := Art.animation_frames(preload("regent_ascended.png"), 4)
var _hero: Texture2D
var _ending: bool
var _playing := false
var _done := false
var _beat := 0
var _elapsed := 0.0
var _clock := 0.0
var _page := -1.0
var _tap := AudioStreamPlayer.new()
var _taps := 0
@onready var _stage := get_parent() as Stage


func _init(ending: bool) -> void:
	name = "SpaceCinematic"
	layer = 104
	_ending = ending


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_paint)
	_view.hide()
	_tap.stream = TAP
	_tap.bus = &"SFX"
	_tap.volume_db = -12.0
	_tap.pitch_scale = 0.84
	_tap.max_polyphony = 3
	add_child(_tap)


func _process(delta: float) -> void:
	if not _playing:
		if GameManager.current_stage != _stage or GameManager.is_changing() or get_tree().paused:
			return
		if not _stage.player.can_interact() or _stage.player.time_core.active or Dialogic.current_timeline != null:
			return
		_play()
		return
	_elapsed += delta
	_clock += delta
	if _beat == 2 and _taps < KNOCKS.size() and _elapsed >= KNOCKS[_taps]:
		_tap.play()
		_taps += 1
	_view.queue_redraw()


func _play() -> void:
	_playing = true
	_hero = Hero.current_sheet()
	_view.show()
	Dialogic.signal_event.connect(_cue)
	Dialogic.Text.text_started.connect(_line)
	await Conversation.play("space_cinematics", _stage.player, null, "farewell" if _ending else "arrival")
	Dialogic.signal_event.disconnect(_cue)
	Dialogic.Text.text_started.disconnect(_line)
	set_process(false)
	_view.hide()
	if _done and not GameManager.is_changing():
		if _ending:
			GameManager.flags[PENDING] = false
			preload("res://scripts/divine_powers.gd").announce(_stage, "astral")
		else:
			GameManager.flags[ARRIVAL] = true
		GameManager.save_game()
	queue_free()


func _cue(tag: String) -> void:
	if tag == "space_done":
		_done = true
		return
	var index := (ENDING if _ending else OPENING).find(tag)
	if index >= 0:
		_beat = index
		_elapsed = 0.0


func _line(info: Dictionary) -> void:
	if info.character != null and info.character.get_identifier() == "mentor_book":
		_page = _clock


func _paint() -> void:
	# Preserve the campaign's 480 by 160 story area above the dialogue box.
	var size := _view.size
	_view.draw_rect(Rect2(Vector2.ZERO, size), Color("08071a"))
	var zoom := minf(size.x / 480.0, (size.y - 112.0) / 160.0)
	if zoom <= 0:
		return
	_view.draw_set_transform(Vector2((size.x - 480 * zoom) * 0.5, 0), 0, Vector2.ONE * zoom)
	var dawn := 0.0
	if _ending:
		dawn = smoothstep(0.25, 1.65, _elapsed) if _beat == 0 else 1.0
	var frame := Rect2(0, 0, 480, 160)
	_view.draw_texture_rect_region(SKY, frame, Rect2(0, 0, 1536, 510))
	if dawn > 0:
		_view.draw_texture_rect_region(SKY, frame, Rect2(0, 514, 1536, 510), Color(Color.WHITE, dawn))
	for i in 42:
		var p := Vector2(fmod(i * 137.1 + _clock * 4, 470) + 5, 129 - fmod(i * 29.7 + _clock * (4 + i % 5), 120))
		var light := GOLD if _ending else ICE
		_view.draw_rect(Rect2(p.floor(), Vector2.ONE * (1 + i % 2)), Color(light, 0.55 + 0.4 * sin(_clock * 2 + i)))
	if _ending:
		_farewell()
	else:
		_arrival()
	if _clock < 0.4:
		_view.draw_rect(frame, Color(Color.BLACK, 1.0 - _clock / 0.4))


func _sprite(texture: Texture2D, center: Vector2, width: float, opacity := 1.0) -> void:
	var span := texture.get_size() * (width / texture.get_width())
	_view.draw_texture_rect(texture, Rect2((center - span * 0.5).round(), span), false, Color(Color.WHITE, opacity))


func _companions(x: float, walking: bool) -> void:
	var foot := Vector2(roundf(x), 141)
	_view.draw_rect(Rect2(foot - Vector2(18, 2), Vector2(36, 4)), Color("1e103c90"))
	var row := 2 + int(_clock * 10) % 6 if walking else 0
	_view.draw_texture_rect_region(_hero, Rect2(foot - Vector2(64, 108), Vector2(128, 128)), Rect2(64, row * 64, 64, 64))
	var age := _clock - _page
	var pose := Book.flight_pose(_clock)
	if age < 0.48:
		pose = 8 + mini(3, int(age / 0.12))
	elif age < 1.6:
		pose = Book.SPEAK[int(age * 8) % 6]
	var hover := Vector2(x + 46, 76 - 5 * Book.lift(_clock))
	if _beat == 2 and not _ending:
		_knock(hover)
	_sprite(_book[pose], hover, 52)


func _knock(center: Vector2) -> void:
	for time: float in KNOCKS:
		var t := (_elapsed - time) / 0.75
		if t >= 0 and t < 1:
			_view.draw_arc(center, 10 + 40 * t, 0, TAU, 40, Color(GOLD, 1 - t), 2)


func _trail(start: Vector2, finish: Vector2, t: float) -> void:
	for i in 28:
		var u := t - i * 0.012
		if u < 0 or u > 1:
			continue
		var p := start.lerp(finish, u) + Vector2.UP * sin(u * PI) * 36
		_view.draw_circle(p, 3.0 - i * 0.085, Color(GOLD, 1.0 - i / 28.0))
		if i == 0:
			_view.draw_line(p - Vector2.UP * 8, p + Vector2.UP * 8, Color.WHITE, 2)


func _arrival() -> void:
	var walk := minf(1, _clock / 1.25)
	var x := lerpf(80, 158, walk)
	for i in 7:
		var foot := Vector2(190 + i * 12, 136 + (i % 2) * 8)
		var dust := Color(GOLD, 0.58 + sin(4 * _clock - i) * 0.34)
		_view.draw_rect(Rect2(foot, Vector2(3, 4)), dust)
		_view.draw_rect(Rect2(foot + Vector2(4, -1), Vector2(5, 6)), dust)
	var gate := 0.0 if _beat == 0 else 1.0
	if _beat == 1:
		gate = smoothstep(0, 0.65, _elapsed)
	elif _beat >= 2:
		gate = 1.0 - smoothstep(0, 0.5, _elapsed) if _beat == 2 else 0.0
	for side in 2:
		var pos := Vector2(73 + side * 223, 102)
		var cut: Rect2 = Art.CUTS["blue" if side == 0 else "pink"]
		var span := Vector2(65, 81) * (gate + 0.025 * sin(_clock * 5) * gate)
		if gate > 0:
			_view.draw_texture_rect_region(Art.SHEET, Rect2(pos - span * 0.5, span), cut)
	if _beat == 1:
		_trail(Vector2(73, 102), Vector2(296, 102), fmod(_elapsed / 1.7, 1.45))
	if _beat == 3:
		_sprite(_king[int(_clock * 5) % 4], Vector2(293, 85 + 4 * sin(_clock * 3)), 91, 0.77 * smoothstep(0, 0.8, _elapsed))
	_companions(x, walk < 1)


func _farewell() -> void:
	var center := Vector2(311, 86 + 3 * sin(_clock * 3))
	if _beat == 0:
		_sprite(_monster[12 + mini(3, int(_elapsed * 3.5))], center, 141, 1 - smoothstep(0.75, 1.5, _elapsed))
		for i in 24:
			var dir := Vector2.RIGHT.rotated(i * TAU / 24)
			var p := center + dir * (20 + _elapsed * (16 + i % 6 * 4))
			_view.draw_circle(p, 1.8, Color(GOLD, 1.0 - smoothstep(0.4, 1.6, _elapsed)))
	else:
		var opacity := 1.0
		if _beat == 1:
			_trail(Vector2(405, 53), center, _elapsed)
			opacity = smoothstep(0.55, 1.15, _elapsed)
		elif _beat == 2:
			_knock(center)
		else:
			opacity = 1 - smoothstep(0, 0.8, _elapsed)
			var fall := minf(1.0, _elapsed / 1.45)
			_sprite(LAST_PAGE, Vector2(281 + 30 * cos(fall * PI), 85 + 46 * fall * fall), 36, 1 - opacity)
			_trail(center, Vector2(125, 73), _elapsed / 1.8)
		_sprite(_king[int(_clock * 5) % 4], center, 109, opacity)
	_companions(147, false)
