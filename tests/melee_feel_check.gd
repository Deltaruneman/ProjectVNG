extends "res://tests/weapon_combo_check.gd"

var notifications := 0

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_checks.call_deferred()

func dummy_at(at: Vector3) -> EnemyCharacter:
	var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	dummy.position = at
	add_child(dummy)
	return dummy

func arm_contact() -> HitArea3D:
	player.fsm.change_state(state)
	player.fsm._update(0.0)
	state.call("_start_combo")
	state.call("_set_hit_active", true)
	return player.get_node("Direction/HitArea3D") as HitArea3D

func run_checks() -> void:
	SaveSystem.save_path = "user://melee-fixture.json"
	GameManager.reset()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("242b3d")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.2, 30)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4, 6, 8)
	camera.look_at(Vector3(0, 0.9, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	camera.current = true
	await fresh("sword")
	player.fsm.debug = false
	player.face_movement(Vector3.BACK)
	var dummy := dummy_at(Vector3(0, 0, 1.6))
	var area := dummy.get_node("Direction/HurtArea3D") as HurtArea3D
	var hit := player.get_node("Direction/HitArea3D") as HitArea3D
	hit.hitted.connect(func(_area: Area3D) -> void: notifications += 1)
	await frames(4)
	var hp := dummy.health
	await click()
	check(await phase(7), "physical light strike reaches combo link")
	check(dummy.health < hp and notifications == 1, "actual physics overlap deals one hit and one reward notification")
	check(bool(state.get("_impact_played")), "actual damage schedules local impact hold")
	check(Engine.time_scale == 1.0 and not get_tree().paused, "impact does not pause or slow the world")
	hp = dummy.health
	await click()
	check(await phase(7), "next physical strike completes")
	check(dummy.health < hp and notifications == 2, "next strike rearms the same target")
	await capture("n124-melee")
	dummy.position = Vector3(8, 0, 8)
	await frames(50)
	player.set_physics_process(false)
	hit = arm_contact()
	var other := dummy_at(Vector3(-8, 0, 8))
	var other_area := other.get_node("Direction/HurtArea3D") as HurtArea3D
	var before_count := notifications
	hp = dummy.health
	hit._on_area_entered(area)
	var hit_hp := dummy.health
	check(hit_hp < hp and notifications == before_count + 1, "controlled first contact applies damage and reward once")
	check(is_equal_approx(float(state.get("_impact_remaining")), 0.045), "light impact hold is 45ms")
	for i in 5:
		hit._on_area_entered(area)
	check(dummy.health == hit_hp and notifications == before_count + 1, "repeat/re-entry contact cannot duplicate damage or rewards")
	var other_hp := other.health
	state.set("_impact_remaining", 0.02)
	hit._on_area_entered(other_area)
	check(other.health < other_hp and notifications == before_count + 2, "one sweep may hit another enemy")
	check(is_equal_approx(float(state.get("_impact_remaining")), 0.02), "crowd contacts cannot extend impact hold")
	# A second hurtbox belonging to the same enemy still identifies that enemy.
	var extra := HurtArea3D.new()
	other.get_node("Direction").add_child(extra)
	hit._on_area_entered(extra)
	check(notifications == before_count + 2, "multiple hurtboxes cannot duplicate an enemy contact")
	var invalid_area := Area3D.new()
	add_child(invalid_area)
	hit._on_area_entered(invalid_area)
	check(notifications == before_count + 2, "non-damage area cannot generate melee rewards")
	invalid_area.queue_free()
	state.call("_set_hit_active", false)
	state.call("_reset_swing_contacts")
	hit._on_area_entered(area)
	check(notifications == before_count + 2, "inactive hit window rejects delayed contact")
	state.call("_set_hit_active", true)
	player.fsm.change_state(player.fsm.states.idle)
	hit._on_area_entered(area)
	check(notifications == before_count + 2, "pending cancellation rejects contact before deferred shape disable")
	player.fsm._update(0.0)
	check(float(state.get("_impact_remaining")) == 0.0, "exit clears local hold")
	# Direct damage callers and generic hitboxes retain their existing interface.
	hp = dummy.health
	hit.hit(area)
	check(dummy.health < hp, "explicit hit remains available outside melee state")
	var generic := HitArea3D.new()
	add_child(generic)
	generic.damage = 1
	hp = dummy.health
	generic._on_area_entered(area)
	check(dummy.health < hp, "unconfigured shared hitbox keeps automatic damage behavior")
	generic.queue_free()
	hit = arm_contact()
	state.set("_strike_index", 2)
	hit._on_area_entered(area)
	check(is_equal_approx(float(state.get("_impact_remaining")), 0.065), "final combo contact uses 65ms hold")
	state.call("_reset_swing_contacts")
	dummy.health = 0
	before_count = notifications
	hit._on_area_entered(area)
	check(notifications == before_count, "dead target gives no new contact rewards")
	dummy.queue_free()
	other.queue_free()
	await frames(3)
	await fresh("sword")
	player.fsm.debug = false
	player.set_physics_process(false)
	player.face_movement(Vector3.BACK)
	hit = arm_contact()
	var committed: Vector3 = player.forward()
	Input.action_press("right")
	state.call("_update_combo", 0.02)
	check(player.forward().is_equal_approx(committed), "active swing does not turn when movement changes")
	var wanted: Vector3 = player.get_camera_movement_input().normalized()
	state.set("_next_strike", 1)
	state.call("_start_combo")
	check(player.forward().dot(wanted) > 0.999, "next swing commits camera-relative input direction")
	Input.action_release("right")
	committed = player.forward()
	state.set("_next_strike", 0)
	state.call("_start_combo")
	check(player.forward().is_equal_approx(committed), "no movement keeps prior facing")
	state.set("_impact_remaining", 0.045)
	var elapsed: float = state.get("_elapsed")
	Input.action_press("attack")
	state.call("_update", 0.016)
	Input.action_release("attack")
	state.call("_update", 0.016)
	check(float(state.get("_elapsed")) == elapsed, "impact holds weapon timeline briefly")
	check(bool(state.get("_buffered")) and not Input.is_action_pressed("attack"), "tap during impact is buffered after release")
	for i in 5:
		state.call("_update", 0.016)
	check(float(state.get("_elapsed")) > elapsed, "weapon timeline resumes automatically")
	state.set("_phase", 7)
	state.call("_update_link", 0.0)
	check(int(state.get("_strike_index")) == 1 and not bool(state.get("_buffered")), "impact-buffered tap advances once")
	state.set("_impact_remaining", 0.045)
	player.dash_cooldown_timer = 0.0
	player.stamina = Player.MAX_STAMINA
	Input.action_press("dash")
	state.call("_update", 0.016)
	Input.action_release("dash")
	check(player.fsm._next_state == player.fsm.states.dash, "dash cancels immediately during impact hold")
	player.fsm._update(0.0)
	check(float(state.get("_impact_remaining")) == 0.0 and not bool(state.get("_hit_active")), "dash cleanup clears hold and active contact window")
	# Existing final-combo policy remains: free movement with attack-only cooldown.
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.0)
	hit = arm_contact()
	state.set("_strike_index", 2)
	state.set("_buffered", true)
	state.call("_update_combo", 1.0)
	check(is_equal_approx(player.attack_input_cooldown, 0.35) and player.fsm._next_state == player.fsm.states.idle, "sword finisher locks attack for 0.35s and releases movement")
	check(not bool(state.get("_buffered")), "surplus final-strike click stays discarded")
	await aiming_checks()
	print("MELEE_N124_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func aiming_checks() -> void:
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.0)
	player.position = Vector3.ZERO
	camera.make_current()
	for projection in [Camera3D.PROJECTION_ORTHOGONAL, Camera3D.PROJECTION_PERSPECTIVE]:
		camera.projection = projection
		for yaw in [0.0, PI * 0.5, PI]:
			camera.position = Vector3(0, 6, 8).rotated(Vector3.UP, yaw)
			camera.look_at(Vector3(0, 0.75, 0))
			for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var screen := camera.unproject_position(direction * 2.0 + Vector3.UP * 0.75)
				var motion := InputEventMouseMotion.new()
				motion.position = screen
				motion.relative = Vector2(10, 5)
				player.face_movement(-direction)
				get_viewport().push_input(motion, true)
				check(player.get_melee_attack_direction().dot(-direction) > 0.999, "cursor cannot steer melee " + str(projection) + "/" + str(yaw) + "/" + str(direction))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 6, 8)
	camera.look_at(Vector3(0, 0.75, 0))
	var front := dummy_at(Vector3(0, 0, 2))
	var side := dummy_at(Vector3(1.4, 0, 0.7))
	await frames(3)
	check(player._find_melee_aim_target(Vector3.BACK, true) == front, "movement assist selects nearby enemy in aim cone")
	front.position = Vector3(0, 0, -2)
	check(player._find_melee_aim_target(Vector3.BACK, true) == null, "movement assist rejects behind and outside narrow cone")
	check(player._find_melee_aim_target(Vector3.BACK, false) == side, "stationary auto-target chooses the closest eligible enemy")
	side.visible = false
	check(player._find_melee_aim_target(Vector3.BACK, false) == front, "auto mode can turn to nearby enemy behind when forward target disappears")
	front.visible = false
	check(player._find_melee_aim_target(Vector3.BACK, false) == null, "hidden spawn cannot be selected")
	side.visible = true
	side.health = 0
	check(player._find_melee_aim_target(Vector3.BACK, false) == null, "dead target cannot be selected")
	side.health = 100
	side.position = Vector3(0, 2, 1.5)
	check(player._find_melee_aim_target(Vector3.BACK, false) == null, "other-floor target rejected")
	side.position = Vector3(0, 0, 20)
	check(player._find_melee_aim_target(Vector3.BACK, false) == null, "distant target does not turn melee")
	front.visible = true
	front.position = Vector3(0, 0, 2)
	side.position = Vector3(sin(deg_to_rad(20.0)), 0, cos(deg_to_rad(20.0))) * 1.5
	check(player._find_melee_aim_target(Vector3.BACK, true) == front, "movement alignment beats a closer off-axis enemy")
	side.position = Vector3(-8, 0, 8)
	var wall := _obstacle(Vector3(0, 1, 1), Vector3(2, 2, 0.2))
	await frames(3)
	check(player._find_melee_aim_target(Vector3.BACK, true) == null, "world wall blocks target assistance")
	wall.queue_free()
	await frames(3)
	check(player._find_melee_aim_target(Vector3.BACK, true) == front, "target becomes eligible after wall removal")
	player.face_movement(Vector3.BACK)
	check(player.get_melee_attack_direction().dot(Vector3.BACK) > 0.999, "auto mode returns direction toward selected enemy")
	front.queue_free()
	side.queue_free()
	await frames(3)
	player.face_movement(Vector3.LEFT)
	check(player.get_melee_attack_direction().dot(Vector3.LEFT) > 0.999, "no target preserves current forward direction")
	if DisplayServer.get_name() == "headless":
		print("SKIP physical cursor checks in headless")
		return
	var original := get_viewport().get_mouse_position()
	var right := camera.unproject_position(Vector3.RIGHT * 2.0 + Vector3.UP * 0.75)
	get_viewport().warp_mouse(right)
	await frames(3)
	check(get_viewport().get_mouse_position().distance_to(right) < 3.0, "physical cursor moves opposite facing")
	check(player.get_melee_attack_direction().dot(Vector3.LEFT) > 0.99, "empty-space cursor preserves facing")
	arm_contact()
	check(player.forward().dot(Vector3.LEFT) > 0.99, "normal strike commits facing without a target")
	get_viewport().warp_mouse(camera.unproject_position(Vector3.FORWARD * 2.0 + Vector3.UP * 0.75))
	await frames(3)
	state.call("_update_combo", 0.01)
	check(player.forward().dot(Vector3.LEFT) > 0.99, "moving mouse cannot rotate an already committed swing")
	state.set("_next_strike", 1)
	state.call("_start_combo")
	check(player.forward().dot(Vector3.LEFT) > 0.99, "next combo strike still ignores mouse")
	get_viewport().warp_mouse(original)
