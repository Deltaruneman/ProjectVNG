extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var lesson: Node
var actor: Node
var guide: Node
var story: Node

func run() -> void:
	if not "TutorialComfort" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://comfort.json"
	manager.reset()
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	await boot()
	for size in [Vector2i(1280,720),Vector2i(720,1280)]:
		root.size = size
		await ticks(8)
		check(lesson._hud._collapse.is_visible_in_tree() and lesson._hud._skip.is_visible_in_tree(), "collapse and skip available " + str(size))
		check(not lesson._hud._skip.get_rect().intersects(lesson._hud._card.get_rect()), "skip clears objective " + str(size))
		check(Rect2(Vector2.ZERO,lesson._hud._root.size).encloses(lesson._hud._card.get_rect()), "tutorial card fits " + str(size))
		await capture("comfort-tutorial-%dx%d" % [size.x,size.y])
	root.size = Vector2i(1280,720)
	# Actual attack contacts: completion cannot hand control to dialogue mid-swing.
	lesson.step = 2
	await place(Vector3(19.5,1,13))
	await idle()
	Input.action_press("attack")
	for i in 360:
		await ticks(1)
		if lesson._advance_pending: break
	check(lesson._hits == 2 and lesson._advance_pending, "two real contacts queue success")
	check(lesson.step == 2 and not story.busy and actor.fsm.current_state.name.to_lower() == "attack", "success does not interrupt last swing")
	guide._automatic_dialogue = true
	for i in 18:
		await ticks(1)
		check(not story.busy, "holding attack keeps action uninterrupted")
	Input.action_release("attack")
	await next_dialogue(3, "melee")
	await finish_dialogue()
	guide._automatic_dialogue = false
	# Real dash, with next hint enabled while dash is active.
	await idle()
	Input.action_press("down")
	Input.action_press("dash")
	for i in 60:
		await ticks(1)
		if lesson._advance_pending: break
	check(lesson._advance_pending and lesson.step == 3 and actor.fsm.current_state.name.to_lower() == "dash", "half-metre real dash queues success during dash")
	guide._automatic_dialogue = true
	check(not story.busy, "dash is not frozen by next dialogue")
	Input.action_release("dash")
	Input.action_release("down")
	await next_dialogue(4, "dash")
	await finish_dialogue()
	guide._automatic_dialogue = false
	# Spell completion also waits for the native skill state to finish.
	manager.skill_points = 3
	manager.spend_skill_point("form_wind","wind")
	manager.spend_skill_point("active_wind_1")
	lesson.step = 6
	lesson._advance_pending = false
	lesson._settled_seconds = 0.0
	guide._spoken_hints.clear()
	await idle()
	await key_action("active_skill_1")
	for i in 30:
		await ticks(1)
		if lesson._advance_pending: break
	check(lesson._advance_pending and lesson.step == 6, "successful real cast queues next lesson")
	guide._automatic_dialogue = true
	await next_dialogue(10,"spell")
	await finish_dialogue()
	guide._automatic_dialogue = false
	# Skip an owned tutorial dialogue using the actual UI button.
	story.play_mentor_hint("Thử bỏ qua hướng dẫn")
	await ticks(8)
	check(story.busy and lesson._hud._skip.is_visible_in_tree(), "skip remains available during owned dialogue")
	await click(lesson._hud._skip)
	await ticks(35)
	check(not story.busy and not actor.is_talking and actor.movement_enabled and not paused, "dialogue skip restores native gameplay ownership")
	await check_done("dialogue skip")
	await boot()
	check(lesson.step == 9 and lesson._gate.is_open, "skip survives scene reload")
	# Skip during announcement: no actor can arrive afterward.
	manager.flags["b1_practice_v2"] = {"step":8}
	manager.flags.erase("bsm1_room1")
	await boot()
	check(lesson._spawner._started, "wave announcement started")
	await skip_from_pause()
	await ticks(220)
	check(lesson._enemies.get_child_count() == 0, "skip cancels pending enemy spawn")
	await check_done("pending wave")
	# Native live sample is just one warrior and gives no EXP; skip removes it.
	manager.flags["b1_practice_v2"] = {"step":8}
	manager.flags.erase("bsm1_room1")
	await boot()
	for i in 600:
		await ticks(1)
		if lesson._spawner._remaining.size() == 1 and not lesson._spawner._spawning_wave: break
	var enemies: Array = lesson._enemies.get_children()
	check(enemies.size() == 1 and enemies[0].scene_file_path.ends_with("skeleton_warrior.tscn"), "easy sample has one warrior and no mage")
	check(enemies.size() == 1 and enemies[0].exp_point_drop == 0, "sample has no repeatable EXP")
	var exp_before: int = manager.experience
	var gold_before: int = manager.gold
	await skip_from_pause()
	await ticks(40)
	check(lesson._enemies.get_child_count() == 0 and manager.experience == exp_before and manager.gold == gold_before, "live skip cleans actors without farming rewards")
	await check_done("live wave")
	# Guided learning has its own skip above the blocking spotlight.
	manager.flags["b1_practice_v2"] = {"step":5}
	manager.flags.erase("bsm1_room1")
	manager.unlocked_skills.clear()
	manager.skill_allocations.clear()
	manager.skill_spending.clear()
	manager.weapon_form = ""
	manager.skill_points = 3
	await boot()
	var book = actor.get_node("Hud/SkillTreeLayer/SkillTree")
	book.set_open(true)
	for i in 240:
		await ticks(1)
		if book._guided_tutorial_active: break
	check(book._guided_tutorial_active and paused, "real guided learning spotlight starts")
	var points: int = manager.skill_points
	await click(book._tutorial_overlay.get_node("SkipTutorial"))
	await wait_book(book)
	check(not book._guided_tutorial_active and not book._is_open and not paused, "guided skip releases overlay and book pause")
	check(manager.skill_points == points and manager.unlocked_skills.is_empty(), "skip does not auto-spend points or grant skills")
	await check_done("guided book")
	# Newer stages use Divine Powers. Only legacy stages have inscriptions.
	if not stage.has_node("ArcanaRewards"):
		print("TUTORIAL_COMFORT_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
		quit(0 if failures == 0 else 1)
		return
	# Reward defer remains recoverable; permanent decline keeps all active slots.
	var rewards = stage.get_node("ArcanaRewards")
	manager.flags["bsm1_room2"] = true
	manager.flags["bsm1_room3"] = true
	rewards.slots.assign(["ember","frost","tempo"])
	manager.flags["arcana_inscriptions:slots"] = rewards.slots.duplicate()
	rewards.cooldowns["ember"] = 1.5
	rewards.scan_rooms()
	check(rewards.pending.size() == 1 and book.open_arcana(), "floor reward opens")
	await wait_book(book)
	book.set_open(false)
	await wait_book(book)
	check(rewards.pending.size() == 1, "defer keeps reward")
	book.open_arcana()
	await wait_book(book)
	book._select_arcana_offer(rewards.offers[0])
	book._choose_arcana_line(1)
	await ticks(10)
	check(book._confirm_button.is_visible_in_tree(), "replacement confirmation and skip coexist")
	var slots_before: Array = rewards.slots.duplicate()
	for size in [Vector2i(1280,720),Vector2i(720,1280)]:
		root.size = size
		await ticks(10)
		var skip: Button = book._reward_stack.get_node("RewardActions/SkipInscription")
		var rect := Rect2(book._reward_panel.position,book._reward_panel.size * book._reward_panel.scale)
		check(skip.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(rect), "decline panel fits " + str(size))
		await capture("comfort-inscription-%dx%d" % [size.x,size.y])
		var settled_rect := Rect2(book._reward_panel.position,book._reward_panel.size * book._reward_panel.scale)
		check(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(settled_rect), "settled reward controls fit after render " + str(size))
	await click(book._reward_stack.get_node("RewardActions/SkipInscription"))
	await wait_book(book)
	check(rewards.pending.is_empty() and rewards.slots == slots_before and not paused, "decline consumes current reward only and closes pause")
	check(rewards.choices.get("bsm1_room3") == "skipped", "declined choice is recorded")
	check(rewards.cooldowns.get("ember") == 1.5, "decline preserves equipped-effect cooldowns")
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "decline cannot be offered again")
	manager.flags.clear()
	manager.load_game()
	await boot()
	rewards = stage.get_node("ArcanaRewards")
	rewards.scan_rooms()
	check(rewards.pending.is_empty() and rewards.choices.get("bsm1_room3") == "skipped" and rewards.slots == slots_before, "disk reload preserves declined reward")
	check(not rewards.skip_reward(), "duplicate/outside-menu decline is rejected")
	print("TUTORIAL_COMFORT_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func boot() -> void:
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	actor = stage.player
	actor.invincible = true
	guide = stage.get_node("MentorGuide")
	guide._automatic_dialogue = false
	story = stage.get_node("BasementStory")
	lesson = stage.get_node("B1/Onboarding")
	if stage.has_node("ArcanaRewards"):
		stage.get_node("ArcanaRewards").set_process(false)
	await ticks(15)

func _quiet(scene: Node) -> void:
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)

func idle() -> void:
	for i in 180:
		if actor.fsm.current_state.name.to_lower() in ["idle","run"] and actor.is_on_floor(): return
		await ticks(1)

func next_dialogue(expected: int, label: String) -> void:
	var interrupted := false
	var saw_settled := false
	for i in 300:
		await ticks(1)
		if story.busy:
			if actor.fsm.current_state.name.to_lower() not in ["idle","run"]: interrupted = true
			break
		if lesson.action_is_settled(): saw_settled = true
	check(story.busy and lesson.step == expected and saw_settled and not interrupted, label + " next dialogue waits for native action end and grace")
	check(lesson._settled_seconds == 0.0 or lesson._settled_seconds >= lesson.ACTION_GRACE, label + " dialogue acquires control only after grace")

func finish_dialogue() -> void:
	for i in 8:
		if not story.busy: return
		root.get_node("Dialogic").Text.skip_text_reveal()
		await ticks(10)
		root.get_node("Dialogic").Inputs.handle_input()
		await ticks(15)
	check(not story.busy,"mentor dialogue advances normally")

func key_action(action: String) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			for down in [true,false]:
				var key := InputEventKey.new()
				key.physical_keycode = event.physical_keycode
				key.keycode = event.physical_keycode
				key.pressed = down
				Input.parse_input_event(key)
				await ticks(2)
			return

func skip_from_pause() -> void:
	var pause := root.get_node("PauseMenu")
	if not pause.open_menu():
		check(false, "cannot open Pause for Skip")
		return
	var button := pause.find_child("SkipPractice", true, false) as Button
	if button == null:
		check(false, "Pause is missing Skip")
		return
	button.pressed.emit()

func click(button: Button) -> void:
	await ticks(2)
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)
		await ticks(2)

func check_done(label: String) -> void:
	check(lesson.step == 9 and lesson._gate.is_open and lesson._spawner._completed, label + " opens native gate and finishes tutorial")
	check(manager.flags["b1_practice_v2"].step == 9 and manager.flags["bsm1_room1"], label + " persists completion")

func wait_book(book: Node) -> void:
	for i in 400:
		await ticks(1)
		if not book._transitioning: return
	check(false,"book transition timeout")

