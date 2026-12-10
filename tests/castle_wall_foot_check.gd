extends "res://tests/basement_fixture_helpers.gd"
const CASTLE := "res://levels/level_1/castle.tscn"
var basement_buffer
var actor

func run() -> void:
	if not "ArcanaCastleFeet-20261210" in OS.get_user_data_dir():
		quit(3)
		return
	basement_buffer = load("res://levels/level_1/basement_wall_collision_buffer.gd")
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://castle-wall-feet-fixture.json"
	manager.reset()
	for key in ["story_castle_first_arrival_seen", "story_castle_executioner_intro_seen", "story_castle_necromancer_intro_seen", "castle_executioner_defeated", "castle_f2_cleared", "castle_f2_room_a", "castle_f2_room_b", "castle_f2_room_c"]:
		manager.flags[key] = true
	manager.change_stage(CASTLE, "", false)
	stage = await loaded(CASTLE)
	actor = stage.player
	actor.invincible = true
	await ticks(20)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await create_timer(4.0, true, false, true).timeout
	await close_reward_book()
	actor.set_physics_process(false)
	var counts: Array[int] = []
	for floor_name in ["F1", "F2"]:
		var floor_root: Node3D = stage.get_node(floor_name)
		var body := floor_root.get_node_or_null("_InvisibleWallFootBlockers") as StaticBody3D
		check(body != null and body.get_child_count() > 0, floor_name + " creates invisible wall-foot collision")
		if body == null: continue
		counts.append(body.get_child_count())
		print("FOOT_COUNT ", floor_name, " ", body.get_child_count())
		for collision: CollisionShape3D in body.get_children():
			print("FOOT_POSITION ", floor_name, " ", collision.name, " ", collision.global_position)
		check(body.collision_layer == 1 and body.collision_mask == 0 and body.find_children("*", "VisualInstance3D", true, false).is_empty(), floor_name + " solid world layer, no rendered geometry")
		var valid := true
		for collision: CollisionShape3D in body.get_children():
			var box := collision.shape as BoxShape3D
			var expected_height: float = basement_buffer.FOOT_BLOCKER_HEIGHT * basement_buffer.FOOT_BLOCKER_SCALE
			valid = valid and is_equal_approx(box.size.y, expected_height) and is_equal_approx(box.size.z, basement_buffer.FOOT_BLOCKER_DEPTH * basement_buffer.FOOT_BLOCKER_SCALE)
			valid = valid and absf(collision.global_position.y - box.size.y * 0.5 - floor_root.global_position.y - 1.0) < 0.05
		check(valid, floor_name + " Basement sizing, grounded only at this floor (no upper-row boxes)")
		for grid_name in ["Wall", "Stair-Wall"]:
			var grid := floor_root.get_node_or_null("World/" + grid_name) as GridMap
			if grid != null:
				check(grid.mesh_library == load("res://assets/meshes/KKD_library.tres"), floor_name + "/" + grid_name + " keeps original shared library")
	stage.get_node("WallFootBoxes")._pad_wall_collision()
	for index in 2:
		check(stage.get_node(["F1", "F2"][index] + "/_InvisibleWallFootBlockers").get_child_count() == counts[index], "repeat setup does not duplicate floor " + str(index))
	for floor_name in ["F1", "F2"]:
		var floor_y: float = stage.get_node(floor_name).global_position.y + 1.05
		var samples := [
			[Vector3(26, floor_y, 2), Vector3.BACK, "north"],
			[Vector3(50, floor_y, 62), Vector3.FORWARD, "south"],
			[Vector3(2, floor_y, 14), Vector3.RIGHT, "west"],
			[Vector3(106, floor_y, 10), Vector3.LEFT, "east"],
			[Vector3(106, floor_y, 54), Vector3.LEFT, "cracked"],
		]
		for sample in samples:
			var wall: Vector3 = sample[0]
			var inward: Vector3 = sample[1]
			actor.global_position = wall + inward * 3.0
			actor.velocity = Vector3.ZERO
			await ticks(2)
			var hit: KinematicCollision3D = actor.move_and_collide(-inward * 10.0)
			var setback: float = (actor.global_position - wall).dot(inward)
			print("WALL_STOP ", floor_name, " ", sample[2], " at=", actor.global_position, " setback=", setback, " collider=", hit.get_collider() if hit else null)
			check(hit != null and hit.get_collider() == stage.get_node(floor_name + "/_InvisibleWallFootBlockers") and setback >= 1.7, floor_name + " " + sample[2] + " dash-sized sweep stops at invisible foot box")
			if sample[2] == "north":
				# Settle natively so Castle's current-floor visibility updates too.
				actor.set_physics_process(true)
				await ticks(8)
				actor.set_physics_process(false)
				stage.camera_rig.snap_to_target()
				await ticks(3)
				await capture("castle-feet-" + floor_name)
	for path in ["F2/Rooms/RoomA/Gates/Entry", "F2/Rooms/RoomA/Gates/Exit", "F2/Rooms/RoomB/Gates/Exit"]:
		var gate := stage.get_node(path) as RoomGate
		gate._apply(true, false)
		await ticks(3)
		for side in [-1.0, 1.0]:
			for lateral in [-2.5, 0.0, 2.5]:
				actor.global_position = gate.to_global(Vector3(lateral, 0.05, side * 2.0))
				await ticks(2)
				var hit: KinematicCollision3D = actor.move_and_collide(gate.global_basis * Vector3(0, 0, -side * 4.0))
				check(hit == null, path + " open traversal side=" + str(side) + " lateral=" + str(lateral))
		gate._apply(false, false)
		await ticks(3)
		actor.global_position = gate.to_global(Vector3(0, 0.05, 2.0))
		await ticks(2)
		var hit: KinematicCollision3D = actor.move_and_collide(gate.global_basis * Vector3(0, 0, -4.0))
		check(hit != null and hit.get_collider() == gate._body, path + " closed gate retains original collision")
		gate._apply(true, false)
		await ticks(3)
	actor.global_position = Vector3(31, 9.05, 32)
	stage.camera_rig.snap_to_target()
	await ticks(3)
	await capture("castle-feet-f2-doorway")
	for path in ["F1/Transitions/Door_from_garden", "F2/Transitions/Door_to_next"]:
		var door: Node3D = stage.get_node(path)
		actor.global_position = door.to_global(Vector3(-0.8, 0.05, 2.0))
		await ticks(2)
		var hit: KinematicCollision3D = actor.move_and_collide(door.global_basis * Vector3(1.6, 0, 0))
		check(hit == null, path + " interaction apron clear of added boxes")
	await create_timer(4.0, true, false, true).timeout
	await close_reward_book()
	check(not paused, "native reward UI closed before F traversal")
	actor.set_physics_process(true)
	await place(Vector3(8, 1.1, 47))
	await ticks(15)
	var up := stage.get_node("F1/Stairs/AutoClimb")
	print("STAIR_DIAG pos=", actor.global_position, " floor=", actor.is_on_floor(), " can=", actor.can_interact(), " state=", actor.fsm.current_state.name, " talking=", actor.is_talking, " paused=", paused, " overlap=", up.overlaps_body(actor), " book=", stage.find_child("SkillTree",true,false).is_open(), " dialog=", root.get_node("Dialogic").current_timeline)
	check(up._someone_can_interact(), "native F ascent reachable after controlled boss-clear flag")
	await press_f()
	check(actor.is_climbing_stairs(), "real F starts ascent")
	for tick in 650:
		if actor.global_position.y > 8.7 and not actor.is_climbing_stairs(): break
		await ticks(1)
	check(actor.global_position.y > 8.7 and not actor.is_climbing_stairs() and actor.is_on_floor(), "actual collision-aware ascent reaches F2")
	await capture("castle-feet-stair-top")
	await place(Vector3(8, 9.2, 26.5))
	await ticks(15)
	check(stage.get_node("F2/StairsDown")._someone_can_interact(), "native F descent landing reachable")
	await press_f()
	check(actor.is_climbing_stairs(), "real F starts descent")
	for tick in 650:
		if actor.global_position.y < 2.0 and not actor.is_climbing_stairs(): break
		await ticks(1)
	check(actor.global_position.y < 2.0 and not actor.is_climbing_stairs() and actor.is_on_floor(), "actual collision-aware descent returns to F1")
	await capture("castle-feet-stair-bottom")
	manager.change_stage(CASTLE, "castle_start", false)
	stage = await loaded(CASTLE)
	for index in 2:
		var body := stage.get_node(["F1", "F2"][index] + "/_InvisibleWallFootBlockers")
		check(body.get_child_count() == counts[index], "revisit restores same foot boxes on floor " + str(index))
	print("CASTLE_FEET_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	quit(1 if failures else 0)
func close_reward_book() -> void:
	var book = stage.find_child("SkillTree", true, false)
	if book == null or not book.is_open(): return
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
	await ticks(1)
	event.pressed = false
	Input.parse_input_event(event)
	for tick in 250:
		if not book.is_open() and not paused: break
		await ticks(1)