extends Node
var checks := 0
var failures := 0
var stage: Node3D
var actor: Player
func _ready() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await get_tree().create_timer(120, true, false, true).timeout
	get_tree().quit(2)
func ticks(n: int = 1) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func capture(label: String) -> void:
	get_tree().root.get_texture().get_image().save_png("user://" + label + ".png")
func overlaps_foot(at: Vector3) -> bool:
	var collider: CollisionShape3D = actor.get_node("CollisionShape3D")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.transform = Transform3D(actor.global_basis, at) * collider.transform
	query.collision_mask = 1
	query.exclude = [actor.get_rid()]
	for hit: Dictionary in actor.get_world_3d().direct_space_state.intersect_shape(query, 64):
		if str(hit.collider.name).begins_with("_InvisibleWallFootBlockers"):
			return true
	return false
func place(at: Vector3) -> void:
	actor.stop_automatic_stairs()
	actor.global_position = at
	actor.velocity = Vector3.ZERO
	actor.fsm.change_state(actor.fsm.states.idle)
	stage.get_node("CameraRig").snap_to_target()
	await ticks(12)
func drive(direction: Vector3, n: int) -> void:
	# Movement basis at fixed native yaw0: right +X, down +Z.
	Input.action_press("right" if direction.x > 0 else "left", absf(direction.x))
	Input.action_press("down" if direction.z > 0 else "up", absf(direction.z))
	await ticks(n)
	for action in ["right", "left", "up", "down"]: Input.action_release(action)
	await ticks(3)
func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb"):
		get_tree().quit(3)
		return
	SaveSystem.save_path = "user://door-foot-fixture.json"
	get_tree().current_scene = null
	for floor_id in [1, 2, 3]:
		GameManager.reset()
		for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_basement_annex_opened", "bsm1_room2", "bsm1_room3", "bsm3_boss"]:
			GameManager.flags[flag] = true
		stage = load("res://levels/level_1/basement_%d.tscn" % floor_id).instantiate()
		for node: Node in stage.find_children("*", "Node", true, false):
			if node is Area3D and node.get_script() != null and node.get_script().resource_path.ends_with("floor_exit.gd"):
				node.monitoring = false # Stay in the tested stage after crossing the gate.
			if node is BasementRoom: GameManager.flags[node.clear_flag] = true
			if "flag" in node and str(node.get("flag")).begins_with("b"):
				GameManager.flags[node.get("flag")] = true
		var original_frames: Dictionary = {}
		for grid: Node in stage.find_children("*", "GridMap", true, false):
			if grid.mesh_library == null: continue
			var items: Dictionary = {}
			for item: int in grid.mesh_library.get_item_list():
				if grid.mesh_library.get_item_name(item).to_lower().begins_with("wall_doorway"):
					items[item] = grid.mesh_library.get_item_shapes(item)
			original_frames[grid] = items
		var story_before := stage.get_node_or_null("BasementStory")
		if story_before: story_before.set_process(false)
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		# Claimed-floor reward UI is outside this traversal fixture.
		stage.get_node("ArcanaRewards").set_process(false)
		actor = stage.get_node("Player")
		actor.invincible = true
		var story := stage.get_node_or_null("BasementStory")
		if story: story.set_process(false)
		await ticks(30)
		if Dialogic.current_timeline: Dialogic.end_timeline(true)
		for guide: Node in get_tree().get_nodes_in_group("control_guide"):
			if "_close" in guide: guide._close.pressed.emit()
		# Controlled traversal fixture: release startup UI pause before physical movement.
		get_tree().paused = false
		await ticks(3)
		var helper: Node
		for node: Node in stage.find_children("*", "Node", true, false):
			if node.get_script() != null and node.get_script().resource_path.ends_with("basement_wall_collision_buffer.gd"): helper = node
		var frames_unchanged := true
		for grid: GridMap in original_frames:
			for item: int in original_frames[grid]:
				frames_unchanged = frames_unchanged and grid.mesh_library.get_item_shapes(item) == original_frames[grid][item]
		check(frames_unchanged, "B%d original frame shapes/transforms preserved" % floor_id)
		check(helper != null, "B%d helper present" % floor_id)
		var doors: Array = helper._doorway_clearances()
		check(not doors.is_empty(), "B%d painted doorways found" % floor_id)
		for door: Dictionary in doors:
			var tr: Transform3D = door.transform
			var bounds_size: Vector3 = door.size
			var base := tr.origin - tr.basis.y * bounds_size.y * 0.5 + Vector3.UP * 0.06
			var clear := true
			for depth in [-3.0, -1.5, 0.0, 1.5, 3.0]:
				clear = clear and not overlaps_foot(base + tr.basis.z.normalized() * depth)
			check(clear, "B%d doorway center/approach has no foot box at %s" % [floor_id, base])
		var bodies := stage.find_children("_InvisibleWallFootBlockers*", "StaticBody3D", true, false)
		check(not bodies.is_empty(), "B%d ordinary wall foot blockers retained" % floor_id)
		var count := 0
		for body: StaticBody3D in bodies:
			for col: CollisionShape3D in body.get_children():
				count += 1
				if count == 1:
					check(is_equal_approx(col.shape.size.y, 1.62) and is_equal_approx(col.shape.size.z, 3.105), "B%d ordinary foot box dimensions retained" % floor_id)
		print("FOOT_COUNT B", floor_id, " ", count)
		var gates: Array[RoomGate] = []
		for node: Node in stage.find_children("*", "Node3D", true, false):
			if node is RoomGate: gates.append(node)
		for gate in gates: gate.open(false)
		await ticks(3)
		# Main encounter opening: physical approach, closed barrier, reopen.
		var gate: RoomGate = stage.get_node("B%d/Room2/Gates/Exit1" % floor_id) if floor_id == 1 else stage.get_node("B%d/Room1/Gates/Exit1" % floor_id) if floor_id == 2 else stage.get_node("B3/BossRoom/Gates/Exit1")
		print("GATE_SAMPLE ", gate.get_path(), " at ", gate.global_position)
		var normal := gate.global_basis.z.normalized()
		await place(gate.global_position + normal * 3.0 + Vector3.UP * 0.1)
		print("CONTROL paused=", get_tree().paused, " stage=", stage.process_mode, " actor=", actor.can_process(), " talking=", actor.is_talking, " state=", actor.fsm.current_state.name)
		check(actor.can_process() and not GameManager.is_changing(), "B%d live unpaused traversal fixture" % floor_id)
		var start := actor.global_position
		await drive(-normal, 40)
		for i in actor.get_slide_collision_count(): print("SLIDE ", actor.get_slide_collision(i).get_collider())
		print("WALK B", floor_id, " from=", start, " to=", actor.global_position)
		check((actor.global_position-gate.global_position).dot(normal) < -0.5 and actor.is_on_floor(), "B%d actual input walks through open doorway" % floor_id)
		capture("b%d-open-door" % floor_id)
		gate.close(false)
		await place(gate.global_position + normal * 2.0 + Vector3.UP * 0.1)
		await drive(-normal, 35)
		check(actor.can_process() and not GameManager.is_changing() and (actor.global_position-gate.global_position).dot(normal) > 0.25, "B%d closed basic gate collider still blocks" % floor_id)
		gate.open(false)
		if floor_id == 1:
			var passage: Area3D = stage.get_node("B1/Expansion/ReturnToAnnexB2")
			await place(passage.global_position + Vector3(3,0.1,0))
			await drive(Vector3.LEFT, 10)
			check(passage.get_overlapping_bodies().has(actor), "pictured B1 return-to-B2 interaction remains reachable")
			capture("b1-return-to-b2")
		stage.queue_free()
		await ticks(5)
	print("DOOR_FOOT_RESULT ", checks-failures, "/", checks)
	get_tree().quit(1 if failures else 0)