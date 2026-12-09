extends "res://tests/basement_fixture_helpers.gd"
## Reconciled branch integration: native scene references, gate physics, wall damage and loot.
const B1 := "res://levels/level_1/basement_1.tscn"
var chest_scene: PackedScene

func run() -> void:
	if not "GatewayMergeN209" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	chest_scene = load("res://levels/objects/experience_point/floor_clear_chest.tscn")
	root.get_node("SaveSystem").save_path = "user://n209-merge.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b3_arrival", "story_dark_fairy_intro", "story_basement_annex_opened"]:
		manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step": 9}
	var gate_count := 0
	for floor_index in [1, 2, 3]:
		var path := "res://levels/level_1/basement_%d.tscn" % floor_index
		manager.change_stage(path, "f%d_start" % floor_index, false)
		stage = await loaded(path)
		stage.get_node("BasementStory").set_process(false)
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		check(stage.has_node("AreaNames") and stage.has_node("RouteGuide") == (floor_index < 3), "retained current HUD/route nodes B%d" % floor_index)
		var seen := {}
		for room in stage.find_children("*", "BasementRoom", true, false):
			for gate in room.entry_gates + room.exit_gates:
				check(is_instance_valid(gate), "room gate NodePath survives merge " + str(room.name))
				if not is_instance_valid(gate) or seen.has(gate.get_instance_id()): continue
				seen[gate.get_instance_id()] = true
				gate_count += 1
				check(gate.get_script().resource_path.ends_with("b1_room_gate.gd"), "active gate uses KayKit adapter " + str(gate.get_path()))
				var opened: bool = gate.is_open
				gate.close(false)
				await ticks(2)
				check(not gate.is_open and not gate._shape.disabled and gate._gate_visual._bars.visible, "closed gate retains collision and ironwork")
				gate.open(false)
				await ticks(2)
				check(gate.is_open and gate._shape.disabled and not gate._gate_visual._bars.visible, "open gate clears collision and ironwork")
				if not opened: gate.close(false)
		if floor_index == 1:
			check(stage.get_node("B1/Onboarding")._gate == stage.get_node("B1/Room1/Gates/Exit1"), "mandatory practice retains its real exit gate")
			check(stage.has_node("B1/Expansion/WardenStores/Boxes") and stage.has_node("B1/ReturnToAnnexB2") == false and stage.has_node("B1/Expansion/AnnexArrival") and not stage.has_node("B1/Expansion/ReturnToAnnexB2"), "current puzzle and one-way Fairy arrival preserved")
			check(stage.get_node("B1/Expansion/RelicVaultDoor").ossuary == stage.get_node("B1/Expansion/Ossuary"), "Vault adapter uses relocated current Ossuary")
		var chest = chest_scene.instantiate()
		chest.chest_id = "n209-floor-%d" % floor_index
		stage.add_child(chest)
		check(chest.has_node("KayKitChest") and not chest.get_node("Visual").visible and not chest.get_node("Sprite3D").visible, "exactly one chest presentation B%d" % floor_index)
		chest._animate_open()
		await ticks(8)
		check(chest._kaykit_lid.rotation_degrees.x < 0.0, "KayKit lid animates B%d" % floor_index)
		chest.queue_free()
	check(gate_count > 15, "all retained main/annex encounter gates inspected")
	# Probe the native doorway collider away from map geometry, in both directions.
	var gate = load("res://levels/level_1/encounter_doorway.tscn").instantiate()
	stage.add_child(gate)
	gate.global_position = Vector3(1000,100,1000)
	for direction in [-1.0, 1.0]:
		for blocked in [true, false]:
			if blocked: gate.close(false)
			else: gate.open(false)
			await ticks(2)
			stage.player.global_position = gate.to_global(Vector3(0,0.2,direction * 2.0))
			var collision = stage.player.move_and_collide(Vector3(0,0,-direction * 4.0))
			check((collision != null) == blocked, "native gateway blocks/unblocks direction " + str(direction))
	gate.queue_free()
	manager.change_stage(B1, "f1_start", false)
	stage = await loaded(B1)
	stage.get_node("BasementStory").set_process(false)
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	var wall = stage.get_node("B1/HiddenGate_B1_5")
	var hidden = stage.get_node("B1_5")
	check(wall.hits_required == 3 and not hidden.visible, "B1.5 starts concealed and requires three hits")
	for index in 3:
		wall.get_node("HurtArea3D").take_damage(Vector3.RIGHT, 1.0, stage.player)
		await ticks(15)
		check(wall.hits == index + 1, "native hurt signal increments hit " + str(index + 1))
		check((wall.get_node("B1_5Side").get_used_cells().is_empty()) == (index == 2), "wall cells remain until third hit")
		if index < 2:
			check(wall._first_hit.visible and wall._second_hit.visible == (index == 1), "progressive wall fissures")
	await ticks(45)
	check(hidden.visible and manager.flags.get("b1_secret_wall_broken", false), "third hit reveals HiddenRoom and persists flag")
	var chest = hidden.get_node("SecretChest")
	check(chest.chest_id == "basement_b1_secret" and not chest.offscreen_indicator_enabled, "existing secret chest ID and hidden reward policy preserved")
	await place(chest.global_position + Vector3(0,0,1))
	await capture("n209-hiddenroom-chest-closed")
	await press_f()
	await ticks(5)
	check(chest._opening and chest._kaykit_lid.rotation_degrees.x < 0.0, "F animates secret chest lid")
	await capture("n209-hiddenroom-chest-opening")
	var loot: Dictionary = manager.flags.get("chest_loot:basement_b1_secret", {}).duplicate(true)
	chest._open()
	check(not loot.is_empty() and manager.flags.get("chest_loot:basement_b1_secret", {}) == loot, "repeated open cannot reroll saved loot")
	await ticks(35)
	check(not is_instance_valid(chest), "opened secret chest removed through existing reward lifecycle")
	manager.save_game()
	manager.load_game()
	manager.change_stage(B1,"f1_start",false)
	stage = await loaded(B1)
	check(stage.get_node("B1_5").visible and stage.get_node("B1/HiddenGate_B1_5/B1_5Side").get_used_cells().is_empty(), "disk reload retains open HiddenRoom")
	check(not stage.has_node("B1_5/SecretChest"), "disk reload never recreates looted secret chest")
	stage.set_meta("kaykit_reward_chest", false)
	var fallback = chest_scene.instantiate()
	fallback.chest_id = "n209-fallback"
	stage.add_child(fallback)
	check(fallback.get_node("Visual").visible and not fallback.has_node("KayKitChest"), "current default chest presentation remains available outside tagged stages")
	fallback._animate_open()
	await ticks(10)
	check(fallback.get_node("Visual").lid.rotation.x < 0.0, "current default lid animation retained")
	await ticks(30)
	print("N209_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
