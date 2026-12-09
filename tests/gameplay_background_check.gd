extends Node3D
var checks := 0
var failed := 0
var stage: Stage
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 8) -> void:
	for i in count:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://gameplay-backdrop-fixture.json"
	for level: String in ["basement_1", "basement_2", "basement_3", "garden", "castle", "castle_b2", "castle_summit"]:
		GameManager.reset()
		GameManager._booted = true
		for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b2_arrival", "story_b3_arrival", "story_garden_first_arrival_seen", "story_castle_arrival", "story_castle2_arrival"]:
			GameManager.flags[flag] = true
		stage = load("res://levels/level_1/" + level + ".tscn").instantiate() as Stage
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		await frames(12)
		for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
		if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
		await frames()
		check(stage.has_node("GameplayBackdrop"), level + " installs shared gameplay paint")
		var backdrop: CanvasLayer = stage.get_node("GameplayBackdrop")
		var environment: Environment = stage.get_node("WorldEnvironment").environment
		var cycle = stage.get_node("WorldCycle")
		check(environment.background_mode == Environment.BG_CANVAS and environment.background_canvas_max_layer == -100 and backdrop.layer == -100, level + " canvas is composited behind 3D and HUD")
		check(environment == cycle._environment and environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR, level + " day/night keeps the same private environment")
		var surface: ColorRect = backdrop._root.get_node("ArcanaMenuBackdrop")
		check(surface.mouse_filter == Control.MOUSE_FILTER_IGNORE and surface.material.shader.resource_path.ends_with("balatro_background.gdshader"), level + " shared Balatro shader ignores input")
		# Frame the authored edge without moving the character or altering map geometry.
		var camera := stage.camera_rig.camera
		stage.camera_rig.set_process(false)
		stage.camera_rig.set_physics_process(false)
		camera.global_position += camera.global_basis.x * 6.0
		await frames(10)
		var image := get_viewport().get_texture().get_image()
		image.save_png("user://pixel-gameplay-" + level + ".png")
		# A background-only render makes the compositor order observable.
		var original_mask := camera.cull_mask
		camera.cull_mask = 0
		await frames()
		var paint := get_viewport().get_texture().get_image()
		var colorful := 0
		for point in [Vector2i(30,160), Vector2i(640,160), Vector2i(1100,200), Vector2i(60,500)]:
			var pixel := paint.get_pixelv(point)
			if maxf(pixel.r, maxf(pixel.g,pixel.b)) > 0.045 and absf(pixel.r-pixel.b)+absf(pixel.g-pixel.b)>0.02: colorful += 1
		check(colorful >= 2, level + " native background renders colored paint instead of black")
		if level == "basement_1": paint.save_png("user://pixel-gameplay-paint-only.png")
		camera.cull_mask = original_mask
		stage.camera_rig.set_process(true)
		stage.camera_rig.set_physics_process(true)
		# Restore normal input processing; rightward movement must still reach Player.
		if not get_tree().paused and stage.player.health > 0 and not stage.player.is_talking:
			var origin := stage.player.global_position
			Input.action_press("right")
			for i in 12: await get_tree().physics_frame
			Input.action_release("right")
			check(stage.player.global_position.distance_to(origin) > 0.02, level + " background does not consume movement")
		get_tree().paused = false
		stage.queue_free()
		await frames(8)
	get_window().size = Vector2i(1280,720)
	print("GAMEPLAY_BACKGROUND_RESULT ", checks - failed, "/", checks, " failed=", failed)
	get_tree().quit(1 if failed else 0)
