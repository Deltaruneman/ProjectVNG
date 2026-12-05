extends "res://tests/basement_fixture_helpers.gd"
var comparisons: Array = []
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n222-wall-floor.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_b3_arrival","story_basement_annex_opened","bsm1_room2","bsm1_room3","bsm2_room1","bsm2_room2","bsm2_room3","bsm3_boss"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	for path in ["res://levels/level_1/basement_1.tscn","res://levels/level_1/basement_2.tscn","res://levels/level_1/basement_3.tscn"]:
		manager.change_stage(path,"f1_start" if "basement_1" in path else ("f2_start" if "basement_2" in path else "f3_start"),false)
		stage = await loaded(path)
		await ticks(35)
		for room in stage.find_children("*","Node3D",true,false):
			if not "entry_gates" in room: continue
			for gate in room.entry_gates + room.exit_gates:
				check(is_instance_valid(gate) and gate.is_open, "native restored room has valid open gate " + str(room.get_path()))
		await wall_floor(path)
		if "basement_1" in path: await malformed_gate_arrays()
	print("N222_N223_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	print("N223_COMPARISONS ",JSON.stringify(comparisons))
	quit(0 if failures == 0 else 1)

func wall_floor(path: String) -> void:
	var fog: Node = stage.get_node("ExplorationFog")
	fog.set_process(false)
	var match_data := {}
	for grid in stage.camera_rig._wall_occlusion._grids:
		if grid.name != "Wall": continue
		for record in stage.camera_rig._wall_occlusion._grids[grid].records:
			var bounds: AABB = record.node.global_transform * record.node.mesh.get_aabb()
			for floor in fog._floors:
				for i in floor.points.size():
					var point: Vector3 = floor.points[i]
					if absf(point.y-bounds.position.y) > 1 or point.x <= bounds.position.x or point.x >= bounds.end.x or point.z <= bounds.position.z or point.z >= bounds.end.z: continue
					for offset in [Vector3(2,0,0),Vector3(-2,0,0),Vector3(0,0,2),Vector3(0,0,-2)]:
						var neighbor: Vector3 = point+offset
						if neighbor.x > bounds.position.x and neighbor.x < bounds.end.x and neighbor.z > bounds.position.z and neighbor.z < bounds.end.z: continue
						if floor.points.any(func(at):return at.distance_squared_to(neighbor) < 0.01):
							match_data = {"floor":floor,"index":i,"point":point,"neighbor":neighbor,"wall":record}
							break
					if not match_data.is_empty(): break
				if not match_data.is_empty(): break
			if not match_data.is_empty(): break
		if not match_data.is_empty(): break
	check(not match_data.is_empty(), "authored supporting floor exists beneath native wall " + path.get_file())
	if match_data.is_empty(): return
	stage.player.set_physics_process(false)
	stage.player.global_position = match_data.neighbor
	stage.camera_rig.snap_to_target()
	await ticks(10)
	fog.discovered.clear()
	fog._discover(match_data.neighbor)
	fog._scan_visuals()
	fog._visibility_due = true
	fog._update_visuals(1.0)
	check(match_data.wall.node.layers != 0, "wall bordering only discovered adjacent floor is shown " + path.get_file())
	var alpha: float = match_data.floor.alpha[match_data.index]
	check(alpha < 0.05, "floor immediately under visible wall has no shroud " + path.get_file())
	check(not fog.is_discovered(match_data.point) and fog.discovered.size() == 1, "floor support reveal cannot flood exploration through walls " + path.get_file())
	var concealed := MeshInstance3D.new()
	concealed.mesh = BoxMesh.new()
	stage.add_child(concealed)
	concealed.global_position = match_data.point + Vector3.UP*0.5
	fog._scan_visuals()
	fog._visibility_due = true
	fog._update_visuals(1.0)
	check(concealed.layers == 0, "revealing support floor does not expose an undiscovered object in occupied wall cell " + path.get_file())
	var unknown := false
	for floor in fog._floors:
		for i in floor.points.size():
			if floor.points[i].distance_to(match_data.neighbor) < 30: continue
			if float(floor.alpha[i]) > 0.9: unknown = true; break
		if unknown: break
	check(unknown, "distant unexplored floor still has shroud " + path.get_file())
	comparisons.append({"scene":path,"wall_cell":str(match_data.wall.cell),"point":str(match_data.point),"neighbor":str(match_data.neighbor),"shroud_alpha":alpha})
	await capture("n223-under-wall-" + path.get_file().get_basename())
	# Test native occlusion and solid collision against the same real wall at this map revision.
	var wall_bounds: AABB = match_data.wall.node.global_transform * match_data.wall.node.mesh.get_aabb()
	stage.player.global_position = Vector3(wall_bounds.get_center().x,match_data.neighbor.y,wall_bounds.position.z-0.3)
	stage.camera_rig.snap_to_target()
	await ticks(30)
	check(match_data.wall.blend == 0.0 and match_data.wall.material.is_empty(), "low wall remains opaque without fade copies over actual Player " + path.get_file())
	var hit: KinematicCollision3D = stage.player.move_and_collide(Vector3(0,0,3),true)
	check(hit != null, "support floor reveal never removes solid wall collision " + path.get_file())
	await capture("n223-faded-wall-floor-" + path.get_file().get_basename())
	stage.player.global_position = Vector3(wall_bounds.get_center().x,match_data.neighbor.y,wall_bounds.position.z-6.0)
	stage.camera_rig.snap_to_target()
	await ticks(30)
	check(match_data.wall.blend < 0.01, "wall remains opaque after camera moves " + path.get_file())
	concealed.queue_free()

func malformed_gate_arrays() -> void:
	var gate_scene: PackedScene = load("res://levels/objects/room/room_gate.tscn")
	var room: Node = load("res://levels/objects/room/basement_room.gd").new()
	room.name = "MalformedGateFixture"
	room.clear_flag = "fixture_n222"
	var entry: Node = gate_scene.instantiate()
	var exit_gate: Node = gate_scene.instantiate()
	room.add_child(entry)
	room.add_child(exit_gate)
	room.entry_gates.assign([null,entry,null])
	room.exit_gates.assign([null,exit_gate])
	manager.flags[room.clear_flag] = true
	stage.add_child(room)
	await ticks(4)
	check(room.is_cleared and entry.is_open and exit_gate.is_open, "saved-clear ready skips null slots and opens actual gates")
	check(entry._shape.disabled and exit_gate._shape.disabled, "restored native gate colliders are disabled")
	# Exercise fresh entry and animated completion without changing authored room definitions.
	room.is_cleared = false
	room._locked_in = false
	room._set_gates_open(room.entry_gates,true,false)
	room._set_gates_open(room.exit_gates,false,false)
	await ticks(3)
	check(entry.is_open and not exit_gate.is_open and not exit_gate._shape.disabled, "fresh gate initialization keeps entrance open and exit solid with null slots")
	room._on_body_entered(stage.player)
	await ticks(3)
	check(room._locked_in and not entry.is_open and not entry._shape.disabled, "native player entry closes valid entrance despite null slots")
	room._complete(true)
	await ticks(30)
	check(room.is_cleared and entry.is_open and exit_gate.is_open and entry._shape.disabled and exit_gate._shape.disabled, "animated completion opens valid gates and removes collision despite null slots")
	var discarded: Node = gate_scene.instantiate()
	room.add_child(discarded)
	room.entry_gates.append(discarded)
	discarded.free()
	room._set_gates_open(room.entry_gates,false,false)
	room._set_gates_open(room.entry_gates,true,false)
	await ticks(3)
	check(entry.is_open and entry._shape.disabled, "freed gate references do not prevent remaining gate transition")
	room.queue_free()
	await ticks(2)

func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
