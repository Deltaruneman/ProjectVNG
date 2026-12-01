extends "res://tests/weapon_combo_check.gd"
var rig: CameraRig
var targets: Array[EnemyCharacter] = []
var dot_count := 0
var previous_hp := 1000.0
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_traits.call_deferred()
func new_target(at: Vector3) -> EnemyCharacter:
	var actor := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	actor.position = at
	add_child(actor)
	actor.max_health = 1000
	actor.health = 1000
	actor.movement_speed = 4.0
	targets.append(actor)
	return actor
func choose(element: String, kind: String = "sword") -> void:
	Input.action_release("attack")
	for actor in targets:
		if is_instance_valid(actor): actor.queue_free()
	targets.clear()
	if is_instance_valid(player):
		player.queue_free()
		await frames(3)
	player = null
	GameManager.reset()
	GameManager._booted = true
	GameManager.skill_points = GameManager.PROGRESSION.INITIAL_SKILL_POINTS
	if element != "":
		check(GameManager.spend_skill_point("form_" + element, element), "actual skill tree purchase chooses " + element)
	await fresh(kind)
	rig.target = player
	rig.snap_to_target()
	player._melee_pointer_input = false
	player.face_movement(Vector3.BACK)
	await frames(3)
func hit_target(actor: EnemyCharacter) -> bool:
	var hp := actor.health
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	for i in 90:
		if actor.health < hp: return true
		await frames(1)
	return false
func idle_ready() -> void:
	for i in 150:
		if player.fsm.current_state == player.fsm.states.idle and player.attack_input_cooldown <= 0: return
		await frames(1)
func run_traits() -> void:
	SaveSystem.save_path = "user://normal-element-traits-n137-fixture.json"
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 0.2, 40)
	collision.shape = shape
	ground.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	mesh.mesh = box
	ground.add_child(mesh)
	ground.position.y = -0.1
	add_child(ground)
	rig = preload("res://scenes/camera/camera_rig.tscn").instantiate() as CameraRig
	add_child(rig)
	camera = rig.camera
	camera.make_current()
	await choose("")
	var neutral := new_target(Vector3(0, 0, 1.7))
	check(await hit_target(neutral), "unchosen ordinary sword still deals actual physics damage")
	check(player.get_normal_attack_element() == "" and not neutral._skill_burn_running and not neutral._skill_stun_running and neutral._skill_slow_base_speed < 0, "fixed Lightning weapon resonance does not grant a trait before player chooses an element")
	var base_beat: float = state.get("_combo_beat")
	await choose("fire")
	var fire := new_target(Vector3(0, 0, 1.7))
	var fire_side := new_target(Vector3(0.6, 0, 1.65))
	check(not GameManager.unlocked_skills.has("active_fire_1"), "chosen-element trait does not require buying the first active skill")
	check(await hit_target(fire), "Fire chosen on a Lightning sword lands actual ordinary hit")
	await frames(2)
	check(fire._skill_burn_running and fire_side._skill_burn_running, "every damaged target in one swing receives Fire burn")
	check(not fire._skill_stun_running and fire._skill_slow_base_speed < 0, "chosen Fire overrides innate weapon element for normal trait")
	var material := (player.get_node("Direction/HitArea3D/CollisionShape3D/MeleeRangeFX/RangeSlash") as MeshInstance3D).material_override as ShaderMaterial
	var tint: Color = material.get_shader_parameter("range_tint")
	check(tint.is_equal_approx(Color("ff6b32")), "slash tint follows selected Fire instead of fixed weapon Lightning")
	var hp_after_hit := fire.health
	await frames(16)
	var burn_remaining: float = fire._skill_burn_remaining
	var hit := player.get_node("Direction/HitArea3D") as HitArea3D
	hit._on_area_entered(fire.get_node("Direction/HurtArea3D"))
	check(fire.health == hp_after_hit and fire._skill_burn_remaining <= burn_remaining + 0.00001, "duplicate contact cannot deal damage or refresh burn again in one swing")
	await frames(58)
	check(is_equal_approx(fire.health, hp_after_hit - 0.5) and not fire._skill_burn_running, "real Fire DOT applies existing0.5 HP tick and expires")
	await idle_ready()
	fire.health = 1000
	previous_hp = 1000
	dot_count = 0
	fire.health_changed.connect(func(current: float, _maximum: int) -> void:
		if is_equal_approx(previous_hp - current, 0.5): dot_count += 1
		previous_hp = current)
	Input.action_press("attack")
	await frames(132)
	Input.action_release("attack")
	check(dot_count >= 1 and dot_count <= 2 and fire._skill_burn_damage == 0.5, "held Fire attacks refresh one burn rather than stacking per-hit DOT")
	await capture("normal-fire")
	await choose("ice")
	var ice := new_target(Vector3(0, 0, 1.7))
	check(await hit_target(ice), "Ice ordinary strike deals real damage")
	check(ice.is_skill_slowed() and is_equal_approx(ice.movement_speed, 2.0) and not ice._skill_stun_running and not ice._skill_burn_running, "Ice normal attack slows50 percent without stun or burn")
	await capture("normal-ice")
	get_tree().paused = true
	var slow_remaining: float = ice._skill_slow_remaining
	await get_tree().create_timer(0.15, true).timeout
	check(ice._skill_slow_remaining == slow_remaining and ice.movement_speed == 2.0, "pause freezes Ice slow duration and strength")
	get_tree().paused = false
	ice.apply_skill_slow(1.0, 0.5)
	ice.apply_skill_slow(1.0, 0.5)
	check(ice.movement_speed == 2.0 and ice._skill_slow_base_speed == 4.0, "slow refresh cannot multiply speed reduction or overwrite original base")
	await frames(70)
	check(not ice.is_skill_slowed() and is_equal_approx(ice.movement_speed, 4.0), "Ice passive slow expires and restores original movement speed")
	await choose("lightning", "starter_blade")
	var skeleton := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	skeleton.position = Vector3(0, 0, 1.7)
	add_child(skeleton)
	skeleton.max_health = 1000
	skeleton.health = 1000
	targets.append(skeleton)
	check(await hit_target(skeleton), "Lightning chosen on neutral Blade lands real ordinary contact")
	check(skeleton._skill_stun_running and not skeleton.is_physics_processing() and not skeleton.anim_player.is_playing(), "Lightning stun stops actual Skeleton AI and current animation")
	var animation_position := skeleton.anim_player.current_animation_position
	get_tree().paused = true
	var remaining: float = skeleton._skill_stun_remaining
	await get_tree().create_timer(0.12, true).timeout
	check(skeleton._skill_stun_remaining == remaining, "pause freezes passive Lightning stun timer")
	get_tree().paused = false
	await frames(4)
	check(skeleton._skill_stun_running and is_equal_approx(skeleton.anim_player.current_animation_position, animation_position), "stunned attack/hurt animation cannot advance")
	await capture("normal-lightning")
	await frames(15)
	check(not skeleton._skill_stun_running and skeleton.is_physics_processing() and skeleton.anim_player.is_playing(), "stun expires and restores AI/animation without permanent lock")
	await choose("wind")
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	check(is_equal_approx(float(state.get("_combo_beat")), base_beat / 1.25), "Wind increases same-weapon normal swing speed25 percent even on a miss")
	for i in 120:
		if player.attack_input_cooldown > 0.0: break
		await frames(1)
	check(player.attack_input_cooldown > 0.3 and player.attack_input_cooldown <= 0.401, "Wind also shortens end-combo attack recovery from0.5 to0.4s")
	await idle_ready()
	GameManager.weapon_form = ""
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	check(is_equal_approx(float(state.get("_combo_beat")), base_beat) and str(state.get("_normal_element")) == "", "clearing selected element restores normal tempo on next strike")
	await idle_ready()
	GameManager.weapon_form = "fire"
	var switched := new_target(Vector3(0, 0, 1.7))
	check(await hit_target(switched), "next element switch still accepts real contact")
	check(switched._skill_burn_running and not switched._skill_stun_running and is_equal_approx(float(state.get("_combo_beat")), base_beat), "switching Wind to Fire applies only new trait and no persistent haste")
	await capture("normal-wind-to-fire")
	print("NORMAL_ELEMENT_TRAITS_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
