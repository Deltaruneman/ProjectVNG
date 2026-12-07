extends Node3D
const REWARDS := preload("res://ui/arcana_rewards.gd")
const RUN_SLOTS := "arcana_inscriptions:slots"
var checks := 0
var failed := 0
var stage: Stage
var expected: Array[String] = []
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 5) -> void:
	for i in count: await get_tree().process_frame
	await RenderingServer.frame_post_draw
func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://pixel-" + name + ".png")
func book() -> Node:
	return stage.find_child("SkillTree", true, false)
func rewards() -> Node:
	return stage.get_node("ArcanaRewards")
func wait_book() -> bool:
	var deadline := Time.get_ticks_msec() + 12000
	while book()._transitioning and Time.get_ticks_msec() < deadline: await frames(1)
	return not book()._transitioning
func close_book() -> void:
	book().set_open(false)
	check(await wait_book(), "book closes and completes pause lifecycle")
	await frames()
func quiet() -> void:
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
	stage.player.is_talking = false
	stage.player.invincible = true
	for room in get_tree().get_nodes_in_group("arcana_reward_rooms"):
		if stage.is_ancestor_of(room): room._locked_in = false
	rewards().set_process(false)
func transition(level: String) -> bool:
	var path := "res://levels/level_1/" + level + ".tscn"
	GameManager.change_stage(path)
	var deadline := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == path and not GameManager.is_changing(): break
		await frames(1)
	stage = GameManager.current_stage
	var arrived := is_instance_valid(stage) and stage.scene_file_path == path and not GameManager.is_changing()
	check(arrived, "real GameManager transition reaches " + level)
	if arrived:
		quiet()
		await frames()
		check(rewards().slots == expected, level + " keeps exact active inscriptions and order")
	return arrived
func claim(flags: Array, label: String, replace_index: int = -1) -> void:
	for flag in flags: GameManager.flags[flag] = true
	rewards().scan_rooms()
	check(rewards().pending.size() == 1, label + " queues exactly one floor reward")
	check(book().open_arcana(), label + " real book opens to inscriptions")
	check(await wait_book(), label + " reward animation completes")
	var id := str(rewards().offers[0])
	var card: Button = book()._reward_grid.get_node("ArcanaOffer_" + id)
	card.pressed.emit()
	if replace_index >= 0:
		check(not book()._confirm_button.is_visible_in_tree(), "full slots require explicit replacement destination")
		book()._choose_arcana_line(replace_index)
	else:
		replace_index = expected.size()
	check(book()._confirm_button.is_visible_in_tree() and not book()._confirm_button.disabled, label + " explicit confirm available")
	book()._confirm_button.pressed.emit()
	if replace_index == expected.size(): expected.append(id)
	else: expected[replace_index] = id
	check(rewards().slots == expected and rewards().pending.is_empty(), label + " confirmation writes active slots once")
	var disk := SaveSystem.load_data()
	check(disk.flags.get(RUN_SLOTS, []) == expected, label + " actual serializer persists global slots")
	check(not rewards().inscribe(id, replace_index), label + " repeat reward rejected")
	await capture("inscriptions-" + label)
	await close_book()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://inscription-persistence-fixture.json"
	if OS.get_cmdline_user_args().has("--verify-restart"):
		GameManager.load_game()
		GameManager._booted = true
		stage = preload("res://levels/level_1/basement_3.tscn").instantiate()
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		quiet()
		await frames()
		check(rewards().slots == ["resolve", "reprise", "fury"], "fresh Godot process restores migrated active inscriptions from disk")
		print("INSCRIPTION_RESTART_RESULT ",checks-failed,"/",checks," failed=",failed)
		get_tree().quit(1 if failed else 0)
		return
	GameManager.reset()
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b2_arrival", "story_b3_arrival", "story_garden_first_arrival_seen", "story_castle_arrival", "bsm1_room1", "b2_cleared"]: GameManager.flags[flag] = true
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	quiet()
	await frames(10)
	# Burst must advance while the world is paused and before the book sheet.
	book().set_open(true)
	await get_tree().create_timer(0.10).timeout
	var burst := stage.find_child("BookOpeningBurst", true, false) as Node2D
	check(is_instance_valid(burst) and get_tree().paused, "purple burst exists while book owns pause")
	if is_instance_valid(burst):
		var sprite := burst.get_child(0) as AnimatedSprite2D
		check(sprite.frame > 0 and sprite.is_playing() and sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "pixel burst animates during pause")
	check(not book()._transition.visible and not book()._page_content.visible, "burst appears before book animation and content")
	await capture("book-purple-burst")
	check(await wait_book(), "manual book opens after burst")
	await close_book()
	await frames(12)
	check(stage.find_child("BookOpeningBurst", true, false) == null, "burst cleans itself after opening/closing")
	await claim(["bsm1_room2", "bsm1_room3"], "B1")
	if not await transition("basement_2"): get_tree().quit(2); return
	await claim(["bsm2_room1", "bsm2_room2", "bsm2_room3"], "B2")
	if not await transition("basement_3"): get_tree().quit(2); return
	await claim(["bsm3_boss"], "B3")
	if not await transition("garden"): get_tree().quit(2); return
	check(rewards().slots.size() == 3 and rewards().owns(expected[0]), "all three earned inscriptions stay active in Garden")
	if not await transition("castle"): get_tree().quit(2); return
	await claim(["castle_executioner_defeated"], "Castle-replace", 1)
	GameManager.save_game()
	GameManager.flags[RUN_SLOTS] = []
	GameManager.load_game()
	check(GameManager.flags[RUN_SLOTS] == expected, "actual disk reload restores global inscriptions")
	var old := rewards()
	stage.remove_child(old)
	old.queue_free()
	var restored := REWARDS.new()
	restored.name = "ArcanaRewards"
	stage.add_child(restored)
	restored.set_process(false)
	check(restored.slots == expected, "recreated controller reads disk-restored active slots")
	var respawn_path := GameManager.checkpoint_stage if GameManager.checkpoint_id != "" else GameManager.NEW_GAME_STAGE
	GameManager.respawn()
	var deadline := Time.get_ticks_msec()+60000
	while GameManager.is_changing() and Time.get_ticks_msec()<deadline: await frames(1)
	stage = GameManager.current_stage
	quiet()
	check(stage.scene_file_path == respawn_path and rewards().slots == expected, "actual checkpoint respawn retains active inscriptions")
	rewards().scan_rooms()
	check(rewards().pending.is_empty(), "claimed floor reward does not reappear after respawn")
	stage.queue_free()
	await frames(8)
	GameManager.reset()
	GameManager._booted = true
	# Representative pre-fix save: only old per-scene receipts/slots.
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_1.tscn"] = {"bsm1_room3":"resolve"}
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_1.tscn:slots"] = ["resolve", "resolve", "invalid"]
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_2.tscn"] = {"bsm2_room3":"reprise"}
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_2.tscn:slots"] = ["reprise", "fury", "ember"]
	stage = preload("res://levels/level_1/basement_3.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	quiet()
	await frames()
	check(rewards().slots == ["resolve", "reprise", "fury"], "legacy other-floor slots migrate, deduplicate and respect three-slot cap")
	check(SaveSystem.load_data().flags[RUN_SLOTS] == rewards().slots, "legacy migration is saved to disk")
	stage.player.stamina = 20
	stage.player.rage = 0
	stage.player._active_skill_cooldowns = {"active_fire_1":5.0}
	rewards().on_parry(stage.player)
	check(is_equal_approx(stage.player.stamina,40.0) and is_equal_approx(stage.player.rage,10.0) and is_equal_approx(stage.player._active_skill_cooldowns.active_fire_1,4.0), "migrated cross-floor inscriptions still apply actual parry effects")
	GameManager.flags[RUN_SLOTS] = []
	var legacy := rewards()
	stage.remove_child(legacy)
	legacy.queue_free()
	var empty := REWARDS.new()
	empty.name = "ArcanaRewards"
	stage.add_child(empty)
	empty.set_process(false)
	check(empty.slots.is_empty(), "explicit empty global loadout does not resurrect old floor slots")
	GameManager.reset()
	check(not GameManager.flags.has(RUN_SLOTS), "new-game reset clears inscription ownership")
	print("INSCRIPTION_PERSISTENCE_RESULT ",checks-failed,"/",checks," failed=",failed)
	get_tree().quit(1 if failed else 0)
