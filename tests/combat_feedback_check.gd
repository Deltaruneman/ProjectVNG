extends "res://tests/weapon_combo_check.gd"

var rig: CameraRig

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_feedback_checks.call_deferred()

func death_effects() -> Array[Node]:
	var overlay := get_node_or_null("PixelFXOverlay")
	var result: Array[Node] = []
	if overlay != null:
		for effect in overlay.get_children():
			if effect.has_meta("enemy_death_feedback"):
				result.append(effect)
	return result

func run_feedback_checks() -> void:
	SaveSystem.save_path = "user://combat-feedback-n130-fixture.json"
	GameManager.reset()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("242b3d")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 0.2, 40)
	shape.shape = box
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = box.size
	mesh.mesh = plane
	ground.add_child(mesh)
	ground.position.y = -0.1
	add_child(ground)
	rig = preload("res://scenes/camera/camera_rig.tscn").instantiate() as CameraRig
	add_child(rig)
	camera = rig.camera
	camera.make_current()
	for kind in ["sword", "axe", "spear", "dagger", "starter_blade"]:
		await fresh(kind)
		rig.target = player
		rig.snap_to_target()
		player._melee_pointer_input = false
		var stamina_before := player.stamina
		Input.action_press("attack")
		await frames(2)
		check(player.fsm.current_state == state and int(state.get("_phase")) == 1, kind + " press immediately enters normal strike")
		var entries := 1
		var previous_strike := int(state.get("_strike_index"))
		var was_attacking := true
		var forbidden := false
		var cooldown_seen := false
		for i in 180:
			await frames(1)
			var attacking := player.fsm.current_state == state
			var strike := int(state.get("_strike_index"))
			if attacking and (not was_attacking or strike != previous_strike):
				entries += 1
			if attacking:
				forbidden = forbidden or int(state.get("_phase")) not in [1, 7]
			cooldown_seen = cooldown_seen or player.attack_input_cooldown > 0.0
			was_attacking = attacking
			previous_strike = strike
		check(entries >= 4 and cooldown_seen, kind + " continuous hold repeats across complete combos and their recovery")
		check(not forbidden and player.stamina >= stamina_before - 0.1, kind + " hold never charges or spends attack stamina")
		check(rig._shake_remaining == 0, kind + " missed swings never shake the camera")
		Input.action_release("attack")
		await frames(75)
		check(player.fsm.current_state != state, kind + " release stops future strikes")
	# A tap starts only one strike; no phantom buffer from its initial press.
	await fresh("sword")
	rig.target = player
	rig.snap_to_target()
	player._melee_pointer_input = false
	await click()
	check(await phase(7), "tap reaches link without a second strike")
	check(int(state.get("_strike_index")) == 0, "tap does not buffer itself")
	await frames(55)
	Input.action_press("attack")
	await frames(5)
	Input.action_press("dash")
	await frames(2)
	check(player.fsm.current_state == player.fsm.states.dash, "dash immediately cancels held melee")
	Input.action_release("attack")
	Input.action_release("dash")
	await frames(70)
	player.position = Vector3.ZERO
	player.stop_move()
	rig.snap_to_target()
	await frames(4)
	# Camera is rendered and sampled across time, with a fixed real world aim point.
	var point := camera.unproject_position(player.global_position + Vector3(2, 0.75, 0))
	rig.set_touch_aim_screen_point(point)
	var aim_before := rig.top_down_aim_point()
	var melee_before: Vector3 = player._melee_direction_from_screen(camera, point)
	var basis_before := camera.global_basis
	var peak := 0.0
	var aim_error := 0.0
	var melee_error := 0.0
	rig.add_screen_shake(100.0, 100.0)
	for i in 35:
		await frames(1)
		peak = maxf(peak, rig._shake_offset.length())
		aim_error = maxf(aim_error, rig.top_down_aim_point().distance_to(aim_before))
		melee_error = maxf(melee_error, player._melee_direction_from_screen(camera, point).distance_to(melee_before))
	check(peak > 0.01 and peak <= 0.181, "rendered camera translates with a hard amplitude cap")
	check(camera.global_basis.is_equal_approx(basis_before), "shake never rotates the camera")
	check(aim_error < 0.005 and melee_error < 0.005, "skill and melee aim stay stable while camera visibly shakes")
	check(rig._shake_offset == Vector3.ZERO and rig._shake_remaining == 0, "shake fully decays with no residual drift")
	rig.screen_shake_intensity = 0
	rig.add_screen_shake(0.1, 0.2)
	await frames(2)
	check(rig._shake_remaining == 0, "zero intensity disables shake")
	rig.screen_shake_intensity = 1
	rig.add_screen_shake(0.1, 0.2)
	await frames(2)
	get_tree().paused = true
	await get_tree().create_timer(0.05, true).timeout
	check(rig._shake_offset == Vector3.ZERO, "pause immediately clears camera shake")
	get_tree().paused = false
	rig.add_screen_shake(0.1, 0.2)
	await frames(2)
	rig.snap_to_target()
	check(rig._shake_offset == Vector3.ZERO, "teleport/snap clears camera shake")
	rig.add_screen_shake(0.1, 0.2)
	player.start_talk()
	await frames(2)
	check(rig._shake_offset == Vector3.ZERO, "dialogue clears camera shake")
	player.finish_talk()
	# A real physics contact produces one local impact hold and camera impulse.
	var target := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	target.position = Vector3(0, 0, 1.6)
	add_child(target)
	await frames(4)
	var hp_before := target.health
	Input.action_press("attack")
	var contact_shake := false
	var contact_spark := false
	for i in 25:
		await frames(1)
		contact_shake = contact_shake or rig._shake_remaining > 0
		var overlay := get_node_or_null("PixelFXOverlay")
		if overlay != null:
			contact_spark = contact_spark or overlay.get_children().any(func(node: Node) -> bool: return node.has_meta("melee_contact_feedback"))
	Input.action_release("attack")
	check(target.health < hp_before and contact_shake, "actual melee damage triggers camera impulse")
	check(contact_spark, "confirmed melee damage produces a short pixel impact spark")
	target.queue_free()
	await frames(80)
	rig.clear_screen_shake()
	player.invincible = false
	player.fsm.current_state.take_damage(1.0)
	check(rig._shake_remaining > 0.0, "actual received player damage triggers camera impulse")
	player.invincible = true
	await frames(75)
	# Actual Skeleton hurt/death callback keeps loot and original animation alive.
	check(BattleVFX._load_pixelfx_frames("spawn/poof") != null, "existing pixelfx poof sheet and timing metadata load")
	var enemy := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	enemy.position = Vector3(2.2, 0, 0)
	add_child(enemy)
	enemy.set_physics_process(false)
	await frames(2)
	check(death_effects().is_empty(), "enemy initialization does not emit death FX")
	var exp_before := get_children().filter(func(node: Node) -> bool: return node is ExpPointPickup).size()
	var hurt := enemy.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.take_damage(Vector3.RIGHT, enemy.health + 1, player)
	check(death_effects().size() == 1 and enemy.state == &"death", "lethal hit emits exactly one poof and keeps authored death state")
	var poof := death_effects()[0]
	check(poof.get_parent() != enemy and not enemy.is_ancestor_of(poof), "death poof is owned outside the dying enemy")
	enemy.health = 0
	enemy.health = 0
	check(death_effects().size() == 1, "repeated zero-health notifications cannot duplicate death FX")
	await frames(5)
	check(get_children().filter(func(node: Node) -> bool: return node is ExpPointPickup).size() == exp_before + 1, "lethal feedback keeps exactly one EXP drop")
	await capture("combat-death-poof")
	enemy.queue_free()
	await frames(2)
	check(is_instance_valid(poof), "poof survives enemy deletion")
	await frames(70)
	check(not is_instance_valid(poof) and death_effects().is_empty(), "death FX cleans itself up after playback")
	print("COMBAT_FEEDBACK_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
