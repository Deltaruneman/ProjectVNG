extends "res://tests/space_regions_check.gd"
## Inherits the disposable ArcanaVisualTrial directory guard.

const GATE := "Transitions/SealedGate"
const REGISTRY := preload("res://scripts/checkpoint_registry.gd")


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
	check(not stage.get_node("Transitions/SpaceGate").is_locked(), "Space remains open")
	GameManager.unlock_door("space_regent_defeated")
	GameManager.change_stage(BASE + "garden.tscn", "garden_sealed")
	await travel("garden")
	check(stage.get_node(GATE).transition_enabled and not stage.get_node(GATE).is_locked(), "Astral clear opens Gravity")
	check(not _orbit_visited(), "no early Astral destination")
	await _use_gate(GATE, "orbit", "Return")
	if failed:
		get_tree().quit(1)
		return
	check(stage.get_node("AreaNameHUD").stage_title == "Tower of Gravity" and _orbit_visited(), "Orbit identified and registered")
	await place(stage.get_node("WestCheckpoint").global_position + Vector3.BACK * 1.3)
	check(SaveSystem.load_data().get("checkpoint") == "orbit_crystal", "Orbit checkpoint auto-saves")
	await _use_gate("Return", "garden", GATE)
	if failed:
		get_tree().quit(1)
		return
	GameManager.continue_game()
	await travel("orbit")
	if failed:
		get_tree().quit(1)
		return
	check(stage.player.position.distance_to(stage.get_node("WestCheckpoint/Spawn").global_position) < 0.5, "Continue at Orbit crystal")
	for step in [[40,0,43.6,10], [84,10,101.5,6], [152,6,155.6,14], [156,14,152.4,6], [102,6,84.5,10], [44,10,40.4,0]]:
		await _cross(step)
	await _use_gate("Exit", "garden", GATE)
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
	check(pin != null and pin.is_visible_in_tree() and menu._world_bounds.has_point(Vector2(180, 47)), "Orbit preview spans all decks and exposes crystal pin")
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


func _cross(step: Array) -> void:
	await place(Vector3(step[0], step[1] + 0.1, 50))
	var action := "right" if step[2] > step[0] else "left"
	Input.action_press(action)
	for i in 90:
		await frames(1)
		if stage.crossing:
			break
	Input.action_release(action)
	check(stage.crossing, "started crossing from " + str(step[0]))
	for i in 400:
		await frames(1)
		if not stage.crossing:
			break
	var landing := Vector3(step[2], step[3], 50)
	check(stage.player.position.distance_to(landing) < 0.5 and stage.player.is_physics_processing() and is_zero_approx(stage.player.rotation.z), "landed with control at " + str(landing))
