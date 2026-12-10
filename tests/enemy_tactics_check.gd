extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_tactics.call_deferred()

func spawn_actor(path: String, at: Vector3) -> EnemyCharacter:
	var actor := load(path).instantiate() as EnemyCharacter
	actor.position = at
	add_child(actor)
	actor.found_player = player
	return actor

func run_tactics() -> void:
	SaveSystem.save_path = "user://enemy-tactics-fixture.json"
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
	box.size = Vector3(24, 0.2, 24)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4, 8, 10)
	camera.look_at(Vector3(0, 0.5, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.current = true
	await fresh("sword")
	player.set_physics_process(false)
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null:
		guide._close.pressed.emit()
	player.position = Vector3.ZERO
	var warrior = spawn_actor("res://scenes/enemies/skeleton/skeleton_warrior.tscn", Vector3(2.8, 0, 0))
	await frames(5)
	check(warrior.state == &"windup", "natural melee approach begins warning")
	check(is_instance_valid(warrior.tactics.warning), "warning mesh exists before dash")
	var start: Vector3 = warrior.position
	await capture("enemy-warning")
	await frames(3)
	check(warrior.state == &"windup" and Vector2(warrior.position.x - start.x, warrior.position.z - start.z).length() < 0.1, "shorter windup does not slide")
	var saved: float = warrior.tactics.windup
	get_tree().paused = true
	await get_tree().create_timer(0.1, true).timeout
	check(is_equal_approx(warrior.tactics.windup, saved), "pause freezes warning timer")
	get_tree().paused = false
	player.position = Vector3(2.8, 0, 3)
	await frames(30)
	check(warrior.position.x < start.x - 0.5 and absf(warrior.position.z) < 0.1, "lunge commits original heading after player dodges sideways")
	check(warrior.tactics.dash == 0, "lunge ends after finite movement")
	warrior.set_physics_process(false)
	warrior.cooldown = 0.1
	warrior._on_animation_finished(&"hurt")
	check(is_equal_approx(warrior.cooldown, 0.1), "hurt recovery preserves cooldown progress")
	warrior._on_animation_finished(&"attack")
	check(is_equal_approx(warrior.cooldown, warrior.attack_cooldown), "completed attack imposes recovery")
	warrior.retaliation = 0.0
	warrior.tactics.begin(Vector3.LEFT)
	warrior._on_hurt_area_3d_hurt(Vector3.RIGHT, 1.0)
	check(warrior.state == &"hurt" and warrior.tactics.windup == 0, "ordinary hit cancels mob warning")
	await frames(2)
	check(not is_instance_valid(warrior.tactics.warning), "cancel removes warning")
	warrior.tactics.begin(Vector3.LEFT)
	warrior.on_parried(Vector3.RIGHT)
	check(warrior.state == &"hurt" and warrior.tactics.windup == 0, "parry cancels warning")
	check(warrior.tactics.safe_direction(Vector3.RIGHT, 30) == Vector3.ZERO, "floor probe rejects lunge beyond edge")
	var wall := StaticBody3D.new()
	var wall_collider := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(0.2, 3, 3)
	wall_collider.shape = wall_shape
	wall.add_child(wall_collider)
	wall.position = warrior.position + Vector3(-0.6, 0.8, 0)
	add_child(wall)
	await frames(3)
	check(warrior.tactics.safe_direction(Vector3.LEFT) == Vector3.ZERO, "body probe rejects wall direction")
	wall.queue_free()
	await frames(3)
	warrior._on_animation_finished(&"hurt")
	warrior.tactics.begin(Vector3.LEFT)
	var retaliate_hp: float = warrior.health
	warrior._on_hurt_area_3d_hurt(Vector3.RIGHT, 1)
	check(warrior.health == retaliate_hp - 1 and warrior.state == &"windup", "one retaliation resists ordinary stagger while taking damage")
	warrior.on_parried(Vector3.RIGHT)
	check(warrior.state == &"hurt", "retaliation still yields to parry")
	warrior.state = &"attack"
	warrior.anim_player.pause()
	warrior.attack_direction = Vector3.LEFT
	warrior.found_player = player
	player.is_invulnerable = false
	player.ice_shield = 0
	player.position = warrior.position + Vector3(0,0,1.0)
	player.invincible = false
	var player_hp: float = player.health
	warrior.attack()
	check(player.health == player_hp, "sideways dodge avoids real melee damage callback")
	player.position = warrior.position + Vector3.LEFT
	warrior.attack()
	check(player.health < player_hp, "committed melee actually damages player in front")
	player.invincible = true
	warrior.retaliation = 1.8
	warrior.health = 1
	warrior.state = &"attack"
	warrior._on_hurt_area_3d_hurt(Vector3.RIGHT, 1)
	check(warrior.health == 0 and warrior.state == &"death", "lethal hit during retaliation still enters real death once")
	warrior.queue_free()
	await frames(4)
	player.health = player.max_health
	player.position = Vector3.ZERO
	var mage = spawn_actor("res://scenes/enemies/skeleton/skeleton_mage.tscn", Vector3(2.5,0,0))
	mage.cooldown = 3.0
	var mage_start: Vector3 = mage.position
	await frames(20)
	check(mage.max_health == 2 and mage.health == 2, "ranged enemy starts with two HP")
	check(absf(mage.position.x - mage_start.x) < 0.05 and mage.state == &"idle", "ranged enemy holds position during cooldown")
	mage.set_physics_process(false)
	mage.queue_free()
	await frames(3)
	var caster = spawn_actor("res://scenes/enemies/arcane/evil_wizard_1.tscn", Vector3(4,0,0))
	caster.set_physics_process(false)
	caster.state = &"attack"
	caster.attack_count = 2
	caster.attack_target = player.global_position + Vector3.UP * 0.7
	caster.attack()
	check(caster.zones.size() == 1, "caster alternate attack creates warning zone")
	var zone: Node3D = caster.zones[0]
	check(zone.global_position.distance_to(player.global_position) < 0.01 and not zone.impacted, "zone locks cast position with delayed impact")
	caster.attack()
	caster.attack()
	check(caster.zones.size() == 2, "caster caps simultaneous zones")
	await capture("caster-zone")
	var zone_hp: float = player.health
	player.invincible = false
	await frames(15)
	check(player.health == zone_hp, "warning zone does not deal early damage")
	player.position = Vector3(0,0,3)
	await frames(30)
	check(player.health == zone_hp, "leaving warned zone avoids actual delayed damage")
	player.invincible = true
	check(zone.impacted, "real zone advances to delayed impact")
	caster.queue_free()
	await frames(3)
	check(not is_instance_valid(zone), "caster teardown removes owned hazards")
	var boss = spawn_actor("res://scenes/enemies/arcane/undead_executioner.tscn", Vector3(0,0,6.5))
	player.position = Vector3(0,0,3)
	boss.cooldown = 0
	await frames(4)
	check(boss.state == &"windup" and boss.tactics.windup > 0.45, "Executioner uses longer natural lunge warning")
	var boss_hp: float = boss.health
	boss._on_hurt_area_3d_hurt(Vector3.LEFT, 1)
	check(boss.health == boss_hp - 1 and boss.state == &"windup", "boss remains damageable while ordinary hit cannot cancel committed attack")
	boss.on_parried(Vector3.LEFT)
	check(boss.state == &"hurt" and boss.tactics.windup == 0, "parry interrupts boss commitment")
	boss.set_physics_process(false)
	boss._on_animation_finished(&"skill")
	check(is_equal_approx(boss.cooldown, boss.attack_cooldown * 1.35), "Executioner heavy attack leaves longer punish window")
	await frames(20)
	boss.health = 40
	boss.state = &"idle"
	boss._on_hurt_area_3d_hurt(Vector3.LEFT, 1)
	check(boss.enraged, "existing half-health enrage retained")
	boss._on_animation_finished(&"attack")
	check(is_equal_approx(boss.cooldown, boss.attack_cooldown * 0.65), "enraged ordinary recovery retained")
	boss.queue_free()
	await frames(3)
	var fairy = spawn_actor("res://scenes/enemies/darkfairy/darkfairy.tscn", Vector3(0,0,5))
	fairy.set_physics_process(false)
	fairy.intro_seen = true
	fairy.found_player = player
	fairy.phase = 1
	fairy.action_index = 0
	fairy._choose_attack()
	check(fairy.state == &"closeattack", "Dark Fairy responds with melee to close target")
	fairy._choose_attack()
	check(fairy.state == &"teleportation", "Dark Fairy disengages after close attack")
	fairy.phase = 2
	fairy._last_action = &""
	fairy._choose_attack()
	check(fairy.state == &"explosion", "phase two punishes player camping close")
	fairy._on_animation_finished(&"phase2_explosion")
	check(is_equal_approx(fairy.cooldown, fairy.attack_cooldown * 1.25), "Fairy explosion has punish window")
	player.position = Vector3(6,0,3)
	fairy.state = &"castspell"
	fairy.attack_target = player.position
	fairy.action_index = 2
	fairy.cast_spell()
	check(fairy.effects.size() == 3, "phase two creates three finite warned zones")
	var axis_a: Vector3 = fairy.effects[1].position - fairy.attack_target
	fairy._clear_effects()
	fairy.action_index = 2
	fairy.cast_spell()
	var axis_b: Vector3 = fairy.effects[1].position - fairy.attack_target
	check(absf(axis_a.normalized().dot(axis_b.normalized())) < 0.01, "successive spell patterns rotate lane direction")
	camera.size = 17
	camera.position = Vector3(6, 10, 14)
	camera.look_at(Vector3(2, 0.5, 4))
	await capture("boss-lanes")
	var effect: Node3D = fairy.effects[0]
	fairy.queue_free()
	await frames(4)
	check(not is_instance_valid(effect), "boss teardown clears spell hazards")
	print("ENEMY_TACTICS_RESULT ", checks, " FAILURES=", failures)
	get_tree().quit(1 if failures > 0 else 0)
