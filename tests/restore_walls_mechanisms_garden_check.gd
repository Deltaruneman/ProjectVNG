extends "res://tests/basement_fixture_helpers.gd"

func load_floor(f: int) -> void:
	var path := "res://levels/level_1/basement_%d.tscn" % f
	manager.change_stage(path, "f%d_start" % f, false)
	stage = await loaded(path)
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	await ticks(20)

func quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	var story := scene.get_node_or_null("BasementStory")
	if story != null: story.set_process(false)
	scene.child_entered_tree.connect(func(child: Node):
		if child.name == "MentorGuide": child._automatic_dialogue = false)

func walls(f: int) -> void:
	check(is_equal_approx(stage.camera_rig.dungeon_wall_visual_height, 3), "B%d restored wall height setting" % f)
	var count := 0
	var highest := 0.0
	for grid in stage.camera_rig._wall_occlusion._grids:
		if grid.name != "Wall": continue
		for record in stage.camera_rig._wall_occlusion._grids[grid].records:
			var bounds: AABB = record.node.transform * record.node.mesh.get_aabb()
			highest = maxf(highest, bounds.size.y)
			count += 1
	check(count > 100 and highest > 2.99 and highest <= 3.01, "B%d actual rendered walls3m" % f)
	var grid: GridMap = stage.get_node("B%d/World/Wall" % f)
	check(grid.get_used_cells().size() > 100 and grid.collision_layer != 0, "B%d source solid collision retained" % f)

func activate(room: Node, index: int) -> void:
	var control = room.get_node("Control%d" % (index + 1))
	await place(control.global_position + Vector3(0, 0.2, 1.2))
	check(control._someone_can_interact(), "restored mechanism real F eligible")
	await press_f()
	await ticks(8)
	check(room.activated.has(index) and control._lit, "F changes persistent seal and light")

func run() -> void:
	if not "ArcanaVisualTrial-" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(quiet)
	root.get_node("SaveSystem").save_path = "user://restore-walls-puzzle-garden.json"
	manager.reset()
	Engine.time_scale = 2
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_basement_annex_opened", "bsm1_room2", "bsm1_room3", "bsm2_room1", "bsm2_room2", "bsm2_room3", "bsm3_boss"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	for f in [1, 2]:
		await load_floor(f)
		walls(f)
		var node_path := "B%d/Expansion/%s" % [f, "WardenStores" if f == 1 else "RitualStudy"]
		var room = stage.get_node(node_path)
		check(room.seal_count == f and not room.has_node("Boxes"), "B%d restored original mechanism composition" % f)
		check(not room.is_cleared and room.clear_reward.get_child_count() == 0, "no reward before mechanism")
		check(room.get_node("Control1").lever == (f == 1), "only B1 uses lever")
		if f == 2: check(not room.get_node("Control2").lever, "B2 second seal has no lever")
		await activate(room, 0)
		if f == 2:
			check(not room.is_cleared and room.clear_reward.get_child_count() == 0, "one of two seals cannot complete")
			manager.save_game()
			manager.flags.erase(room._seal_key(0))
			manager.load_game()
			await load_floor(f)
			room = stage.get_node(node_path)
			check(room.activated.has(0) and not room.activated.has(1) and not room.is_cleared, "partial original seal survives disk/reload")
			await activate(room, 1)
		check(room.is_cleared and manager.is_door_unlocked(room.clear_flag), "legacy completion flag preserved")
		check(room.clear_reward.get_child_count() == 1, "exactly one legacy reward chest")
		check(not room.activate(0) and room.clear_reward.get_child_count() == 1, "repeat activation cannot duplicate reward")
		await capture("restore-mechanism-b%d" % f)
		var reward: String = room.clear_reward_chest_id
		manager.flags["chest_loot:" + reward] = {"items":[], "claimed":[]}
		manager.save_game()
		await load_floor(f)
		room = stage.get_node(node_path)
		check(room.is_cleared and room.clear_reward.get_child_count() == 0, "completed/opened old reward does not respawn")
	manager.flags.erase("bsm3_boss")
	await load_floor(3)
	walls(3)
	var guide = stage.get_node("RouteGuide")
	guide._update_goal()
	check(not guide._arrow.visible and not guide._door.visible and not guide._label.visible, "Garden route hidden before native B3 victory")
	var closed_path: PackedVector3Array = stage.get_node("B3/Pathfinder").find_path(Vector3(35,1,19),Vector3(63,1,19))
	check(closed_path.is_empty(), "closed native B3 gate still blocks navigation")
	await place(Vector3(24, 1.2, 20))
	var room = stage.get_node("B3/BossRoom")
	await wait_wave(room)
	var fairy = room.enemies.get_child(0)
	for frame in 1800:
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		if fairy.get_node("BossPresentation").completed: break
		await ticks(1)
	check(fairy.get_node("BossPresentation").completed, "actual Fairy intro/showcase complete")
	fairy.phase = 2
	fairy.shield_hits = 0
	fairy.state = &"idle"
	fairy.invincible = false
	lethal(fairy)
	for frame in 1800:
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		if room.is_cleared and not paused and not stage.player.is_talking: break
		await ticks(1)
	check(room.is_cleared and manager.is_door_unlocked("bsm3_boss"), "terminal native damage/cinematic sets actual victory")
	await place(Vector3(35, 1.2, 19))
	guide._update_goal()
	check(guide._arrow.visible and guide._door.visible and guide._label.text.contains("Garden"), "Garden arrow appears after native B3 victory")
	check(guide.current_target.global_position.distance_to(Vector3(68,1,19)) < 0.1, "cue targets actual Garden exit")
	await capture("restore-garden-arrow-after-victory")
	stage.player.is_talking = true
	guide._update_goal()
	check(not guide._arrow.visible and not guide._label.visible, "route hidden while talking")
	stage.player.is_talking = false
	stage.player.health = 0
	guide._update_goal()
	check(not guide._arrow.visible, "route hidden while dead")
	stage.player.health = 10
	paused = true
	guide._update_goal()
	check(not guide._arrow.visible, "route hidden while paused")
	paused = false
	manager.save_game()
	manager.flags.erase("bsm3_boss")
	manager.load_game()
	await load_floor(3)
	await place(Vector3(35, 1.2, 19))
	guide = stage.get_node("RouteGuide")
	guide._update_goal()
	check(guide._arrow.visible and manager.is_door_unlocked("bsm3_boss"), "completed disk save restores Garden arrow")
	var finder = stage.get_node("B3/Pathfinder")
	var path: PackedVector3Array = finder.find_path(stage.player.global_position,Vector3(63,1.2,19))
	check(path.size() > 3, "navigable native path through unlocked gate")
	await walk(PackedVector3Array([stage.player.global_position, Vector3(43,1.2,19), Vector3(53,1.2,19), Vector3(63,1.2,19)]), "actual movement through B3 gate toward Garden")
	await capture("restore-garden-corridor")
	await place(Vector3(68,1.2,19))
	stage = await loaded("res://levels/level_1/garden.tscn")
	check(stage != null and stage.scene_file_path.ends_with("garden.tscn"), "actual exit overlap reaches Garden")
	print("RESTORE_WALLS_MECHANISMS_GARDEN_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
