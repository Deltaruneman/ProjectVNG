extends SceneTree
## Native scene roundtrip plus rendered safety probes in a disposable project only.
var checks := 0
var failures := 0
var manager: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame

func run() -> void:
	if not ("BasementN187" in OS.get_user_data_dir() or "CompactN190" in OS.get_user_data_dir()):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n187-editing.json"
	manager.reset()
	for key in ["bsm3_boss", "orbit_boss_defeated", "story_void_descent", "b2_secret_warden_clear", "story_void_roll"]:
		manager.flags[key] = true
	manager.flags["story_basement_annex_opened"] = true
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear"]: manager.flags[key] = true
	for f in [1, 2]:
		var path := "res://levels/level_1/basement_" + str(f) + ".tscn"
		var prefix := "B" + str(f)
		var authored = load(path).instantiate()
		var map = authored.get_node(prefix + "/World/Floor")
		var test_cell := Vector3i(-3, 0, 40)
		map.set_cell_item(test_cell, 26, 10)
		var secret = authored.get_node(prefix + "/Expansion/RelicVault/Floor")
		secret.set_cell_item(Vector3i(-15, 0, 5), 26, 22)
		var room = authored.get_node(prefix + "/Expansion/" + ("Ossuary" if f == 1 else "SealedArchive"))
		room.position.z += 0.25
		var packed := PackedScene.new()
		check(packed.pack(authored) == OK, prefix + " edited scene packs natively")
		var target := "user://n187-painted-" + str(f) + ".tscn"
		check(ResourceSaver.save(packed, target) == OK, prefix + " native scene saves")
		authored.free()
		var reopened = load(target).instantiate()
		map = reopened.get_node(prefix + "/World/Floor")
		check(map.get_cell_item(test_cell) == 26 and map.get_cell_item_orientation(test_cell) == 10, prefix + " painted floor/orientation survives reopen")
		check(reopened.get_node(prefix + "/Expansion/RelicVault/Floor").get_cell_item_orientation(Vector3i(-15, 0, 5)) == 22, prefix + " painted secret floor survives reopen")
		room = reopened.get_node(prefix + "/Expansion/" + ("Ossuary" if f == 1 else "SealedArchive"))
		check(is_equal_approx(room.position.z, (43.25 if f == 1 else 45.25)), prefix + " authored room anchor survives reopen")
		if f == 2:
			check(reopened.get_node("B2/Pathfinder").additional_floor_maps[0] == reopened.get_node("B2/Expansion/SealedArena/Floor"), "saved B2 union-navigation reference survives reopen")
		reopened.free()
		manager.change_stage(path, "f" + str(f) + "_start", false)
		var ready := false
		for i in 1800:
			if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
				ready = true
				break
			await ticks(1)
		check(ready, prefix + " actual source scene loads for safety probe")
		if not ready:
			quit(2)
			return
		var stage = manager.current_stage
		var guide := get_first_node_in_group("control_guide")
		if guide != null: guide._close.pressed.emit()
		await ticks(10)
		var player = stage.player
		player.set_physics_process(false)
		player.health = 2.5
		var identity: int = player.get_instance_id()
		player.global_position = Vector3(-29, stage.get_node("FallZone").top_y - 1, 77)
		player.velocity = Vector3.ZERO
		await ticks(8)
		var spawn: Vector3 = stage.get_node(prefix + "/Checkpoint_start/Spawn").global_position
		check(player.global_position.distance_to(spawn) < 0.1, prefix + " actual annex fall overlap returns to floor checkpoint")
		check(player.get_instance_id() == identity and player.health == 2.5 and manager.current_stage == stage, prefix + " fall rescue preserves body/HP/current stage")
		player.global_position = Vector3(-25, 6.2, 53 if f == 1 else 55)
		await ticks(3)
		var hit = player.move_and_collide(Vector3.LEFT * 8)
		check(hit != null and hit.get_collider().name == "Walls", prefix + " high Player sweep hits outer safety boundary")
	print("N187_EDITING_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
