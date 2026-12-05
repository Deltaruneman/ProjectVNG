extends "res://tests/basement_fixture_helpers.gd"
func deep(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in node.get_children(true):
		result.append(child)
		result.append_array(deep(child))
	return result
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n224-low-wall-decor.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_b3_arrival","story_basement_annex_opened","bsm1_room2","bsm1_room3","bsm2_room1","bsm2_room2","bsm2_room3","bsm3_boss"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	var placements = JSON.parse_string(FileAccess.get_file_as_string("res://docs/validation/low-walls-decor-grand-torches-2026-12-05/torch-placement-changes.json"))
	for data in [["basement_1","f1_start"],["basement_2","f2_start"],["basement_3","f3_start"]]:
		var path: String = "res://levels/level_1/"+data[0]+".tscn"
		manager.change_stage(path,data[1],false)
		stage = await loaded(path)
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		await ticks(35)
		check(not stage.camera_rig.wall_occlusion_fade_enabled, "camera wall fade disabled in "+data[0])
		var count := 0
		var highest := 0.0
		var opaque := true
		for grid in stage.camera_rig._wall_occlusion._grids:
			if grid.name != "Wall": continue
			for record in stage.camera_rig._wall_occlusion._grids[grid].records:
				var bounds: AABB = record.node.transform*record.node.mesh.get_aabb()
				highest = maxf(highest,bounds.size.y)
				count += 1
				opaque = opaque and record.blend == 0 and record.material.is_empty()
		check(count > 100 and highest > 1.05 and highest <= 1.21, "native walls capped at1.2m "+data[0])
		check(opaque and stage.camera_rig._wall_occlusion._meshes.is_empty(), "native wall materials opaque; no fade-material registry "+data[0])
		var torch_count := 0
		for entry in placements:
			if entry.scene != path.trim_prefix("res://"): continue
			var model: Node3D = stage.get_node(entry.model_path)
			var expected := Vector3(entry.new_mount[0],entry.new_mount[1],entry.new_mount[2])
			var normal := Vector3(entry.normal[0],entry.normal[1],entry.normal[2])
			if model.global_position.distance_to(expected)>=0.002 or model.global_basis.z.dot(normal)<=0.99: print("TORCH_DIAG ",entry.model_path," expected=",expected," actual=",model.global_position," normal=",normal," forward=",model.global_basis.z)
			check(model.global_position.distance_to(expected)<0.002 and model.global_basis.z.dot(normal)>0.99, "torch backplate meets wall face and faces room "+str(entry.model_path))
			var bounds := AABB()
			var first := true
			for mesh in deep(model):
				if not mesh is MeshInstance3D or mesh.mesh == null: continue
				var box: AABB = mesh.global_transform*mesh.mesh.get_aabb()
				bounds = box if first else bounds.merge(box)
				first = false
			var base_y: float = entry.wall_bounds[1]
			check(bounds.position.y >= base_y and bounds.end.y <= base_y+1.21, "torch fits low wall height without floating "+str(entry.model_path))
			torch_count += 1
		check(torch_count == (15 if data[0]=="basement_1" else (12 if data[0]=="basement_2" else 6)), "all authored wall torches aligned "+data[0])
		var fog: Node = stage.get_node("ExplorationFog")
		fog.set_process(false)
		var chosen: Node3D
		var art: MeshInstance3D
		for node in deep(stage):
			if not "model" in node or node.get("model") == null: continue
			if node.global_position.distance_to(stage.player.global_position) < 28: continue
			if not node.is_visible_in_tree(): continue
			for mesh in deep(node):
				if mesh is MeshInstance3D:
					chosen = node
					art = mesh
					break
			if art != null: break
		check(art != null, "real internal decorative mesh available "+data[0])
		if art == null: continue
		fog.discovered.clear()
		fog._scan_visuals()
		fog._visibility_due = true
		fog._update_visuals(1)
		check(fog._visuals.has(art) and art.layers == 0, "internal decoration concealed while unexplored "+data[0])
		var at: Vector3 = fog._visibility_point(art)
		fog.reveal_region(AABB(at-Vector3(3,2,3),Vector3(6,4,6)))
		fog._discover(at)
		fog._visibility_due = true
		fog._update_visuals(1)
		check(art.layers != 0 and art.is_visible_in_tree(), "actual internal decoration revealed after discovery "+data[0])
		chosen.hide()
		fog._visibility_due = true
		fog._update_visuals(1)
		check(not art.is_visible_in_tree(), "fog retains authored hidden-parent state "+data[0])
		chosen.show()
		stage.player.global_position = at
		stage.camera_rig.snap_to_target()
		await ticks(12)
		await capture("n224-low-wall-decor-"+data[0])
	print("N224_N225_N227_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	var story := scene.get_node_or_null("BasementStory")
	if story != null: story.set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
