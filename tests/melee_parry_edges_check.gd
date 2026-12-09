extends "res://tests/basement_fixture_helpers.gd"
func right_click() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	await ticks(2)
	event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	Input.parse_input_event(event)
	await ticks(1)
func prepare_parry() -> void:
	stage.player.parry_cooldown_timer = 0
	stage.player.stamina = stage.player.MAX_STAMINA
	stage.player.invincible = false
	stage.player.is_invulnerable = false
	stage.player._brimstone_grace_remaining = 0
	await right_click()
func run() -> void:
	if not "N201" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n201-edges.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","bsm1_room2","bsm1_room3"]: manager.flags[flag] = true
	manager.change_stage("res://levels/level_1/basement_1.tscn","f1_start",false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.get_node("ArcanaRewards").hide()
	await place(Vector3(62,1.1,44))
	await ticks(120)
	for kind in ["starter_blade","sword","axe","spear","dagger"]:
		manager.equip_item(manager.grant_item(kind))
		stage.player._melee_pointer_input = false
		stage.player.face_movement(Vector3.RIGHT)
		await ticks(6)
		Input.action_press("attack")
		await ticks(2)
		Input.action_release("attack")
		var shape = stage.player.get_node("Direction/HitArea3D/CollisionShape3D")
		var half_depth: float = shape.shape.size.z*0.5
		var inside = load("res://scenes/enemies/training_dummy.tscn").instantiate()
		var outside = load("res://scenes/enemies/training_dummy.tscn").instantiate()
		for actor in [inside,outside]:
			actor.max_health = 100
			stage.add_child(actor)
			actor.set_physics_process(false)
		var at: Vector3 = shape.global_transform*Vector3(0,0,half_depth-0.08)
		at.y = stage.player.global_position.y
		inside.global_position = at
		at = shape.global_transform*Vector3(0,0,half_depth)+shape.global_basis.z.normalized()*1.2
		at.y = stage.player.global_position.y
		outside.global_position = at
		var contacts := [0]
		inside.get_node("Direction/HurtArea3D").hurt.connect(func(_d,_amount):contacts[0] += 1)
		var pictured := false
		for frame in 85:
			var attack = stage.player.fsm.states.attack
			if not pictured and inside.health < 100 and attack._hit_active:
				await capture("n201-melee-edge-"+kind)
				pictured = true
			await ticks(1)
		check(inside.health < 100 and contacts[0] == 1,kind+" native edge contact damages once at real far reach")
		check(outside.health == 100,kind+" beyond reach/collider receives no damage")
		inside.queue_free(); outside.queue_free()
		await ticks(3)
		await prepare_parry()
		var blade = stage.player.blade
		check(stage.player.fsm.current_state == stage.player.fsm.states.parry and blade.visible and blade._guarding,kind+" native parry window raises equipped weapon")
		# Observe the physics phase directly; GPU readback must not consume the short window.
		for frame in 120:
			if stage.player.fsm.states.parry._phase != 0: break
			await physics_frame
		check(not stage.player.parrying and blade.visible and blade._guarding,kind+" recovery lowers visible weapon")
		await ticks(18)
		check(blade.visible and stage.player._blade_suppress_count == 0,kind+" timeout restores original weapon without leaked suppression")
	# A paused game must hold both the window and visual pose.
	await prepare_parry()
	await ticks(5)
	var saved_timer: float = stage.player.fsm.states.parry.timer
	var saved_pose: Transform3D = stage.player.blade.global_transform
	paused = true
	await create_timer(0.15, true, false, true).timeout
	check(is_equal_approx(stage.player.fsm.states.parry.timer, saved_timer), "pause holds the native parry window")
	check(stage.player.blade.global_transform.is_equal_approx(saved_pose), "pause holds the animated guard pose")
	paused = false
	stage.player.fsm.change_state(stage.player.fsm.states.idle)
	await ticks(2)
	check(not stage.player.blade._guarding and stage.player.sprite.scale.is_equal_approx(Vector3.ONE), "interruption restores body and equipment pose")
	# Compose with an independent suppression owner and release only the parry lease.
	stage.player.suppress_blade(true)
	await prepare_parry()
	check(stage.player._blade_suppress_count == 1,"parry preserves existing suppression without adding a visibility lease")
	stage.player.fsm.change_state(stage.player.fsm.states.idle)
	await ticks(2)
	check(stage.player._blade_suppress_count == 1 and not stage.player.blade.visible,"interrupted parry preserves another owner's hide")
	stage.player.suppress_blade(false)
	check(stage.player.blade.visible,"last owner releases visibility normally")
	# Success to immediate attack is an actual input cancel, with no stale hidden blade.
	await prepare_parry()
	var foe = load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate()
	stage.add_child(foe)
	foe.global_position = stage.player.global_position+stage.player.forward()*2
	foe.set_physics_process(false)
	stage.player.get_node("Direction/HurtArea3D").take_damage(-stage.player.forward(),1,foe)
	check(stage.player.fsm.states.parry._phase == 2 and stage.player.blade.visible and stage.player.blade._guarding,"successful parry animates visible deflection")
	Input.action_press("attack")
	await ticks(3)
	Input.action_release("attack")
	check(stage.player.fsm.current_state == stage.player.fsm.states.attack and stage.player.blade.visible,"success-to-attack input restores equipped weapon")
	await ticks(70)
	foe.queue_free()
	await prepare_parry()
	await ticks(19)
	stage.player.health = 1
	stage.player.invincible = false
	stage.player.is_invulnerable = false
	stage.player.get_node("Direction/HurtArea3D").take_damage(-stage.player.forward(),10)
	await ticks(2)
	check(stage.player.health == 0 and stage.player.fsm.current_state == stage.player.fsm.states.dead and stage.player._blade_suppress_count == 0 and not stage.player.blade._guarding and stage.player.sprite.scale.is_equal_approx(Vector3.ONE),"native lethal recovery exit restores body/equipment and visibility ownership")
	print("N201_EDGE_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
