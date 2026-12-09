extends "res://tests/basement_fixture_helpers.gd"
const B2 := "res://levels/level_1/castle_b2.tscn"
func run() -> void:
	if not "BossN199" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n199-gates.json"
	manager.reset()
	manager.flags["castle_b2_sanctum"] = true
	manager.change_stage(B2, "castle_b2_entry", false)
	stage = await loaded(B2)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	var room = stage.get_node("Rooms/Sanctum")
	await place(Vector3(54,1.2,4))
	check(room.is_cleared, "saved Sanctum restored cleared")
	for gate in room.entry_gates:
		check(gate.is_open and gate._shape.disabled, "cleared Sanctum gate open: " + str(gate.name))
	var north = room.get_node("Gates/N") if room.has_node("Gates/N") else room.entry_gates[-1]
	var tower = stage.get_node("TowerGate")
	print("N199_GATE_SEPARATION=", tower.global_position.distance_to(north.global_position))
	await capture("n199-sanctum-before-or-after")
	check(not tower.is_open, "global tower lock still requires five rooms")
	if "--baseline" in OS.get_cmdline_user_args():
		check(tower.global_position.distance_to(north.global_position) <= 2.1, "baseline adjacent global lock reproduced")
	else:
		check(tower.global_position.distance_to(north.global_position) >= 8.0, "global gate visually separated from cleared room exit")
		await probe(north,false,"cleared north exit")
		await probe(tower,true,"incomplete global lock")
		check(room.clear_reward.get_child_count() == 0,"normal room has no restored combat chest")
		check(stage.get_node("TowerProgress/Status").text.contains("1/5"),"visible global clearance count")
		for other in stage.get_node("Rooms").get_children(): other._complete(false)
		await ticks(30)
		check(tower.is_open and manager.flags.get("castle_b2_cleared",false),"all five room clears open global gate")
		await probe(tower,false,"all-clear tower")
		check(stage.get_node("TowerProgress/Status").text.contains("đã mở"),"visible all-clear feedback")
	if not "--baseline" in OS.get_cmdline_user_args():
		# Existing rolled ordinary-room loot survives the new no-new-chest policy.
		var key := "chest_loot:castle_b2_sanctum"
		manager.flags[key] = {"items":["starter_blade"],"claimed":["1","2","3","4","5","6","7","8","9","10"]}
		manager.save_game()
		manager.load_game()
		manager.change_stage(B2,"castle_b2_entry",false)
		stage = await loaded(B2)
		check(manager.flags[key].items == ["starter_blade"],"legacy normal-room loot roll retained unchanged")
		check(stage.get_node("Rooms/Sanctum").clear_reward.get_child_count() == 0,"legacy roll never recreates ordinary chest")
		var drops := get_nodes_in_group("chest_drops").filter(func(drop):return drop.reward_key == key)
		check(drops.size() == 1,"legacy unclaimed item restored through native Stage pending-loot path")
		load("res://levels/objects/experience_point/floor_clear_chest.gd").restore_pending(stage)
		check(get_nodes_in_group("chest_drops").filter(func(drop):return drop.reward_key == key).size() == 1,"repeated pending restore cannot duplicate old item")
		var portal = Node3D.new()
		portal.set_script(load("res://levels/objects/door/clear_portal.gd"))
		var enemies := Node3D.new()
		portal.add_child(enemies)
		enemies.add_child(load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate())
		var reward := Marker3D.new()
		portal.add_child(reward)
		portal.encounters = enemies
		portal.clear_reward = reward
		portal.clear_flag = "n199_legacy_normal"
		manager.flags[portal.clear_flag] = true
		stage.add_child(portal)
		await ticks(3)
		check(portal._opened and reward.get_child_count() == 0,"legacy static normal encounter opens without chest on restore")
	print("N199_GATE_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
