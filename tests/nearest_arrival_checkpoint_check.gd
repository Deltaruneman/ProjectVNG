extends Node3D

const MAP := "res://levels/level_1/"
var stage: Stage
var checks := 0
var failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var user_dir := OS.get_user_data_dir()
	if not user_dir.contains("Fix-13-PC") and not user_dir.contains("ArcanaVisualTrial-"):
		get_tree().quit(3)
		return
	run.call_deferred()


func run() -> void:
	# Keep the fixture under the root while the game changes its current scene.
	get_tree().current_scene = null
	SaveSystem.save_path = "user://checkpoint-fixture.json"
	GameManager.new_game()
	stage = await loaded(MAP + "basement_1.tscn")
	check(GameManager.checkpoint_id.is_empty() and SaveSystem.load_data().checkpoint == "", "New Game B1 has no explicit checkpoint")
	await quiet()
	var b1 := stage.get_node("B1/Checkpoint_start")
	var lesson := stage.get_node("B1/Onboarding")
	stage.get_node("MentorGuide")._automatic_dialogue = false
	await place(b1.global_position + Vector3.BACK * 1.3)
	check(b1._is_saved() and SaveSystem.load_data().checkpoint == "f1_start", "B1 saves automatically by first contact")
	await place(b1.global_position + Vector3.BACK * 4.0)
	lesson.step = lesson.Lesson.INTERACT
	await place(b1.global_position + Vector3.BACK * 1.3)
	await ticks(25)
	check(b1._prompt.visible and lesson.step == lesson.Lesson.INTERACT and not lesson._advance_pending, "B1 saved stone waits at tutorial objective")
	await press_f()
	await ticks(30)
	check(lesson.step == lesson.Lesson.WAVE, "F completes the saved-stone objective")
	GameManager.flags["b1_practice_v2"] = {"step": 9}
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement")
	stage = await loaded(MAP + "garden.tscn")
	await quiet()
	var pillar: Node = stage.get_node("Transitions/Checkpoint_garden")
	check(GameManager.checkpoint_id == "f1_start" and SaveSystem.load_data().checkpoint == "f1_start", "Garden arrival preserves post-intro save until contact")
	await place(pillar.global_position + Vector3.UP * 0.2)
	await ticks(12)
	check(pillar.overlaps_body(stage.player) and pillar._feedback.visible, "first Garden contact gives feedback")
	check(GameManager.checkpoint_id == "garden_start" and SaveSystem.load_data().checkpoint == "garden_start", "first Garden contact writes checkpoint")
	GameManager.continue_game()
	stage = await loaded(MAP + "garden.tscn")
	await quiet()
	pillar = stage.get_node("Transitions/Checkpoint_garden")
	check(pillar._is_current() and not pillar._feedback.visible and stage.player.global_position.distance_to(pillar.get_node("Spawn").global_position) < 0.6, "Continue restores Garden without activation")
	await capture("checkpoint-Garden-continue")
	GameManager.change_stage(MAP + "castle.tscn", "castle_from_garden")
	stage = await loaded(MAP + "castle.tscn")
	await quiet()
	pillar = stage.get_node("F1/Transitions/Checkpoint_castle")
	check(not pillar._activated_label.visible and SaveSystem.load_data().checkpoint == "garden_start", "Castle arrival leaves Garden respawn and Castle inactive")
	await place(pillar.global_position + Vector3.UP * 0.2)
	await ticks(12)
	check(SaveSystem.load_data().checkpoint == "castle_start", "first Castle contact saves")
	GameManager.continue_game()
	stage = await loaded(MAP + "castle.tscn")
	await quiet()
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement")
	stage = await loaded(MAP + "garden.tscn")
	await quiet()
	pillar = stage.get_node("Transitions/Checkpoint_garden")
	stage.player.health = 1
	await place(pillar.global_position + Vector3.BACK * 1.3)
	check(pillar._prompt.visible and stage.player.health == 1 and SaveSystem.load_data().checkpoint == "castle_start", "after reload Garden waits for F and keeps Castle saved")
	GameManager.respawn()
	stage = await loaded(MAP + "castle.tscn")
	await quiet()
	check(stage.player.global_position.distance_to(stage.get_node("F1/Transitions/Checkpoint_castle/Spawn").global_position) < 0.6, "respawn before F uses Castle")
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement")
	stage = await loaded(MAP + "garden.tscn")
	await quiet()
	pillar = stage.get_node("Transitions/Checkpoint_garden")
	stage.player.health = 1
	await place(pillar.global_position + Vector3.BACK * 1.3)
	await press_f()
	check(stage.player.health == stage.player.max_health and SaveSystem.load_data().checkpoint == "garden_start", "F heals and saves Garden again")
	GameManager.respawn()
	stage = await loaded(MAP + "garden.tscn")
	await quiet()
	check(stage.player.global_position.distance_to(stage.get_node("Transitions/Checkpoint_garden/Spawn").global_position) < 0.6, "respawn after F uses Garden")
	print("CHECKPOINT_RESULT ", checks - failures, "/", checks)
	get_tree().quit(1 if failures else 0)



func loaded(path: String) -> Stage:
	var deadline := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < deadline:
		var current := GameManager.current_stage
		if is_instance_valid(current) and current.scene_file_path == path and not GameManager.is_changing():
			await ticks(5)
			return current
		await get_tree().process_frame
	push_error("Timed out waiting for " + path)
	get_tree().quit(2)
	await get_tree().create_timer(1.0).timeout
	return null


func quiet() -> void:
	stage.player.invincible = true
	for guide in get_tree().get_nodes_in_group("control_guide"):
		guide._close.pressed.emit()
	for i in 300:
		if Dialogic.current_timeline == null:
			await ticks(4)
			if Dialogic.current_timeline == null:
				return
		elif Dialogic.current_state == 3:
			Dialogic.Choices.select_choice(1)
		elif Dialogic.current_state == 1:
			Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state == 0:
			Dialogic.handle_next_event()
		await ticks(1)


func place(at: Vector3) -> void:
	stage.player.global_position = at
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await ticks(5)


func press_f() -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F
		key.pressed = pressed
		Input.parse_input_event(key)
		await ticks(2)


func ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func capture(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://" + label + ".png")


func check(passed: bool, label: String) -> void:
	checks += 1
	if not passed:
		failures += 1
	print("PASS " if passed else "FAIL ", label)
