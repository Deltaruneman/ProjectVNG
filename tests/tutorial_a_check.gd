extends "res://tests/basement_fixture_helpers.gd"
## Rendered check for the B1 opening, first checkpoint and visual brief.
const B1 := "res://levels/level_1/basement_1.tscn"
var _save: Node
var _dialogue: Node
var _lesson: Node
var _pillar: Node

func run() -> void:
	if not "ArcanaTutorialA-" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	_save = root.get_node("SaveSystem")
	_dialogue = root.get_node("Dialogic")
	_save.save_path = "user://tutorial-a-check.json"
	_save.delete_save()
	change_scene_to_file("res://ui/main_menu.tscn")
	await ticks(30)
	current_scene.new_button.pressed.emit()
	await _boot()
	var story := stage.get_node("BasementStory")
	check(story._needs_possession and stage.player.global_position.x < 11.7, "New Game starts at authored entry and requests possession")
	check(_unsaved(), "arrival leaves starter checkpoint inactive in memory and on disk")
	for frame in 300:
		if manager.flags.get("story_basement_practice", false):
			break
		var movie := story.get_node_or_null("OpeningMovie")
		if movie != null:
			movie.skip.pressed.emit()
		match _dialogue.current_state:
			3: _dialogue.Choices.select_choice(1)
			1: _dialogue.Text.skip_text_reveal()
			0:
				if _dialogue.current_timeline != null:
					_dialogue.handle_next_event()
		await ticks(2)
	check(manager.flags.get("story_possession", false) and manager.flags.get("story_basement_practice", false), "opening hands off to the tutorial")
	await ticks(100)
	check(not story.busy and _lesson._hud._hint.is_visible_in_tree() and _lesson._hud._cue._plate.texture != null, "text and input texture replace the automatic lesson dialogue")
	root.size = Vector2i(480, 270)
	await ticks(8)
	var card: Control = _lesson._hud._card
	var screen_card := card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
	check(root.get_visible_rect().encloses(screen_card), "PC brief fits a small viewport")
	root.size = Vector2i(1280, 720)
	await ticks(5)
	Input.action_press("down")
	for frame in 160:
		if _lesson._advance_pending or _lesson.step != 0:
			break
		await ticks(1)
	Input.action_release("down")
	await ticks(60)
	check(_lesson.step == 2 and not story.busy, "native movement advances to melee without another modal")
	await place(_pillar.global_position + Vector3.BACK * 1.3)
	check(_pillar._is_saved() and _save.load_data().get("checkpoint") == "f1_start", "first contact saves automatically before F")
	await place(Vector3(23, 1.1, 13))
	check(not manager.has_room_entry_snapshot() and _pillar._is_current(), "Room1 entry preserves the first checkpoint")
	if not await _die_and_reload():
		quit(1)
		return
	check(_pillar._is_current() and stage.player.global_position.distance_to(_pillar.get_node("Spawn").global_position) < 0.4 and manager.flags.get("story_possession", false) and not stage.get_node("BasementStory").busy, "death after first contact restores the checkpoint without replaying the opening")
	manager.spend_skill_point("form_wind", "wind")
	manager.spend_skill_point("active_wind_1")
	_lesson.step = 7
	await place(_pillar.global_position + Vector3.BACK * 1.3)
	check(_pillar._prompt.visible and _lesson.step == 7, "revisiting the saved pillar waits for F")
	await press_f()
	check(_pillar._is_current() and _pillar._feedback.visible and _save.load_data().get("checkpoint") == "f1_start", "F shows healing feedback and retains the checkpoint")
	for frame in 180:
		if _lesson.step == 8 and _lesson._spawner._started:
			break
		await ticks(1)
	check(_lesson.step == 8 and _lesson._spawner._started and manager._checkpoint_progress.unlocked_skills.has("active_wind_1"), "one sample starts after checkpoint snapshots learned skill")
	await press_f()
	check(_lesson.step == 8 and _lesson._spawner._active_wave <= 0, "repeat F does not start a second sample")
	manager.continue_game()
	await _boot()
	check(_lesson.step == 8 and _pillar._is_current() and manager.unlocked_skills.has("active_wind_1"), "Continue restores explicit-save pair, learned skill and sample")
	for frame in 600:
		if not _lesson._spawner._remaining.is_empty():
			break
		await ticks(1)
	for enemy in _lesson._enemies.get_children():
		enemy.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0, stage.player)
	for frame in 240:
		if _lesson.step == 9:
			break
		await ticks(1)
	check(_lesson.step == 9 and _lesson._gate.is_open, "sample defeat completes tutorial and opens Exit1")
	await ticks(25)
	check(stage.get_node("MiniMapHUD").get_child(0).visible, "tutorial completion enables Mini Map")
	manager.continue_game()
	await _boot()
	check(_lesson.step == 9 and _pillar._is_current() and _lesson._gate.is_open, "Continue restores prior explicit-save pair and tutorial completion")
	await place(Vector3(17, 1.1, 22))
	Input.action_press("down")
	for frame in 300:
		if stage.player.position.z >= 41:
			break
		await ticks(1)
	Input.action_release("down")
	check(stage.player.position.z > 26, "normal movement passes through real Exit1")
	Input.action_press("right")
	for frame in 480:
		if stage.get_node("B1/Room2")._locked_in:
			break
		await ticks(1)
	Input.action_release("right")
	check(stage.get_node("B1/Room2")._locked_in, "entering Room2 starts its real encounter")
	manager.flags.erase("b1_practice_v2")
	manager.flags.erase("bsm1_room1")
	manager.change_stage(B1, "f1_start", false)
	await _boot()
	var pause := root.get_node("PauseMenu")
	if pause.open_menu():
		var skip := pause.find_child("SkipPractice", true, false)
		if skip != null:
			skip.pressed.emit()
	await ticks(25)
	check(_lesson.step == 9 and _lesson._gate.is_open and stage.get_node("MiniMapHUD").get_child(0).visible, "skip opens real gate and enables Mini Map")
	print("TUTORIAL_A_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func _boot() -> void:
	stage = await loaded(B1)
	_lesson = stage.get_node("B1/Onboarding")
	_pillar = stage.get_node("B1/Checkpoint_start")

func _unsaved() -> bool:
	return manager.checkpoint_id.is_empty() and _save.load_data().get("checkpoint") == "" and not _pillar._is_current()

func _die_and_reload() -> bool:
	stage.player.invincible = false
	stage.player.is_invulnerable = false
	stage.player.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0)
	for frame in 600:
		if stage.has_node("ReviveMenu"):
			break
		await ticks(1)
	var revive := stage.get_node_or_null("ReviveMenu")
	check(revive != null, "native death opens Revive")
	if revive == null:
		return false
	revive._revive.pressed.emit()
	await _boot()
	return true
