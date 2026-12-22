extends "res://tests/basement_fixture_helpers.gd"
func mesh_bounds(node: Node, origin: Node3D, result: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(origin.global_transform.affine_inverse() * node.global_transform * node.mesh.get_aabb())
	for child in node.get_children(true): mesh_bounds(child, origin, result)

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n192-combat.json"
	manager.reset()
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "bsm1_room2", "bsm1_room3"]: manager.flags[key] = true
	Engine.time_scale = 1
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	var player = stage.player
	await place(Vector3(66, 1.2, 44))
	await ticks(15)
	for kind in ["starter_blade", "sword", "axe", "spear", "dagger"]:
		var uid: String = manager.grant_item(kind)
		manager.equip_item(uid)
		player.stamina = player.MAX_STAMINA
		player.parry_cooldown_timer = 0
		await ticks(4)
		var blade = player.get_node("Direction/Blade")
		var sprite = blade.get_node("Sprite3D")
		var art_hash: int = hash(sprite.texture.get_image().get_data())
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = true
		Input.parse_input_event(event)
		await ticks(3)
		check(player.fsm.current_state.name == "Parry", kind + " actual right-click enters parry")
		check(player.current_animation == "idle", kind + " body has no unrelated baked sword")
		check(hash(sprite.texture.get_image().get_data()) == art_hash, kind + " keeps equipped art")
		check(blade.visible and blade._guarding and blade._guard_amount > 0.0, kind + " parry raises equipped weapon visibly")
		await capture("guard-" + kind)
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		Input.parse_input_event(event)
		# Apply real attributed damage during the actual Player parry window.
		var foe = load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate()
		stage.add_child(foe)
		foe.global_position = player.global_position + player.forward() * 2
		foe.set_physics_process(false)
		await ticks(2)
		var hp: float = player.health
		player.get_node("Direction/HurtArea3D").take_damage(-player.forward(), 1, foe)
		check(player.health == hp and player.fsm.states.parry._phase == 2, kind + " native parry success protects HP")
		check(blade.visible and blade._guarding, kind + " successful parry keeps equipped guard visible")
		foe.queue_free()
		await ticks(30)
		check(blade.visible and not blade._guarding and not player.parrying and player.parry_cooldown_timer > 0, kind + " guard/cooldown cleans up on exit")
	# Keyboard-only hold repeats native normal strikes against a real HurtArea.
	var sword: String = manager.grant_item("sword")
	manager.equip_item(sword)
	player.fsm.change_state(player.fsm.states.idle)
	await ticks(4)
	var dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	stage.add_child(dummy)
	dummy.global_position = player.global_position + Vector3.RIGHT * 1.5
	await ticks(5)
	var hits := [0]
	var feedback := [false]
	player.get_node("Direction/HitArea3D").hitted.connect(func(_area): feedback[0] = true)
	dummy.get_node("Direction/HurtArea3D").hurt.connect(func(_dir, _damage): hits[0] += 1)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.keycode = KEY_J
	key.pressed = true
	Input.parse_input_event(key)
	await ticks(150)
	key = InputEventKey.new()
	key.physical_keycode = KEY_J
	key.keycode = KEY_J
	Input.parse_input_event(key)
	check(hits[0] >= 2 and player.forward().dot(Vector3.RIGHT) > 0.99, "actual heldJ repeats multiple contacts with keyboard auto aim")
	check(feedback[0], "native hit feedback is triggered by real contact")
	await capture("keyboard-held-combat")
	dummy.queue_free()
	await ticks(40)
	check(player.fsm.current_state.name != "Attack", "releasing held key restores normal control")
	for f in [1, 2]:
		if f == 2:
			manager.change_stage("res://levels/level_1/basement_2.tscn", "f2_start", false)
			stage = await loaded("res://levels/level_1/basement_2.tscn")
			player = stage.player
		player.invincible = true
		player.set_physics_process(false)
		for prop in stage.find_children("*", "DecorProp", true, false):
			if prop.name not in ["PrisonBedWest", "PrisonBedEast", "ResearchDesk", "ArchiveBoxes"]: continue
			var all: Array = []
			mesh_bounds(prop._built, prop, all)
			var bounds: AABB = all[0]
			for box in all.slice(1): bounds = bounds.merge(box)
			check(bounds.size.x <= prop.collision_size.x + 0.06 and bounds.size.z <= prop.collision_size.z + 0.06, str(prop.name) + " collider covers real imported visual footprint")
			var origin: Vector3 = prop.to_global(Vector3(prop.collision_size.x * 0.5 + 1.5, 0.2, 0))
			player.global_position = origin
			await ticks(2)
			var hit = player.move_and_collide(prop.global_basis * Vector3(-3, 0, 0))
			check(hit != null, str(prop.name) + " actual Player cannot walk into furniture")
			stage.camera_rig.snap_to_target()
			if str(prop.get_path()).contains("Decor/Room1/"): await capture("collision-b%d-%s" % [f, prop.name])
	print("N192_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
