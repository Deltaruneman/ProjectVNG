extends Node3D
var checks := 0
var failures := 0
var stage: Stage
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func time_at(value: float) -> void:
	var data := GameManager.cycle_state()
	data.elapsed = value
	data.night = value >= 150.0
	GameManager.flags[GameManager.WORLD_CYCLE.KEY] = data
	GameManager.world_cycle_changed.emit()
func capture(name: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n168-" + name + ".png")
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-N168-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://n168-indicator-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "bsm1_room2", "bsm1_room3"]: GameManager.flags[flag] = true
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	stage.player.invincible = true
	stage.player.global_position = Vector3(66, 1, 44)
	stage.camera_rig.snap_to_target()
	await frames(10)
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	var cycle = stage.get_node("WorldCycle")
	cycle.set_process(false)
	var icon := cycle._indicator as TextureRect
	check(stage.has_node("WorldCycle/ClockHUD/DayNightIndicator") and not stage.has_node("WorldCycle/ClockHUD/DayNightBadge"), "illustrated indicator replaces the old day/night board")
	check(cycle._canvas.find_children("*", "PanelContainer", true, false).is_empty() and cycle._canvas.find_children("*", "Label", true, false).is_empty(), "no persistent rectangular announcement or text label remains")
	check(cycle.MORPH_FRAMES.size() == 8, "eight separately generated keyframes are bound")
	var audits: Array[Dictionary] = []
	for i in cycle.MORPH_FRAMES.size():
		var texture := cycle.MORPH_FRAMES[i] as Texture2D
		var raw := Image.load_from_file(ProjectSettings.globalize_path(texture.resource_path))
		var used := raw.get_used_rect()
		audits.append({"path": texture.resource_path, "raw_size": str(raw.get_size()), "alpha_mode": raw.detect_alpha(), "used_rect": str(used), "import_size": str(texture.get_size())})
		check(texture.get_width() <= 128 and texture.get_height() <= 128, "frame%d uses lightweight128px import" % i)
		check(raw.detect_alpha() != Image.ALPHA_NONE and not raw.is_invisible(), "frame%d is a visible true-alpha standalone PNG" % i)
		cycle._set_morph(float(i) / 7.0)
		check(icon.texture == texture, "frame%d is individually reachable by the animation" % i)
		await capture("frame-%02d" % i)
	var audit_file := FileAccess.open("user://n168-alpha-audit.json", FileAccess.WRITE)
	audit_file.store_string(JSON.stringify(audits, "  "))
	audit_file.close()
	cycle._set_morph(0.5)
	check(icon.texture == cycle.MORPH_FRAMES[3] and cycle._morph_material.get_shader_parameter("next_frame") == cycle.MORPH_FRAMES[4] and is_equal_approx(float(cycle._morph_material.get_shader_parameter("blend_factor")), 0.5), "adjacent keyframes use shader interpolation including transparent edges")
	await capture("half-blend")
	cycle._set_morph(0.0)
	time_at(150.0)
	check(is_zero_approx(cycle._morph) and is_equal_approx(cycle._morph_target, 1.0), "night phase starts from current sun without snapping")
	cycle._process(3.0)
	check(is_equal_approx(cycle._morph, 0.5), "six-second night transition reaches middle after three active seconds")
	time_at(0.0)
	check(is_equal_approx(cycle._morph, 0.5) and is_zero_approx(cycle._morph_target), "phase reversal preserves current blend")
	cycle._process(3.0)
	check(is_equal_approx(cycle._morph, 0.25), "reverse path smoothly returns toward sun")
	cycle._process(3.0)
	check(is_zero_approx(cycle._morph), "reverse transition settles at sun endpoint")
	time_at(149.95)
	GameManager.set_process(true)
	cycle.set_process(true)
	var seen: Dictionary = {}
	for i in 1000:
		await frames(1)
		seen[icon.texture.resource_path] = true
		if GameManager.is_night() and cycle._morph >= 1.0: break
	check(GameManager.is_night() and is_equal_approx(cycle._morph, 1.0), "real active frames cross150second boundary and finish sun-to-moon transition")
	check(seen.size() == 8, "real transition visits all eight generated frames")
	check(icon.tooltip_text.contains("ĐÊM") and icon.tooltip_text.contains("150 giây"), "phase/countdown and five-minute timing remain available on hover")
	await capture("live-night")
	time_at(0.0)
	stage.player.start_talk()
	var old_morph: float = cycle._morph
	var old_clock := float(GameManager.cycle_state().elapsed)
	await frames(10)
	check(is_equal_approx(cycle._morph, old_morph) and is_equal_approx(float(GameManager.cycle_state().elapsed), old_clock), "real conversation guard freezes morph and clock together")
	stage.player.finish_talk()
	await frames(10)
	check(cycle._morph < old_morph and float(GameManager.cycle_state().elapsed) > old_clock, "closing conversation resumes morph and clock")
	check(InventoryMenu.open_menu(), "actual inventory opens during reverse transition")
	await frames(3)
	old_morph = cycle._morph
	old_clock = float(GameManager.cycle_state().elapsed)
	await frames(10)
	check(is_equal_approx(cycle._morph, old_morph) and is_equal_approx(float(GameManager.cycle_state().elapsed), old_clock), "actual inventory freezes both transition and cycle")
	InventoryMenu.close_menu()
	for i in 80:
		await frames(1)
		if not InventoryMenu.is_open: break
	get_tree().paused = true
	old_morph = cycle._morph
	await frames(8)
	check(is_equal_approx(cycle._morph, old_morph), "tree pause freezes transition")
	get_tree().paused = false
	GameManager.set_process(false)
	cycle.set_process(false)
	var hud := stage.player.get_node("Hud") as PlayerHUD
	hud._skill_tree_is_open = true
	cycle._process(0.0)
	check(not icon.visible, "indicator hides with skill tree")
	hud._skill_tree_is_open = false
	cycle._process(0.0)
	check(icon.visible, "indicator returns after skill tree closes")
	var original: Vector2i = get_viewport().size
	for size in [Vector2i(1920, 1080), Vector2i(844, 390), Vector2i(540, 960)]:
		get_viewport().size = size
		await frames(5)
		cycle._layout_hud()
		var rect: Rect2 = icon.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, icon.size)
		var health: Rect2 = hud._bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, hud._bar.size)
		check(get_viewport().get_visible_rect().encloses(rect) and not rect.intersects(health), "illustrated indicator fits viewport without covering HP " + str(size))
		for guide in get_tree().get_nodes_in_group("control_guide"):
			var help: Control = guide._reopen
			var help_rect: Rect2 = help.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, help.size)
			check(not rect.intersects(help_rect), "indicator avoids help/reopen input " + str(size))
		cycle._set_morph(0.5)
		await capture("layout-%dx%d" % [size.x, size.y])
	get_viewport().size = original
	print("N168_INDICATOR_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
