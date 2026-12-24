extends Node
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("GARDEN_B3 ", "PASS " if ok else "FAIL ", label)
func frames(count: int = 4) -> void:
	for i in count: await get_tree().process_frame
func wait_scene(path: String) -> bool:
	var deadline := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline:
		if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == path and not GameManager.is_changing():
			await get_tree().create_timer(0.8, true).timeout
			return true
		await frames()
	return false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	get_tree().create_timer(180.0, true).timeout.connect(func(): get_tree().quit(2))
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://garden-b3-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	for flag in ["bsm3_boss", "b2_cleared", "story_possession", "story_basement_practice", "story_b1_clear", "story_b3_arrival", "story_basement_annex_opened", "story_garden_first_arrival_seen", "b3_garden_magic_portal_active"]:
		GameManager.flags[flag] = true
	# This scenario has already cleared B3 and resolved its optional reward.
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_3.tscn"] = {"bsm3_boss": "skipped"}
	var garden := load("res://levels/level_1/garden.tscn").instantiate() as Stage
	get_tree().root.add_child(garden)
	get_tree().current_scene = garden
	await frames(12)
	var door: Node = garden.get_node("Transitions/Door_from_basement")
	check(door.target_door == "b3_from_garden", "Garden targets dedicated portal arrival")
	door._on_interacted()
	if not await wait_scene("res://levels/level_1/basement_3.tscn"):
		check(false, "Garden door reaches B3")
		finish()
		return
	check(true, "actual Garden door/loader reaches B3")
	await inspect_arrival("first")
	var stage: Stage = GameManager.current_stage
	var exit: Node = stage.get_node("B3/ExitToGarden")
	exit._interact()
	if not await wait_scene("res://levels/level_1/garden.tscn"):
		check(false, "B3 active portal returns to Garden")
		finish()
		return
	check(true, "B3 active portal returns to Garden")
	GameManager.current_stage.get_node("Transitions/Door_from_basement")._on_interacted()
	if await wait_scene("res://levels/level_1/basement_3.tscn"):
		await inspect_arrival("repeat")
	else:
		check(false, "repeat Garden return reaches B3")
	finish()
func inspect_arrival(label: String) -> void:
	var stage: Stage = GameManager.current_stage
	var player: Player = stage.player
	var exit: Node3D = stage.get_node("B3/ExitToGarden")
	var spawn: Marker3D = exit.get_node("Spawn")
	var portal: Node3D = exit.get_node("MagicDoorway")
	print("ARRIVAL ",label," player=",player.global_position," marker=",spawn.global_position," portal=",portal.global_position," floor=",player.is_on_floor())
	check(spawn.global_position.distance_to(portal.global_position) >= 2.0 and spawn.global_position.distance_to(portal.global_position) <= 4.0, label+" spawn near portal2-4m")
	check(absf(spawn.global_position.x - portal.global_position.x) < 1.0, label+" spawn centered on the path up to the gate")
	check(player.global_position.distance_to(spawn.global_position) < 0.5, label+" actual Player arrives at marker without fallback")
	check(player.is_on_floor(), label+" Player grounded")
	var before := player.global_position
	await get_tree().create_timer(1.5, true).timeout
	check(player.global_position.distance_to(before) < 0.1 and player.is_on_floor(), label+" remains stable without fall/checkpoint reset")
	check(not exit._transitioning and not GameManager.is_changing(), label+" no automatic return transition")
	check(exit.get_node("MagicDoorway").state == "active", label+" portal remains active")
	var direction := portal.global_position - player.global_position
	direction.y = 0.0
	player.face_movement(direction)
	var move_key := KEY_D
	var best_dot := -2.0
	for code in [KEY_W, KEY_A, KEY_S, KEY_D]:
		key(code, true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var input := player.get_camera_movement_input()
		key(code, false)
		var dot := input.normalized().dot(direction.normalized())
		if dot > best_dot:
			best_dot = dot
			move_key = code
	print("MOVE_DEBUG paused=", get_tree().paused, " talk=", player.is_talking, " timeline=", Dialogic.current_timeline, " state=", player.fsm.current_state.name, " key=", move_key, " best=", best_dot, " can=", player.can_interact())
	before = player.global_position
	key(move_key, true)
	await get_tree().create_timer(0.16, true).timeout
	key(move_key, false)
	await frames()
	print("MOVE_RESULT ", player.global_position-before, " input=", player.get_camera_movement_input())
	check((player.global_position-before).dot(direction.normalized()) > 0.15, label+" actual keyboard movement toward portal is unobstructed")
	if label == "first":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://garden-b3-arrival.png")
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func finish() -> void:
	print("GARDEN_B3_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
