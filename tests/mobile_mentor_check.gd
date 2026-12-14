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
	check(controls._more_expanded and not controls._button_nodes.carry.visible and controls._button_nodes.parry.visible, "plus reveals secondary combat without forcing unavailable carry")
	await frames(60)
	var mushroom := preload("res://scenes/enemies/mushroom/mushroom.tscn").instantiate() as CharacterBody3D
	add_child(mushroom)
	mushroom.set_physics_process(false)
	mushroom.collision_layer = 64
	mushroom.collision_mask = 0
	mushroom.global_position = player.get_node("Direction/GrabArea3D/CollisionShape3D").global_position
	controls._more_expanded = false
	await frames(5)
	print("CARRY_DIAGNOSTIC state=", player.fsm.current_state.name, " overlaps=", player.get_node("Direction/GrabArea3D").get_overlapping_bodies(), " target=", player.fsm.states.carry._find_target(), " visible=", controls._button_nodes.carry.visible)
	check(controls._button_nodes.carry.visible, "real grabbable reveals carry without expanding")
	touch(14, carry_center, true)
	await frames(4)
	check(Input.is_action_pressed("carry"), "native carry button receives actual touch")
	check(player.fsm.current_state == player.fsm.states.carry and player.fsm.states.carry.carried == mushroom and controls._button_nodes.carry.visible, "actual held mushroom keeps carry visible for throw")
	get_tree().paused = true
	await get_tree().create_timer(0.1, true).timeout
	check(not Input.is_action_pressed("carry"), "pause releases native held actions as well as attack")
	get_tree().paused = false
	await frames(2)
	touch(14, carry_center, false)
	await frames(16)
	touch(15, carry_center, true)
	await frames(4)
	check(player.fsm.states.carry.charging and controls._button_nodes.carry.visible, "held carry stays visible while charging throw")
	await capture("moba-context-carry")
	touch(15, carry_center, false)
	await frames(4)
	check(player.fsm.states.carry.carried == null and not controls._button_nodes.carry.visible, "release throws actual carried target and hides carry")
	player.fsm.change_state(player.fsm.states.idle)
	mushroom.queue_free()
	await frames(3)
	check(not controls._button_nodes.carry.visible, "carry hides after carried target is released and removed")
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
	var ice_icon := preload("res://assets/ui/skill_icons_v1/active_ice_1.png")
	check(controls._button_icons.active_skill_1.texture == ice_icon, "changing equipped element refreshes the mobile icon")
	await capture("mobile-hud-icons")
	GameManager.weapon_form = saved_form
	GameManager.unlocked_skills.assign(saved_skills)
	controls._more_expanded = false
	controls._more_label.text = "+"
	await frames(3)
	await capture("mobile-mentor")
	await check_moba_layout(controls)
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


func check_moba_layout(controls: Control) -> void:
	# Equip a complete private-fixture loadout so collapsed screenshots exercise all three skills.
	GameManager.weapon_form = "fire"
	for skill_id: String in ["active_fire_1", "active_fire_2", "ultimate_fire_1"]:
		if not GameManager.unlocked_skills.has(skill_id):
			GameManager.unlocked_skills.append(skill_id)
	GameManager.equip_active_skill("active_fire_1", 0)
	GameManager.equip_active_skill("active_fire_2", 1)
	GameManager.selected_ultimate_skill = "ultimate_fire_1"
	GameManager.skill_progress_changed.emit()
	await frames(3)
	var window := get_tree().root
	var original_size := window.size
	var original_scale_size := window.content_scale_size
	window.content_scale_size = Vector2i.ZERO
	for dimensions in [Vector2i(480, 270), Vector2i(844, 390), Vector2i(720, 720), Vector2i(390, 844), Vector2i(540, 960)]:
		window.size = dimensions
		await frames(4)
		controls._layout_controls()
		controls._more_expanded = true
		await frames(3)
		var centers: Dictionary = controls._button_centers.duplicate()
		var diameters: Dictionary = controls._button_sizes.duplicate()
		centers["more"] = controls._more_label.position + controls._more_label.size * 0.5
		diameters["more"] = controls._more_label.size.x
		var bounds := Rect2(Vector2.ZERO, controls.size)
		var fits := true
		var separate := true
		var joystick_clear := true
		var stick_rect: Rect2 = controls._joystick_zone.get_global_rect()
		for action: String in centers:
			var center: Vector2 = centers[action]
			var radius: float = diameters[action] * 0.5
			fits = fits and bounds.encloses(Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
			var nearest := center.clamp(stick_rect.position, stick_rect.end)
			joystick_clear = joystick_clear and center.distance_to(nearest) > radius + 2.0
			for other: String in centers:
				if action != other and center.distance_to(centers[other]) < (diameters[action] + diameters[other]) * 0.5 + 2.0:
					print("MOBA_OVERLAP ", dimensions, " ", action, "/", other)
					separate = false
		check(fits and separate and joystick_clear, "expanded buttons in bounds, separated and clear of joystick " + str(dimensions))
		var dock_midpoint: Vector2 = (centers.ui_cancel + centers.more) * 0.5
		check(absf(dock_midpoint.x - controls.size.x * 0.5) < 1.0 and centers.inventory.y > controls.size.y * 0.8 and is_equal_approx(centers.inventory.y, centers.skill_tree.y), "utility dock centered at bottom " + str(dimensions))
		check(centers.active_skill_1.x < centers.attack.x and centers.active_skill_2.y < centers.active_skill_1.y and centers.ultimate.y < centers.active_skill_2.y and diameters.attack > diameters.ultimate, "skills form arc around larger attack " + str(dimensions))
		# Native auxiliary buttons must also release on rotation, not just ATK.
		var throw_center: Vector2 = centers.weapon_throw
		touch(31, throw_center, true)
		await frames(1)
		check(Input.is_action_pressed("weapon_throw"), "expanded throw touch routes existing action " + str(dimensions))
		controls._layout_controls()
		check(not Input.is_action_pressed("weapon_throw"), "relayout releases native held action " + str(dimensions))
		touch(31, throw_center, false)
		controls._more_expanded = false
		await frames(3)
		check(controls._button_nodes.quick_item.visible and not controls._button_nodes.carry.visible, "quick item stays on dock while secondary actions collapse " + str(dimensions))
		var more_center: Vector2 = centers.more
		touch(32, more_center, true)
		touch(32, more_center, false)
		await frames(3)
		check(controls._more_expanded and controls._button_nodes.parry.visible and not controls._button_nodes.carry.visible, "bottom expand shows combat but keeps unavailable carry hidden " + str(dimensions))
		await capture("moba-expanded-%dx%d" % [dimensions.x, dimensions.y])
		controls._more_expanded = false
		controls._more_label.text = "+"
		await frames(3)
		await capture("moba-%dx%d" % [dimensions.x, dimensions.y])
	# Bottom menu icons must still reach the real menu handlers.
	var bag: Vector2 = controls._button_centers.inventory
	touch(33, bag, true)
	touch(33, bag, false)
	await frames(4)
	check(InventoryMenu.is_open, "bottom bag touch opens actual inventory")
	InventoryMenu.close_menu()
	await frames(3)
	var book: Vector2 = controls._button_centers.skill_tree
	touch(34, book, true)
	touch(34, book, false)
	await frames(4)
	var tree := player.get_node("Hud/SkillTreeLayer/SkillTree")
	check(tree.visible, "bottom book touch opens actual skill tree")
	tree.set_open(false)
	# The book completes its opening leaf before reversing and returning pause.
	for frame in 240:
		await frames(1)
		if not tree.visible and not tree._owns_pause:
			break
	check(not tree.visible and not get_tree().paused, "actual skill book completes close and returns gameplay")
	var pause_center: Vector2 = controls._button_centers.ui_cancel
	touch(35, pause_center, true)
	touch(35, pause_center, false)
	await frames(3)
	check(PauseMenu.is_open and get_tree().paused, "bottom pause touch opens actual pause")
	touch(35, pause_center, true)
	touch(35, pause_center, false)
	for frame in 120:
		await frames(1)
		if not PauseMenu.is_open and not get_tree().paused:
			break
	check(not PauseMenu.is_open and not get_tree().paused, "bottom pause touch resumes while paused")
	await check_context_buttons(controls)
	window.content_scale_size = original_scale_size
	window.size = original_size
	await frames(4)

func check_context_buttons(controls: Control) -> void:
	for dropped in get_tree().get_nodes_in_group("thrown_weapons"):
		dropped.queue_free()
	GameManager.flags["thrown_main_weapon"] = {}
	player.fsm.change_state(player.fsm.states.idle)
	await frames(4)
	controls._more_expanded = true
	await frames(3)
	check(not controls._button_nodes.interact.visible and not controls._button_nodes.carry.visible, "ordinary play hides both context controls even when expanded")
	var area := InteractiveArea3D.new()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.2
	shape.shape = sphere
	area.add_child(shape)
	add_child(area)
	area.global_position = player.global_position
	var hits := [0]
	area.interacted.connect(func(): hits[0] += 1)
	await frames(5)
	print("AREA_DIAGNOSTIC sources=", controls._context_sources.size(), " overlaps=", area.get_overlapping_bodies(), " eligible=", area._someone_can_interact(), " processing=",area.is_processing_unhandled_input(), " context=", controls._context_actions_available())
	check(controls._button_nodes.interact.visible and not controls._button_nodes.carry.visible, "entering real interaction area shows only USE")
	var use_center: Vector2 = controls._button_centers.interact
	touch(36, use_center, true)
	touch(36, use_center, false)
	await frames(2)
	check(hits[0] == 1, "context USE touch dispatches actual interaction once")
	await capture("moba-context-use")
	area.position += Vector3(10, 0, 0)
	await frames(5)
	check(not controls._button_nodes.interact.visible, "leaving interaction range hides USE")
	area.global_position = player.global_position
	await frames(5)
	area.set_process_unhandled_input(false)
	area._prompt.hide()
	await frames(3)
	check(not controls._button_nodes.interact.visible, "disabled used-up interaction hides USE while still overlapping")
	area.queue_free()
	await frames(3)
	check(not controls._button_nodes.interact.visible, "freed interaction source leaves no stale USE")
	# Test the real farm's existing hint: empty and ripe plots are actionable;
	# a growing crop is information only. Do not change the farm implementation.
	var markers := Node3D.new()
	markers.name = "MobileFarmPlots"
	var plot := Node3D.new()
	plot.name = "Plot_Mobile"
	markers.add_child(plot)
	add_child(markers)
	plot.global_position = player.global_position
	var farm := preload("res://levels/sketch/farm_controller.gd").new()
	farm.plots_path = NodePath("../MobileFarmPlots")
	farm.merchant_position = player.global_position + Vector3(20, 0, 0)
	add_child(farm)
	await frames(5)
	print("FARM_DIAGNOSTIC sources=", controls._context_sources.size(), " hint=", farm.hint.text, " script=",farm.get_script().resource_path, " context=",controls._context_actions_available())
	check(controls._button_nodes.interact.visible, "real empty farm plot reveals USE")
	var key: String = farm._plot_key(plot)
	farm.data.plots[key] = {"crop": "broccoli", "planted_at": Time.get_unix_time_from_system()}
	await frames(4)
	check(not controls._button_nodes.interact.visible, "real growing crop hides USE")
	farm.data.plots[key].planted_at = Time.get_unix_time_from_system() - 100.0
	await frames(4)
	check(controls._button_nodes.interact.visible, "real ripe crop reveals USE")
	plot.position += Vector3(10, 0, 0)
	farm.get_node("SeedMerchant").global_position = player.global_position
	await frames(4)
	check(controls._button_nodes.interact.visible, "real merchant proximity reveals USE")
	farm.queue_free()
	markers.queue_free()
	await frames(4)
	check(not controls._button_nodes.interact.visible, "leaving farm context hides USE")
	# Preserve the existing recoverable-weapon flow without changing its rules.
	var uid: String = GameManager.grant_item("sword")
	var weapon := preload("res://scenes/player/thrown_weapon.gd").new()
	weapon.definition = "sword"
	weapon.item_uid = uid
	weapon.landed = true
	GameManager.flags["thrown_main_weapon"] = {"uid": uid}
	add_child(weapon)
	weapon.global_position = player.global_position
	await frames(4)
	check(controls._button_nodes.interact.visible, "actual recoverable landed weapon reveals USE")
	weapon.landed = false
	await frames(3)
	check(not controls._button_nodes.interact.visible, "airborne weapon does not reveal USE")
	weapon.queue_free()
	GameManager.flags["thrown_main_weapon"] = {}
	check(player.start_automatic_stairs(PackedVector3Array([player.global_position + Vector3(0, 0, 3)])), "actual automatic-stair route starts for cancel test")
	await frames(2)
	check(controls._button_nodes.interact.visible, "USE remains available to cancel automatic stairs")
	var cancel_center: Vector2 = controls._button_centers.interact
	touch(37, cancel_center, true)
	touch(37, cancel_center, false)
	await frames(4)
	check(not player.is_climbing_stairs() and not controls._button_nodes.interact.visible, "USE cancels actual stair route and hides when no target remains")
	controls._more_expanded = false
	controls._more_label.text = "+"
	await frames(3)