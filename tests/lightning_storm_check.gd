extends "res://tests/weapon_combo_check.gd"
var rig: CameraRig
var hits: Array[float] = []
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_storm.call_deferred()
func dummy(at: Vector3) -> EnemyCharacter:
	var actor := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	actor.position = at
	add_child(actor)
	actor.max_health = 1000
	actor.health = 1000
	return actor
func ready_storm() -> void:
	player.rage = Player.MAX_RAGE
	player._ultimate_cooldown_remaining = 0.0
func wait_elapsed(value: float) -> void:
	for i in 200:
		if player._lightning_storm_elapsed >= value: return
		await frames(1)
func run_storm() -> void:
	SaveSystem.save_path = "user://lightning-storm-n136-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.unlocked_skills.append("ultimate_lightning_1")
	GameManager.weapon_form = "lightning"
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 0.2, 60)
	collision.shape = box
	ground.add_child(collision)
	var mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = box.size
	mesh.mesh = floor_box
	ground.add_child(mesh)
	ground.position.y = -0.1
	add_child(ground)
	rig = preload("res://scenes/camera/camera_rig.tscn").instantiate() as CameraRig
	add_child(rig)
	camera = rig.camera
	camera.make_current()
	await fresh("starter_blade")
	rig.target = player
	rig.snap_to_target()
	var near := dummy(Vector3(2, 0, 0))
	var second := dummy(Vector3(-3, 0, 0))
	var far := dummy(Vector3(9, 0, 0))
	var upper := dummy(Vector3(2, 4, 0))
	var hidden := dummy(Vector3(1, 0, 0))
	hidden.hide()
	await frames(5)
	var expected := player.scaled_skill_damage(player.attack_damage * 4)
	near.health_changed.connect(func(current: float, _maximum: int) -> void:
		if current < 1000: hits.append(player._lightning_storm_elapsed))
	ready_storm()
	check(player.cast_ultimate("ultimate_lightning_1"), "actual Tâm Bão cast starts")
	check(player._lightning_storm_active and near.health < 1000 and near.health > 1000-expected, "first cast is a fractional pulse rather than old instant full burst")
	check(player.rage == 0 and player._ultimate_cooldown_remaining > 19, "storm consumes rage and existing20s cooldown once")
	ready_storm()
	check(not player.cast_ultimate("ultimate_lightning_1"), "active storm cannot stack another cast")
	player.rage = 0
	player._ultimate_cooldown_remaining = 20
	await wait_elapsed(0.7)
	check(near.health < 1000-float(expected)/8 and near.health > 1000-expected, "nearby enemies keep losing HP after initial hit")
	await capture("lightning-storm")
	await frames(100)
	check(hits.size() == 8 and hits[0] == 0.0 and hits[-1] >= 1.74 and hits[-1] <= 1.78, "real HP callbacks receive8 pulses over the2s game-time window")
	check(is_equal_approx(near.health, 1000-float(expected)) and is_equal_approx(second.health, 1000-float(expected)), "all nearby targets receive preserved total scaled damage")
	check(far.health == 1000 and upper.health == 1000 and hidden.health == 1000, "distant other-floor and hidden enemies are excluded")
	check(not player._lightning_storm_active and is_equal_approx(player._lightning_storm_elapsed, 2.0) and player.rage == 0, "storm ends at2s and cannot refill its own rage")
	var hp := near.health
	await frames(35)
	check(near.health == hp, "no delayed damage remains after storm end")
	near.health = 1000
	second.position = Vector3(-20, 0, 0)
	far.position = Vector3(12, 0, 0)
	ready_storm()
	check(player.cast_ultimate("ultimate_lightning_1"), "second controlled cast starts")
	await wait_elapsed(0.6)
	var original_hp := near.health
	player.position = Vector3(12, 0, 0)
	player.stop_move()
	rig.snap_to_target()
	await frames(100)
	check(near.health == original_hp and far.health < 1000, "storm follows Player and re-evaluates targets entering/leaving radius")
	player.position = Vector3.ZERO
	player.stop_move()
	near.health = 1000
	ready_storm()
	player.cast_ultimate("ultimate_lightning_1")
	await wait_elapsed(0.35)
	hp = near.health
	var elapsed := player._lightning_storm_elapsed
	get_tree().paused = true
	await get_tree().create_timer(0.3, true).timeout
	check(near.health == hp and player._lightning_storm_elapsed == elapsed, "pause freezes real damage and storm duration")
	get_tree().paused = false
	await wait_elapsed(0.6)
	check(near.health < hp, "unpause resumes periodic damage")
	player.start_talk()
	await frames(2)
	hp = near.health
	await frames(40)
	check(not player._lightning_storm_active and near.health == hp, "dialogue cancels pending storm pulses")
	player.finish_talk()
	ready_storm()
	player.cast_ultimate("ultimate_lightning_1")
	player.health = 0
	await frames(2)
	hp = near.health
	await frames(40)
	check(not player._lightning_storm_active and near.health == hp, "caster death cancels pending damage")
	player.health = player.max_health
	near.position = Vector3(-20, 0, 0)
	far.position = Vector3(20, 0, 0)
	var skeleton := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	skeleton.position = Vector3(6, 0, 0)
	add_child(skeleton)
	skeleton.set_physics_process(false)
	skeleton.max_health = 2
	skeleton.health = 2
	skeleton._play(&"hurt")
	var tick_health: Array[float] = []
	skeleton.health_changed.connect(func(current: float, _maximum: int) -> void: tick_health.append(current))
	ready_storm()
	player.cast_ultimate("ultimate_lightning_1")
	await frames(52)
	check(tick_health.size() >= 3 and tick_health[-1] == 0, "periodic Lightning still damages a real Skeleton in ordinary hurt frames and kills through actual callbacks")
	check(not is_instance_valid(skeleton) or skeleton._exp_point_dropped, "lethal DOT preserves enemy EXP death path")
	var old_player := player
	old_player.queue_free()
	await frames(45)
	check(not is_instance_valid(old_player), "scene/caster teardown leaves no running storm timer callback")
	print("LIGHTNING_STORM_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
