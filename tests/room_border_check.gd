extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n230-edges.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b3_arrival","bsm1_room1","bsm1_room2","bsm1_room3","bsm2_room1","bsm2_room2","bsm2_room3","bsm3_boss"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	for f in [1,2,3]:
		var path := "res://levels/level_1/basement_%d.tscn" % f
		manager.change_stage(path,"f%d_start" % f,false)
		stage = await loaded(path)
		stage.player.invincible = true
		await ticks(25)
		stage.player.set_physics_process(false)
		var target := Vector3(53,1,41) if f==1 else (Vector3(3,1,13) if f==2 else Vector3(23,1,3))
		await place(target)
		await ticks(5)
		var fog: Node = stage.get_node("ExplorationFog")
		var leaks := 0
		for grid in stage.camera_rig._wall_occlusion._grids:
			for record in stage.camera_rig._wall_occlusion._grids[grid].records:
				if not is_instance_valid(record.node) or record.node.layers==0: continue
				var at: Vector3 = grid.to_global(grid.map_to_local(record.cell))
				var key: Vector3i = fog._regions.cell(at)
				var owners: Dictionary = {}
				for step: Vector3i in fog._regions.STEPS:
					if fog._regions.regions.has(key+step): owners[fog._regions.regions[key+step]] = true
				if owners.is_empty(): continue
				var valid := false
				for owner in owners: valid = valid or fog._visible_regions.has(owner)
				if not valid:
					leaks += 1
					print("EXTRA B",f," ",grid.get_path()," cell=",record.cell," world=",at," owners=",owners," visible=",fog._visible_regions)
		check(leaks==0,"no wall arms belonging only to unknown regions B%d" % f)
		await capture("n230-edges-B%d" % f)
	print("N230_EDGE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)
func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name=="MentorGuide": child._automatic_dialogue=false)
