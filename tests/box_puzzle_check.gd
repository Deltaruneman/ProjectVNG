extends "res://tests/basement_fixture_helpers.gd"

func control(room: Node, name: String) -> void:
	var button = room.get_node(name)
	await place(button.global_position + Vector3(0, 0.1, 0.6))
	check(button._someone_can_interact(), name + " native overlap eligible")
	await press_f()
	await ticks(8)

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n193-boxes.json"
	manager.reset()
	manager.flags["bsm3_boss"] = true # Annex content is post-Dark-Fairy exploration.
	manager.flags["story_basement_annex_opened"] = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival"]: manager.flags[flag] = true
	Engine.time_scale = 2
	for f in [1, 2]:
		manager.change_stage("res://levels/level_1/basement_%d.tscn" % f, "f%d_start" % f, false)
		stage = await loaded("res://levels/level_1/basement_%d.tscn" % f)
		var guide := get_first_node_in_group("control_guide")
		if guide != null: guide._close.pressed.emit()
		stage.player.set_physics_process(false)
		stage.player.invincible = true
		var room = annex().get_node("WardenStores" if f == 1 else "RitualStudy")
		await place(room.to_global(room.cell_position(Vector2i(0, 4))) + Vector3.UP * 0.2)
		check(not room.is_cleared and room.clear_reward.get_child_count() == 0, "no reward for merely entering puzzle")
		await capture("puzzle-b%d-before" % f)
		var original: Array = room.boxes.duplicate()
		check(not await room.push(0, Vector2i.RIGHT, stage.player) and room.boxes == original, "wrong side cannot remotely push")
		await place(room.to_global(room.cell_position(room.boxes[0] - Vector2i.RIGHT)) + Vector3.UP * 0.2)
		check(not await room.push(0, Vector2i.RIGHT, stage.player), "stone blocks attempted push")
		await control(room, "HintControl")
		check(room.hint_level == 1 and not room.get_node("Hint").text.is_empty(), "hint is explicitly requested")
		await control(room, "HintControl")
		check(room.hint_level == 2, "second hint gives stronger local clue")
		# One legal native F push, undo and reset before following the independent BFS.
		var reference = JSON.parse_string(FileAccess.get_file_as_string("res://tests/box_puzzle_reference.json"))[f - 1]
		var first = reference.solution[0]
		var behind := Vector2i(first.behind[0], first.behind[1])
		await place(room.to_global(room.cell_position(behind)) + Vector3.UP * 0.2)
		await press_f()
		await ticks(10)
		check(room.boxes != original and room.history.size() == 1, "actual F pushes once and records full board")
		await control(room, "Undo")
		check(room.boxes == original and room.history.is_empty(), "actual undo restores preceding board without reward")
		await place(room.to_global(room.cell_position(behind)) + Vector3.UP * 0.2)
		await press_f()
		await ticks(10)
		manager.save_game()
		var partial: Array = room.boxes.duplicate()
		# Native death/checkpoint reload must preserve a partially moved board.
		var old = stage.player
		var id: int = old.get_instance_id()
		old.set_physics_process(true)
		old.ice_shield = 0
		old.is_invulnerable = false
		old._brimstone_grace_remaining = 0
		lethal(old)
		for i in 1800:
			if is_instance_valid(manager.current_stage) and manager.current_stage.player.get_instance_id() != id and not manager.is_changing(): break
			await ticks(1)
		stage = manager.current_stage
		stage.player.set_physics_process(false)
		stage.player.invincible = true
		room = annex().get_node("WardenStores" if f == 1 else "RitualStudy")
		check(room.boxes == partial and not room.is_cleared and manager.checkpoint_id == "f%d_start" % f, "partial board persists through actual death at correct checkpoint")
		await control(room, "Reset")
		check(room.boxes == original and room.history.is_empty(), "green reset recovers original board")
		if f == 2:
			# Deliberately occupy the near seal first: the second crate hits it.
			for move in [[0, 0, -1], [0, 1, 0], [0, 1, 0], [1, 0, -1], [1, 0, -1], [1, 0, -1], [1, 1, 0]]:
				var direction := Vector2i(move[1], move[2])
				var cell: Vector2i = room.boxes[move[0]] - direction
				await place(room.to_global(room.cell_position(cell)) + Vector3.UP * 0.2)
				stage.player.face_movement(room.global_basis * Vector3(direction.x, 0, direction.y))
				await ticks(2)
				await press_f()
				await ticks(10)
			check(room.boxes == [Vector2i(3, 0), Vector2i(2, 0)] and not room.is_cleared, "near-first greedy route blocks second crate without false reward")
			await place(room.to_global(room.cell_position(Vector2i(1, 0))) + Vector3.UP * 0.2)
			check(not await room.push(1, Vector2i.RIGHT, stage.player), "crate on near seal physically/logically blocks shared route")
			await control(room, "Undo")
			check(room.boxes[1] == Vector2i(1, 0), "undo recovers deliberate ordering mistake")
			await control(room, "Reset")
		await solve_box_room(room, true)
		check(room.is_cleared and room.clear_reward.get_child_count() == 1, "all seals alone complete one reward")
		if not room.is_cleared:
			quit(1)
			return
		check(not room.undo() and not room.reset_board(), "completed reward cannot be reset or duplicated")
		await capture("puzzle-b%d-solved" % f)
		var chest = room.clear_reward.get_child(0)
		await place(chest.global_position + Vector3(0, 0.2, 1.2))
		check(chest.get_node("Visual").lid != null and not chest.get_node("Sprite3D").visible, "native hinged chest replaces flat old sprite")
		await capture("chest-b%d-closed" % f)
		await press_f()
		await ticks(2)
		check(manager.flags.has("chest_loot:" + chest.chest_id), "actual F saves loot before lid animation")
		check(chest.get_node("Visual").lid.rotation.x < -0.1, "actual hinged lid opens")
		await capture("chest-b%d-opening" % f)
		await ticks(30)
		check(room.clear_reward.get_child_count() == 0, "opened reward leaves native pending pickups")
		manager.save_game()
		manager.flags.erase(room.clear_flag)
		manager.load_game()
		check(manager.flags.get("b%d_annex_2" % f, false), "disk reload retains solved board and unique reward")
		manager.change_stage("res://levels/level_1/basement_%d.tscn" % f, "f%d_start" % f, false)
		stage = await loaded("res://levels/level_1/basement_%d.tscn" % f)
		room = annex().get_node("WardenStores" if f == 1 else "RitualStudy")
		await ticks(10)
		check(room.is_cleared and room.boxes == room.goals and room.clear_reward.get_child_count() == 0, "old completed flags restore solved room without duplicate opened chest")
	print("N193_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
