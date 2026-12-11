extends "res://tests/basement_fixture_helpers.gd"
var route: Node

func run() -> void:
	if not "ArcanaVisualTrial" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://route-motion-check.json"
	manager.stage_changed.connect(_quiet)
	manager.reset()
	for flag in ["story_possession", "story_b2_arrival", "story_b2_clear"]:
		manager.flags[flag] = true
	manager.change_stage("res://levels/level_1/basement_2.tscn", "f2_start", false)
	stage = await loaded("res://levels/level_1/basement_2.tscn")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	stage.player.global_position = Vector3(-13, 1, 13)
	route = stage.get_node("RouteGuide")
	route.set_process(false)
	route._update_goal()
	check(route._arrow.visible and route.current_target.name == "Main1", "native B2 goal remains visible and correct")
	var radius_ok := true
	var follows_each_frame := true
	var before: Vector3 = route._arrow.global_position
	for index in 10:
		stage.player.global_position.x += 0.025
		route._timer = 0.15
		route._process(1.0 / 60.0)
		var relative: Vector3 = route._arrow.global_position - stage.player.global_position
		radius_ok = radius_ok and absf(Vector2(relative.x, relative.z).length() - 2.0) < 0.0001
		follows_each_frame = follows_each_frame and route._arrow.global_position.distance_to(before) > 0.001
		before = route._arrow.global_position
	check(radius_ok and follows_each_frame, "marker follows ten movement frames between path queries at constant radius")
	route._arrow.rotation.y = deg_to_rad(179.0)
	route._route_point = stage.player.global_position + Vector3(sin(deg_to_rad(-179.0)), 0, cos(deg_to_rad(-179.0))) * 10.0
	route._update_arrow(1.0 / 60.0)
	check(absf(angle_difference(deg_to_rad(179.0), route._arrow.rotation.y)) < deg_to_rad(1.0), "179 to -179 degrees uses the short arc")
	var initial_yaw: float = route._arrow.rotation.y
	var next_path := PackedVector3Array([stage.player.global_position + Vector3.RIGHT * 10])
	route._set_arrow_route(next_path, stage.player, true)
	check(absf(angle_difference(initial_yaw, route._arrow.rotation.y)) < 0.0001, "path refresh retains current presentation angle")
	var frame_rates: Array[float] = []
	for fps in [30, 60, 120]:
		route._arrow.rotation.y = 0.0
		route._route_point = stage.player.global_position + Vector3.RIGHT * 10
		for index in fps / 2:
			route._update_arrow(1.0 / fps)
		frame_rates.append(route._arrow.rotation.y)
	check(absf(frame_rates[0] - frame_rates[1]) < 0.0001 and absf(frame_rates[1] - frame_rates[2]) < 0.0001, "turn response agrees at 30, 60 and 120 FPS")
	route._arrow.rotation.y = 0.0
	var total_turn := 0.0
	var largest_step := 0.0
	var aligned := true
	for index in range(1, 361):
		var angle := deg_to_rad(float(index))
		route._route_point = stage.player.global_position + Vector3(sin(angle), 0, cos(angle)) * 10.0
		var previous: float = route._arrow.rotation.y
		route._update_arrow(1.0 / 60.0)
		var turn := angle_difference(previous, route._arrow.rotation.y)
		total_turn += turn
		largest_step = maxf(largest_step, absf(turn))
		var relative: Vector3 = route._arrow.global_position - stage.player.global_position
		aligned = aligned and absf(angle_difference(atan2(relative.x, relative.z), route._arrow.rotation.y)) < 0.0001
		if index % 3 == 0:
			await process_frame
	check(total_turn > deg_to_rad(350.0) and largest_step < deg_to_rad(1.1) and aligned, "full 360-degree orbit stays smooth and points along marker radius")
	for index in 60:
		route._update_arrow(1.0 / 60.0)
	check(absf(angle_difference(route._arrow.rotation.y, 0.0)) < 0.0001, "arrow settles on the actual waypoint direction")
	route._update_goal()
	stage.player.is_talking = true
	route._update_goal()
	check(not route._arrow.visible and not route._door.visible, "dialogue still hides route markers")
	stage.player.is_talking = false
	stage.player.health = 0
	route._update_goal()
	check(not route._arrow.visible, "death still hides route marker")
	stage.player.health = 5
	var room: Node = stage.get_node("B2/Room1")
	room._locked_in = true
	route._update_goal()
	check(not route._arrow.visible and route._objective._message.text.contains("Đợt"), "engaged combat retains wave objective and hides arrow")
	room._locked_in = false
	route._update_goal()
	check(route._arrow.visible, "leaving suppression restores marker")
	stage.camera_rig.snap_to_target()
	await capture("route-motion-final")
	print("ROUTE_MOTION_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
