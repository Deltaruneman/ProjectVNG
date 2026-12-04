extends SceneTree
## Controlled rendered map/encounter regression; uses only a disposable user directory.
var manager: Node
var stage: Node
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()

func watchdog() -> void:
	await create_timer(300, true, false, true).timeout
	push_error("N187 fixture timeout")
	quit(2)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame

func loaded(path: String) -> Node:
	for i in 2400:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks(5)
			return manager.current_stage
		await process_frame
	check(false, "loaded " + path)
	quit(2)
	return null

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://n187-" + label + ".png")

func place(at: Vector3) -> void:
	stage.player.global_position = at
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await ticks(5)

func press_f() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.physical_keycode = KEY_F
	key.pressed = true
	Input.parse_input_event(key)
	await ticks(1)
	key = InputEventKey.new()
	key.keycode = KEY_F
	key.physical_keycode = KEY_F
	key.pressed = false
	Input.parse_input_event(key)
	await ticks(2)

func lethal(actor: Node) -> void:
	actor.invincible = false
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0)

func walk(points: PackedVector3Array, label: String) -> void:
	var destination := points[-1]
	var actor = stage.player
	actor.set_physics_process(true)
	actor.movement_speed = 12
	for i in 120:
		if actor.is_on_floor() and actor.can_interact() and actor.fsm.current_state.name.to_lower() in ["idle", "run"]: break
		await ticks(1)
	check(actor.start_automatic_stairs(points), label + " native movement starts")
	for i in 2400:
		if not actor.is_climbing_stairs(): break
		await ticks(1)
	check(actor.global_position.distance_to(destination) < 0.55, label + " physically arrives " + str(actor.global_position))
	check(actor.is_on_floor(), label + " grounded on authored tiles")
	actor.set_physics_process(false)

func probe(gate: Node3D, blocked: bool, label: String) -> void:
	var actor = stage.player
	var previous: Vector3 = actor.global_position
	actor.global_position = gate.to_global(Vector3(0, 0.2, -2))
	await ticks(2)
	var hit = actor.move_and_collide(gate.global_basis * Vector3(0, 0, 4))
	check((hit != null) == blocked, label + " physical gate")
	actor.global_position = previous
	await ticks(2)

func wait_wave(room: Node) -> void:
	for i in 1200:
		if not room.wave_spawner._spawning_wave and not room.wave_spawner._remaining.is_empty(): return
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		await ticks(1)
	check(false, str(room.name) + " wave becomes live")

func finish_dialogue() -> void:
	var dialogue = root.get_node("Dialogic")
	for i in 300:
		if dialogue.current_timeline == null: return
		if dialogue.current_state == 3: dialogue.Choices.select_choice(1)
		elif dialogue.current_state == 1: dialogue.Text.skip_text_reveal()
		elif dialogue.current_state == 0: dialogue.handle_next_event()
		await ticks(1)
	check(false, "native boss introduction finishes")

func fight(room: Node) -> void:
	var label: String = room.name
	check(room._locked_in and room.wave_spawner._started, label + " actual overlap starts native encounter")
	for gate in room.entry_gates:
		check(not gate.is_open, label + " locks both entrances")
		await probe(gate, true, label)
	var waves := {}
	for i in 1800:
		if room.is_cleared: break
		var provider = room.wave_spawner
		if not provider._spawning_wave and provider._pending_spawns == 0 and not provider._remaining.is_empty():
			if not waves.has(provider._active_wave):
				waves[provider._active_wave] = true
				check(provider._remaining.size() == (3 if provider._active_wave == 0 else 4), label + " finite authored wave size")
				for enemy in room.enemies.get_children():
					if enemy.health > 0:
						check(enemy._combat_room == room and GridPathfinder.find(enemy) == stage.get_node("B" + str(floor_number()) + "/Pathfinder"), label + " native AI room/pathfinder")
				stage.get_node("ArcanaRewards").scan_rooms()
				check(stage.get_node("ArcanaRewards")._encounter.visible, label + " native encounter HUD")
				await capture(label + "-wave" + str(provider._active_wave + 1))
			for enemy in room.enemies.get_children():
				if enemy.health > 0: lethal(enemy)
		await ticks(2)
	check(room.is_cleared and waves.size() == 2, label + " both waves clear through actual damage")
	await ticks(5)
	for gate in room.entry_gates:
		check(gate.is_open, label + " both entrances reopen")
		await probe(gate, false, label)
	check(room.clear_reward.get_child_count() == 1, label + " single native reward chest")
	stage.get_node("ArcanaRewards").scan_rooms()
	check(room.clear_flag in stage.get_node("ArcanaRewards").pending, label + " native Arcana reward pending")
	if room.clear_reward.get_child_count() > 0:
		room.clear_reward.get_child(0)._open()
		await ticks(30)
	check(manager.flags.has("chest_loot:" + room.clear_reward_chest_id), label + " unique reward state persisted")

func floor_number() -> int:
	return 1 if stage.has_node("B1") else 2

func annex() -> Node:
	return stage.get_node("B" + str(floor_number()) + "/Expansion")

func secret(index: int) -> void:
	var name := "RelicVault" if index == 1 else "ForgottenCache"
	var door = annex().get_node(name + "Door")
	var hidden = annex().get_node(name)
	var direction := -1.0 if index == 1 else 1.0
	await place(door.global_position - Vector3(0, 0, direction * 1.2) + Vector3.UP * 0.2)
	check(door._someone_can_interact(), name + " F eligible only after host clear")
	check(not hidden.visible and not hidden.get_node("Treasure").offscreen_indicator_enabled, name + " concealed with no chest indicator")
	check(stage.player.test_move(stage.player.global_transform, Vector3(0, 0, direction * 3)), name + " sealed wall physically blocks")
	await press_f()
	check(door.opened and hidden.visible and manager.flags.get(door.flag, false), name + " actual F reveals persistent secret")
	check(not stage.player.test_move(stage.player.global_transform, Vector3(0, 0, direction * 3)), name + " passage physically opens")
	var goal: Vector3 = hidden.get_node("Treasure").global_position
	await walk(PackedVector3Array([stage.player.global_position, goal]), name + " entrance walk")
	await capture("b" + str(floor_number()) + "-" + name)
	var chest = hidden.get_node("Treasure")
	var id: String = chest.chest_id
	chest._open()
	var state: Dictionary = manager.flags.get("chest_loot:" + id, {}).duplicate(true)
	chest._open()
	check(manager.flags.get("chest_loot:" + id, {}) == state and not state.is_empty(), name + " reward cannot reroll")
	await ticks(30)
	await walk(PackedVector3Array([stage.player.global_position, Vector3(-29, 1.2, 37 if index == 1 else 77)]), name + " return walk")

func inspect_floor(f: int) -> void:
	var holder = stage.get_node("B" + str(f))
	var map = holder.get_node("World/Floor")
	check(map.get_used_cells().size() > 1500, "B" + str(f) + " larger editable main GridMap")
	check(annex().get_node("RelicVault/Floor") is GridMap and annex().get_node("ForgottenCache/Floor") is GridMap, "B" + str(f) + " editable secret floor maps")
	check(stage.get_node("FloorBoundary").floor_maps.size() == (5 if f == 1 else 4), "B" + str(f) + " secret floors included in native safety boundary")
	var space = holder.get_world_3d().direct_space_state
	var leaks := 0
	for origin in [Vector3(-29, 8, 37), Vector3(-29, 8, 77), Vector3(-29, 8, 13), Vector3(-29, 8, 101)]:
		for i in 16:
			var dir := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0))
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + dir * 400, 1)).is_empty(): leaks += 1
	check(leaks == 0, "B" + str(f) + " 64 high boundary rays contained")
	var finder = holder.get_node("Pathfinder")
	var route = finder.find_path(Vector3(-5, 1, 37), Vector3(-29, 1, 37))
	check(not route.is_empty() and route[-1].distance_to(Vector3(-29, 1, 37)) < 3, "B" + str(f) + " new room connected to native navigation")
	check(annex().get_node("CoverFootprints").get_child_count() > 0, "B" + str(f) + " art cover registered for enemy paths")
	check(manager.checkpoint_id == "f" + str(f) + "_start" and manager.checkpoint_stage == stage.scene_file_path, "B" + str(f) + " automatic arrival checkpoint retained")
	var door = annex().get_node("RelicVaultDoor")
	await place(Vector3(-29, 1.2, 26.2))
	check(not door._someone_can_interact(), "B" + str(f) + " secret refuses discovery before room clear")
	await press_f()
	check(not door.opened, "B" + str(f) + " early F cannot open secret")
	# The tall side panels prevent double-jumping past a closed secret from the host room.
	var raised := Transform3D(Basis.IDENTITY, Vector3(-36, 6, 27))
	check(stage.player.test_move(raised, Vector3(0, 0, -5)), "B" + str(f) + " secret side cannot be jumped over")
	if f == 2:
		var boss_door = annex().get_node("SealedArenaDoor")
		check(not boss_door.reveal_root.visible and not boss_door._someone_can_interact(), "secret boss stays sealed before RitualStudy clear")
		check(not boss_door.reveal_root.get_node("Warden").wave_spawner._started, "concealed arena never starts combat before arrival")

func secret_boss() -> void:
	var door = annex().get_node("SealedArenaDoor")
	await place(Vector3(-61.8, 1.2, 57))
	check(door._someone_can_interact(), "secret boss F eligible after RitualStudy")
	check(stage.player.test_move(stage.player.global_transform, Vector3(-3, 0, 0)), "secret boss concealed wall blocks entry")
	await press_f()
	check(door.opened and door.reveal_root.visible, "real F reveals optional boss arena")
	check(not stage.player.test_move(stage.player.global_transform, Vector3(-3, 0, 0)), "secret boss physical passage opens")
	var finder = stage.get_node("B2/Pathfinder")
	var route = finder.find_path(Vector3(-61, 1, 57), Vector3(-80, 1, 57))
	check(not route.is_empty() and route[-1].distance_to(Vector3(-80, 1, 57)) < 3, "native B2 union navigation includes hidden arena")
	await walk(PackedVector3Array([stage.player.global_position, Vector3(-80, 1.2, 57)]), "secret boss entrance")
	var room = door.reveal_root.get_node("Warden")
	check(room._locked_in and room.wave_spawner._started, "actual hidden arena overlap starts fight")
	await probe(room.entry_gates[0], true, "secret boss combat gate")
	await wait_wave(room)
	for enemy in room.enemies.get_children():
		if enemy.health > 0: lethal(enemy)
	for i in 1200:
		if room.wave_spawner._active_wave == 1 and not room.wave_spawner._spawning_wave and not room.wave_spawner._remaining.is_empty(): break
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		await ticks(1)
	check(room.wave_spawner._active_wave == 1 and room.wave_spawner._remaining.size() == 1, "secret arena reaches living boss before death test")
	check(manager.flags.get("story_b2_executioner_intro", false), "secret boss uses native B2 Executioner introduction")
	await partial_death(2, "SealedArena/Warden")
	door = annex().get_node("SealedArenaDoor")
	room = door.reveal_root.get_node("Warden")
	finder = stage.get_node("B2/Pathfinder")
	check(door.opened and not room.is_cleared and room.clear_reward.get_child_count() == 0, "death keeps secret discovered without granting boss reward")
	await place(Vector3(-61.8, 1.2, 57))
	await walk(PackedVector3Array([stage.player.global_position, Vector3(-80, 1.2, 57)]), "secret boss retry")
	await probe(room.entry_gates[0], true, "secret boss retry locks gate")
	var waves := {}
	var bosses := 0
	for i in 1800:
		if room.is_cleared: break
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		var provider = room.wave_spawner
		if not provider._spawning_wave and provider._pending_spawns == 0 and not provider._remaining.is_empty():
			if not waves.has(provider._active_wave):
				waves[provider._active_wave] = true
				check(provider._remaining.size() == (3 if provider._active_wave == 0 else 1), "secret boss finite guard/boss wave")
				for enemy in room.enemies.get_children():
					if enemy.health > 0:
						check(enemy._combat_room == room and GridPathfinder.find(enemy) == finder, "secret boss native AI uses authored arena")
						if enemy.scene_file_path.ends_with("undead_executioner.tscn"): bosses += 1
				await capture("secret-boss-wave" + str(provider._active_wave + 1))
			for enemy in room.enemies.get_children():
				if enemy.health > 0: lethal(enemy)
		await ticks(2)
	check(room.is_cleared and waves.size() == 2 and bosses == 1, "three guards then exactly one real Executioner defeated")
	await ticks(5)
	check(room.entry_gates[0].is_open, "secret boss defeat opens combat gate")
	await probe(room.entry_gates[0], false, "secret boss unlocked combat gate")
	check(room.clear_reward.get_child_count() == 1, "secret boss single independent reward chest")
	stage.get_node("ArcanaRewards").scan_rooms()
	check(room.clear_flag in stage.get_node("ArcanaRewards").pending, "secret boss native Arcana reward")
	if room.clear_reward.get_child_count() > 0:
		var chest = room.clear_reward.get_child(0)
		chest._open()
		var state: Dictionary = manager.flags.get("chest_loot:b2_secret_warden_reward", {}).duplicate(true)
		chest._open()
		check(not state.is_empty() and manager.flags.get("chest_loot:b2_secret_warden_reward", {}) == state, "secret boss reward cannot reroll")
		await ticks(30)
	await walk(PackedVector3Array([stage.player.global_position, Vector3(-55, 1.2, 57), Vector3(-55, 1.2, 77), Vector3(-29, 1.2, 77)]), "secret boss returns to loop")

func partial_death(f: int, name: String) -> void:
	var room = annex().get_node(name)
	await wait_wave(room)
	check(room._locked_in and not room.is_cleared and not room.wave_spawner._remaining.is_empty(), name + " partial fight before death")
	var old = stage.player
	var old_id: int = old.get_instance_id()
	old.set_physics_process(true)
	old.ice_shield = 0
	old.is_invulnerable = false
	old._brimstone_grace_remaining = 0.0
	lethal(old)
	check(old.health == 0, name + " actual fatal damage")
	for i in 1800:
		if is_instance_valid(manager.current_stage) and manager.current_stage.player.get_instance_id() != old_id and not manager.is_changing(): break
		await ticks(1)
	stage = manager.current_stage
	for i in 120:
		if stage.player.is_on_floor() and stage.player.can_interact(): break
		await ticks(1)
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	var checkpoint = stage.get_node("B" + str(f) + "/Checkpoint_start/Spawn")
	check(stage.player.get_instance_id() != old_id and stage.player.global_position.distance_to(checkpoint.global_position) < 1, name + " native death restores correct floor checkpoint " + str(stage.player.global_position))
	room = annex().get_node(name)
	check(not room.is_cleared and not room._locked_in and not room.wave_spawner._started and room.enemies.get_child_count() == 0, name + " partial encounter resets without false clear")
	for gate in room.entry_gates: check(gate.is_open, name + " reset keeps both entrances usable")
	check(annex().get_node("RelicVaultDoor").opened and annex().get_node("RelicVault").visible, name + " prior discovered secret survives death")
	check(annex().get_node("Ossuary" if f == 1 else "SealedArchive").is_cleared, name + " prior completed room survives death")
	check(manager.flags.has("chest_loot:b" + str(f) + "_annex_secret_1"), name + " prior secret loot survives death")

func run() -> void:
	if not "BasementN187" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n187-map-check.json"
	manager.reset()
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_b1_executioner_intro", "story_b2_necromancer_intro_seen"]: manager.flags[key] = true
	Engine.time_scale = 3
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	for f in [1, 2]:
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		await inspect_floor(f)
		var anchor := Vector3(17, 1.2, 31) if f == 1 else Vector3(45, 1.2, 29)
		await place(anchor)
		await capture("b" + str(f) + "-junction")
		await walk(PackedVector3Array([anchor, Vector3(-5, 1.2, anchor.z), Vector3(-5, 1.2, 37), Vector3(-29, 1.2, 37)]), "B" + str(f) + " main-to-annex")
		var first := "Ossuary" if f == 1 else "SealedArchive"
		var second := "WardenStores" if f == 1 else "RitualStudy"
		await fight(annex().get_node(first))
		await secret(1)
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-55, 1.2, 37), Vector3(-55, 1.2, 77), Vector3(-29, 1.2, 77)]), "B" + str(f) + " west loop")
		await partial_death(f, second)
		await place(Vector3(-5, 1.2, 77))
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-29, 1.2, 77)]), "B" + str(f) + " retry after death")
		await fight(annex().get_node(second))
		await secret(2)
		if f == 2: await secret_boss()
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-5, 1.2, 77), Vector3(-5, 1.2, anchor.z), anchor]), "B" + str(f) + " east loop returns to main")
		check(not manager.is_door_unlocked("bsm" + str(f) + "_room3"), "B" + str(f) + " annex clears do not bypass original boss condition")
		manager.save_game()
		var loot: Dictionary = manager.flags.get("chest_loot:b" + str(f) + "_annex_secret_1", {}).duplicate(true)
		manager.flags.erase("b" + str(f) + "_annex_secret_2_open")
		manager.flags.erase("b" + str(f) + "_annex_1")
		manager.load_game()
		check(manager.flags.get("b" + str(f) + "_annex_secret_2_open", false) and manager.flags.get("b" + str(f) + "_annex_1", false), "B" + str(f) + " disk save/load restores discovery and room progress")
		check(manager.flags.get("chest_loot:b" + str(f) + "_annex_secret_1", {}) == loot, "B" + str(f) + " disk save/load preserves exact treasure roll")
		if f == 2:
			check(manager.flags.get("b2_secret_warden_clear", false) and manager.flags.has("chest_loot:b2_secret_warden_reward"), "secret boss disk save/load keeps defeat and unique loot")
		manager.change_stage(stage.scene_file_path, "f" + str(f) + "_start", false)
		stage = await loaded("res://levels/level_1/basement_" + str(f) + ".tscn")
		check(annex().get_node(first).is_cleared and annex().get_node(second).is_cleared, "B" + str(f) + " completed rooms reload without new enemies")
		check(annex().get_node("ForgottenCacheDoor").opened and manager.flags.get("chest_loot:b" + str(f) + "_annex_secret_1", {}) == loot, "B" + str(f) + " reload preserves secret discovery and loot roll")
		if f == 2:
			check(annex().get_node("SealedArenaDoor").opened and annex().get_node("SealedArena/Warden").is_cleared and annex().get_node("SealedArena/Warden/Enemies").get_child_count() == 0, "defeated secret boss never respawns on reload")
		# Isolate transition integration from main-encounter combat (covered by the existing wave fixture).
		manager.flags["bsm" + str(f) + "_room3"] = true
		var exit = stage.get_node("B" + str(f) + "/ExitToB" + str(f + 1))
		await place(exit.global_position - Vector3.UP * 0.8)
		stage = await loaded("res://levels/level_1/basement_" + str(f + 1) + ".tscn")
		check(manager.checkpoint_id == "f" + str(f + 1) + "_start", "B" + str(f) + " actual exit updates next-floor checkpoint")
	# An old completed save has no annex flags; additions remain optional and available.
	manager.reset()
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "bsm1_room2", "bsm1_room3"]: manager.flags[key] = true
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	check(stage.get_node("B1/Room2").is_cleared and stage.get_node("B1/Room3").is_cleared, "old completed save preserves main progress")
	check(not annex().get_node("Ossuary").is_cleared and not annex().get_node("WardenStores").is_cleared, "old completed save can explore fresh optional rooms")
	print("N187_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
