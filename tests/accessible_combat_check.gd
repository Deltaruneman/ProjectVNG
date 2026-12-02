extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaAccessibleN151":
		get_tree().quit(2)
		return
	run_accessible.call_deferred()

func dummy_at(at: Vector3) -> EnemyCharacter:
	var actor := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	actor.position = at
	add_child(actor)
	return actor

func run_accessible() -> void:
	SaveSystem.save_path = "user://accessible-fixture.json"
	GameManager.reset()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("242b3d")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 0.2, 80)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 9, 10)
	camera.look_at(Vector3(0, 0.7, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.current = true
	for index in 8:
		await fresh("sword")
		player.position = Vector3.ZERO
		var guide := get_tree().get_first_node_in_group("control_guide")
		if guide != null:
			guide._close.pressed.emit()
		var heading := Vector3.BACK.rotated(Vector3.UP, index * PI / 4.0)
		var target := dummy_at(heading * 4.0)
		await frames(3)
		player.face_movement(-heading)
		player._melee_pointer_input = true
		check(player.get_melee_attack_direction().dot(heading) > 0.999, "nearest auto aim ignores opposite facing/cursor heading " + str(index))
		var hp := target.health
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		check(player.forward().dot(heading) > 0.999, "actual strike faces heading " + str(index))
		check(player.anim_player.assigned_animation == player.get_animation_name(), "body animation follows target view direction " + str(index))
		var shape := player.get_node("Direction/HitArea3D/CollisionShape3D") as CollisionShape3D
		var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
		check(is_equal_approx(shape.scale.x, float(equipment.get("width", 1.0)) * 2.25) and is_equal_approx(shape.scale.z, float(equipment.get("reach", 1.0)) * 2.25), "width and reach are another fifty percent larger heading " + str(index))
		await frames(28)
		check(target.health < hp, "real expanded physics contact at 4m heading " + str(index))
		if index == 1:
			player.fsm.change_state(state)
			player.fsm._update(0.0)
			state.call("_update_combo", 0.12)
			await capture("accessible-diagonal")
		target.queue_free()
		await frames(3)
	await fresh("sword")
	player.position = Vector3.ZERO
	var near := dummy_at(Vector3(-1.5, 0, -1))
	var far := dummy_at(Vector3(0, 0, 2.8))
	await frames(3)
	player.face_movement(Vector3.BACK)
	check(player._find_melee_aim_target(Vector3.BACK, false) == near, "nearest enemy behind beats farther enemy in front")
	player.fsm.change_state(state)
	player.fsm._update(0.0)
	var committed := player.forward()
	near.position = Vector3(1.5, 0, -1)
	state.call("_update_combo", 0.01)
	check(player.forward().dot(committed) > 0.999, "active swing direction stays stable")
	state.call("_start_combo")
	check(player.forward().dot(near.position.normalized()) > 0.999, "next strike reacquires moved nearest enemy")
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.0)
	player.position = Vector3.ZERO
	player.clear_skill_cast_aim()
	player._skill_aim_active = false
	player._refresh_skill_aim_point()
	check(player.get_skill_aim_direction().dot(near.position.normalized()) > 0.999, "tap skill auto aim can face behind third-person camera")
	near.visible = false
	player._refresh_skill_aim_point()
	check(player.get_skill_aim_direction().dot(Vector3.BACK) > 0.999, "skill skips hidden nearest target")
	far.position = Vector3(0, 0, 8)
	player._refresh_skill_aim_point()
	check(player.get_skill_aim_direction().dot(Vector3.BACK) > 0.999, "skill acquires target beyond melee range")
	far.position = Vector3(0, 3, 2)
	check(player._find_auto_aim_target(12) == null, "auto aim rejects other floor")
	near.visible = true
	near.position = Vector3(-2, 0, -1)
	player._begin_skill_aim("weapon_throw")
	player._finish_skill_aim("weapon_throw")
	check(player._cast_aim_point_valid and player._skill_aim_is_auto and player.get_skill_aim_direction().dot(near.position.normalized()) > 0.999, "actual tap-release commits automatic target")
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._next_state = player.fsm.states.idle
	player._cancel_skill_aim()
	player._begin_skill_aim("weapon_throw")
	player._process(0.31)
	check(player._skill_aim_active, "held skill enters manual aim after threshold")
	player._refresh_skill_aim_point()
	check(not player._skill_aim_is_auto, "held skill uses camera pointer rather than nearest target")
	player._cancel_skill_aim()
	var skill_hp := near.health
	player._begin_skill_aim("weapon_throw")
	player._finish_skill_aim("weapon_throw")
	await frames(35)
	check(near.health < skill_hp, "actual tap auto-aimed thrown weapon hits target behind player")
	check(player.forward().dot(near.position.normalized()) > 0.99, "cast body faces automatically selected target")
	near.queue_free()
	far.queue_free()
	await frames(3)
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	var warrior_scene := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn")
	var warrior := warrior_scene.instantiate() as EnemyCharacter
	warrior.position = Vector3(13, 0, 0)
	add_child(warrior)
	await frames(8)
	check(warrior.found_player == player, "real detection acquires player thirteen meters away")
	check(is_equal_approx(warrior.detect_player_area.get_node("CollisionShape3D").shape.radius, 15.75), "warrior sight increased seventy-five percent")
	check(is_equal_approx(warrior.movement_speed, 4.4) and is_equal_approx(warrior.attack_cooldown, 0.4), "warrior moves faster and attacks more often")
	var start := warrior.position.x
	await frames(30)
	check(warrior.position.x < start - 0.8, "actual physics enemy pursues from expanded detection range")
	var pristine := warrior_scene.instantiate() as EnemyCharacter
	check(is_equal_approx(pristine.get_node("Direction/DetectPlayerArea3D/CollisionShape3D").shape.radius, 9.0), "shared scene detection resource remains unchanged")
	pristine.free()
	warrior.set_physics_process(false)
	warrior.position = Vector3(24, 0, 0)
	var manager := player.get_node("Hud/EnemyIndicatorLayer/EnemyIndicators")
	manager._refresh_remaining = 0.0
	manager._process(0.2)
	await frames(2)
	check(manager._markers.has(warrior.get_instance_id()), "HUD creates marker for living offscreen enemy")
	var marker = manager._markers.get(warrior.get_instance_id())
	if marker != null:
		marker._process(0.0)
		check(marker.visible and marker.marker_color == Color("ff424f") and marker.enemy_marker and is_equal_approx(marker.marker_scale, 0.5), "offscreen enemy arrow is red and half size")
		check(marker.get_viewport_rect().grow(-40).has_point(marker._edge_position), "arrow clamps inside viewport edge")
		await capture("accessible-red-arrows")
		warrior.position = Vector3(2, 0, 0)
		marker._process(0.0)
		check(not marker.visible, "arrow hides when enemy enters view")
		warrior.position = Vector3(-24, 0, 0)
		marker._process(0.0)
		check(marker.visible and marker._direction.x < 0, "arrow follows enemy to opposite screen edge")
	warrior.health = 0
	manager._refresh_remaining = 0.0
	manager._process(0.2)
	check(not manager._markers.has(warrior.get_instance_id()), "death removes enemy arrow")
	warrior.queue_free()
	await frames(2)
	var chest_marker := preload("res://ui/chest_offscreen_indicator.gd").new()
	check(chest_marker.marker_color == Color("ffcf66") and not chest_marker.enemy_marker and is_equal_approx(chest_marker.marker_scale, 1.0), "chest marker keeps original gold icon mode")
	chest_marker.free()
	print("ACCESSIBLE_COMBAT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
