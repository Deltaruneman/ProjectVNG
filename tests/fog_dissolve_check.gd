extends "res://tests/basement_fixture_helpers.gd"
## Rendered temporal check; run only with disposable private user data.
var fog: Node
var observed: Array[float] = []

func run() -> void:
	if not "ArcanaFogPerf-" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://fog-dissolve.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "bsm2_room1", "bsm2_room2", "bsm2_room3"]:
		manager.flags[flag] = true
	manager.change_stage("res://levels/level_1/basement_2.tscn", "f2_start", false)
	stage = await loaded("res://levels/level_1/basement_2.tscn")
	stage.player.invincible = true
	await ticks(30)
	stage.player.set_physics_process(false)
	fog = stage.get_node("ExplorationFog")
	fog.set_process(false)
	var gate: Node3D = stage.get_node("B2/Room1/Gates/Exit1")
	var normal: Vector3 = gate.global_basis.z.normalized()
	var room: Vector3 = gate.global_position - normal * 2.1
	var corridor: Vector3 = gate.global_position + normal * 2.1
	room.y = 1.02
	corridor.y = 1.02
	await place(room)
	fog._process(0.0)
	fog._advance_mist(2.0)
	stage.camera_rig.set_process(false)
	stage.camera_rig.set_physics_process(false)
	var region: int = fog._regions.region_at(corridor)
	var sample_floor: Dictionary = {}
	var sample_cell := Vector2i.ZERO
	var nearest := INF
	for floor: Dictionary in fog._floors:
		for i in floor.points.size():
			var point: Vector3 = floor.points[i]
			if fog._regions.region_at(point) != region or floor.alpha[i] != 1.0: continue
			if point.distance_squared_to(corridor) >= nearest: continue
			nearest = point.distance_squared_to(corridor)
			sample_floor = floor
			sample_cell = Vector2i(floori(point.x / 2), floori(point.z / 2)) - floor.mask_origin
	check(not sample_floor.is_empty(), "unexplored corridor sample exists beyond actual B2 doorway")
	if sample_floor.is_empty(): quit(2); return
	check(value(sample_floor, sample_cell) == 0.0, "unexplored corridor retains full cloud cover")
	await capture("dissolve-covered")
	stage.player.global_position = corridor
	fog._process(0.0)
	check(fog.is_content_visible_at(corridor), "logical room discovery is immediate")
	check((sample_floor.mask_image as Image).get_pixelv(sample_cell).r == 1.0, "logical floor mask is immediately revealed")
	check(value(sample_floor, sample_cell) == 0.0, "clouds do not pop off when discovery changes")
	fog._advance_mist(0.3)
	var quarter := value(sample_floor, sample_cell)
	check(quarter > 0.05 and quarter < 0.3, "quarter-time reveal is eased and partially transparent")
	await capture("dissolve-quarter")
	paused = true
	fog._process(0.3)
	check(is_equal_approx(value(sample_floor, sample_cell), quarter), "pause freezes a normal dissolve")
	paused = false
	fog._advance_mist(0.3)
	var halfway := value(sample_floor, sample_cell)
	check(halfway > 0.4 and halfway < 0.6 and halfway > quarter, "half-time cloud cover is between start and clear")
	await capture("dissolve-half")
	fog._advance_mist(0.6)
	check(value(sample_floor, sample_cell) == 1.0, "clouds are completely gone after 1.2 seconds")
	check(not sample_floor.mist_fades.has(sample_cell), "completed dissolve leaves no pending cell update")
	await capture("dissolve-clear")
	fog._visibility_due = true
	fog._update_visuals(1.0)
	check(value(sample_floor, sample_cell) == 1.0 and not sample_floor.mist_fades.has(sample_cell), "visibility refresh does not restart a completed dissolve")
	# Controlled conceal models a relock or released temporary reveal, not normal history.
	stage.player.global_position = room
	var seed: String = fog._regions.seed_key(region)
	fog._visited_seeds.erase(seed)
	manager.flags[fog._visited_key].erase(seed)
	fog._process(0.0)
	check(value(sample_floor, sample_cell) == 0.0 and not sample_floor.mist_fades.has(sample_cell), "reconceal cancels transitions and restores cloud cover immediately")
	stage.player.global_position = corridor
	fog._process(0.0)
	fog._advance_mist(0.3)
	check(value(sample_floor, sample_cell) > 0.0 and value(sample_floor, sample_cell) < 1.0, "subsequent reveal also starts a gradual dissolve")
	fog._advance_mist(10.0)
	check(value(sample_floor, sample_cell) == 1.0, "long frame clamps to completely clear without overshoot")
	# Recreate just the fog controller over the same authored map and visited flags.
	fog.free()
	fog = load("res://levels/level_1/exploration_fog.gd").new()
	fog.name = "ExplorationFog"
	stage.add_child(fog)
	await ticks(3)
	fog.set_process(false)
	var visited_cells := 0
	var restored_clear := true
	for floor: Dictionary in fog._floors:
		if not floor.mist_fades.is_empty(): restored_clear = false
		for i in floor.points.size():
			if floor.alpha[i] != 0.0: continue
			visited_cells += 1
			var point: Vector3 = floor.points[i]
			var cell := Vector2i(floori(point.x / 2), floori(point.z / 2)) - (floor.mask_origin as Vector2i)
			if (floor.mist_image as Image).get_pixelv(cell).r != 1.0: restored_clear = false
	check(visited_cells > 0 and restored_clear, "restored visited rooms start clear without replaying the dissolve")
	FileAccess.open("user://fog-dissolve-results.json", FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"sample_reveal_values":observed,"duration_seconds":1.2}, "  "))
	print("FOG_DISSOLVE_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	quit(1 if failures else 0)

func value(floor: Dictionary, cell: Vector2i) -> float:
	var shown := (floor.mist_image as Image).get_pixelv(cell).r
	observed.append(shown)
	return shown

func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
