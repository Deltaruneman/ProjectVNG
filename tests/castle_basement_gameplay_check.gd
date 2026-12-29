extends SceneTree
var manager: Node
var checks := 0
var failures := 0
const BASE := "res://levels/level_1/"
var arrivals: Array = []

func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(240.0, true, false, true).timeout
	push_error("N180 fixture timeout")
	quit(2)
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame
func stage_ready(path: String) -> Node:
	for i in 1800:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks(2)
			return manager.current_stage
		await process_frame
	check(false, "stage loaded " + path)
	quit(2)
	return null
func arrival(stage: Node) -> void:
	arrivals.append([stage.scene_file_path, manager.checkpoint_stage, manager.checkpoint_id])
func skip_story() -> void:
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_garden_first_arrival_seen", "story_garden_castle_door_seen", "story_castle_first_arrival_seen", "story_castle_executioner_intro_seen", "story_castle_necromancer_intro_seen"]:
		manager.flags[key] = true
func go(file: String, spawn := "", keep := true) -> Node:
	manager.change_stage(BASE + file + ".tscn", spawn, keep)
	return await stage_ready(BASE + file + ".tscn")
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://n180-" + label + ".png")
func cross_gate(gate: Node3D, blocked: bool, label: String) -> void:
	var actor = manager.current_stage.player
	var before: Vector3 = actor.global_position
	actor.global_position = gate.to_global(Vector3(0, 0.2, -2))
	actor.velocity = Vector3.ZERO
	await ticks(2)
	var hit = actor.move_and_collide(gate.global_basis * Vector3(0, 0, 4))
	check((hit != null) == blocked, label + (" blocks physical Player" if blocked else " allows physical Player"))
	actor.global_position = before
	await ticks(2)
func lethal(actor: Node) -> void:
	actor.invincible = false
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0)
func die_floor(file: String, id: String) -> void:
	var actor = manager.current_stage.player
	actor.invincible = false
	actor.is_invulnerable = false
	actor._brimstone_grace_remaining = 0.0
	lethal(actor)
	check(actor.health == 0.0, file + " actual lethal hit")
	for i in 1800:
		if is_instance_valid(manager.current_stage) and manager.current_stage.player != actor and not manager.is_changing(): break
		await ticks(1)
	var stage = manager.current_stage
	check(stage.scene_file_path == BASE + file + ".tscn" and stage.player != actor, file + " death reloads destination floor")
	var cp = stage.find_child("Checkpoint_start", true, false)
	check(stage.player.global_position.distance_to(cp.get_node("Spawn").global_position) < 0.8, file + " respawns at authored checkpoint")
	check(manager.checkpoint_id == id, file + " checkpoint preserved on death")
func run_room(room: Node, label: String) -> void:
	var stage = manager.current_stage
	var actor = stage.player
	actor.set_physics_process(false)
	actor.invincible = true
	actor.global_position = room.get_node("Trigger").global_position + Vector3(0,-0.8,0)
	stage.camera_rig.snap_to_target()
	await ticks(5)
	check(room._locked_in and room.wave_spawner._started, label + " physical trigger starts finite encounter")
	for gate in room.entry_gates + room.exit_gates:
		check(not gate.is_open, label + " gates close")
		await cross_gate(gate, true, label + " " + gate.name)
	var observed := {}
	for i in 3200:
		if room.is_cleared: break
		if label == "F2-C" and room.wave_spawner._completed and not room.is_cleared:
			check(not room.entry_gates[0].is_open, "C stays locked after waves while its authored boss lives")
			var necromancer = stage.get_node_or_null("NecromancerEncounter/Necromancer")
			if necromancer != null:
				check(necromancer._combat_room == room and GridPathfinder.find(necromancer) == stage.get_node("NecromancerEncounter/Pathfinder"), "existing Necromancer belongs to F2 chamber/navigation")
				lethal(necromancer)
				await ticks(5)
				check(manager.flags.get("castle_necromancer_defeated",false) and stage.get_node("NecromancerRewardSpawn").get_child_count() == 1, "actual Necromancer defeat preserves existing boss flag and one chest")
		var wave = room.wave_spawner
		if not wave._spawning_wave and wave._pending_spawns == 0 and not wave._remaining.is_empty():
			var index: int = wave._active_wave
			if not observed.has(index):
				observed[index] = true
				check(wave._remaining.size() > 0, label + " wave " + str(index+1) + " real enemies")
				for enemy in room.enemies.get_children():
					if enemy.health > 0:
						check(enemy._combat_room == room and GridPathfinder.find(enemy) == stage.get_node("F2/Pathfinder"), label + " native awareness/pathfinder")
				if index == 0:
					stage.get_node("ArcanaRewards").scan_rooms()
					check(is_instance_valid(room.wave_spawner._wave_label), label + " native wave announcement")
					await capture(label + "-wave")
			for enemy in room.enemies.get_children():
				if enemy.health > 0: lethal(enemy)
		await ticks(2)
	check(room.is_cleared and observed.size() == 3, label + " all three waves complete through lethal damage")
	await ticks(5)
	for gate in room.entry_gates + room.exit_gates:
		check(gate.is_open, label + " gates reopen")
		await cross_gate(gate, false, label + " " + gate.name)
	stage.get_node("ArcanaRewards").scan_rooms()
	check(room.clear_flag in stage.get_node("ArcanaRewards").pending, label + " native inscription reward queued")
	await capture(label + "-clear")
	var reward: Node = stage.get_node("NecromancerRewardSpawn") if label == "F2-C" else room.clear_reward
	if label != "F2-C":
		check(reward.get_child_count() == 0, label + " ordinary room grants no chest")
		return
	check(room.clear_reward == null and reward.get_child_count() == 1, label + " only NightBorne grants a chest")
	if reward.get_child_count() != 1:
		return
	var chest = reward.get_child(0)
	chest._open()
	await ticks(45)
	check(manager.flags.has("chest_loot:" + room.clear_reward_chest_id), label + " actual chest open saved once")

func run() -> void:
	if not "N180" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n180-fixture.json"
	manager.reset()
	skip_story()
	manager.stage_changed.connect(arrival)
	Engine.time_scale = 3.0
	if OS.get_cmdline_user_args().has("--edge-checks"):
		await edge_checks()
		print("N180_EDGE_CHECKS=",checks," FAILURES=",failures)
		quit(0 if failures == 0 else 1)
		return
	var stage = await go("basement_1", "", false)
	check(arrivals.back()[2] == "f1_start", "B1 saves checkpoint before stage_changed/physics contact")
	stage.player.health = 2.5
	manager.gold = 77
	var uid: String = manager.grant_item("sky_rune")
	stage = await go("basement_2")
	check(arrivals.back()[2] == "f2_start", "B2 saves checkpoint before contact/F")
	check(stage.player.health == 2.5, "B2 arrival preserves fractional carried HP")
	check(manager._checkpoint_progress.gold == 77 and manager._checkpoint_progress.inventory.items.has(uid), "B2 arrival captures carried inventory/gold")
	manager.gold = 88
	await die_floor("basement_2", "f2_start")
	check(manager.gold == 77 and manager.inventory.items.has(uid), "B2 death rolls back to arrival snapshot")
	stage = await go("basement_3")
	check(arrivals.back()[2] == "f3_start", "B3 saves checkpoint before contact/F")
	await die_floor("basement_3", "f3_start")
	manager.return_to_main_menu()
	for i in 1600:
		if current_scene != null and current_scene.scene_file_path == "res://ui/main_menu.tscn" and not manager.is_changing(): break
		await process_frame
	manager.continue_game()
	stage = await stage_ready(BASE + "basement_3.tscn")
	check(manager.checkpoint_stage == stage.scene_file_path and manager.checkpoint_id == "f3_start", "save/load Continue returns to B3")
	stage = await go("garden", "garden_from_basement")
	check(manager.checkpoint_id == "f3_start", "Garden arrival does not auto checkpoint")
	manager.gold = 99
	stage = await go("basement_3", "b3_from_garden")
	check(manager._checkpoint_progress.gold == 99, "return from Garden refreshes same B3 checkpoint snapshot")
	stage = await go("garden", "garden_from_basement")
	var door = stage.get_node("Transitions/Door_to_castle")
	check(not door.coming_soon, "Garden Castle door enabled")
	door._on_interacted()
	stage = await stage_ready(BASE + "castle.tscn")
	check(arrivals.back()[2] == "f3_start", "Castle registration leaves checkpoint rules unchanged")
	check(stage.name == "Stage" and not stage.has_node("F2/EnemyZones"), "Castle uses factory-compatible Stage without duplicate zone spawns")
	check(stage.get_node("F2/Pathfinder").point_count() > 0 and stage.get_node("F1Pathfinder").point_count() > 0, "Castle native navigation graphs nonempty")
	check(stage.has_node("NecromancerEncounter/Necromancer"), "existing Necromancer retained")
	var boss = stage.get_node("UndeadExecutionerEncounter/UndeadExecutioner")
	var arena = stage.get_node("UndeadExecutionerReward")
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	stage.player.global_position = Vector3(63,1.2,32)
	stage.camera_rig.snap_to_target()
	await ticks(8)
	check(arena._locked_in and boss._combat_room == arena, "F1 physical entry locks existing boss arena")
	for gate in arena.entry_gates: await cross_gate(gate, true, "F1 " + gate.name)
	await capture("f1-boss-lock")
	lethal(boss)
	await ticks(20)
	check(arena.is_cleared and manager.flags.get("castle_executioner_defeated",false), "actual existing boss lethal defeat clears arena")
	check(arena.clear_reward.get_child_count() == 1, "existing F1 boss reward ID yields one chest")
	for gate in arena.entry_gates + arena.exit_gates: check(gate.is_open, "F1 boss clear opens " + gate.name)
	check(arena.exit_gates[0]._shape.disabled, "F1 stair gate releases its collision before real stair traversal")
	# Real Player automatic stair route, driven through the existing entrance.
	stage.player.set_physics_process(true)
	stage.player.global_position = Vector3(7,1.1,47)
	await ticks(8)
	stage.get_node("F1/Stairs/AutoClimb")._climb()
	for i in 500:
		if stage.player.global_position.y > 8.7 and stage.player.can_interact(): break
		await ticks(1)
	check(stage.player.global_position.y > 8.7, "real automatic stairs reach F2 after boss gate opens")
	stage.player.set_physics_process(false)
	for letter in ["A","B","C"]:
		await run_room(stage.get_node("F2/Rooms/Room" + letter), "F2-" + letter)
	check(manager.is_door_unlocked("castle_f2_cleared") and not stage.get_node("F2/Transitions/Door_to_next").is_locked(), "all F2 rooms unlock existing future-floor door")
	manager.set_checkpoint(stage.scene_file_path, "castle_f2_start")
	stage = await go("castle", "castle_f2_start", false)
	await ticks(20)
	check(stage.current_level() == 1 and stage.player.position.y > 8.5, "existing Castle F2 checkpoint remains usable")
	for letter in ["A","B","C"]:
		var room = stage.get_node("F2/Rooms/Room" + letter)
		check(room.is_cleared and room.wave_spawner._completed and room.enemies.get_child_count() == 0, "F2 " + letter + " reload does not repeat waves")
	check(stage.get_node("UndeadExecutionerEncounter").get_child_count() == 0, "boss clear persists without duplicate boss")
	await capture("f2-reload")
	# Refuse invalid destination before overwriting a good checkpoint.
	var previous: String = manager.checkpoint_stage
	stage = await go("basement_2", "missing_spawn")
	check(manager.checkpoint_stage == previous, "invalid arrival does not overwrite good checkpoint")
	print("N180_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func edge_checks() -> void:
	var stage = await go("basement_1", "", false)
	await die_floor("basement_1", "f1_start")
	# Resume a partial Castle fight through ordinary death, using the existing manual checkpoint.
	manager.flags["castle_executioner_defeated"] = true
	stage = await go("castle", "castle_f2_start", false)
	manager.set_checkpoint(stage.scene_file_path, "castle_f2_start")
	var room = stage.get_node("F2/Rooms/RoomA")
	stage.player.global_position = Vector3(22,9.2,32)
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	await ticks(6)
	for i in 600:
		if not room.wave_spawner._remaining.is_empty(): break
		await ticks(1)
	check(room._locked_in and not room.wave_spawner._remaining.is_empty() and not room.is_cleared, "partial Castle fight has live wave and closed gates")
	var old = stage.player
	old.set_physics_process(true)
	old.ice_shield = 0
	await ticks(3)
	old.invincible = false
	old.is_invulnerable = false
	old._brimstone_grace_remaining = 0.0
	lethal(old)
	check(old.health == 0.0, "partial Castle actual lethal hit")
	for i in 1200:
		if is_instance_valid(manager.current_stage) and manager.current_stage.player != old and not manager.is_changing(): break
		await ticks(1)
	stage = manager.current_stage
	room = stage.get_node("F2/Rooms/RoomA")
	check(stage.player != old and stage.player.position.y > 8.5 and manager.checkpoint_id == "castle_f2_start", "Castle death uses existing F2 checkpoint")
	check(not room.is_cleared and not room._locked_in and not room.wave_spawner._started and room.enemies.get_child_count() == 0, "unfinished Castle waves reset without false clear or duplicate enemies")
	check(room.entry_gates[0].is_open and not room.exit_gates[0].is_open, "unfinished room reload restores entry open and exit locked")
	# Old whole-floor clears still open the authored exit after the room migration.
	manager.flags["castle_f2_cleared"] = true
	stage = await go("castle", "castle_f2_start", false)
	await ticks(8)
	for letter in ["A","B","C"]:
		var restored = stage.get_node("F2/Rooms/Room" + letter)
		check(restored.is_cleared and restored.wave_spawner._completed, "old whole-floor clear migrates chamber " + letter)
	check(not stage.get_node("F2/Transitions/Door_to_next").is_locked(), "old all-clear save keeps future exit unlocked")
