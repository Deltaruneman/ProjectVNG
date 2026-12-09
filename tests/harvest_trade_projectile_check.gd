extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_changes.call_deferred()

func shot(path: String, at: Vector3) -> RigidBody3D:
	var bullet := load(path).instantiate() as RigidBody3D
	bullet.position = at
	bullet.gravity_scale = 0
	add_child(bullet)
	return bullet

func run_changes() -> void:
	SaveSystem.save_path = "user://n140-collision-chest.json"
	GameManager.reset()
	GameManager._booted = true
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30,0.2,30)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(3,7,9)
	camera.look_at(Vector3(0,1,0))
	camera.current = true
	await fresh("sword")
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	var necro = preload("res://scenes/enemies/arcane/necromancer.tscn").instantiate()
	necro.position = Vector3(3,0,0)
	add_child(necro)
	necro.set_physics_process(false)
	necro.anim_player.pause()
	var hurt: HurtArea3D = necro.get_node("Direction/HurtArea3D")
	check(hurt.position.y == 1.5 and hurt.get_node("CollisionShape3D").shape.radius == 0.75, "Necromancer receives hits across larger aligned capsule")
	check(is_equal_approx(necro.get_node("CollisionShape3D").shape.radius, 0.35), "Necromancer movement collider preserved")
	var probe := HitArea3D.new()
	probe.damage = 1
	probe.attacker = player
	probe.collision_layer = 0
	probe.collision_mask = 16
	var sphere := SphereShape3D.new()
	sphere.radius = 0.1
	var probe_shape := CollisionShape3D.new()
	probe_shape.shape = sphere
	probe.add_child(probe_shape)
	probe.position = Vector3(3.65,1.5,0)
	var hp: float = necro.health
	add_child(probe)
	await frames(4)
	check(necro.health == hp - 1, "real damage area hits newly covered side of Necromancer")
	probe.position = Vector3(5,2.6,0)
	await frames(20)
	necro.state = &"idle"
	hp = necro.health
	probe.position = Vector3(3,2.65,0)
	await frames(4)
	check(necro.health == hp - 1, "real damage area hits newly covered upper torso")
	probe.position = Vector3(4.1,1.5,0)
	await frames(20)
	hp = necro.health
	await frames(4)
	check(necro.health == hp, "attack beyond enlarged hurt volume misses")
	var overlay := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.75
	capsule.height = 3.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.1,0.8,1.0,0.25)
	capsule.material = material
	overlay.mesh = capsule
	hurt.add_child(overlay)
	await capture("necromancer-hurt")
	get_tree().debug_collisions_hint = false
	probe.queue_free()
	necro.queue_free()
	await frames(4)
	# Actual chest rolls/animation/burst/homing and persisted claims.
	var initial_gold: int = GameManager.gold
	var exp_before: int = GameManager.experience
	check(GameManager.award_experience(10,"n140-mob") and GameManager.gold == initial_gold, "mob EXP no longer creates Gold")
	check(not GameManager.award_experience(10,"n140-mob") and GameManager.gold == initial_gold, "duplicate EXP claim cannot create Gold")
	var chest = preload("res://levels/objects/experience_point/floor_clear_chest.tscn").instantiate()
	chest.chest_id = "n140-test"
	chest.position = Vector3(0,0,2)
	add_child(chest)
	chest._open()
	await frames(160)
	var loot: Dictionary = GameManager.flags["chest_loot:n140-test"]
	check(loot.claimed.size() == loot.items.size() + 10, "actual chest animation and homing claims every item and EXP orb")
	check(GameManager.gold == initial_gold and (GameManager.experience > exp_before + 10 or GameManager.player_level > 1), "actual chest advances EXP levels without any Gold")
	var items_before: int = GameManager.inventory.items.size()
	preload("res://levels/objects/experience_point/floor_clear_chest.gd").restore_pending(self)
	await frames(4)
	check(GameManager.gold == initial_gold and GameManager.inventory.items.size() == items_before, "claimed chest cannot duplicate rewards on restore")
	GameManager.load_game()
	check(GameManager.gold == initial_gold, "saved chest claims preserve Gold exactly")
	var potion: String = GameManager.inventory.grant("healing_potion")
	check(GameManager.sell_trade_item(potion) and GameManager.gold == initial_gold + 10, "sale remains an income source")
	await fresh("sword")
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	player.set_physics_process(true)
	player.finish_talk()
	# Enter a real ordinary swing, then hold its active window for isolated collision checks.
	Input.action_press("attack")
	for i in 30:
		await frames()
		if state._hit_active: break
	Input.action_release("attack")
	check(state._hit_active, "ordinary input reaches active normal melee volume")
	if not state._hit_active:
		get_tree().quit(1)
		return
	var natural_center: Vector3 = state._hit_shape.global_position
	var natural := shot("res://scenes/enemies/skeleton/skeleton_bullet.tscn", natural_center)
	await frames(2)
	check(not is_instance_valid(natural), "unheld ordinary swing destroys projectile during natural active frames")
	player.fsm.change_state(state)
	player.fsm._update(0.0)
	state._start_combo()
	state._set_hit_active(true)
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	var center: Vector3 = state._hit_shape.global_position
	for path: String in ["res://scenes/enemies/skeleton/skeleton_bullet.tscn", "res://scenes/enemies/crab/barrel_bullet.tscn", "res://scenes/enemies/pelican/pelican_bullet.tscn"]:
		var bullet := shot(path, center)
		bullet.linear_velocity = Vector3.ZERO
		await frames(4)
		check(not is_instance_valid(bullet), "real normal-attack overlap destroys " + path.get_file())
	var reflected := shot("res://scenes/enemies/skeleton/skeleton_bullet.tscn", center)
	reflected.parry_from_player(player)
	await frames(3)
	check(is_instance_valid(reflected), "normal melee preserves player-reflected projectile")
	reflected.queue_free()
	var moving := shot("res://scenes/enemies/skeleton/skeleton_bullet.tscn", center + Vector3(2,0,0))
	moving.linear_velocity = Vector3.LEFT * 9.8
	await frames(20)
	check(not is_instance_valid(moving), "faster moving hostile projectile is intercepted by melee physics")
	var cancelled := shot("res://scenes/enemies/skeleton/skeleton_bullet.tscn", Vector3(7,1,0))
	state._set_hit_active(false)
	state._on_projectile_body(cancelled)
	check(not cancelled._consumed, "inactive swing cannot destroy projectile")
	var hit_area: HitArea3D = cancelled.get_node("HitArea3D")
	check(cancelled.destroy_by_melee() and hit_area.projectile_consumed, "destruction synchronously disarms projectile damage")
	check(not cancelled.destroy_by_melee(), "repeated destruction is idempotent")
	state._exit()
	check(state._hit_area.collision_mask == 16 and not state._hit_area.body_entered.is_connected(state._on_projectile_body), "normal attack exit restores mask and removes projectile callback")
	player.fsm.set_physics_process(true)
	var caster = preload("res://scenes/enemies/skeleton/skeleton_mage.tscn").instantiate()
	caster.position = Vector3(6,0,0)
	add_child(caster)
	caster.set_physics_process(false)
	caster.state = &"attack"
	caster.attack_target = Vector3(6,1,10)
	caster.attack()
	var fired: RigidBody3D
	for child in get_children():
		if child is RigidBody3D and child != floor_body and not child.is_queued_for_deletion():
			fired = child
	check(fired != null and is_equal_approx(fired.linear_velocity.length(), 9.8), "enemy launch speed is40 percent faster outside stage scaling")
	var skill = preload("res://scenes/objects/elemental_orb.gd").new()
	check(is_equal_approx(skill.speed,19.6) and is_equal_approx(skill.return_speed,25.2), "player magic flight speeds increased40 percent")
	skill.free()
	var offhand = preload("res://scenes/objects/offhand_projectile.gd").new()
	check(is_equal_approx(offhand.speed,19.6), "offhand projectile flight increased40 percent")
	offhand.free()
	if fired != null: fired.queue_free()
	caster.queue_free()
	await frames(3)
	print("N140_CHANGES_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)