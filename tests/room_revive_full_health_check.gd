extends Node3D

var checks := 0
var failures := 0
var stage: Stage

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("REVIVE ", "PASS " if ok else "FAIL ", label)

func frames(count: int = 5) -> void:
	for i in count: await get_tree().process_frame

func wait_stage(previous: Stage) -> bool:
	var deadline := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(GameManager.current_stage) and GameManager.current_stage != previous and not GameManager.is_changing():
			stage = GameManager.current_stage
			return true
		await frames()
	return false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()
	get_tree().create_timer(90.0, true).timeout.connect(func(): get_tree().quit(2))

func run() -> void:
	SaveSystem.save_path = "user://room-revive-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.skill_allocations["char_health"] = 2
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro"]:
		GameManager.flags[flag] = true
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(10)
	var room := stage.get_node("B1/Room2") as BasementRoom
	var trigger := room.get_node("Trigger") as Area3D
	check(GameManager.checkpoint_id == "f1_start", "authored checkpoint active")
	check(room.entered.get_connections().size() > 0, "room entry connected")
	stage.player.invincible = true
	stage.player.health = 0.5
	GameManager.gold = 123
	stage.player.global_position = trigger.global_position
	stage.player.velocity = Vector3.ZERO
	await frames(10)
	var disk := SaveSystem.load_data()
	check(room._locked_in, "actual Area3D entry locks encounter")
	check(disk.get("checkpoint_progress", {}).get("source", "") == "room_entry", "room entry immediately saved")
	check(int(disk.get("checkpoint_progress", {}).get("gold", -1)) == 123, "room snapshot records character Gold")
	check(is_equal_approx(float(disk.get("checkpoint_progress", {}).get("health", -1.0)), 0.5), "room snapshot records health")
	GameManager.gold = 7
	if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
	stage.player.is_talking = false
	get_tree().paused = false
	print("REVIVE_STATE before_die=", stage.player.fsm.current_state.name, " physics=", stage.player.is_physics_processing())
	stage.player.die()
	print("REVIVE_STATE next=", stage.player.fsm._next_state.name)
	await get_tree().create_timer(2.5, true).timeout
	await frames(2)
	print("REVIVE_STATE after=", stage.player.fsm.current_state.name, " paused=", get_tree().paused)
	var menu := stage.get_node_or_null("ReviveMenu")
	check(menu != null, "death animation opens revival menu")
	if menu != null: print("REVIVE_LAYOUT size=", menu._card.size, " minimum=", menu._card.get_combined_minimum_size(), " scale=", menu._card.scale, " position=", menu._card.position)
	check(get_tree().paused, "revival menu pauses combat")
	check(int(SaveSystem.load_data().get("gold", -1)) == 123, "death rolls disk character data back to room entry")
	if menu != null:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://room-revive-menu.png")
		menu._revive.pressed.emit()
	var previous := stage
	if await wait_stage(previous):
		check(GameManager.gold == 123, "revival restores room-entry Gold")
		check(stage.player.health == stage.player.max_health and stage.player.max_health == 7, "revival fills restored upgraded max HP despite half-HP room snapshot")
		var checkpoint_spawn: Marker3D
		for point in get_tree().get_nodes_in_group("spawn_points"):
			if stage.is_ancestor_of(point) and str(point.get("id")) == GameManager.checkpoint_id:
				checkpoint_spawn = point.get_node_or_null("Spawn") as Marker3D
				break
		check(checkpoint_spawn != null and stage.player.global_position.distance_to(checkpoint_spawn.global_position) < 1.0, "revival uses authored checkpoint Spawn")
		if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
		stage.player.is_talking = false
		get_tree().paused = false
		stage.player.die()
		await get_tree().create_timer(2.5, true).timeout
		await frames(2)
		menu = stage.get_node_or_null("ReviveMenu")
		check(menu != null, "second death opens menu")
		if menu != null: menu._menu.pressed.emit()
		var deadline := Time.get_ticks_msec() + 30000
		while Time.get_ticks_msec() < deadline and (get_tree().current_scene == null or get_tree().current_scene.scene_file_path != GameManager.MAIN_MENU or GameManager.is_changing()):
			await frames()
		check(get_tree().current_scene != null and get_tree().current_scene.scene_file_path == GameManager.MAIN_MENU, "main-menu button reaches title")
		check(not get_tree().paused, "main menu releases death pause")
		GameManager.continue_game()
		if await wait_stage(null):
			check(GameManager.gold == 123, "Continue keeps room-entry Gold")
			check(is_equal_approx(stage.player.health, 0.5), "Continue keeps room-entry health")
			GameManager._checkpoint_progress.erase("health")
			GameManager.save_game()
			GameManager.load_game()
			var old_stage := stage
			GameManager.respawn()
			if await wait_stage(old_stage):
				check(stage.player.health == stage.player.max_health, "old snapshot without health restores full HP")
				check(GameManager.checkpoint_id == "f1_start", "old snapshot keeps authored checkpoint")
			else: check(false, "old snapshot reloads stage")
		else: check(false, "Continue loads checkpoint")
	else:
		check(false, "revival loads stage")
	print("REVIVE_RESULT ", checks - failures, "/", checks, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)
