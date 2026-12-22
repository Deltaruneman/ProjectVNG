extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var lesson: Node
var player: Node

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	root.get_node("SaveSystem").save_path = "user://n197-practice.json"
	manager.reset()
	manager.skill_points = manager.PROGRESSION.INITIAL_SKILL_POINTS
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	await boot()
	var settings := root.get_node("GameSettings")
	var reserved := InputEventKey.new()
	reserved.physical_keycode = KEY_F9
	reserved.pressed = true
	check(not settings.bind_event("attack", 1, reserved).is_empty(), "F9 cannot be rebound to an attack")
	var original_stage: Node = manager.current_stage
	var original_gold: int = manager.gold
	manager.gold += 77
	manager.save_game()
	var save := root.get_node("SaveSystem")
	var before: Dictionary = save.load_data()
	await key(KEY_F9)
	check(not manager.is_changing() and manager.current_stage == original_stage and manager.gold == original_gold + 77 and save.load_data() == before, "F9 leaves the running stage and private save intact")
	paused = true
	await key(KEY_F9)
	check(not manager.is_changing() and paused and save.load_data() == before, "F9 cannot restart while paused")
	paused = false
	manager.gold = original_gold
	manager.save_game()
	await ticks(3)
	check(lesson.step == 0 and lesson._hud.visible, "fresh run shows unavoidable current practice objective")
	check(get_first_node_in_group("control_guide") == null and not player.get_node("Hud").has_node("GuideLayer"), "superseded guide/card/question button are absent while new practice guide remains")
	check(not lesson._gate.is_open and not lesson._spawner._started, "no early wave and practice exit locked")
	check(not stage.get_node("RouteGuide")._objective.visible and not stage.get_node("RouteGuide")._arrow.visible, "main route cannot contradict the practice objective")
	await probe(lesson._gate, true, "before practice")
	for size in [Vector2i(1280,720),Vector2i(720,720),Vector2i(720,1280),Vector2i(1280,720)]:
		root.size = size
		await ticks(8)
		var hud = lesson._hud
		check(Rect2(Vector2.ZERO,hud._root.size).encloses(hud._card.get_rect()), "practice HUD inside viewport " + str(size))
		await capture("practice-start-%dx%d" % [size.x,size.y])
	await key(KEY_SPACE)
	await press_f()
	await key(KEY_J)
	await ticks(60)
	check(lesson.step == 0 and not lesson._spawner._started, "out-of-order input and empty attack cannot skip steps or spawn enemies")
	# The nearby NPC can answer the out-of-order F input. Finish the dialogue
	# before measuring travel, because Dialogic owns movement while speaking.
	for i in 12:
		if root.get_node("Dialogic").current_timeline == null:
			break
		await key(KEY_SPACE)
		await ticks(10)
	check(lesson._playable(), "dialogue returned movement control")
	Input.action_press("right")
	for i in 180:
		await ticks(1)
		if lesson.step == 2: break
	Input.action_release("right")
	await ticks(4)
	check(lesson.step == 2 and lesson._walked >= 2, "movement advances directly to melee without obsolete jump lesson")
	await key(KEY_SPACE)
	await ticks(8)
	check(lesson.step == 2 and player.is_on_floor(), "retired jump input cannot block or advance tutorial")
	Input.action_press("right")
	for i in 150:
		await ticks(1)
		if player.position.x >= 19.5: break
	Input.action_release("right")
	await idle()
	print("PRACTICE_MELEE_APPROACH pos=",player.global_position," dummy=",lesson._dummy.global_position," step=",lesson.step)
	var before_hits: int = lesson._hits
	lesson._dummy.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 1, player)
	await ticks(2)
	check(lesson._hits == before_hits, "non-melee damage cannot complete the melee lesson")
	await key_down(KEY_J, true)
	for i in 360:
		await ticks(1)
		if lesson._advance_pending: break
	await key_down(KEY_J, false)
	await ticks(65)
	check(lesson.step == 3 and lesson._hits == 2, "held J actual two dummy contacts complete step3")
	check(not lesson._spawner._started and not lesson._gate.is_open, "melee alone does not unlock or spawn wave")
	await capture("practice-melee-done")
	await manager.change_stage(PATH,"f1_start",false)
	await boot(false)
	check(lesson.step == 3 and lesson._hits == 2, "partial practice progress survives scene reload")
	await idle()
	Input.action_press("down")
	await key_down(KEY_SHIFT,true)
	for i in 60:
		await ticks(1)
		if lesson.step == 4: break
	await key_down(KEY_SHIFT,false)
	Input.action_release("down")
	check(lesson.step == 4, "native dash and real displacement complete step4")
	await idle()
	await key(KEY_L)
	for i in 60:
		await ticks(1)
		if lesson.step == 5: break
	check(lesson.step == 5, "native parry stance completes step5")
	await idle()
	await key(KEY_T)
	await ticks(30)
	var book = player.get_node("Hud/SkillTreeLayer/SkillTree")
	check(book._is_open and paused and lesson._book_seen, "T opens native book and practice observes real pause")
	check(lesson.step == 5 and not lesson._hud.visible and not lesson._spawner._started, "book opening alone is insufficient and never starts wave")
	await ticks(90)
	check(book._guided_tutorial_active, "element selection guide is visible")
	var guide_frame: Rect2 = book._tutorial_frame.get_global_rect()
	var available := 0
	for node in book._active_graph._nodes:
		if node.action_label == "CHỌN NGUYÊN TỐ" and node.action_available:
			available += 1
			check(guide_frame.encloses(node.get_global_rect()), "guide offers " + node.title_text)
	check(available == 4, "guide offers four free elements")
	await capture("guided-forms")
	await buy(book,"Kiếm Gió")
	await buy(book,"Phi Dao Gió")
	check(manager.skill_points == 0 and manager.weapon_form == "wind" and manager.unlocked_skills.has("active_wind_1"), "native book confirmation learns form and first spell using existing SP")
	await key(KEY_T)
	for i in 150:
		await ticks(1)
		if lesson.step == 6 and not paused: break
	check(lesson.step == 6 and not paused, "learn then close book completes step6")
	await idle()
	await action_key("active_skill_1")
	for i in 120:
		await ticks(1)
		if lesson.step == 10: break
	check(lesson.step == 10 and player.get_active_skill_cooldown_for_id("active_wind_1") > 0, "native bound-key spell cast leads to spike trial")
	# The wave fixture starts from a previously claimed chest and declines the two trap trials.
	manager.flags["chest_loot:basement_b1_secret"] = {"items": ["healing_potion"], "claimed": ["0"]}
	manager.flags["b1_secret_wall_broken"] = true
	for trial in [10, 11]:
		if lesson.step == trial:
			await idle()
			lesson.skip_trap_step()
			await ticks(45)
	for frame in 120:
		if lesson.step == 13: break
		await ticks(1)
	check(lesson.step == 13, "previously claimed chest leads to inventory lesson")
	await key(KEY_B)
	await ticks(8)
	await capture("bag")
	check(root.get_node("InventoryMenu").is_open and lesson.step == 13, "native B opens inventory without advancing until closed")
	await key(KEY_B)
	await ticks(12)
	if lesson.step != 7:
		quit(1)
		return
	check(not lesson._spawner._started, "all combat controls still require final actual checkpoint interaction")
	await capture("practice-checkpoint-step")
	await idle()
	# Authored checkpoint near spawn: actual walk with input back along unobstructed aisle.
	Input.action_press("up")
	for i in 100:
		await ticks(1)
		if player.position.z <= 13.0: break
	Input.action_release("up")
	Input.action_press("left")
	for i in 160:
		await ticks(1)
		if player.position.x <= 13.5: break
	Input.action_release("left")
	await idle()
	check(lesson._checkpoint.overlaps_body(player), "native walk arrives inside real checkpoint interaction")
	await press_f()
	await ticks(45)
	check(lesson.step == 8 and lesson._spawner._started, "actual F at checkpoint begins exactly one sample wave")
	check(manager._checkpoint_progress.unlocked_skills.has("active_wind_1"), "checkpoint snapshots learned spell before combat retry")
	check(not lesson._dummy.visible and not lesson._dummy.is_in_group("enemies"), "dummy removed from combat autoaim during wave")
	var pending: int = lesson._spawner._pending_spawns
	paused = true
	await ticks(50)
	check(lesson._spawner._pending_spawns == pending and lesson._enemies.get_child_count() == 0, "pause holds announcement/spawn pipeline")
	paused = false
	await wait_sample()
	await verify_wave()
	await capture("practice-sample-wave")
	# A real native death/respawn must retry only the sample wave and preserve learned skills.
	var previous = weakref(stage)
	player.invincible = false
	player.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,999)
	# Current game waits for the native revive choice rather than auto-respawning.
	for i in 600:
		await ticks(1)
		if stage.has_node("ReviveMenu"): break
	var revive: Button = stage.get_node("ReviveMenu").get("_revive")
	check(revive.is_visible_in_tree() and paused, "native revive menu waits for player choice")
	var point := revive.get_global_transform_with_canvas() * (revive.size * 0.5)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = point
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		root.push_input(mouse,true)
		await ticks(2)
	for i in 1200:
		await ticks(1)
		if is_instance_valid(manager.current_stage) and manager.current_stage != stage and not manager.is_changing(): break
	await boot(false)
	check(previous.get_ref() == null, "old practice stage and wave actors removed on native death")
	check(lesson.step == 8 and not lesson._gate.is_open, "death retries wave without repeating completed basic steps")
	check(manager.unlocked_skills.has("active_wind_1"), "checkpoint F preserves learned skill across native death rollback")
	await wait_sample()
	await verify_wave()
	var actors: Array = lesson._enemies.get_children()
	var positions: Array = actors.map(func(actor): return actor.global_position)
	paused = true
	await ticks(40)
	check(actors.all(func(actor): return actor.global_position.is_equal_approx(positions[actors.find(actor)])), "pause freezes every sample enemy despite always-running tutorial")
	paused = false
	var gold_before: int = manager.gold
	var exp_before: int = manager.experience
	for actor in actors:
		actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,999,player)
	await ticks(30)
	check(lesson.step == 9 and lesson._gate.is_open, "native enemy defeat accounting completes single wave and opens exit")
	check(manager.flags.get("bsm1_room1",false) and manager.flags["b1_practice_v2"].step == 9, "completion saved only after all sample enemies defeated")
	check(manager.gold == gold_before and manager.experience == exp_before, "sample wave has no repeatable gold/XP reward")
	check(lesson._dummy.visible and lesson._dummy.is_in_group("enemies"), "practice dummy restored after encounter")
	await probe(lesson._gate,false,"after completed sample")
	await ticks(15)
	check(stage.get_node("RouteGuide")._objective.visible, "normal main objective resumes after practice")
	await capture("practice-complete")
	await manager.save_game()
	manager.flags["b1_practice_v2"] = {"step": 0}
	manager.load_game()
	check(manager.flags["b1_practice_v2"].step == 9, "native disk load restores completed tutorial state")
	await manager.change_stage(PATH,"f1_start",false)
	await boot(false)
	check(lesson.step == 9 and lesson._gate.is_open and not lesson._spawner._spawning_wave, "completed state reload opens exit without duplicate wave")
	check(lesson._enemies.get_child_count() == 0, "completed reload has no duplicate enemies")
	# Compatibility: old downstream progress bypasses the new tutorial.
	manager.flags.erase("b1_practice_v2")
	manager.flags["bsm1_room2"] = true
	await manager.change_stage(PATH,"f1_start",false)
	await boot(false)
	check(lesson.step == 9 and lesson._gate.is_open and lesson._bypassed, "old progressed save remains free to continue")
	# Legacy unprogressed saves with no initial SP must never be trapped at learning.
	for flag in ["bsm1_room1","bsm1_room2","bsm1_room3","story_b1_clear"]: manager.flags.erase(flag)
	manager.flags["b1_practice_v2"] = {"step":5}
	manager.skill_points = 0
	manager.skill_allocations.clear()
	manager.skill_spending.clear()
	manager.unlocked_skills.clear()
	manager.weapon_form = ""
	await manager.change_stage(PATH,"f1_start",false)
	await boot(false)
	check(lesson.step == 5 and manager.total_skill_points() == 1, "legacy missing-SP save receives only one point as the learning minimum")
	await manager.change_stage(PATH,"f1_start",false)
	await boot(false)
	check(manager.total_skill_points() == 1, "legacy learning repair cannot accumulate SP on reload")
	await key(KEY_T)
	await ticks(30)
	await key(KEY_T)
	await ticks(45)
	check(lesson.step == 5 and not lesson._spawner._started, "opening and closing book without learning remains on required step")
	check(not lesson._gate.is_open, "legacy incomplete lesson never opens gate")
	print("PRACTICE_WAVE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func boot(change := true) -> void:
	if change: manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	player = stage.player
	player.invincible = true
	player.set_physics_process(true)
	lesson = stage.get_node("B1/Onboarding")
	lesson._spawner.wave_spawned.connect(_spawn_verified)
	await ticks(12)

func idle() -> void:
	for i in 120:
		if player.fsm.current_state.name.to_lower() in ["idle","run"] and player.is_on_floor(): return
		await ticks(1)

func key_down(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await ticks(2)

func key(code: int) -> void:
	await key_down(code,true)
	await key_down(code,false)

func buy(book: Node, title: String) -> void:
	await ticks(25)
	var selected_node: SkillTreeNode
	for node in book.find_children("*","Control",true,false):
		if node is SkillTreeNode and node.detail_title == title:
			selected_node = node
			break
	check(selected_node != null, "book contains " + title)
	if selected_node == null: return
	selected_node.activated.emit()
	await ticks(3)
	var button: Button = book._confirm_button
	check(not button.disabled, "native confirm enabled for " + title)
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = point
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		root.push_input(mouse,true)
		await ticks(2)
	await ticks(12)

func wait_sample() -> void:
	for i in 900:
		if not lesson._spawner._spawning_wave and lesson._spawner._remaining.size() == 1: return
		await ticks(1)
	check(false,"sample wave becomes live")

func verify_wave() -> void:
	var enemies: Array = lesson._enemies.get_children().filter(func(n): return n is CharacterBody3D and n.get("health") != null and n.health > 0)
	check(enemies.size() == 1 and lesson._spawner.config.waves.size() == 1, "exactly1 live enemy in one finite wave")
	check(enemies.filter(func(n): return n.scene_file_path.ends_with("skeleton_warrior.tscn")).size() == 1 and enemies.filter(func(n): return n.scene_file_path.ends_with("skeleton_mage.tscn")).size() == 0, "native1melee without ranged pressure")
	check(enemies.all(func(n): return n.exp_point_drop == 0), "all sample enemies have no XP drops")
	check(not lesson._gate.is_open, "exit stays locked until whole wave dies")
	var before: Array = enemies.map(func(n): return n.global_position)
	await ticks(60)
	check(enemies.any(func(n): return n.global_position.distance_to(before[enemies.find(n)]) > 0.1), "native sample AI actively pursues player")

func action_key(action: String) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			await key(event.physical_keycode if event.physical_keycode else event.keycode)
			return
	check(false,"keyboard binding exists for " + action)

func _spawn_verified(_current: int, total: int) -> void:
	var actors: Array = lesson._enemies.get_children()
	check(total == 1 and lesson._spawner._pending_spawns == 0, "single sample batch contains the single warrior at spawn signal")
	check(actors.all(func(actor): return actor._combat_room == stage.get_node("B1/Room1")), "sample enemies inherit native whole-room aggro")
	check(actors.all(func(actor): return lesson._spawner._flat_distance(actor.global_position,player.global_position) >= 5.0), "sample spawn respects actual5m player clearance")


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = OS.get_cmdline_user_args().has("--with-mentor-dialogue")


func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame
		if not OS.get_cmdline_user_args().has("--with-mentor-dialogue") or not is_instance_valid(stage): continue
		var story := stage.get_node_or_null("BasementStory")
		while is_instance_valid(story) and story.busy and story._active == "mentor_hint":
			root.get_node("Dialogic").Text.skip_text_reveal()
			for frame in 10:
				await physics_frame
				await process_frame
			root.get_node("Dialogic").Inputs.handle_input()
