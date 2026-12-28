extends Node

var failures := 0
var checks := 0
var manager: Node
var dialogue: Node

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func ticks(count := 2) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func finish_dialogue() -> void:
	for i in 300:
		if dialogue.current_timeline == null:
			return
		if dialogue.current_state == 3:
			dialogue.Choices.select_choice(1)
		elif dialogue.current_state == 1:
			dialogue.Text.skip_text_reveal()
		elif dialogue.current_state == 0:
			dialogue.handle_next_event()
		await ticks()
	check(false, "dialogue finishes within bound")

func await_flag(flag: String) -> void:
	for i in 600:
		if manager.flags.get(flag, false):
			return
		var current := get_tree().current_scene
		var movie := current.get_node_or_null("ChapterFilm") if current != null else null
		if movie != null:
			movie._skip.pressed.emit()
		elif dialogue.current_timeline != null:
			await finish_dialogue()
		await ticks()
	check(false, "flag reached: " + flag)

func await_stage(path: String) -> Node:
	for i in 1200:
		var stage := get_tree().current_scene
		if stage != null and stage.scene_file_path == path and not manager.is_changing():
			return stage
		await ticks(1)
	check(false, "stage reached " + path)
	return null

func _run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaWaveN87"):
		get_tree().quit(2)
		return
	_watchdog.call_deferred()
	manager = get_tree().root.get_node("GameManager")
	dialogue = get_tree().root.get_node("Dialogic")
	manager.reset()
	get_tree().root.get_node("SaveSystem").delete_save()
	Engine.time_scale = 5.0
	var menu := (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await ticks()
	menu._new_game()
	var b1 := await await_stage(manager.NEW_GAME_STAGE)
	if b1 == null:
		get_tree().quit(1)
		return
	var starting_points := preload("res://scripts/skill_progression.gd").INITIAL_SKILL_POINTS
	check(manager.skill_points == starting_points and manager.player_level == 1, "menu New Game enters B1 with the configured level-one skill budget")
	for frame in 300:
		if manager.flags.get("story_possession", false) or dialogue.current_timeline != null:
			break
		var movie := b1.get_node_or_null("BasementStory/OpeningMovie")
		if movie != null:
			movie.skip.pressed.emit()
			break
		await ticks(1)
	await await_flag("story_possession")
	await await_flag("story_basement_practice")
	var story := b1.get_node("BasementStory")
	check(not story.busy and not b1.player.is_talking, "possession/practice restore player control")
	check(not story._b1_cleared(), "B1 clear dialogue waits for combat rooms")
	check(b1.get_node("B1/Room1").clear_reward == null, "Spawn Room grants no combat reward")
	for name in ["Room2", "Room3"]:
		var room := b1.get_node("B1/" + name)
		room.wave_spawner.mark_completed()
		room._complete(true)
	await await_flag("story_b1_clear")
	check(story._next_route_event().is_empty(), "B1 story beats do not repeat")
	# B2 travel no longer stops for a second directions dialogue.
	manager.flags.erase("story_b2_arrival")
	var exit1 := b1.get_node("B1/ExitToB2")
	exit1._armed = true
	exit1._on_body_entered(b1.player)
	var b2 := await await_stage("res://levels/level_1/basement_2.tscn")
	await ticks(4)
	await await_flag("story_b2_arrival")
	check(dialogue.current_timeline == null and not b2.has_node("ChapterFilm"), "B2 arrival is playable immediately")
	manager.set_checkpoint("res://levels/level_1/basement_2.tscn", "f2_start")
	check(manager.checkpoint_stage == "res://levels/level_1/basement_2.tscn" and manager.checkpoint_id == "f2_start", "split-floor checkpoint preserves B2 destination")
	manager.return_to_main_menu()
	menu = await await_stage("res://ui/main_menu.tscn")
	menu.continue_button.pressed.emit()
	b2 = await await_stage("res://levels/level_1/basement_2.tscn")
	await ticks(4)
	check(not b2.get_node("BasementStory").busy and b2.get_node("BasementStory")._next_route_event().is_empty(), "menu Continue restores B2 without repeating arrival")
	for name in ["Room1", "Room2", "Room3"]:
		var room := b2.get_node("B2/" + name)
		room.wave_spawner.mark_completed()
		room._complete(true)
	# Actual exit must finish outstanding clear dialogue before starting the fade.
	var exit := b2.get_node("B2/ExitToB3")
	exit._armed = true
	exit._on_body_entered(b2.player)
	await await_flag("story_b2_clear")
	var b3 := await await_stage("res://levels/level_1/basement_3.tscn")
	check(manager.flags.get("story_b2_clear", false), "B2 exit completes story before loading B3")
	await await_flag("story_b3_arrival")
	var boss_room := b3.get_node("B3/BossRoom")
	boss_room._on_body_entered(b3.player)
	var boss: Node3D
	for i in 600:
		for actor in boss_room.enemies.get_children():
			if actor.visible:
				boss = actor
		if boss != null:
			break
		await ticks(1)
	check(boss != null, "B3 spawns its actual Dark Fairy")
	if boss != null:
		boss.set_physics_process(false)
		boss.health = 0
		await ticks()
		check(not boss_room.is_cleared, "zero boss HP waits for defeat story/cinematic")
		story = b3.get_node("BasementStory")
		story.play_boss_story(&"intro")
		await await_flag("story_dark_fairy_intro")
		story.play_boss_story(&"defeat")
		await await_flag("story_dark_fairy_defeat")
		boss.defeated.emit()
		await ticks()
		check(boss_room.is_cleared and boss_room.clear_reward.get_child_count() == 1, "boss completion grants one chest after dialogue")
		boss.queue_free()
	await await_flag("story_basement_annex_opened")
	var exit3 := b3.get_node("B3/ExitToGarden")
	exit3._armed = true
	exit3._on_body_entered(b3.player)
	var garden := await await_stage("res://levels/level_1/garden.tscn")
	check(garden != null, "B3 route reaches Garden")
	if garden != null:
		var garden_castle_door := garden.get_node("Transitions/Door_to_castle")
		check(not bool(garden_castle_door.get("coming_soon")), "Garden-to-Castle route is playable")
		var castle := (load("res://levels/level_1/castle.tscn") as PackedScene).instantiate()
		var future_floor_door := castle.get_node("F2/Transitions/Door_to_next")
		check(not bool(future_floor_door.get("coming_soon")), "Castle future-floor door no longer carries the Coming Soon overlay")
		castle.free()
	print("STORY_CHECKS=", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func _watchdog() -> void:
	await get_tree().create_timer(120.0, true, false, true).timeout
	push_error("Story route fixture timed out")
	get_tree().quit(1)
