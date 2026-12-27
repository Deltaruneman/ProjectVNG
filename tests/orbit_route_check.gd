extends "res://tests/space_regions_check.gd"
## Inherits the disposable ArcanaVisualTrial directory guard.

const GATE := "Transitions/SealedGate"
const REGISTRY := preload("res://scripts/checkpoint_registry.gd")
const ORBIT_PATHS := ["orbit", "orbit_observatory", "orbit_foundry", "orbit_sanctum"]


func run() -> void:
	SaveSystem.save_path = "user://orbit-route-check.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	GameManager.flags["castle_summit_chronos_defeated"] = true
	GameManager.flags["space_visited"] = true
	get_tree().current_scene = null
	GameManager.change_stage(BASE + "garden.tscn", "garden_sealed")
	await travel("garden")
	if failed:
		get_tree().quit(1)
		return
	check(not stage.get_node(GATE).transition_enabled and not stage.has_node(GATE + "/InteractiveArea3D"), "fourth gate sealed after Chronos")
	GameManager.unlock_door("space_regent_defeated")
	GameManager.change_stage(BASE + "garden.tscn", "garden_sealed")
	await travel("garden")
	check(stage.get_node(GATE).transition_enabled and not stage.get_node(GATE).is_locked(), "Astral clear opens Gravity")
	await _use_gate(GATE, "orbit", "Return")
	if failed:
		get_tree().quit(1)
		return
	var film := stage.get_node_or_null("ChapterFilm")
	if film != null:
		film._skip.pressed.emit()
		await frames(5)
	check(stage.get_node("AreaNameHUD").stage_title == "Tower of Gravity" and _orbit_visited(), "Orbit I identified and registered")
	await place(stage.get_node("WestCheckpoint").global_position + Vector3.BACK * 1.3)
	check(SaveSystem.load_data().get("checkpoint") == "orbit_crystal", "Orbit I checkpoint auto-saves")

	# Clear all 3 exploration/combat/puzzle regions (including 90-degree twisted wings) and walk forward through each gate.
	var puzzle_solutions := [
		[Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)],
		[Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)],
		[Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)],
	]
	for r in 3:
		check(stage.region == r, "gravity region " + str(r))
		check(stage._exit.is_locked(), "region gate locked before room clears " + str(r))
		var p: Player = stage.player
		p.invincible = true
		for i in stage.data.rooms.size():
			var center: Vector2 = stage.data.rooms[i].get_center()
			await place(Vector3(center.x, 1.04, center.y))
			if stage.is_puzzle_room(i):
				check(absf(stage.camera_rig.stage_yaw_degrees) == 90.0, "puzzle room rotates screen 90 deg " + str(r))
				var pz = stage.puzzles[i]
				for step_dir: Vector2i in puzzle_solutions[r]:
					pz._shift(step_dir)
					await frames(22)
				await frames(40)
			else:
				var waves: Array = stage.PATROLS[r][i]
				for wave_idx in waves.size():
					await frames(42 if wave_idx == 0 else 85)
					var mobs := stage.get_children().filter(func(n): return n is EnemyCharacter and n.health > 0)
					check(mobs.size() == waves[wave_idx].size(), "gravity spawn count %d_%d_%d" % [r, i, wave_idx])
					for mob in mobs:
						mob.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 9999, p)
					await frames(5)
			check(GameManager.is_door_unlocked("orbit_zone_%d_%d" % [r, i]), "gravity room persisted %d_%d" % [r, i])
		await place(Vector3(0.0, 1.04, 34.0))
		check(is_zero_approx(stage.camera_rig.stage_yaw_degrees), "returning to center resets gravity camera " + str(r))
		check(not stage._exit.is_locked(), "region gate unlocks after room clears " + str(r))
		await _use_gate("Forward", ORBIT_PATHS[r + 1], "Return")
		if failed:
			get_tree().quit(1)
			return

	# Khu IV · Tâm Điểm Quỹ Đạo (Boss Orbit 2-phase fight)
	var hero: Player = stage.player
	hero.invincible = true
	await place(Vector3(0, 1.04, 5.5))
	await frames(8)
	var orbit_boss = stage.boss
	check(is_instance_valid(orbit_boss) and orbit_boss.active and orbit_boss.phase == 1, "Orbit activates in sanctum phase 1")
	if is_instance_valid(orbit_boss):
		var hud = orbit_boss.get_node_or_null("OrbitHUD")
		check(hud != null and hud.bar.visible and hud.reserve.visible, "Orbit dual-bar HUD visible")
		orbit_boss.take_damage(9999)
		await frames(30)
		check(orbit_boss.move == orbit_boss.Move.ASCEND and orbit_boss.invincible, "Orbit transitions into protected ascension")
		await frames(105)
		check(orbit_boss.phase == 2 and is_equal_approx(orbit_boss.health, orbit_boss.phase_two_hp), "Orbit phase 2 opens fresh HP pool")
		orbit_boss.take_damage(9999)
		await frames(12)
		check(GameManager.is_door_unlocked("orbit_boss_defeated") and stage.has_node("VictoryExit"), "Defeating Orbit spawns VictoryExit")
	await _use_gate("VictoryExit", "garden", GATE)
	if not failed:
		await _check_astral_return()
	print("ORBIT_ROUTE_RESULT ", passed, "/", passed + failed)
	get_tree().quit(1 if failed else 0)


func _orbit_visited() -> bool:
	var entry := REGISTRY.find_entry(BASE + "orbit.tscn", "orbit_crystal")
	return REGISTRY.is_entry_visited(entry, GameManager.flags, GameManager.checkpoint_stage, GameManager.checkpoint_id, stage.scene_file_path)


func _check_astral_return() -> void:
	var powers := preload("res://scripts/divine_powers.gd")
	if not powers.equip("astral") or not stage.player.astral_power.activate():
		check(false, "open Astral travel menu")
		return
	var menu := stage.get_node("AstralTeleportMenu")
	menu.select_area("orbit")
	await frames(5)
	var pin := menu.find_child("Dest_orbit_crystal", true, false) as Button
	check(pin != null and pin.is_visible_in_tree(), "Orbit I preview exposes crystal pin")
	if pin == null:
		return
	pin.pressed.emit()
	await travel("orbit")
	if not failed:
		check(stage.player.position.distance_to(stage.get_node("WestCheckpoint/Spawn").global_position) < 0.5, "Astral returns to Orbit checkpoint")


func _use_gate(path: String, destination: String, arrival: String) -> void:
	var door := stage.get_node(path)
	await place(door.to_global(Vector3(0, 0.2, 1.6)))
	check(door.get_node("InteractiveArea3D/Prompt").visible, "prompt " + path)
	for down in [true, false]:
		var action := InputEventAction.new()
		action.action = "interact"
		action.pressed = down
		get_viewport().push_input(action)
	await travel(destination)
	if stage.has_node(arrival + "/Spawn"):
		check(stage.player.position.distance_to(stage.get_node(arrival + "/Spawn").global_position) < 0.5, "spawn at " + arrival)
	else:
		check(false, "missing arrival " + arrival)
