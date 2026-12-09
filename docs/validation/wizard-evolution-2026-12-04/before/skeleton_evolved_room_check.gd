extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "N204" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n204-room.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "bsm3_boss", "story_basement_annex_opened"]: manager.flags[flag] = true
	var path := "res://levels/level_1/basement_2.tscn"
	manager.change_stage(path, "f2_start", false)
	stage = await loaded(path)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	check(get_first_node_in_group("control_guide") == null and not stage.player.get_node("Hud").has_node("GuideLayer"), "legacy guide and question button are absent from actual B2 HUD")
	stage.player.invincible = true
	var room = stage.get_node("B2/Expansion/SealedArchive")
	await place(Vector3(-11, 1.2, 45))
	for frame in 600:
		if room.wave_spawner._pending_spawns == 0 and room.enemies.get_child_count() == 4: break
		await ticks(1)
	check(room._locked_in and room.wave_spawner._started, "native B2 room trigger starts evolved encounter")
	check(room.enemies.get_child_count() == 4 and room.wave_spawner._remaining.size() == 4, "native B2 spawns all four enemies")
	var warrior_count := 0
	var mage_count := 0
	var duelist_count := 0
	for enemy in room.enemies.get_children():
		if enemy.scene_file_path.ends_with("skeleton_grandwarrior.tscn"): warrior_count += 1
		if enemy.scene_file_path.ends_with("skeleton_grandmage.tscn"): mage_count += 1
		if enemy.scene_file_path.ends_with("evil_wizard_2.tscn"): duelist_count += 1
		check(enemy._combat_room == room and enemy.health > 0, "spawned variant is alive and room-bound")
	check(warrior_count == 2 and mage_count == 1 and duelist_count == 1, "native B2 contains two Grand Warriors, one Grand Mage and original duelist")
	for gate in room.entry_gates: check(not gate.is_open, "B2 native gates contain evolved fight")
	await capture("n204-b2-native-wave")
	for enemy in room.enemies.get_children(): lethal(enemy)
	await ticks(180)
	check(room.is_cleared and manager.flags.get(room.clear_flag, false), "native deaths clear the original room ID")
	check(room.wave_spawner._completed and room.enemies.get_child_count() == 0, "wave completes only after all native death animations")
	for gate in room.entry_gates: check(gate.is_open, "gates reopen after evolved wave")
	check(room.clear_reward.get_child_count() == 0, "normal evolved encounter preserves existing boss-only chest policy")
	var rewards = stage.get_node("ArcanaRewards")
	rewards.scan_rooms()
	check(rewards.pending.count(room.clear_flag) == 1, "normal evolved encounter retains one native Arcana reward")
	rewards.scan_rooms()
	check(rewards.pending.count(room.clear_flag) == 1, "repeated reward scan does not duplicate the offer")
	manager.save_game()
	manager.change_stage(path, "f2_start", false)
	stage = await loaded(path)
	room = stage.get_node("B2/Expansion/SealedArchive")
	check(room.is_cleared and room.enemies.get_child_count() == 0, "reloaded completed encounter does not respawn evolved enemies")
	check(room.clear_reward.get_child_count() == 0, "reload preserves boss-only chest policy")
	stage.get_node("ArcanaRewards").scan_rooms()
	check(stage.get_node("ArcanaRewards").pending.count(room.clear_flag) == 1, "reload retains one unclaimed native Arcana offer")
	print("N204_ROOM_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
