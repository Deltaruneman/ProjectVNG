extends "res://tests/basement_fixture_helpers.gd"
var fog: Node
var observations: Array = []
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n230-room-visibility.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_b3_arrival","story_basement_annex_opened","bsm1_room1","bsm1_room2","bsm1_room3","bsm2_room1","bsm2_room2","bsm2_room3","bsm3_boss"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	for f in [1,2,3]:
		var path := "res://levels/level_1/basement_%d.tscn" % f
		manager.change_stage(path,"f%d_start" % f,false)
		stage = await loaded(path)
		stage.player.invincible = true
		await ticks(35)
		stage.player.set_physics_process(false)
		fog = stage.get_node("ExplorationFog")
		check_mist_batches(f)
		check(not stage.camera_rig.wall_occlusion_fade_enabled,"low opaque walls retained B%d" % f)
		var main: Node = stage.get_node("B%d" % f)
		var gate_count := 0
		for room in main.get_children():
			if not "entry_gates" in room: continue
			for gate in room.entry_gates + room.exit_gates:
				if not is_instance_valid(gate): continue
				var normal: Vector3 = gate.global_basis.z.normalized()
				var a: int = fog._regions.region_at(gate.global_position-normal*2.1)
				var b: int = fog._regions.region_at(gate.global_position+normal*2.1)
				check(a>=0 and b>=0 and a!=b,"main doorway separates floor regions B%d %s" % [f,str(gate.get_path())])
				gate_count += 1
		check(gate_count == (5 if f==1 else (6 if f==2 else 2)),"all main floor thresholds audited B%d" % f)
		var room_name := "BossRoom" if f==3 else "Room1"
		var gate: Node3D = main.get_node(room_name+"/Gates/Exit1")
		var normal: Vector3 = gate.global_basis.z.normalized()
		var a: Vector3 = gate.global_position-normal*2.1
		var b: Vector3 = gate.global_position+normal*2.1
		a.y = 1.02; b.y = 1.02
		await place(a)
		await ticks(2)
		var room_region: int = fog._active_region
		var corridor_region: int = fog._regions.region_at(b)
		check(fog._regions.counts[room_region]>50,"whole room component active B%d" % f)
		check(floor_state(room_region,0) and floor_state(corridor_region,1),"room visible while corridor floor is concealed B%d" % f)
		var far := a
		for floor in fog._floors:
			if not floor.grid.is_visible_in_tree(): continue
			for point: Vector3 in floor.points:
				if fog._regions.regions.get(fog._regions.cell(point),-1) == room_region and point.distance_to(a)>far.distance_to(a): far = point
		check(far.distance_to(a)>15 and fog.is_visible_at(far),"whole current room visible beyond old15m radius B%d" % f)
		var prop: Node3D = room_prop(room_region)
		check(prop != null,"actual internal decorative prop in active room B%d" % f)
		var art: VisualInstance3D = prop_art(prop)
		check(art != null and art.layers != 0,"real internal prop visible in room B%d" % f)
		var torch: Light3D = room_light(room_region)
		check(torch != null and torch.light_cull_mask != 0,"actual room torch illuminates active room B%d" % f)
		await capture("n230-B%d-room" % f)
		await dynamic_content(b,a,f)
		# Before crossing, even B3 still has a real unvisited corridor.
		# Single-cell corner supports can inherit a diagonal room's mask.
		var prior_regions: Dictionary = fog._visible_regions.duplicate()
		var prior_masks := floor_masks()
		fog.reveal_region(AABB(Vector3(-200,-10,-200),Vector3(500,30,500)))
		fog._update_discovery(); fog._visibility_due = true; fog._update_visuals(1)
		check(prior_regions == fog._visible_regions and floor_state(corridor_region,1),"legacy cell reveal cannot unlock an unentered area B%d" % f)
		check(prior_masks == floor_masks(), "legacy reveal keeps every tile including corner supports B%d" % f)
		# Walk actual opened doorway in both directions using Player body and floor physics.
		await walk(PackedVector3Array([a,b]),"B%d room to corridor" % f)
		await ticks(3)
		check(fog._active_region == corridor_region,"crossing doorway changes active area B%d" % f)
		check(floor_state(room_region,0) and floor_state(corridor_region,0),"entered room stays visible when corridor is entered B%d" % f)
		check(art != null and art.layers != 0,"visited decoration remains visible after leaving room B%d" % f)
		check(torch != null and torch.light_cull_mask != 0,"visited room torch retains illumination B%d" % f)
		print("HISTORY_DIAG B",f," far=",far," history=",fog.is_discovered(far)," visible=",fog.is_visible_at(far)," active=",fog._active_region)
		check(fog.is_discovered(far) and fog.is_visible_at(far),"entered room remains visible from stored area vision B%d" % f)
		await capture("n230-B%d-corridor" % f)
		await walk(PackedVector3Array([b,a]),"B%d corridor to room" % f)
		await ticks(3)
		check(floor_state(room_region,0) and floor_state(corridor_region,0),"return keeps both entered regions visible B%d" % f)
		check(art.layers != 0 and torch.light_cull_mask != 0,"prop and torch restored on return B%d" % f)
		prop.hide()
		await place(b); await place(a); await ticks(2)
		check(not art.is_visible_in_tree(),"region visibility preserves authored hidden parent B%d" % f)
		prop.show()
		# Pause leaves a stable frame, not a second revealed area.
		var entered_masks := floor_masks()
		var entered_regions: Dictionary = fog._visible_regions.duplicate()
		paused = true
		await process_frame
		check(entered_masks == floor_masks() and entered_regions == fog._visible_regions,"pause preserves all area masks B%d" % f)
		paused = false
		var entered_snapshot: Dictionary = fog._visited_seeds.duplicate()
		manager.save_game()
		# Drop both in-memory references so only the real disk file can restore vision.
		fog._visited_seeds.clear()
		manager.flags.erase(fog._visited_key)
		manager.load_game()
		check(not entered_snapshot.is_empty() and manager.flags.get(fog._visited_key,{})==entered_snapshot,"real disk file restores entered-region seeds after memory is cleared B%d" % f)
		fog._update_discovery(); fog._visibility_due = true; fog._update_visuals(1)
		check(floor_state(room_region,0) and floor_state(corridor_region,0) and entered_masks == floor_masks() and entered_regions == fog._visible_regions,"live reload preserves entered areas and unknown masks B%d" % f)
		if f==1: await secret_visibility()
		manager.save_game()
		manager.change_stage(path,"f%d_start" % f,false)
		stage = await loaded(path)
		stage.player.invincible = true
		await ticks(20)
		stage.player.set_physics_process(false)
		fog = stage.get_node("ExplorationFog")
		check(floor_state(fog._regions.region_at(a),0) and floor_state(fog._regions.region_at(b),0),"new scene instance restores permanent entered-area vision B%d" % f)
		observations.append({"floor":f,"room_cells":fog._regions.counts[room_region],"corridor_cells":fog._regions.counts[corridor_region],"room_region":room_region,"corridor_region":corridor_region})
	await cinematic_visibility()
	FileAccess.open("user://n230-room-check-metrics.json",FileAccess.WRITE).store_string(JSON.stringify(observations,"  "))
	print("N230_ROOM_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func floor_masks() -> Array:
	var masks := []
	for floor in fog._floors: masks.append(floor.mask_image.get_data())
	return masks

func check_mist_batches(f: int) -> void:
	var total := 0
	var in_view := 0
	var camera: Camera3D = stage.camera_rig.camera
	var planes := camera.get_frustum()
	for floor in fog._floors:
		var tiles := 0
		for sheet: MultiMeshInstance3D in floor.fog.get_children():
			tiles += sheet.multimesh.instance_count
			var bounds: AABB = sheet.global_transform * sheet.get_aabb()
			var outside := false
			for plane in planes:
				if plane.distance_to(bounds.get_center()) > bounds.size.length() * 0.5:
					outside = true
					break
			if not outside: in_view += sheet.multimesh.instance_count
		check(tiles == 2 * floor.points.size(), "both mist layers cover each grid B%d" % f)
		total += tiles
	print("MIST_BOUNDS B%d candidate tiles %d/%d" % [f, in_view, total])
	check(in_view > 0 and in_view < total, "distant batches outside camera B%d" % f)

func floor_state(region: int, alpha: float) -> bool:
	var count := 0
	for floor in fog._floors:
		if not floor.grid.is_visible_in_tree(): continue
		for i in floor.points.size():
			var key: Vector3i = fog._regions.cell(floor.points[i])
			if fog._regions.regions.get(key,-1) != region: continue
			count += 1
			var cell := Vector2i(key.x, key.z) - (floor.mask_origin as Vector2i)
			var revealed := (floor.mask_image as Image).get_pixelv(cell).r
			if absf(float(floor.alpha[i])-alpha)>0.01 or absf(1.0-revealed-alpha)>0.01:
				print("FLOOR_DIAG ",floor.points[i]," region=",region," alpha=",floor.alpha[i]," wanted=",alpha)
				return false
	return count > 0

func room_prop(region: int) -> Node3D:
	for visual in fog._visuals:
		if not is_instance_valid(visual) or not visual is MeshInstance3D: continue
		var parent: Node = visual.get_parent()
		while parent != null and parent != stage:
			if "model" in parent and parent.get("model") != null and parent.is_visible_in_tree() and fog._regions.region_at(parent.global_position) == region: return parent
			parent = parent.get_parent()
	return null
func prop_art(prop: Node3D) -> VisualInstance3D:
	if prop == null: return null
	var queue: Array[Node] = [prop]
	while not queue.is_empty():
		var node: Node = queue.pop_back()
		if node is MeshInstance3D: return node
		queue.append_array(node.get_children(true))
	return null
func room_light(region: int) -> Light3D:
	for visual in fog._lights:
		if is_instance_valid(visual) and visual.is_visible_in_tree() and fog._regions.region_at(fog._visibility_point(visual)) == region: return visual
	return null
func dynamic_content(hidden: Vector3, shown: Vector3, f: int) -> void:
	var enemy: Node3D = load("res://scenes/enemies/arcane/evil_wizard_1.tscn").instantiate()
	stage.add_child(enemy)
	enemy.global_position = hidden
	enemy.set_physics_process(false)
	await ticks(2)
	check(enemy.get_node("Sprite3D").layers == 0 and bool(enemy.get_meta("mentor_fog_hidden",false)),"new hidden-room enemy and targeting flag concealed B%d" % f)
	var marker: Control = load("res://ui/chest_offscreen_indicator.gd").new()
	root.add_child(marker)
	marker.target = enemy
	marker._process(0)
	check(not marker.visible,"offscreen marker cannot reveal hidden target B%d" % f)
	var bullet := MeshInstance3D.new()
	bullet.mesh = SphereMesh.new()
	stage.get_node("Bullets").add_child(bullet)
	bullet.global_position = hidden
	await ticks(2)
	check(bullet.layers == 0,"projectile hidden in other region B%d" % f)
	bullet.global_position = shown
	enemy.global_position = shown
	await ticks(2)
	check(bullet.layers != 0 and enemy.get_node("Sprite3D").layers != 0 and not bool(enemy.get_meta("mentor_fog_hidden",true)),"moving projectile/enemy appear only on entering active area B%d" % f)
	enemy.global_position.y += 6
	await ticks(2)
	check(enemy.get_node("Sprite3D").layers != 0 and not bool(enemy.get_meta("mentor_fog_hidden",true)),"airborne enemy retains its current floor region B%d" % f)
	bullet.queue_free(); enemy.queue_free(); marker.queue_free()
	await ticks(2)
func secret_visibility() -> void:
	var hidden: Node3D = stage.get_node("B1_5")
	check(not hidden.visible,"authored secret root remains hidden before wall breaks")
	await place(Vector3(35,1,13))
	await ticks(3)
	var outside: int = fog._active_region
	var secret: int = fog._regions.region_at(Vector3(45,1,13))
	check(secret>=0 and secret!=outside,"breakable secret wall keeps independent room region")
	manager.flags["b1_secret_wall_broken"] = true
	stage.get_node("B1/HiddenGate_B1_5")._break_wall()
	await ticks(50)
	check(hidden.visible and floor_state(secret,1),"opening secret does not reveal it from neighboring room")
	await place(Vector3(45,1,13))
	await ticks(3)
	check(fog._active_region==secret and floor_state(secret,0) and floor_state(outside,0),"entering secret unlocks it and retains visited outside room")
	await capture("n230-secret-room")

func cinematic_visibility() -> void:
	await place(Vector3(23,1,-7))
	await ticks(3)
	var normal_region: int = fog._active_region
	# Controlled unentered-boss setup: old cell history must not confer room vision.
	var unseen: int = fog._regions.region_at(Vector3(24,1,20))
	fog._visited_seeds.erase(fog._regions.seed_key(unseen))
	manager.flags[fog._visited_key] = fog._visited_seeds
	fog._select_region(); fog._visibility_due=true; fog._update_visuals(1)
	var normal_visibility: Dictionary = fog._visible_regions.duplicate()
	var normal_seeds: Dictionary = fog._visited_seeds.duplicate()
	var boss: Node3D = load("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate()
	stage.add_child(boss)
	boss.global_position = Vector3(24,1,20)
	boss.set_physics_process(false)
	await ticks(2)
	var presenter: Node = boss.get_node("BossPresentation")
	presenter.set_process(false)
	check(boss.get_node("Sprite3D").layers == 0,"boss in adjacent room hidden before showcase")
	presenter._begin()
	check(paused and presenter.active and boss.get_node("Sprite3D").layers != 0,"native showcase synchronously reveals focused boss before pause")
	check(fog._visible_regions.size()<=normal_visibility.size()+1 and fog._visible_regions.has(normal_region),"cinematic focus cannot reveal unrelated regions")
	presenter.set_process(true)
	await ticks(30)
	check(stage.camera_rig.camera.global_position.distance_to(presenter._camera_transform.origin)>2,"actual cinematic camera moves to the visible boss region")
	await capture("n230-boss-focus")
	presenter._restore(false)
	check(not paused and fog._cinematic_actor == null and fog._visible_regions==normal_visibility and fog._visited_seeds==normal_seeds,"showcase releases focus without permanently visiting boss area")
	check(boss.get_node("Sprite3D").layers == 0 and floor_state(normal_region,0),"boss room concealed again after camera restores")
	boss.queue_free()
	await ticks(2)
	boss = load("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate()
	stage.add_child(boss)
	boss.global_position = Vector3(24,1,20)
	boss.set_physics_process(false)
	await ticks(2)
	presenter = boss.get_node("BossPresentation")
	presenter.set_process(false)
	presenter._begin()
	check(paused and fog._cinematic_actor != null,"abort case owns temporary cinematic region")
	boss.queue_free()
	await ticks(3)
	check(not paused and not stage.player.is_talking and fog._cinematic_actor == null and fog._visible_regions==normal_visibility and fog._visited_seeds==normal_seeds,"boss removal releases focus without visiting boss area")

func _quiet(scene: Node) -> void:
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
