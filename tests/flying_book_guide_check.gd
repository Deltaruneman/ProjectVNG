extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var guide: Node
var story: Node
var player: Node
var dialogic: Node
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	dialogic = root.get_node("Dialogic")
	root.get_node("SaveSystem").save_path = "user://n220-shared-book-dialogue.json"
	manager.reset()
	manager.skill_points = 3
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	player = stage.player
	player.invincible = true
	guide = stage.get_node("MentorGuide")
	story = stage.get_node("BasementStory")
	var practice: Node = stage.get_node("B1/Onboarding")
	for i in 120:
		if guide.owns_dialogue(): break
		await ticks(1)
	check(guide is Node3D and not guide is CollisionObject3D, "flying book is a world NPC without combat collision")
	check(guide._sprite.sprite_frames.get_frame_count("appear") == 12 and guide._sprite.sprite_frames.get_frame_count("pages") == 16, "existing open/page sprites animate actual book")
	check(guide.owns_dialogue() and story._owns_dialogue and dialogic.current_timeline != null, "book uses the same BasementStory Dialogic ownership as boss dialogue")
	check(player.is_talking and stage.process_mode == Node.PROCESS_MODE_DISABLED and not paused, "shared dialogue stops gameplay through existing talk/stage mechanism")
	await ticks(20)
	check(guide.visible and guide._sprite.layers != 0, "flying speaker remains visible while talking")
	check(dialogic.Styles.get_layout_node().get_meta("style").resource_path == "res://dialog/customs/dialog_style.tres", "book uses existing boss dialogue style without a custom layout")
	check(dialogic.Inputs.manual_advance.system_enabled, "same manual advance input as existing boss conversations")
	await create_timer(3.2).timeout
	check(guide.owns_dialogue(), "conversation waits for player advance; not forcibly closed after three seconds")
	await capture("n220-shared-book-dialogue")
	await finish_dialogue()
	check(not story.busy and not player.is_talking and stage.process_mode != Node.PROCESS_MODE_DISABLED, "normal timeline completion restores player and stage")
	check(practice.step == 0, "listening never completes practice objective")
	await ticks(15)
	check(guide._replay_label.visible and not guide._context_label.visible, "tutorial offers replay and removes duplicate overhead speech")
	await press_f()
	await ticks(8)
	check(guide.owns_dialogue() and practice.step == 0, "native F repeats current instruction through same conversation adapter")
	await finish_dialogue()
	var before: Vector3 = player.global_position
	Input.action_press("right")
	for i in 180:
		if practice.step == 2: break
		await ticks(1)
	Input.action_release("right")
	for i in 100:
		if guide.owns_dialogue(): break
		await ticks(1)
	check(practice.step == 2 and guide._hint_id == "practice:2", "actual movement advances lesson and speaks new instruction once")
	check(player.global_position.distance_to(before) > 1.0 and guide.owns_dialogue(), "movement returns after conversation and next lesson uses shared talk")
	await finish_dialogue()
	guide._automatic_dialogue = false
	for size in [Vector2i(1280,720),Vector2i(720,1280)]:
		root.size = size
		await ticks(10)
		await press_f()
		await ticks(12)
		check(guide.owns_dialogue(), "replay works with shared boss UI at " + str(size))
		await capture("n220-dialogue-%dx%d" % [size.x,size.y])
		await finish_dialogue()
	# An unrelated native story timeline cannot be replaced or ended by the book.
	story.play_event("basement_practice")
	await ticks(12)
	var foreign = dialogic.current_timeline
	guide._speak()
	await ticks(5)
	check(dialogic.current_timeline == foreign and story._active == "basement_practice", "book cannot interrupt or own a foreign story dialogue")
	await finish_dialogue()
	for path in [PATH,"res://levels/level_1/basement_2.tscn","res://levels/level_1/basement_3.tscn"]:
		if path != PATH:
			for flag in ["story_b2_arrival","story_b3_arrival","bsm3_boss","story_basement_annex_opened"]: manager.flags[flag] = true
			manager.change_stage(path,"f2_start" if "basement_2" in path else "f3_start",false)
			stage = await loaded(path)
			stage.get_node("ArcanaRewards").set_process(false)
		await ticks(25)
		var grid: GridMap = stage.get_node("B1/World/Wall" if path == PATH else ("B2/World/Wall" if "basement_2" in path else "B3/World/Wall"))
		var height := 0.0
		for record: Dictionary in stage.camera_rig._wall_occlusion._grids[grid].records:
			var bounds: AABB = record.node.transform * record.node.mesh.get_aabb()
			height = maxf(height,bounds.size.y)
		check(height > 1.05 and height <= 1.21, "low opaque walls in " + path.get_file())
	print("N220_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func finish_dialogue() -> void:
	for i in 150:
		if dialogic.current_timeline == null: break
		dialogic.Text.skip_text_reveal()
		await ticks(8)
		dialogic.Inputs.handle_input()
		await ticks(8)
	await ticks(5)
