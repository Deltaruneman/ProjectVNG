extends Node
## Summit-local finale; it composes existing boss, Player and camera behavior without changing their shared scripts.

const CHRONOS := preload("res://scenes/enemies/chronos/chronos.gd")
const TITLE_FONT := preload("res://ui/ui_fonts.gd")
const CYCLE_SECONDS := 6.4
const FLIGHT_SECONDS := 6.4
const HOLD_BEFORE_ASCENT := 2.3
## Drop a CC0 fanfare (e.g. cynicmusic "Victory Fanfare Short") at one of these paths.
const FANFARE_PATHS := [
	"res://assets/music/victory_fanfare_short.ogg",
	"res://assets/music/victory_fanfare_short.mp3",
	"res://assets/music/victory_fanfare_short.wav",
]
const RAY_COUNT := 14
## Camera sits this far in front of the player, so the sprite reads as a small figure in the sky.
const SHOT_OFFSET := Vector3(0.0, 2.4, 15.0)
const THANKS_TEXT := "Thanks for playing"
const CREDIT_TEXT := "Game by Team 7, UIT X VNG"
const DEATH_PAN_SECONDS := 0.6
const THANKS_FADE_IN := 1.8
const THANKS_HOLD := 3.4
const THANKS_FADE_OUT := 1.4
const LOGO_FADE_IN := 1.7
const LOGO_HOLD := 1.4
const LOGO_FADE_OUT := 1.2
const CREDIT_FADE_IN := 1.4
const CREDIT_HOLD := 1.2
const BUTTON_FADE_IN := 0.9
const GOLD := Color("d9bb82")
const CREAM := Color("fff0c9")

const DAY_TOP := Color("3f75b3")
const DAY_HORIZON := Color("e7bca0")
const DAY_GROUND_HORIZON := Color("b5abc5")
const DAY_GROUND_BOTTOM := Color("42426e")
const NIGHT_TOP := Color("080c25")
const NIGHT_HORIZON := Color("29213f")
const NIGHT_GROUND_HORIZON := Color("161526")
const NIGHT_GROUND_BOTTOM := Color("050610")

var _stage: Node3D
var _player: CharacterBody3D
var _camera_rig: CameraRig
var _camera: Camera3D
var _sky: ProceduralSkyMaterial
var _environment: Environment
var _sun: DirectionalLight3D
var _darkness: ColorRect
var _logo: Control
var _thanks: Control
var _thanks_label: Label
var _credit: Control
var _exit_button: Button
var _fx_root: Control
var _sequence_started := false
var _shot_active := false
var _sky_cycle_active := false
var _cycle_elapsed := 0.0
var _camera_shot_elapsed := 0.0
var _camera_start_position := Vector3.ZERO
var _camera_start_basis := Basis.IDENTITY


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent() as Node3D
	_player = _stage.get_node("Player") as CharacterBody3D
	_camera_rig = _stage.get_node("CameraRig") as CameraRig
	_sun = _stage.get_node("Sun") as DirectionalLight3D
	var world := _stage.get_node("WorldEnvironment") as WorldEnvironment
	# Keep the ending's palette local to this stage instance.
	world.environment = world.environment.duplicate(true) as Environment
	_environment = world.environment
	_sky = _environment.sky.sky_material as ProceduralSkyMaterial
	var boss := _stage.get_node_or_null("Arena/Chronos") as CHRONOS
	if boss != null:
		boss.defeated.connect(_begin_ending, Object.CONNECT_DEFERRED)
	_build_overlay()


func _process(delta: float) -> void:
	if _sky_cycle_active:
		_cycle_elapsed += delta
		_update_sky_cycle()
	if _shot_active:
		_update_camera_shot(delta)


func _begin_ending() -> void:
	if _sequence_started or not is_instance_valid(_player):
		return
	_sequence_started = true
	# CameraRig sits after this node in the scene, so its camera only exists once the fight is over.
	_camera = _camera_rig.camera
	_stage.get_node("Victory").visible = false
	_stage.get_node("EncounterHUD").visible = false
	_player.velocity = Vector3.ZERO
	# Lock controls but keep the player processing, so the idle animation keeps playing.
	if _player.has_method("start_talk"):
		_player.call("start_talk")
	if _player.has_method("suppress_blade"):
		_player.call("suppress_blade", true)
	_camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	# Let Chronos' death play out before any victory effect starts.
	await _watch_boss_death()
	if not is_inside_tree():
		return
	_face_camera()
	_camera_start_position = _camera.global_position
	_camera_start_basis = _camera.global_basis
	_camera_shot_elapsed = 0.0
	_shot_active = true
	_play_victory_burst()
	await get_tree().create_timer(HOLD_BEFORE_ASCENT).timeout
	_sky_cycle_active = true
	_cycle_elapsed = 0.0
	var flight := create_tween()
	flight.tween_property(_player, "global_position", _player.global_position + Vector3.UP * 8.0, FLIGHT_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await flight.finished
	_sky_cycle_active = false
	await get_tree().create_timer(0.55).timeout
	# This finale already owns the player lock through the credits.
	Dialogic.start("res://dialog/timelines/chronos_ending.dtl")
	await Dialogic.timeline_ended
	if not is_inside_tree():
		return
	GameManager.flags["story_chronos_ending"] = true
	GameManager.save_game()
	await _fade_to_night()
	GameManager.change_stage("res://levels/level_1/garden.tscn", "garden_start")


# Retain the credits sequence for a future finale, separate from this chapter.
func _play_credits() -> void:
	await _show_thanks()
	await _show_logo()
	await get_tree().create_timer(LOGO_HOLD).timeout
	await _show_credit()
	await get_tree().create_timer(CREDIT_HOLD).timeout
	await _show_exit_button()


## Slides the gameplay shot onto Chronos (it may be off-centre) and waits for the death effect.
func _watch_boss_death() -> void:
	var boss := _stage.get_node_or_null("Arena/Chronos") as CHRONOS
	if boss == null:
		return
	var offset := boss.global_position - _player.global_position
	offset.y = 0.0
	# The rig already leans up to 3 m towards the arena centre during the fight.
	var pan := offset - offset.limit_length(3.0)
	create_tween().tween_property(_camera, "global_position", _camera.global_position + pan, DEATH_PAN_SECONDS) \
		.set_trans(Tween.TRANS_SINE)
	await boss.death_finished


## Chronos' clock breaks: white flash, rotating light rays and (if present) a fanfare.
func _play_victory_burst() -> void:
	_play_fanfare()
	var size := _fx_root.get_viewport_rect().size
	var rays := Node2D.new()
	rays.position = size * 0.5
	rays.modulate.a = 0.0
	_fx_root.add_child(rays)
	var length := size.length()
	var half_width := PI / float(RAY_COUNT) * 0.35
	for i in RAY_COUNT:
		var angle := TAU * float(i) / float(RAY_COUNT)
		var wedge := Polygon2D.new()
		wedge.polygon = PackedVector2Array([
			Vector2.ZERO,
			Vector2.from_angle(angle - half_width) * length,
			Vector2.from_angle(angle + half_width) * length,
		])
		wedge.color = Color("ffe9b0") if i % 2 == 0 else Color("fff6dc")
		rays.add_child(wedge)
	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.97, 0.86, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_root.add_child(flash)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "color:a", 0.9, 0.12)
	flash_tween.tween_property(flash, "color:a", 0.0, 0.7)
	flash_tween.tween_callback(flash.queue_free)
	var ray_tween := create_tween()
	ray_tween.tween_property(rays, "modulate:a", 0.5, 0.35).set_delay(0.1)
	ray_tween.tween_interval(HOLD_BEFORE_ASCENT - 1.2)
	ray_tween.tween_property(rays, "modulate:a", 0.0, 0.9)
	ray_tween.tween_callback(rays.queue_free)
	create_tween().tween_property(rays, "rotation", 0.9, HOLD_BEFORE_ASCENT + 0.5)


func _play_fanfare() -> void:
	for path in FANFARE_PATHS:
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			player.stream = load(path)
			player.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(player)
			player.play()
			player.finished.connect(player.queue_free)
			return


func _update_sky_cycle() -> void:
	var phase := _cycle_elapsed / CYCLE_SECONDS * TAU * 3.0
	var daylight := smoothstep(0.0, 1.0, (sin(phase) + 1.0) * 0.5)
	_sky.sky_top_color = NIGHT_TOP.lerp(DAY_TOP, daylight)
	_sky.sky_horizon_color = NIGHT_HORIZON.lerp(DAY_HORIZON, daylight)
	_sky.ground_horizon_color = NIGHT_GROUND_HORIZON.lerp(DAY_GROUND_HORIZON, daylight)
	_sky.ground_bottom_color = NIGHT_GROUND_BOTTOM.lerp(DAY_GROUND_BOTTOM, daylight)
	_environment.ambient_light_color = Color("34304d").lerp(Color("c4b4a4"), daylight)
	_environment.ambient_light_energy = lerpf(0.12, 0.82, daylight)
	_sun.light_energy = lerpf(0.025, 0.9, daylight)
	_sun.rotation_degrees.y = -35.0 + _cycle_elapsed * 170.0


func _update_camera_shot(delta: float) -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_camera):
		return
	_camera_shot_elapsed += delta
	var target_position := _player.global_position + SHOT_OFFSET
	var look_target := _player.global_position + Vector3.UP * 2.0
	var shot_basis := Basis.looking_at(look_target - target_position, Vector3.UP)
	var blend := smoothstep(0.0, 1.0, clampf(_camera_shot_elapsed / 1.8, 0.0, 1.0))
	_camera.global_position = _camera_start_position.lerp(target_position, blend)
	_camera.global_basis = _camera_start_basis.slerp(shot_basis, blend)
	if blend >= 1.0:
		_camera_start_position = target_position
		_camera_start_basis = shot_basis


func _fade_to_night() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_darkness, "color", Color.BLACK, 2.4)
	tween.tween_property(_sky, "sky_top_color", NIGHT_TOP, 2.4)
	tween.tween_property(_sky, "sky_horizon_color", NIGHT_HORIZON, 2.4)
	tween.tween_property(_sky, "ground_horizon_color", NIGHT_GROUND_HORIZON, 2.4)
	tween.tween_property(_sky, "ground_bottom_color", NIGHT_GROUND_BOTTOM, 2.4)
	tween.tween_property(_environment, "ambient_light_energy", 0.0, 2.4)
	tween.tween_property(_sun, "light_energy", 0.0, 2.4)
	await tween.finished


## The camera looks at the player from the south, so "down" is the front-facing pose.
func _face_camera() -> void:
	if _player.has_method("face_movement"):
		_player.call("face_movement", Vector3.BACK)
	if _player.has_method("_check_changed_direction"):
		_player.call("_check_changed_direction")


func _show_thanks() -> void:
	_thanks.visible = true
	_thanks.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_thanks, "modulate:a", 1.0, THANKS_FADE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(THANKS_HOLD)
	tween.tween_property(_thanks, "modulate:a", 0.0, THANKS_FADE_OUT).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_thanks.visible = false


func _show_logo() -> void:
	_logo.visible = true
	_logo.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_logo, "modulate:a", 1.0, LOGO_FADE_IN).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _show_credit() -> void:
	var fade_out := create_tween()
	fade_out.tween_property(_logo, "modulate:a", 0.0, LOGO_FADE_OUT).set_trans(Tween.TRANS_SINE)
	await fade_out.finished
	_logo.visible = false
	_credit.visible = true
	var fade_in := create_tween()
	fade_in.tween_property(_credit, "modulate:a", 1.0, CREDIT_FADE_IN).set_trans(Tween.TRANS_SINE)
	await fade_in.finished


func _show_exit_button() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_exit_button.visible = true
	_exit_button.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_exit_button, "modulate:a", 1.0, BUTTON_FADE_IN).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_exit_button.grab_focus()


func _on_exit_pressed() -> void:
	_exit_button.disabled = true
	GameManager.return_to_main_menu()


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FinaleOverlay"
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var full_screen := Control.new()
	full_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(full_screen)
	_fx_root = Control.new()
	_fx_root.name = "VictoryFx"
	_fx_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(_fx_root)
	_darkness = ColorRect.new()
	_darkness.name = "Darkness"
	_darkness.color = Color(0.0, 0.0, 0.0, 0.0)
	_darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_darkness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_screen.add_child(_darkness)
	var thanks := VBoxContainer.new()
	thanks.name = "ThanksForPlaying"
	thanks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thanks.alignment = BoxContainer.ALIGNMENT_CENTER
	thanks.add_theme_constant_override("separation", 26)
	thanks.visible = false
	thanks.modulate = Color(1.0, 1.0, 1.0, 0.0)
	thanks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(thanks)
	_thanks = thanks
	_add_rule(thanks, 360.0)
	_thanks_label = _add_logo_line(thanks, THANKS_TEXT, 46, CREAM)
	_add_rule(thanks, 360.0)
	var stack := VBoxContainer.new()
	stack.name = "GameLogo"
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	stack.visible = false
	stack.modulate = Color(1.0, 1.0, 1.0, 0.0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(stack)
	_logo = stack
	_add_logo_line(stack, "T O W E R   O F", 20, Color("d9bb82"))
	_add_logo_line(stack, "ARCANA", 68, Color("fff0c9"))
	_add_logo_line(stack, "D A Y   &   N I G H T", 16, Color("bfabd9"))
	var credit := VBoxContainer.new()
	credit.name = "TeamCredit"
	credit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	credit.alignment = BoxContainer.ALIGNMENT_CENTER
	credit.visible = false
	credit.modulate = Color(1.0, 1.0, 1.0, 0.0)
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(credit)
	_credit = credit
	_add_logo_line(credit, CREDIT_TEXT, 26, CREAM)
	_build_exit_button(full_screen)


func _add_rule(parent: VBoxContainer, width: float) -> void:
	var rule := ColorRect.new()
	rule.color = Color(GOLD, 0.8)
	rule.custom_minimum_size = Vector2(width, 2.0)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)


func _build_exit_button(parent: Control) -> void:
	_exit_button = Button.new()
	_exit_button.name = "ExitButton"
	_exit_button.text = "THOÁT"
	_exit_button.visible = false
	_exit_button.focus_mode = Control.FOCUS_ALL
	# The game canvas is small and scaled up, so sizes here are in canvas units, not screen pixels.
	_exit_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_exit_button.offset_left = -42.0
	_exit_button.offset_right = 42.0
	_exit_button.offset_top = -40.0
	_exit_button.offset_bottom = -14.0
	_exit_button.add_theme_font_override("font", TITLE_FONT.TITLE)
	_exit_button.add_theme_font_size_override("font_size", 14)
	_exit_button.add_theme_color_override("font_color", CREAM)
	_exit_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_exit_button.add_theme_color_override("font_focus_color", Color.WHITE)
	_exit_button.add_theme_color_override("font_pressed_color", GOLD)
	_exit_button.add_theme_stylebox_override("normal", _button_style(Color(0.04, 0.03, 0.08, 0.72), Color(GOLD, 0.75)))
	_exit_button.add_theme_stylebox_override("hover", _button_style(Color(0.16, 0.11, 0.2, 0.9), GOLD))
	_exit_button.add_theme_stylebox_override("focus", _button_style(Color(0.16, 0.11, 0.2, 0.9), Color("fff0c9")))
	_exit_button.add_theme_stylebox_override("pressed", _button_style(Color(0.24, 0.17, 0.12, 0.95), GOLD))
	_exit_button.pressed.connect(_on_exit_pressed)
	parent.add_child(_exit_button)


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style


func _add_logo_line(parent: VBoxContainer, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_FILL
	label.add_theme_font_override("font", TITLE_FONT.TITLE)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label
