extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") not in ["ArcanaMeleeN124", "ArcanaMobileN173", "ArcanaMentorN210CompactN190"]:
		get_tree().quit(2)
		return
	mobile_checks.call_deferred()

func mobile_checks() -> void:
	SaveSystem.save_path = "user://mobile-mentor-fixture.json"
	GameManager.reset()
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30,0.2,30)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,6,8)
	camera.look_at(Vector3(0,0.7,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8
	await fresh("sword")
	var controls = get_tree().get_first_node_in_group("mobile_controls")
	check(not controls.visible and controls._joystick_zone == null, "desktop starts without joystick or touch buttons")
	var hud := player.get_node("Hud") as PlayerHUD
	check(hud._skill_bar_frame.visible and hud._menu_shortcuts.visible, "desktop retains PC hotbar and menu shortcuts")
	# Simulate a touch surface using the same shipped controls and assets.
	controls.visible = true
	controls._base_texture = controls._load_pack_texture(controls.JOYSTICK_BACKGROUND_PATH)
	controls._handle_texture = controls._load_pack_texture(controls.JOYSTICK_HANDLE_PATH)
	controls._create_joystick()
	controls._create_action_buttons()
	controls._layout_controls()
	await frames(3)
	check(not hud._skill_bar_frame.visible and not hud._quick_panel.visible and not hud._menu_shortcuts.visible, "mobile removes duplicate PC hotbar and shortcuts")
	check(controls._button_icons.inventory.texture != null and controls._button_icons.skill_tree.texture != null, "mobile bag and skill book use Arcana icons")
	check(not controls._button_nodes.carry.visible and not controls._button_nodes.parry.visible and not controls._button_nodes.active_skill_2.visible, "minimal layout hides secondary actions and locked skills")
	# Stage._ready still supports legacy levels by mounting a fallback HUD.
	# A Player-owned HUD must remain the only input source in modern levels.
	var duplicate_hud := preload("res://ui/hud.tscn").instantiate()
	add_child(duplicate_hud)
	await frames(3)
	check(not is_instance_valid(duplicate_hud) and get_tree().get_nodes_in_group("mobile_controls").size() == 1, "legacy fallback HUD cannot duplicate or steal Player touch input")
	# Touch-only locomotion must move the actual body, without an attack or key.
	await frames(10)
	var initial_position := player.position
	var stick_center: Vector2 = controls._joystick_zone.global_position + controls._joystick_zone.size * 0.5
	for heading in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var origin := player.position
		touch(21, stick_center, true)
		drag(21, stick_center + heading * 34.0)
		await frames(24)
		var displacement := Vector2(player.position.x - origin.x, player.position.z - origin.z)
		print("TOUCH_ONLY_DIAGNOSTIC input=",controls.get_movement_vector()," state=",player.fsm.current_state.name," velocity=",player.velocity," moved=",displacement," attack=",Input.is_action_pressed("attack"))
		check(displacement.dot(heading) > 0.15 and not Input.is_action_pressed("attack"), "touch alone moves actual Player from idle " + str(heading))
		touch(21, stick_center + heading * 34.0, false)
		await frames(5)
		check(controls.get_movement_vector() == Vector2.ZERO and Vector2(player.velocity.x,player.velocity.z).length() < 0.01,"touch-only release stops actual Player")
	player.position = initial_position
	await frames(3)
	player._melee_pointer_input = false
	var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	dummy.position = Vector3(0,0,-1.7)
	add_child(dummy)
	player.face_movement(Vector3.BACK)
	await frames(5)
	check(player.get_melee_attack_direction().dot(Vector3.FORWARD) > 0.99, "auto targeting finds nearby enemy behind player without manual aim")
	# A thumb landing away from the center is still a press, not an aim drag.
	var aim_center: Vector2 = controls._button_centers.attack
	var aim_radius: float = controls._button_sizes.attack * 0.5
	for angle in [0.0, PI/4, PI/2, 3*PI/4, PI, 5*PI/4, 3*PI/2, 7*PI/4]:
		var landing := aim_center + Vector2.from_angle(angle) * aim_radius * 0.8
		touch(24, landing, true)
		check(controls.get_attack_vector() == Vector2.ZERO, "off-center ATK touch starts in auto mode " + str(angle))
		check(player.get_melee_attack_direction().dot(Vector3.FORWARD) > 0.99, "off-center ATK still acquires enemy " + str(angle))
		drag(24, landing + Vector2(1, 1))
		check(controls.get_attack_vector() == Vector2.ZERO, "minor thumb jitter retains auto aim " + str(angle))
		drag(24, landing + Vector2(-80, 0))
		check(controls.get_attack_vector().x < -0.99, "intentional drag uses touch origin " + str(angle))
		drag(24, landing)
		check(controls.get_attack_vector() == Vector2.ZERO, "return to touch origin restores auto aim " + str(angle))
		touch(24, landing, false)
	var hp := dummy.health
	var stamina_before := player.stamina
	var start_position := player.position
	controls._joystick_vector = Vector2(0.3,0)
	touch(24, aim_center + Vector2.RIGHT * aim_radius * 0.8, true)
	var saw_charge := false
	for i in 180:
		await frames(1)
		saw_charge = saw_charge or (player.fsm.current_state == state and int(state.get("_phase")) in [2,3,4,5,8])
		if i == 12:
			controls._joystick_vector = Vector2.ZERO
	check(dummy.health <= hp - 3, "holding touch ATK lands repeated ordinary hits")
	check(not saw_charge and player.stamina >= stamina_before - 0.1, "touch ATK never becomes a charge or spends charge stamina")
	check(player.position.distance_to(start_position) > 0.02, "joystick movement works while holding attack")
	touch(24, aim_center + Vector2.RIGHT * aim_radius * 0.8, false)
	await frames(60)
	hp = dummy.health
	await frames(60)
	check(dummy.health == hp and not Input.is_action_pressed("attack"), "finger release stops repeat input and queued chain settles")
	controls._begin_repeat_attack()
	await frames(3)
	get_tree().paused = true
	await get_tree().create_timer(0.1, true).timeout
	check(not controls._repeat_attack_held and not Input.is_action_pressed("attack"), "pause clears held repeat and synthesized attack")
	get_tree().paused = false
	for i in 120:
		await frames(1)
		if player.attack_input_cooldown <= 0.0 and player.fsm.current_state == player.fsm.states.idle:
			break
	check(not controls._button_nodes.has("melee_charge"), "charge button removed: ATK hold is the only melee action")
	controls._begin_repeat_attack()
	await frames(2)
	player.start_talk()
	await frames(2)
	check(not controls._repeat_attack_held and not Input.is_action_pressed("attack"), "dialogue cancels mobile repeat input")
	player.finish_talk()
	controls._begin_repeat_attack()
	controls.hide()
	await frames(2)
	check(not controls._repeat_attack_held and not Input.is_action_pressed("attack"), "hiding controls releases synthetic attack")
	controls.show()
	for action: String in ["attack","dash","parry","interact"]:
		var center: Vector2 = controls._button_centers[action]
		var radius: float = controls._button_sizes[action] * 0.5
		check(center.x - radius >= 0 and center.y - radius >= 0 and center.x + radius <= controls.size.x + 1 and center.y + radius <= controls.size.y + 1, "touch control fits viewport " + action)
	var layout_clear := true
	for first in controls._button_centers:
		for second in controls._button_centers:
			if first != second:
				layout_clear = layout_clear and controls._button_centers[first].distance_to(controls._button_centers[second]) >= (controls._button_sizes[first] + controls._button_sizes[second]) * 0.5 + 2.0
	check(layout_clear, "all touch button hit circles have separation at base viewport")
	camera.make_current()
	await frames(3)
	check(controls._joystick_zone.size.x <= 101 and controls._joystick_handle.size.x < 50, "joystick textures respect authored control sizes")
	check(controls._button_nodes.attack.position.is_equal_approx(controls._button_centers.attack - Vector2.ONE * controls._button_sizes.attack * 0.5), "attack texture and label share the same center")
	# Exercise real viewport touch dispatch, not only button signals.
	await frames(60)
	camera.make_current()
	var attack_center: Vector2 = controls._button_centers.attack
	var joy_center: Vector2 = controls._joystick_zone.global_position + controls._joystick_zone.size * 0.5
	touch(11, joy_center, true)
	touch(12, attack_center, true)
	await frames(2)
	check(controls._joystick_touch_index == 11 and controls._attack_touch_index == 12, "two fingers independently own movement and attack")
	check(controls.get_attack_vector() == Vector2.ZERO, "center hold preserves auto aim")
	drag(11, joy_center + Vector2(-130, 0))
	drag(12, attack_center + Vector2(-85, 0))
	await frames(2)
	check(controls.get_movement_vector().x < -0.99, "joystick stays captured beyond its original circle")
	check(controls._repeat_attack_held and controls.get_attack_vector().x < -0.99, "dragging attack outside circle keeps repeat and selects heading")
	check(player.get_melee_attack_direction().dot(Vector3.LEFT) > 0.99, "manual attack heading overrides nearby off-axis target")
	touch(13, attack_center, true)
	touch(13, attack_center, false)
	await frames(1)
	check(controls._attack_touch_index == 12 and controls._repeat_attack_held, "another finger cannot steal or release attack")
	await capture("mobile-directional")
	touch(12, attack_center + Vector2(-85, 0), false, true)
	touch(11, joy_center + Vector2(-130, 0), false)
	await frames(2)
	check(not controls._repeat_attack_held and controls.get_attack_vector() == Vector2.ZERO and controls.get_movement_vector() == Vector2.ZERO, "cancel outside circles releases both sticks")
	# A centered joystick must clear its finger ID too.
	touch(11, joy_center, true)
	touch(12, attack_center, true)
	player.start_talk()
	await frames(2)
	check(controls._joystick_touch_index == -1 and controls._attack_touch_index == -1 and controls._aim_touch_index == -1, "dialogue clears even zero-vector touch ownership")
	check(not controls._button_nodes.carry.visible and controls._button_nodes.ui_cancel.visible, "blocked gameplay hides action hitboxes but keeps pause reachable")
	player.finish_talk()
	await frames(2)
	drag(12, attack_center + Vector2(0,-80))
	check(not controls._repeat_attack_held, "old finger cannot resume attack after dialogue")
	touch(11, joy_center + Vector2(15,0), true)
	await frames(1)
	check(controls.get_movement_vector().x > 0, "fresh movement touch works after interruption")
	touch(11, joy_center, false)
	var carry_center: Vector2 = controls._button_centers.carry
	var more_center: Vector2 = controls._more_label.get_global_rect().get_center()
	touch(19, more_center, true)
	touch(19, more_center, false)
	await frames(2)
	check(controls._more_expanded and controls._button_nodes.carry.visible and controls._button_nodes.parry.visible, "plus button reveals secondary actions with a real touch")
	touch(14, carry_center, true)
	await frames(1)
	check(Input.is_action_pressed("carry"), "native carry button receives actual touch")
	get_tree().paused = true
	await get_tree().create_timer(0.1, true).timeout
	check(not Input.is_action_pressed("carry"), "pause releases native held actions as well as attack")
	get_tree().paused = false
	await frames(2)
	touch(14, carry_center, false)
	touch(12, attack_center, true)
	controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(2)
	check(not Input.is_action_pressed("attack") and controls._attack_touch_index == -1, "focus loss clears attack ownership")
	controls.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(2)
	check(not controls._repeat_attack_held, "focus return requires a fresh touch")
	touch(12, attack_center, false)
	# Use the actual camera-rig mapping at multiple view angles.
	var rig := CameraRig.new()
	var rig_camera := Camera3D.new()
	rig_camera.name = "Camera3D"
	rig.add_child(rig_camera)
	add_child(rig)
	rig.set_process(false)
	rig.set_physics_process(false)
	rig_camera.make_current()
	touch(12, attack_center, true)
	drag(12, attack_center + Vector2(-70, -30))
	var camera_aim_ok := true
	for angle in [0.0, 90.0, 180.0, 270.0]:
		rig.yaw = deg_to_rad(angle)
		camera_aim_ok = camera_aim_ok and player.get_melee_attack_direction().dot(rig.movement_vector(controls.get_attack_vector()).normalized()) > 0.99
	check(camera_aim_ok, "attack stick follows actual CameraRig mapping at four yaws")
	touch(12, attack_center, false)
	camera.make_current()
	rig.queue_free()
	await frames(3)
	# Reuse the real PC HUD's computed skill presentation after form changes.
	var saved_form := GameManager.weapon_form
	var saved_skills := GameManager.unlocked_skills.duplicate()
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.append("active_fire_1")
	GameManager.unlocked_skills.append("active_fire_2")
	await frames(3)
	check(controls._button_icons.active_skill_1.texture == hud._skill_slot_icons[0].texture and controls._button_icons.active_skill_2.texture == hud._skill_slot_icons[1].texture, "mobile uses the same resolved skill textures as PC")
	check(controls._button_nodes.active_skill_2.visible, "newly unlocked skill appears on mobile")
	player.start_active_skill_cooldown("active_fire_2")
	await frames(3)
	check(controls._button_cooldowns.active_skill_2.visible and controls._button_cooldowns.active_skill_2.text == hud._skill_slot_cooldown_labels[1].text, "mobile cooldown mirrors PC after actual skill cooldown starts")
	GameManager.weapon_form = "ice"
	GameManager.unlocked_skills.append("active_ice_1")
	await frames(3)
	check(controls._button_icons.active_skill_1.texture == hud._load_skill_icon("ice_shard"), "changing equipped element refreshes the mobile icon")
	await capture("mobile-hud-icons")
	GameManager.weapon_form = saved_form
	GameManager.unlocked_skills.assign(saved_skills)
	controls._more_expanded = false
	controls._more_label.text = "+"
	await frames(3)
	await capture("mobile-mentor")
	print("MOBILE_MENTOR_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures==0 else 1)


func touch(index: int, point: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	get_viewport().push_input(event, true)


func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	get_viewport().push_input(event, true)
