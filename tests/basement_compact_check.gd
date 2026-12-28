extends "res://tests/basement_fixture_helpers.gd"
var metrics: Array = []

func fight(room: Node) -> void:
	check(room._locked_in and room.wave_spawner._started, str(room.name) + " actual overlap starts fight")
	for gate in room.entry_gates:
		check(not gate.is_open, str(room.name) + " gate locks")
		await probe(gate, true, str(room.name))
	var waves := {}
	for i in 2400:
		if room.is_cleared: break
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		var provider = room.wave_spawner
		if not provider._spawning_wave and provider._pending_spawns == 0 and not provider._remaining.is_empty():
			if not waves.has(provider._active_wave):
				waves[provider._active_wave] = true
				check(provider._remaining.size() > 0, str(room.name) + " native live wave")
				for enemy in room.enemies.get_children():
					if "health" in enemy and enemy.health > 0 and not enemy.invincible: check(enemy._combat_room == room and GridPathfinder.find(enemy) == stage.get_node("B%d/Pathfinder" % floor_number()), str(room.name) + " AI/union navigation")
				await capture("b%d-%s-wave%d" % [floor_number(), room.name, provider._active_wave + 1])
			for enemy in room.enemies.get_children():
				if "health" in enemy and enemy.health > 0 and not enemy.invincible: lethal(enemy)
		await ticks(2)
	check(room.is_cleared and waves.size() == room.wave_spawner.config.waves.size(), str(room.name) + " finite authored waves cleared by native damage")
	await ticks(5)
	for gate in room.entry_gates:
		check(gate.is_open, str(room.name) + " gate reopens")
		if gate.name == "NorthGate":
			check(gate._shape.disabled, "north combat gate releases while concealed vault wall stays sealed")
		else:
			await probe(gate, false, str(room.name))
	check(room.clear_reward.get_child_count() == 1, str(room.name) + " single native reward")
	if room.clear_reward.get_child_count() > 0: room.clear_reward.get_child(0)._open()
	await ticks(30)
	check(manager.flags.has("chest_loot:" + room.clear_reward_chest_id), str(room.name) + " unique loot")

func measured_walk(points: PackedVector3Array, label: String) -> void:
	var frame := Engine.get_physics_frames()
	await walk(points, label)
	metrics.append({"label":label, "active_game_seconds":float(Engine.get_physics_frames() - frame) * Engine.time_scale / Engine.physics_ticks_per_second})

func vault(name: String, at: Vector3, approach: Vector3) -> void:
	var door = annex().get_node(name + "Door")
	await place(approach)
	if floor_number() == 1 and name == "RelicVault":
		check(door.opened and door.reveal_root.visible, "Ossuary clear reveals vault without F")
	else:
		check(door._clue_ready and door._someone_can_interact(), name + " clue immediately eligible with host completion")
		check(not door.reveal_root.visible and not door.reveal_root.get_node("Treasure").offscreen_indicator_enabled, name + " no secret spoiler")
		await capture("b%d-%s-clue" % [floor_number(), name])
		await press_f()
		check(door.opened and door.reveal_root.visible, name + " real F opens passage")
	await walk(PackedVector3Array([stage.player.global_position, at.move_toward(approach, 2.0)]), name + " short treasure walk")
	var chest = door.reveal_root.get_node("Treasure")
	chest._open()
	var loot: Dictionary = manager.flags.get("chest_loot:" + chest.chest_id, {}).duplicate(true)
	chest._open()
	check(not loot.is_empty() and manager.flags.get("chest_loot:" + chest.chest_id, {}) == loot, name + " no reroll")
	await ticks(30)

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n190-compact.json"
	manager.reset()
	for flag in ["bsm3_boss", "orbit_boss_defeated", "story_void_descent", "story_void_roll", "story_void_imprint", "story_void_ascent"]:
		manager.flags[flag] = true
	manager.flags["story_basement_annex_opened"] = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen"]: manager.flags[flag] = true
	Engine.time_scale = 3
	for f in [2, 1]:
		var path := "res://levels/level_1/basement_%d.tscn" % f
		manager.change_stage(path, "f%d_start" % f, false)
		stage = await loaded(path)
		var guide := get_first_node_in_group("control_guide")
		if guide != null: guide._close.pressed.emit()
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		check(manager.checkpoint_id == "f%d_start" % f, "automatic floor checkpoint retained")
		var route = stage.get_node("RouteGuide")
		check(not route._objective._message.text.is_empty() and not route._objective._message.text.contains("bí mật"), "main objective without secret spoilers")
		await capture("b%d-objective" % f)
		var z := 43 if f == 1 else 45
		var combat := "Ossuary" if f == 1 else "SealedArchive"
		var puzzle := "WardenStores" if f == 1 else "RitualStudy"
		var arena := "SlimeArena" if f == 1 else "SealedArena"
		var boss := "TheVoid" if f == 1 else "DemonSlime"
		check(annex().get_node(combat).wave_spawner.config.waves.size() == 1 and annex().get_node(puzzle).wave_spawner == null, "one mixed fight plus mechanism replaces repeated wave rooms")
		await place(Vector3(17 if f == 1 else 27, 1.2, z))
		await measured_walk(PackedVector3Array([stage.player.global_position, Vector3(0, 1.2, z)]), "B%d-junction-to-entry" % f)
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-11, 1.2, z)]), "compact combat center")
		await fight(annex().get_node(combat))
		await vault("RelicVault", Vector3(-11, 1.2, z - 18), Vector3(-11, 1.2, z - 11))
		await place(Vector3(-11, 1.2, z + 9))
		await measured_walk(PackedVector3Array([stage.player.global_position, Vector3(-11, 1.2, z + 16)]), "B%d-fight-to-mechanism-connector" % f)
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-11, 1.2, z + 18), Vector3(-15, 1.2, z + 18), Vector3(-15, 1.2, z + 22)]), "mechanism chamber")
		var room = annex().get_node(puzzle)
		await solve_box_room(room)
		await ticks(5)
		check(room.is_cleared and manager.flags.get("b%d_annex_2" % f, false), "mechanism retains old completion ID")
		check(room.clear_reward.get_child_count() == 1, "mechanism single existing reward")
		await capture("b%d-mechanism-solved" % f)
		if room.clear_reward.get_child_count() > 0: room.clear_reward.get_child(0)._open()
		await ticks(30)
		await vault("ForgottenCache", Vector3(9, 1.2, z + 22), Vector3(-4.2, 1.2, z + 22))
		await place(Vector3(-17, 1.2, z + 22))
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-17, 1.2, z + 18), Vector3(-11, 1.2, z + 18), Vector3(-11, 1.2, z), Vector3(-30.8, 1.2, z)]), "nearby secret boss clue")
		var door = annex().get_node(arena + "Door")
		check(door._clue_ready and door._someone_can_interact(), "boss clue responds to solved mechanism")
		await press_f()
		check(door.opened, "real F opens preserved secret boss")
		var shortcut = door.reveal_root.get_node("ExitToGarden") if f == 1 else annex().get_node("ToAnnexB1")
		check(not shortcut._someone_can_interact(), "boss portal unavailable before victory")
		await walk(PackedVector3Array([stage.player.global_position, Vector3(-49, 1.2, z)]), "secret boss entrance")
		await fight(door.reveal_root.get_node(boss))
		await place(shortcut.global_position + Vector3.UP * 0.2)
		check(shortcut._someone_can_interact(), "victory enables explicit F boss portal")
		# Keep this local combat/puzzle fixture on its floor; the chain fixture exercises actual F travel.
		var destination := "garden" if f == 1 else "basement_1"
		check(shortcut.target_stage == "res://levels/level_1/%s.tscn" % destination and not shortcut.target_spawn.is_empty(), "one-way boss portal targets correct next floor")
		check(not manager.is_door_unlocked("bsm%d_room3" % f), "optional content never bypasses main boss")
		await capture("b%d-boss-exit" % f)
		manager.save_game()
		manager.flags.erase("b%d_annex_2" % f)
		manager.load_game()
		check(manager.flags.get("b%d_annex_2" % f, false), "disk read restores mechanism completion")
		manager.change_stage(path, "f%d_start" % f, false)
		stage = await loaded(path)
		check(annex().get_node(puzzle).is_cleared and annex().get_node(combat).is_cleared and annex().get_node(arena + "/" + boss).is_cleared, "saved fight/mechanism/boss remain completed")
		manager.flags["bsm%d_room3" % f] = true
		manager.flags["bsm%d_room2" % f] = true
		if f == 2: manager.flags["bsm2_room1"] = true
		await ticks(15)
		check(stage.get_node("RouteGuide").current_target.name == "Exit", "main-clear objective and gold cue point to next floor")
		await place(stage.get_node("B%d/ExitToB%d" % [f, f + 1]).global_position - Vector3.UP * 0.8)
		stage = await loaded("res://levels/level_1/basement_%d.tscn" % (f + 1))
		check(manager.checkpoint_id == "f%d_start" % (f + 1), "actual original transition preserves next-floor checkpoint")
	FileAccess.open("user://n190-metrics.json", FileAccess.WRITE).store_string(JSON.stringify(metrics, "\t"))
	print("N190_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
