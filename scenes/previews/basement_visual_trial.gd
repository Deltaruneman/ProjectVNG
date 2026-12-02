extends Node3D
## Run via tools/run_visual_trial.ps1 so this preview cannot touch campaign saves.
const STYLE := preload("res://scenes/previews/basement_visual_style.gd")
var stage: Stage
var style: Node
var _label: Label
var _capture := false
var _checks := 0
var _failures := 0

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		push_error("Visual trial requires its isolated launcher: tools/run_visual_trial.ps1")
		get_tree().quit(2)
		return
	_capture = "--capture" in OS.get_cmdline_user_args()
	_start.call_deferred()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func _start() -> void:
	SaveSystem.save_path = "user://visual-trial-only.json"
	GameManager.reset()
	GameManager.equip_item(GameManager.grant_item("starter_blade"))
	GameManager.equip_item(GameManager.grant_item("healing_potion", 3))
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro"]:
		GameManager.flags[flag] = true
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	stage.tree_exiting.connect(queue_free)
	# Keep normal Stage ownership/current_scene contract for room and HUD helpers.
	get_tree().current_scene = stage
	await _frames(12)
	stage.get_node("BasementStory").set_process(false)
	stage.player.invincible = true # Presentation sandbox, never a balance acceptance run.
	stage.player.global_position = Vector3(64, 2.5, 39)
	stage.player.velocity = Vector3.ZERO
	await _frames(30)
	stage.camera_rig.snap_to_target()
	style = STYLE.new()
	style.name = "VisualTrialStyle"
	add_child(style)
	style.configure(stage)
	var overlay := CanvasLayer.new()
	overlay.layer = 50
	add_child(overlay)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(280, 8)
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", Color("eee0bd"))
	_label.add_theme_color_override("font_shadow_color", Color("100d1b"))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	overlay.add_child(_label)
	_update_label()
	if _capture:
		await _capture_comparison()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6 and is_instance_valid(style):
		style.set_enabled(not style.enabled)
		_update_label()
		get_viewport().set_input_as_handled()

func _update_label() -> void:
	_label.text = ("BẢN THỬ" if style.enabled else "BẢN GỐC") + " · F6 so sánh · Save riêng"

func _check(ok: bool, description: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("PASS " if ok else "FAIL ", description)

func _capture_comparison() -> void:
	var player := stage.player
	for room in [stage.get_node("B1/Room2"), stage.get_node("B1/Room3")]:
		room.wave_spawner.mark_completed()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	# Freeze subjects only for exact matched A/B composition.
	player.set_physics_process(false)
	for state in player.fsm.get_children():
		state.set_physics_process(false)
	player.face_movement(Vector3.RIGHT)
	player.get_node("AnimationPlayer").pause()
	stage.camera_rig.snap_to_target()
	await _frames(12)
	var hud := stage.get_node("Hud") as PlayerHUD
	var floor := stage.get_node("B1/World/Floor") as GridMap
	var original_cells := floor.get_used_cells()
	var original_library: MeshLibrary = style._original_library
	var original_environment: Environment = style._original_environment
	var body := player.get_node("Sprite3D") as Sprite3D
	var original_tint: Color = style._body_tint
	var original_mask := player.collision_mask
	var bar_bounds := hud._skill_bar_frame.get_global_rect()
	style.set_enabled(false)
	_update_label()
	await _frames(4)
	get_viewport().get_texture().get_image().save_png("user://before.png")
	_check(floor.mesh_library == original_library, "original mode restores shared floor resource reference")
	_check(stage.get_node("WorldEnvironment").environment == original_environment, "original environment reference restored")
	style.set_enabled(true)
	_update_label()
	await _frames(8)
	get_viewport().get_texture().get_image().save_png("user://after.png")
	_check(floor.mesh_library != original_library and floor.get_used_cells() == original_cells, "trial duplicates materials while preserving all authored floor cells")
	_check(is_equal_approx(original_environment.ambient_light_energy, 0.3), "source environment is unchanged")
	_check(hud._skill_bar_frame.get_global_rect() == bar_bounds and player.collision_mask == original_mask, "HUD geometry and player collision settings preserved")
	_check(style.shadow.surface_found and style.shadow._plane.visible, "contact shadow finds real authored floor")
	var grounded_alpha: float = style.shadow._material.get_shader_parameter("opacity")
	var grounded_y: float = style.shadow._plane.global_position.y
	var grounded_position := player.position
	player.position.y += 2.0
	await _frames(3)
	_check(style.shadow._material.get_shader_parameter("opacity") < grounded_alpha and absf(style.shadow._plane.global_position.y - grounded_y) < 0.03, "airborne shadow stays on floor and fades with height")
	player.position = Vector3(1000, 20, 1000)
	await _frames(3)
	_check(not style.shadow.surface_found and not style.shadow._plane.visible, "contact shadow hides over missing ground")
	player.position = grounded_position
	await _frames(3)
	Input.action_press("dash")
	await _frames(2)
	_check(hud._skill_slot_styles[PlayerHUD.DASH_SLOT].bg_color.is_equal_approx(Color("51405c")), "pressed HUD state survives trial recoloring")
	Input.action_release("dash")
	player.dash_cooldown_timer = 0.7
	await _frames(2)
	_check(hud._skill_slot_cooldown_overlays[PlayerHUD.DASH_SLOT].visible and hud._skill_slot_cooldown_labels[PlayerHUD.DASH_SLOT].text == "0.7", "real cooldown overlay and timer remain visible")
	player.dash_cooldown_timer = 0.0
	var health_bar := hud._bar as TextureProgressBar
	var health_texture: Texture2D = health_bar.texture_progress
	player.invincible = false
	player.take_damage(1.0)
	player.invincible = true
	await _frames(18)
	_check(health_bar.texture_progress == health_texture and hud._bar.value == player.health, "actual health change updates the trial health bar")
	for i in 3:
		style.set_enabled(false)
		await _frames(2)
		_check(body.modulate == original_tint and floor.mesh_library == original_library and not style.shadow._plane.visible, "repeated A/B restores body, floor and shadow " + str(i))
		style.set_enabled(true)
		await _frames(2)
	var safe_shapes := true
	for id in original_library.get_item_list():
		safe_shapes = safe_shapes and original_library.get_item_shapes(id) == floor.mesh_library.get_item_shapes(id)
	_check(safe_shapes, "trial floor preserves original collision shape resources and transforms")
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	_check(not style.enabled and floor.mesh_library == original_library, "actual F6 event restores original presentation")
	key = InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	_check(style.enabled, "actual F6 event reapplies trial presentation")
	# Viewport ratios use the same native HUD layout and touch-control geometry.
	var original_size: Vector2i = get_viewport().size
	for viewport_size in [Vector2i(844, 390), Vector2i(540, 960)]:
		get_viewport().size = viewport_size
		await _frames(4)
		var viewport_bounds := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
		var all_fit := true
		for control in [hud._bar, hud._skill_bar_frame, hud._quick_panel, hud._menu_shortcuts]:
			var control_rect: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
			all_fit = all_fit and viewport_bounds.encloses(control_rect)
		_check(all_fit, "native HUD bounds remain inside viewport " + str(viewport_size))
		get_viewport().get_texture().get_image().save_png("user://trial-" + str(viewport_size.x) + "x" + str(viewport_size.y) + ".png")
	get_viewport().size = original_size
	await _frames(4)
	# Real rendered movement and jump under the unchanged fixed camera.
	player.set_physics_process(true)
	for state in player.fsm.get_children():
		state.set_physics_process(true)
	var start := player.position
	Input.action_press("right")
	await _frames(12)
	Input.action_release("right")
	_check(player.position.distance_to(start) > 0.3, "real player physics movement remains usable")
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var max_height := player.position.y
	for i in 90:
		await _frames(1)
		max_height = maxf(max_height, player.position.y)
	_check(max_height > start.y + 0.5 and player.is_on_floor(), "real jump lands with presentation active")
	# Initial after.png is the exact matched A/B frame; checks do not overwrite it.
	# Return to the original framing before completing the fixture.
	player.set_physics_process(false)
	for state in player.fsm.get_children():
		state.set_physics_process(false)
	player.position = grounded_position
	player.velocity = Vector3.ZERO
	player.face_movement(Vector3.RIGHT)
	player.get_node("AnimationPlayer").pause()
	stage.camera_rig.snap_to_target()
	_update_label()
	await _frames(6)
	print("VISUAL_TRIAL_RESULT ", _checks - _failures, "/", _checks, " FAILURES=", _failures)
	print("VISUAL_TRIAL_OUTPUT ", OS.get_user_data_dir())
	get_tree().quit(0 if _failures == 0 else 1)
