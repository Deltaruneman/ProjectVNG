extends Node3D
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n160-layout-combat-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b1_clear", "story_b2_clear", "story_b2_arrival", "story_b3_arrival"]:
		GameManager.flags[flag] = true
	var stage := preload("res://levels/level_1/basement_2.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	var room := stage.get_node("B2/Room2") as BasementRoom
	room.wave_spawner.mark_completed()
	stage.player.position = Vector3(35, 1, 44)
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	var enemy := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	room.enemies.add_child(enemy)
	enemy.position = Vector3(56, 1, 44)
	await frames(12)
	check(enemy.found_player == stage.player, "real B2 enemy acquires player across authored storage room")
	var initial := enemy.position.distance_to(stage.player.position)
	var best := initial
	var detour := 0.0
	for i in 900:
		await frames()
		best = minf(best, enemy.position.distance_to(stage.player.position))
		detour = maxf(detour, absf(enemy.position.z - 44.0))
		if best < 3.0: break
	check(stage.get_node("B2/Decor").find_children("Shelf*", "Node3D", true, false).is_empty(), "all three B2 rooms omit the removed bench-like shelf islands")
	check(detour < 2.5, "real AI takes the newly opened former bench route without an unnecessary detour")
	check(best < 3.0, "real AI reaches player through the opened former bench area")
	print("PURSUIT_DISTANCE initial=", initial, " best=", best, " detour=", detour)
	stage.camera_rig.snap_to_target()
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n160-b2-cover-pursuit.png")
	var cycle := GameManager.cycle_state()
	cycle.elapsed = 177.0
	cycle.night = true
	GameManager.flags[GameManager.WORLD_CYCLE.KEY] = cycle
	GameManager.world_cycle_changed.emit()
	var old_id := stage.get_instance_id()
	GameManager.respawn()
	for i in 400:
		await frames()
		if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.get_instance_id() != old_id and not GameManager.is_changing(): break
	stage = GameManager.current_stage
	check(is_instance_valid(stage) and stage.scene_file_path == GameManager.NEW_GAME_STAGE, "actual respawn transition reaches the production new-game floor")
	check(stage.get_node("B1/Decor").get_meta("layout_version", 0) == 1 and get_tree().get_nodes_in_group("player").size() == 1, "respawn retains integrated layout and exactly one Player")
	check(GameManager.is_night() and GameManager.cycle_state().elapsed == 177.0, "real respawn preserves the world clock and night phase")
	await frames(35)
	var start := stage.player.position
	Input.action_press("right")
	await frames(12)
	Input.action_release("right")
	check(stage.player.position.distance_to(start) > 0.3, "respawn position is usable on the new layout")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	var highest := stage.player.position.y
	for i in 90:
		await frames()
		highest = maxf(highest, stage.player.position.y)
	check(highest > start.y + 0.5 and stage.player.is_on_floor(), "real jump and landing work after respawn on the new layout")
	var cycle_node := stage.get_node("WorldCycle")
	var hud := stage.player.get_node("Hud") as PlayerHUD
	var original_size: Vector2i = get_viewport().size
	for size in [Vector2i(844, 390), Vector2i(540, 960)]:
		get_viewport().size = size
		await frames(5)
		var bounds := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
		var panel := cycle_node._indicator as Control
		var badge: Rect2 = panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)
		var health: Rect2 = hud._bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, hud._bar.size)
		check(bounds.encloses(badge) and not badge.intersects(health), "illustrated cycle HUD fits without HP overlap " + str(size))
		get_viewport().get_texture().get_image().save_png("user://n160-clock-" + str(size.x) + "x" + str(size.y) + ".png")
	get_viewport().size = original_size
	print("N160_LAYOUT_COMBAT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
