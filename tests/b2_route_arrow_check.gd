extends "res://tests/basement_fixture_helpers.gd"
const B2 := "res://levels/level_1/basement_2.tscn"
var route: Node
var finder: Node

func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n228-route-check.json"
	manager.reset()
	for flag in ["story_possession","story_b2_arrival","story_b2_clear","story_b3_arrival"]: manager.flags[flag] = true
	manager.change_stage(B2,"f2_start",false)
	stage = await loaded(B2)
	stage.player.invincible = true
	await ticks(35)
	stage.player.set_physics_process(false)
	route = stage.get_node("RouteGuide")
	finder = stage.get_node("B2/Pathfinder")
	route.set_process(false)
	await goal(Vector3(-13,1,13),"Main1","entry")
	var room1: Node = stage.get_node("B2/Room1")
	room1._locked_in = true
	route._update_goal()
	check(not route._arrow.visible and not route._door.visible and route._objective._message.text.contains("Đợt"),"engaged room hides route and shows wave progress")
	room1._locked_in = false
	room1._complete(false)
	await ticks(3)
	await goal(Vector3(27,1,11),"Main2","after-room1")
	var gate: Node3D = room1.get_node("Gates/Exit1")
	var normal: Vector3 = gate.global_basis.z.normalized()
	var start: Vector3 = gate.global_position-normal*2
	start.y = 1.0
	await place(start)
	var destination: Vector3 = gate.global_position+normal*2
	destination.y = stage.player.global_position.y
	var actual_path: PackedVector3Array = finder.find_path(start,destination)
	check(actual_path.size() >= 3,"open framed doorway connects both sides of native graph")
	await walk(PackedVector3Array([start,destination]),"B2 opened framed doorway")
	gate.close(false)
	route._invalidate()
	await ticks(3)
	var cell: Vector3i = finder.floor_map.local_to_map(finder.floor_map.to_local(gate.global_position))
	finder.find_path(start,destination)
	check(not finder._ids.has(cell),"closed gate still excludes doorway cell from graph")
	await place(start)
	check(stage.player.test_move(stage.player.global_transform,normal*4),"closed gate still physically blocks Player")
	gate.open(false)
	route._invalidate()
	await ticks(3)
	finder.find_path(start,destination)
	check(finder._ids.has(cell),"reopened gate restores framed cell after invalidation")
	stage.get_node("B2/Room2")._complete(false)
	await ticks(3)
	await goal(Vector3(59,1,51),"Boss","after-room2")
	stage.get_node("B2/Room3")._complete(false)
	await ticks(3)
	await goal(Vector3(75,1,91),"Exit","after-boss")
	stage.player.is_talking = true
	route._update_goal()
	check(not route._arrow.visible and not route._door.visible and not route._objective.visible,"dialogue suppresses all objective markers")
	stage.player.is_talking = false
	stage.player.health = 0
	route._update_goal()
	check(not route._arrow.visible and not route._door.visible,"dead Player has no route marker")
	stage.player.health = 5
	manager.save_game()
	manager.flags.erase("bsm2_room1")
	manager.load_game()
	check(manager.flags.get("bsm2_room1",false) and manager.flags.get("bsm2_room3",false),"native isolated disk reload restores route progress")
	manager.change_stage(B2,"f2_start",false)
	stage = await loaded(B2)
	stage.player.set_physics_process(false)
	route = stage.get_node("RouteGuide")
	finder = stage.get_node("B2/Pathfinder")
	route.set_process(false)
	await goal(Vector3(-13,1,13),"Exit","restored-exit")
	manager.flags["bsm3_boss"] = true
	route._update_goal()
	check(not route._arrow.visible and route._objective._message.text.contains("Khám phá khu mở rộng B2"),"completed campaign retains existing free exploration objective")
	manager.flags.erase("bsm3_boss")
	manager.flags["story_basement_practice"] = true
	manager.flags["story_b1_clear"] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	var b1 := "res://levels/level_1/basement_1.tscn"
	manager.change_stage(b1,"f1_start",false)
	stage = await loaded(b1)
	stage.player.set_physics_process(false)
	route = stage.get_node("RouteGuide")
	finder = stage.get_node("B1/Pathfinder")
	route.set_process(false)
	await goal(stage.player.global_position,"Main1","b1-post-tutorial")
	print("N228_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func goal(at: Vector3, expected: String, label: String) -> void:
	await place(at)
	route._update_goal()
	check(route.current_target.name == expected,"target "+label+" -> "+expected)
	check(route._arrow.visible and route._arrow.layers != 0,"yellow arrow visible "+label)
	check(route._objective.visible and not route._objective._message.text.contains("bí mật"),"visible objective without secret spoilers "+label)
	var path: PackedVector3Array = finder.find_path(at,route.current_target.global_position)
	check(path.size()>1 and path[-1].distance_to(route.current_target.global_position)<2.1,"connected route reaches actual marker "+label)
	var wall: GridMap = finder.obstacle_maps[0]
	var solid_rejected := 0
	var solid_leaks := 0
	for cell: Vector3i in wall.get_used_cells():
		var item := wall.get_cell_item(cell)
		if cell.y == 0 and not wall.mesh_library.get_item_name(item).begins_with("wall_doorway_"):
			solid_rejected += 1
			if finder._ids.has(cell): solid_leaks += 1
	print("SOLID_AUDIT ",solid_rejected," occupied, ",solid_leaks," leaks")
	check(solid_rejected>100 and solid_leaks == 0,"ordinary wall cells remain excluded "+label)
	var fog: Node = stage.get_node("ExplorationFog")
	fog._scan_visuals()
	check(not fog._visuals.has(route._arrow),"route arrow keeps existing fog exclusion "+label)
	await ticks(4)
	await capture("n228-"+label)

func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)

