extends Node
## Summit-local finale; it composes existing boss, Player and camera behavior without changing their shared scripts.

const CHRONOS := preload("res://scenes/enemies/chronos/chronos.gd")
const TITLE_FONT := preload("res://ui/ui_fonts.gd")
const CYCLE_SECONDS := 6.4
const FLIGHT_SECONDS := 6.4
const HOLD_BEFORE_ASCENT := 1.15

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
var _sequence_started := false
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
	_camera = _camera_rig.camera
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
	if _sequence_started:
		_update_camera_shot(delta)


func _begin_ending() -> void:
	if _sequence_started or not is_instance_valid(_player):
		return
	_sequence_started = true
	_stage.get_node("Victory").visible = false
	_stage.get_node("EncounterHUD").visible = false
	_player.velocity = Vector3.ZERO
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	_camera_start_position = _camera.global_position
	_camera_start_basis = _camera.global_basis
	_camera_shot_elapsed = 0.0
	await get_tree().create_timer(HOLD_BEFORE_ASCENT).timeout
	_sky_cycle_active = true
	_cycle_elapsed = 0.0
	var flight := create_tween()
	flight.tween_property(_player, "global_position", _player.global_position + Vector3.UP * 8.0, FLIGHT_SECONDS) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await flight.finished
	_sky_cycle_active = false
	await get_tree().create_timer(0.55).timeout
	await _fade_to_night()
	_show_logo()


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
	var target_position := _player.global_position + Vector3(0.0, 1.0, 8.0)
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


func _show_logo() -> void:
	_logo.visible = true
	_logo.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_logo, "modulate:a", 1.0, 1.7).set_trans(Tween.TRANS_SINE)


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
	_darkness = ColorRect.new()
	_darkness.name = "Darkness"
	_darkness.color = Color(0.0, 0.0, 0.0, 0.0)
	_darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_darkness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full_screen.add_child(_darkness)
	_logo = CenterContainer.new()
	_logo.name = "GameLogo"
	_logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo.visible = false
	_logo.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_screen.add_child(_logo)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	stack.custom_minimum_size.x = 620.0
	_logo.add_child(stack)
	_add_logo_line(stack, "T O W E R   O F", 20, Color("d9bb82"))
	_add_logo_line(stack, "ARCANA", 68, Color("fff0c9"))
	_add_logo_line(stack, "D A Y   &   N I G H T", 16, Color("bfabd9"))


func _add_logo_line(parent: VBoxContainer, text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", TITLE_FONT.TITLE)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
