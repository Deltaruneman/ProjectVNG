extends "res://tests/basement_fixture_helpers.gd"
## Run only on a disposable project named ArcanaN83-Gate15F.
const JOINT := 0.7
const COUNTS := [10, 11, 2]


func run() -> void:
	if not "ArcanaN83-Gate15F" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://gate-check.json"
	manager.reset()
	for flag in [
		"story_possession", "story_basement_practice", "story_b1_clear",
		"story_b2_arrival", "story_b2_clear", "story_b3_arrival",
		"story_dark_fairy_intro", "story_basement_annex_opened",
		"bsm3_boss", "b2_cleared", "b1_annex_2", "b2_annex_2",
		"b1_secret_slime_open", "b2_secret_warden_open",
		"b1_annex_secret_1_open", "b2_annex_secret_1_open"
	]:
		manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step": 9}
	for floor_index in [1, 2, 3]:
		var path := "res://levels/level_1/basement_%d.tscn" % floor_index
		manager.change_stage(path, "f%d_start" % floor_index, false)
		stage = await loaded(path)
		if not is_instance_valid(stage): return
		stage.get_node("BasementStory").set_process(false)
		var mentor := stage.get_node_or_null("MentorGuide")
		if mentor: mentor._automatic_dialogue = false
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		# Time the leaf before an encounter can pause gameplay for rewards.
		await travel(stage.get_node("B%d/%s/Gates/%s" % [
			floor_index, "BossRoom" if floor_index == 3 else "Room1",
			"Exit1" if floor_index == 1 else "Entry1"]))
		if floor_index == 1:
			await room_cycle(stage.get_node("B1/Room2"))
		var gates: Array[RoomGate] = []
		for room in stage.find_children("*", "BasementRoom", true, false):
			room._complete(false)
			gates.append_array(room.entry_gates)
			gates.append_array(room.exit_gates)
		check(gates.size() == COUNTS[floor_index - 1], "active gate count B%d" % floor_index)
		if floor_index == 1:
			check(stage.get_node("B1/Onboarding")._gate == gates[0], "practice exit binding")
		for gate in gates:
			await exercise(gate)
	print("GATE_CHECKS=", checks, " FAILURES=", failures)
	quit(int(failures > 0))


func travel(gate: RoomGate) -> void:
	var leaf: MeshInstance3D = gate._gate_visual._bars
	gate.close(false)
	gate.open()
	await ticks(12)
	check(leaf.visible and leaf.position.y < -0.1, "slides into floor")
	gate.close()
	await ticks(32)
	check(leaf.visible and is_zero_approx(leaf.position.y), "reverse cancels previous hide")
	gate.open()
	await ticks(32)
	check(not leaf.visible and leaf.position.y < -3.7, "leaf stowed below floor")


func room_cycle(room: Node) -> void:
	var entry: RoomGate = room.entry_gates[0]
	var exit_gate: RoomGate = room.exit_gates[0]
	check(entry.is_open and not exit_gate.is_open, "unvisited B1 room")
	await place(room.get_node("Trigger").global_position)
	check(not entry.is_open and not exit_gate.is_open, "player entering locks both gates")
	# Exercise the real room connection without making this a combat playthrough.
	room.wave_spawner.waves_completed.emit()
	await ticks(32)
	check(entry.is_open and exit_gate.is_open and entry._shape.disabled and exit_gate._shape.disabled,
		"wave completion releases both gates")


func exercise(gate: RoomGate) -> void:
	var label := str(stage.get_path_to(gate))
	var normal := gate.global_basis.z
	var axis := gate.global_position.dot(normal)
	check(absf(axis - snappedf(axis, JOINT)) < 0.001, label + " paving")
	var frame: MeshInstance3D = gate._gate_visual.get_node("StonePiers")
	var leaf: MeshInstance3D = gate._gate_visual._bars
	var courses := 7
	if gate.name in [&"NorthGate", &"SouthGate"]: courses = 4
	if label == "B2/Room1/Gates/Entry1": courses = 6
	var half := courses * JOINT * 0.5
	var lane := half - 0.75 # 0.6 m player radius plus clearance
	var pier := half + JOINT
	# The brass studs overhang each stone foot by 2.5 cm.
	var stone_span := (courses + 4) * JOINT
	check(is_equal_approx(frame.mesh.get_aabb().size.x, stone_span + 0.05), label + " span")
	for closed in [true, false]:
		if closed: gate.close(false)
		else: gate.open(false)
		await ticks(2)
		check(gate.is_in_group("path_blockers") == closed and gate._shape.disabled != closed
			and frame.visible and leaf.visible == closed, label + " physics and visuals")
		for side in [-1, 1]:
			for x in [-lane, 0.0, lane, pier, -pier]:
				var start := gate.global_transform.translated_local(Vector3(x, 0.15, side * 1.45))
				var hit := KinematicCollision3D.new()
				var blocked: bool = stage.player.test_move(start, normal * (-2.9 * side), hit)
				var expected: bool = closed or absf(x) > half
				check(blocked == expected, "%s closed=%s side=%s x=%s" % [label, closed, side, x])
				if blocked != expected and blocked:
					print("OBSTRUCTION ", hit.get_collider().get_path())
