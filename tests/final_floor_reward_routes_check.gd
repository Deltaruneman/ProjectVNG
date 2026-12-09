extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	root.get_node("SaveSystem").save_path = "user://n216-floor-routes.json"
	manager.reset()

	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_b3_arrival","story_basement_annex_opened","story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen"]:
		manager.flags[flag] = true
	manager.stage_changed.connect(_suppress_auto)
	var b1 := "res://levels/level_1/basement_1.tscn"
	manager.flags["b1_practice_v2"] = {"step":9}
	manager.change_stage(b1,"f1_start",false)
	stage = await route_loaded(b1)
	var b2 := "res://levels/level_1/basement_2.tscn"
	manager.change_stage(b2,"f2_start",false)
	stage = await route_loaded(b2)
	var rewards: Node = stage.get_node("ArcanaRewards")
	for name in ["Room1","Room2"]:
		manager.flags[stage.get_node("B2/" + name).clear_flag] = true
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "B2 ordinary main rooms cannot grant inscriptions")
	var boss_id: String = stage.get_node("B2/Room3").clear_flag
	manager.flags[boss_id] = true
	rewards.scan_rooms()
	check(rewards.pending == [boss_id], "actual B2 final-room flag queues exactly one floor reward")
	rewards.scan_rooms()
	check(rewards.pending == [boss_id], "B2 repeated scans cannot duplicate floor reward")
	var b3 := "res://levels/level_1/basement_3.tscn"
	manager.change_stage(b3,"f3_start",false)
	stage = await route_loaded(b3)
	rewards = stage.get_node("ArcanaRewards")
	manager.flags["story_dark_fairy_defeat"] = true
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "early Fairy defeat dialogue flag does not grant reward before native completion")
	boss_id = stage.get_node("B3/BossRoom").clear_flag
	manager.flags[boss_id] = true
	rewards.scan_rooms()
	check(rewards.pending == [boss_id], "actual Fairy room completion queues reward")
	var castle := "res://levels/level_1/castle.tscn"
	manager.change_stage(castle,"",false)
	stage = await route_loaded(castle)
	rewards = stage.get_node("ArcanaRewards")
	var first_id: String = stage.get_node("UndeadExecutionerReward").clear_flag
	manager.flags[first_id] = true
	rewards.scan_rooms()
	check(rewards.pending == [first_id], "static Castle F1 boss grants reward without needing a wave-provider group")
	var necro_id: String = stage.get_node("NecromancerReward").clear_flag
	manager.flags[necro_id] = true
	rewards.scan_rooms()
	check(rewards.pending == [first_id], "Castle F2 boss alone cannot grant final-floor reward before chamber completion")
	for letter in ["A","B","C"]:
		manager.flags[stage.get_node("F2/Rooms/Room" + letter).clear_flag] = true
	var final_id: String = stage.get_node("F2/Rooms/RoomC").clear_flag
	rewards.scan_rooms()
	check(rewards.pending == [first_id,final_id], "Castle F2 native final chamber plus boss and prior chambers grants one separate reward")
	var cb2 := "res://levels/level_1/castle_b2.tscn"
	manager.change_stage(cb2,"castle_b2_entry",false)
	stage = await route_loaded(cb2)
	rewards = stage.get_node("ArcanaRewards")
	for room in ["Hall","Armory","Archives","Observatory","Sanctum"]:
		manager.flags[stage.get_node("Rooms/" + room).clear_flag] = true
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "five CastleB2 elite rooms without an authored boss do not invent a boss reward")
	print("N216_ROUTES_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func _suppress_auto(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false) # This lane checks real scene flag contracts; live auto UI has its own lane.
	var story := scene.get_node_or_null("BasementStory")
	if story != null: story.set_process(false)


func route_loaded(path: String) -> Node:
	for i in 1800:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks(4)
			return manager.current_stage
		await ticks(1)
	print("ROUTE_STATE ",manager.current_stage.scene_file_path if is_instance_valid(manager.current_stage) else "null"," changing=",manager.is_changing()," paused=",paused)
	check(false,"native route scene loaded " + path)
	quit(2)
	return null


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
