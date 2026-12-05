extends "res://tests/basement_fixture_helpers.gd"
var report := {}
func deep(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in node.get_children(true):
		out.append(child)
		out.append_array(deep(child))
	return out
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n224-audit.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_b3_arrival","story_basement_annex_opened","bsm1_room2","bsm1_room3","bsm2_room1","bsm2_room2","bsm2_room3","bsm3_boss","story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","castle_executioner_defeated","castle_necromancer_defeated","castle_f2_room_a","castle_f2_room_b","castle_f2_room_c"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	for data in [["basement_1","f1_start"],["basement_2","f2_start"],["basement_3","f3_start"],["castle",""]]:
		var path: String = "res://levels/level_1/" + data[0] + ".tscn"
		manager.change_stage(path,data[1],false)
		stage = await loaded(path)
		stage.player.invincible = true
		await ticks(30)
		var props: Array = []
		for node in deep(stage):
			if not "model" in node or node.get("model") == null: continue
			var scene: PackedScene = node.model
			if not scene.resource_path.contains("torch_mounted"): continue
			var bounds := AABB()
			var first := true
			for visual in deep(node):
				if not visual is MeshInstance3D or visual.mesh == null: continue
				var box: AABB = visual.global_transform * visual.mesh.get_aabb()
				bounds = box if first else bounds.merge(box)
				first = false
			var b: Basis = node.global_transform.basis
			props.append({"path":str(stage.get_path_to(node)),"position":[node.global_position.x,node.global_position.y,node.global_position.z],"basis":[b.x.x,b.x.y,b.x.z,b.y.x,b.y.y,b.y.z,b.z.x,b.z.y,b.z.z],"parent":str(stage.get_path_to(node.get_parent())),"bounds":[bounds.position.x,bounds.position.y,bounds.position.z,bounds.size.x,bounds.size.y,bounds.size.z],"root_parent_identity":node.get_parent().get_parent().global_transform.is_equal_approx(Transform3D.IDENTITY),"root_type":node.get_parent().get_class(),"meshes":deep(node).filter(func(v):return v is MeshInstance3D).size()})
		var walls: Array = []
		for grid in stage.find_children("*","GridMap",true,false):
			if str(grid.name) != "Wall" or grid.mesh_library == null: continue
			for cell in grid.get_used_cells():
				var mesh: Mesh = grid.mesh_library.get_item_mesh(grid.get_cell_item(cell))
				if mesh == null: continue
				var pose: Transform3D = grid.global_transform*Transform3D(grid.get_cell_item_basis(cell),grid.map_to_local(cell))*grid.mesh_library.get_item_mesh_transform(grid.get_cell_item(cell))
				var box: AABB = pose*mesh.get_aabb()
				walls.append({"grid":str(stage.get_path_to(grid)),"cell":str(cell),"bounds":[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z]})
		var floor_points: Array = []
		var fog := stage.get_node_or_null("ExplorationFog")
		if fog != null:
			for floor in fog._floors:
				for point in floor.points: floor_points.append([point.x,point.y,point.z])
		report[data[0]] = {"torches":props,"walls":walls,"floor_points":floor_points}
		print("N224_AUDIT ",data[0]," torches=",props.size()," walls=",walls.size())
	# Inspect the actual inherited Sprite3D and each visible animation key.
	report["grand"] = []
	for name in ["castle_grandwarrior","castle_grandmage","castle_solar","castle_lunar"]:
		var actor: Node = load("res://scenes/enemies/evolved/"+name+".tscn").instantiate()
		actor.position = stage.player.global_position + Vector3(5,0,0)
		stage.add_child(actor)
		actor.set_physics_process(false)
		var sprite: Sprite3D = actor.get_node("Sprite3D")
		var ap: AnimationPlayer = actor.get_node("AnimationPlayer")
		var animations: Array = []
		for animation_name in ap.get_animation_list():
			var anim: Animation = ap.get_animation(animation_name)
			for track in anim.get_track_count():
				if anim.track_get_type(track) != Animation.TYPE_VALUE: continue
				if not str(anim.track_get_path(track)).contains("Sprite3D"): continue
				var values: Array = []
				for key in anim.track_get_key_count(track): values.append(str(anim.track_get_key_value(track,key)))
				animations.append({"name":animation_name,"path":str(anim.track_get_path(track)),"values":values})
		ap.play("attack")
		ap.seek(0.5,true)
		report["grand"].append({"name":name,"texture":sprite.texture.resource_path,"size":str(sprite.texture.get_size()),"hframes":sprite.hframes,"vframes":sprite.vframes,"region":str(sprite.region_rect),"animations":animations})
		actor.queue_free()
	var file := FileAccess.open("user://n224-scene-audit.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("N224_AUDIT_COMPLETE")
	quit(0)
func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	var story := scene.get_node_or_null("BasementStory")
	if story != null: story.set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
