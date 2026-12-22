extends "res://tests/mobile_mentor_check.gd"

# Run at --fixed-fps 60 from a tools/run_visual_trial.ps1 copy only.
func _ready() -> void:
	if not ProjectSettings.get_setting("application/config/use_custom_user_dir", false) \
			or not OS.get_user_data_dir().get_file().begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run_checks.call_deferred()


func run_checks() -> void:
	SaveSystem.save_path = "user://responsiveness.json"
	GameManager.reset()
	_obstacle(Vector3.DOWN * 0.1, Vector3(80, 0.2, 80))
	var rig := preload("res://scenes/camera/camera_rig.tscn").instantiate() as CameraRig
	add_child(rig)
	camera = rig.camera
	camera.make_current()
	await fresh("sword")
	player.fsm.debug = false
	player.invincible = false
	rig.target = player
	rig.snap_to_target()
	await frames(10)
	for moving in [false, true]:
		for ticks in [21, 40, 55, 70]:
			player.position = Vector3.ZERO
			if moving:
				Input.action_press("right")
			await frames(4)
			await click()
			await frames(ticks - 4)
			await click()
			check(player.fsm.current_state == state and state.get("_phase") == 1,
				"second tap starts strike at %d ticks moving=%s" % [ticks, moving])
			Input.action_release("right")
			await frames(70)
	await recovery_checks()
	await defense_checks()
	await aim_checks(rig)
	await touch_checks(rig)
	print("RESPONSIVENESS_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func recovery_checks() -> void:
	Input.action_press("attack")
	for i in 90:
		await frames()
		if player.attack_input_cooldown > 0.0:
			break
	Input.action_release("attack")
	check(state.get("_strike_index") == 2 and is_equal_approx(player.attack_input_cooldown, 0.35), "finisher still locks attack")
	await click()
	await frames(7)
	check(player.fsm.current_state != state and not player._attack_queued, "early spam discarded")
	await frames(4)
	await click()
	check(player.fsm.current_state != state and player._attack_queued, "late tap waits for recovery")
	await frames(7)
	check(player.fsm.current_state == state and state.get("_strike_index") == 0, "one buffered attack")
	await frames(18)
	check(state.get("_strike_index") == 0, "no phantom repeat")
	await frames(42)
	player.attack_input_cooldown = 0.1
	await click()
	get_tree().paused = true
	await get_tree().create_timer(0.05, true).timeout
	get_tree().paused = false
	await frames(8)
	check(player.fsm.current_state == player.fsm.states.idle, "pause clears pending attack")


func defense_checks() -> void:
	Input.action_press("attack")
	await frames(8)
	Input.action_press("parry")
	await frames(2)
	Input.action_release("parry")
	check(player.fsm.current_state == state, "parry leaves the hit window intact")
	await frames(6)
	check(player.parrying and is_equal_approx(player.stamina, 85.0), "late parry interrupts held combo once")
	Input.action_release("attack")
	await frames(65)
	await click()
	Input.action_press("parry")
	Input.action_press("dash")
	await frames(3)
	Input.action_release("parry")
	Input.action_release("dash")
	check(player.fsm.current_state == player.fsm.states.dash and not player.parrying, "dash wins simultaneous inputs")
	await frames(130)
	for amount in [19.0, 20.0, 21.0]:
		player.stamina = amount
		player._stamina_regen_delay = 1.0
		Input.action_press("dash")
		await frames(3)
		Input.action_release("dash")
		var dodging: bool = player.fsm.current_state == player.fsm.states.dash
		check(dodging == (amount >= 20.0) and is_equal_approx(player.stamina, amount - (20.0 if dodging else 0.0)), "dash cost at " + str(amount))
		await frames(16)
		check(player.stamina_exhausted == (amount == 20.0), "post-dash exhaustion at " + str(amount))
		await frames(110)
	player.stamina = 15.0
	player._stamina_regen_delay = 1.0
	Input.action_press("parry")
	await frames(3)
	Input.action_release("parry")
	check(player.parrying and player.stamina == 0.0, "last 15 stamina buys a guard")
	await frames(34)
	check(player.stamina_exhausted, "exhaustion follows the guard")
	await frames(70)


func aim_checks(rig: CameraRig) -> void:
	player.position = Vector3.ZERO
	rig.snap_to_target()
	var front := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	var rear := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	front.position = rig.movement_vector(Vector2.UP) * 2.8
	rear.position = rig.movement_vector(Vector2.DOWN) * 1.5
	add_child(front)
	add_child(rear)
	await frames(5)
	Input.action_press("up")
	check(player.get_melee_attack_direction().dot(front.position.normalized()) > 0.99, "keyboard prefers movement direction")
	Input.action_release("up")
	check(player.get_melee_attack_direction().dot(rear.position.normalized()) > 0.99, "stationary keyboard targets nearest")
	var motion := InputEventMouseMotion.new()
	motion.position = camera.unproject_position(front.global_position + Vector3.UP * 0.75)
	motion.relative = Vector2(4, 0)
	get_viewport().push_input(motion, true)
	var hp := front.health
	var rear_hp := rear.health
	var button := InputEventMouseButton.new()
	button.position = motion.position
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	Input.parse_input_event(button)
	await frames(3)
	check(player.fsm.current_state == state, "left click still starts a normal attack")
	var release := button.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	await frames(17)
	check(front.health == hp and rear.health < rear_hp, "left click hits nearest enemy even with cursor over farther enemy")
	front.queue_free()
	await frames(45)
	check(player.get_melee_attack_direction().dot(rear.position.normalized()) > 0.99, "cursor cannot steer the next strike either")
	rear.queue_free()
	await frames(4)


func touch_checks(rig: CameraRig) -> void:
	var controls = get_tree().get_first_node_in_group("mobile_controls")
	controls.show()
	controls._base_texture = controls._load_pack_texture(controls.JOYSTICK_BACKGROUND_PATH)
	controls._handle_texture = controls._load_pack_texture(controls.JOYSTICK_HANDLE_PATH)
	controls._create_joystick()
	controls._create_action_buttons()
	controls._layout_controls()
	await frames(4)
	var center: Vector2 = controls._joystick_zone.get_global_rect().get_center()
	var attack: Vector2 = controls._button_centers.attack
	for amount in [0.2, 1.0]:
		touch(21, center, true)
		var radius: float = controls._joystick_zone.size.x * 0.34
		drag(21, center + Vector2.RIGHT * radius * lerpf(controls.JOYSTICK_DEADZONE, 1.0, amount))
		await frames(4)
		var axis := rig.movement_vector(Vector2.RIGHT)
		check(is_equal_approx(player.velocity.dot(axis), 8.0 * amount), "analog running " + str(amount))
		touch(22, attack, true)
		await frames(5)
		check(is_equal_approx(player.velocity.dot(axis), 3.6 * amount), "analog melee " + str(amount))
		drag(22, attack + Vector2.LEFT * 70)
		check(player.get_melee_attack_direction().dot(axis) < -0.99, "attack drag overrides movement")
		touch(22, attack, false, true)
		touch(21, center, false, true)
		await frames(45)
		check(not Input.is_action_pressed("attack") and controls.get_movement_vector() == Vector2.ZERO, "touch cancellation releases both sticks")
