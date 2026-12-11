extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
func run() -> void:
	if not "PracticeN197" in OS.get_user_data_dir() and not "ArcanaMentorN210" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	root.get_node("SaveSystem").save_path = "user://n197-edges.json"
	manager.reset()
	manager.skill_points = 3
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	var actor = stage.player
	actor.invincible = true
	var lesson = stage.get_node("B1/Onboarding")
	var origin: Vector3 = actor.global_position
	actor.global_position = Vector3(17,1,23)
	actor.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await ticks(10)
	actor.set_physics_process(true)
	Input.action_press("down")
	Input.action_press("jump")
	var peak := 0.0
	var furthest := 0.0
	for i in 70:
		await ticks(1)
		peak = maxf(peak, actor.global_position.y)
		furthest = maxf(furthest, actor.global_position.z)
	Input.action_release("down")
	Input.action_release("jump")
	check(peak < 2.0 and furthest < 25.0 and not lesson._gate.is_open, "retired jump stays grounded and movement cannot cross locked tutorial gate")
	await capture("practice-grounded-gate")
	actor.global_position = origin
	actor.velocity = Vector3.ZERO
	await ticks(10)
	check(lesson.step == 0, "teleport fixture positioning and blocked jump do not skip walk lesson")
	actor.start_talk()
	await ticks(5)
	check(not lesson._hud.visible and not lesson._goal.visible, "dialogue hides tutorial overlays without completing steps")
	actor.finish_talk()
	paused = true
	Input.action_press("right")
	await ticks(20)
	Input.action_release("right")
	check(lesson.step == 0 and not lesson._hud.visible, "pause and held input cannot complete practice movement")
	paused = false
	manager.flags["b1_practice_v2"] = {"step":6}
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	lesson = stage.get_node("B1/Onboarding")
	check(lesson.step == 5, "rolled-back missing skill sends pending cast back to learning")
	# Verify instructions and cast use the user's live binding, without changing production preferences.
	InputMap.action_erase_events("active_skill_1")
	InputMap.action_erase_events("weapon_throw") # E belongs to throw by default; avoid an invalid duplicate binding.
	var binding := InputEventKey.new()
	binding.physical_keycode = KEY_E
	InputMap.action_add_event("active_skill_1",binding)
	manager.spend_skill_point("form_fire","fire")
	manager.spend_skill_point("active_fire_1")
	manager.flags["b1_practice_v2"] = {"step":6}
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	lesson = stage.get_node("B1/Onboarding")
	check(lesson.step == 6 and lesson._hud._cue._caption.text.contains("E"), "practice keycap follows live E remap")
	for i in 90:
		if stage.player.is_on_floor() and stage.player.fsm.current_state.name.to_lower() == "idle": break
		await ticks(1)
	for down in [true,false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.keycode = KEY_E
		key.pressed = down
		Input.parse_input_event(key)
		await ticks(3)
	await ticks(70)
	check(lesson.step == 10, "remapped E performs real native cast and advances to spikes")
	check(not lesson._spawner._started, "remapped skill still cannot skip checkpoint F")
	print("PRACTICE_EDGES_RESULT ", checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
