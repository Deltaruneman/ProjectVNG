extends SceneTree
var records: Array = []
func _initialize() -> void:
	run.call_deferred()
func bounds(node: Node, origin: Node3D, found: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		found.append(origin.global_transform.affine_inverse() * node.global_transform * node.mesh.get_aabb())
	for child in node.get_children(true): bounds(child, origin, found)
func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	var manager := root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n192-prop-audit.json"
	manager.reset()
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival"]: manager.flags[key] = true
	for f in [1, 2]:
		var path := "res://levels/level_1/basement_%d.tscn" % f
		manager.change_stage(path, "f%d_start" % f, false)
		for i in 2400:
			if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing(): break
			await process_frame
		var stage = manager.current_stage
		for i in 8: await physics_frame
		for prop in stage.find_children("*", "DecorProp", true, false):
			if prop.collision_size == Vector3.ZERO: continue
			var meshes: Array = []
			bounds(prop._built, prop, meshes)
			if meshes.is_empty(): continue
			var visual: AABB = meshes[0]
			for box in meshes.slice(1): visual = visual.merge(box)
			records.append({"floor":f,"path":str(stage.get_path_to(prop)),"visual_position":str(visual.position),"visual_size":str(visual.size),"collision_size":str(prop.collision_size),"under_x":visual.size.x-prop.collision_size.x,"under_z":visual.size.z-prop.collision_size.z})
	FileAccess.open("user://n192-prop-audit-result.json", FileAccess.WRITE).store_string(JSON.stringify(records,"\t"))
	print("PROP_AUDIT_COUNT=", records.size())
	quit(0)
