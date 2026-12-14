extends Node3D
## Run in an isolated Arcana trial; actual physics, AI, animation and hurt paths.
var checks := 0
var failures := 0
var player: Player
var room: BasementRoom
var attacks := 0
var hurt_contacts := 0
var subject: EnemyCharacter
var roster: Dictionary = {}
const MAPS := ["basement_1", "basement_2", "basement_3", "castle", "castle_b2"]
const CATALOG := preload("res://scripts/item_catalog.gd")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()

func on_animation(animation: StringName) -> void:
	if "attack" in str(animation) or "castspell" in str(animation) or str(animation) in ["cast", "skill"]:
		attacks += 1

func on_player_hurt(_direction: Vector3, _damage: float) -> void:
	if not is_instance_valid(subject): return
	var source: Node3D = player.get_node("Direction/HurtArea3D").attacker
	if is_instance_valid(source) and source.has_method("parry_from_player"):
		var hit_area := source.get_node_or_null("HitArea3D") as HitArea3D
		if hit_area != null: source = hit_area.attacker
	if source == subject:
		hurt_contacts += 1

func run() -> void:
	SaveSystem.save_path = "user://wave-pursuit-fixture.json"
	GameManager.reset()
	Engine.time_scale = 4.0
	for map in MAPS:
		var stage: Node = load("res://levels/level_1/%s.tscn" % map).instantiate()
		for node in stage.find_children("*", "", true, false):
			if not node is BasementRoom or node.wave_spawner == null: continue
			check(node.has_node("Trigger/CollisionShape3D") and node.get_node("Trigger/CollisionShape3D").shape is BoxShape3D, map + "/" + str(node.name) + " bounded room")
			check(node.wave_spawner.enemies_container == node.enemies and node.wave_spawner.spawn_points != null, map + "/" + str(node.name) + " wave ancestry/spawn points")
			for wave in node.wave_spawner.config.waves:
				for entry in wave.entries:
					roster[entry.enemy_scene.resource_path] = true
		stage.free()
	var ground := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(160, 0.2, 160)
	collider.shape = box
	ground.position.y = -0.1
	ground.add_child(collider)
	add_child(ground)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-60, -20, 0)
	add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(-8, 36, 30)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 46
	add_child(camera)
	camera.look_at(Vector3(-8, 0, 0))
	camera.make_current()
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.001)
	player.invincible = true
	player.is_invulnerable = true
	player.get_node("Direction/HurtArea3D").hurt.connect(on_player_hurt)
	room = BasementRoom.new()
	room.clear_flag = "fixture_wave_room"
	var trigger := Area3D.new()
	trigger.name = "Trigger"
	trigger.collision_layer = 0
	trigger.collision_mask = 0
	var bounds := CollisionShape3D.new()
	bounds.name = "CollisionShape3D"
	var bounds_box := BoxShape3D.new()
	bounds_box.size = Vector3(80, 6, 80)
	bounds.shape = bounds_box
	trigger.add_child(bounds)
	room.add_child(trigger)
	room.enemies = Node3D.new()
	room.enemies.name = "Enemies"
	room.add_child(room.enemies)
	room.wave_spawner = RoomWaveSpawner.new()
	room.wave_spawner.enemies_container = room.enemies
	room.wave_spawner._started = true
	room.wave_spawner._pending_spawns = 1 # Fixture owns lifetime; suppress wave scheduling.
	room.add_child(room.wave_spawner)
	add_child(room)
	await frames(4)
	for path: String in roster:
		if OS.get_cmdline_user_args().has("--obstacle-only"): break
		var enemy := load(path).instantiate() as EnemyCharacter
		enemy.position = Vector3(-28, 0, 0)
		enemy.exp_point_drop = 0
		if "intro_seen" in enemy: enemy.set("intro_seen", true)
		room.enemies.add_child(enemy)
		enemy.anim_player.animation_started.connect(on_animation)
		subject = enemy
		attacks = 0
		hurt_contacts = 0
		await frames(14)
		check(enemy.found_player == player, path.get_file() + " acquires stationary player from 28m")
		var start := enemy.global_position.distance_to(player.global_position)
		for frame in 1200:
			if attacks > 0 and hurt_contacts > 0: break
			await frames(1)
		var finish := enemy.global_position.distance_to(player.global_position)
		if enemy.movement_enabled:
			check(finish < start - 8.0, path.get_file() + " physically closes distance " + str(start) + " -> " + str(finish))
		else:
			check(is_equal_approx(finish, start), path.get_file() + " retains intentional stationary casting")
		check(attacks > 0, path.get_file() + " autonomously reaches attack animation")
		check(hurt_contacts > 0, path.get_file() + " actual attack reaches stationary player's hurt area")
		player.position = Vector3(0, 12, 0)
		await frames(14)
		check(not enemy.is_player_in_combat_room(player) and (enemy.found_player == null or path.ends_with("darkfairy.tscn")), path.get_file() + " excludes other floor")
		player.position = Vector3(55, 0, 0)
		await frames(14)
		enemy._on_body_entered(player)
		check(not enemy.is_player_in_combat_room(player) and (enemy.found_player == null or path.ends_with("darkfairy.tscn")), path.get_file() + " excludes corridor even via area callback")
		for child in room.enemies.get_children(): child.queue_free()
		for child in get_children():
			if child is RigidBody3D or child is Area3D: child.queue_free()
		player.position = Vector3.ZERO
		await frames(6)
	await obstacle()
	# Acquisition is independent of the old global two-mob limit.
	var crowd: Array[EnemyCharacter] = []
	for i in 5:
		var enemy := load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
		enemy.position = Vector3(-24, 0, i * 3 - 6)
		enemy.exp_point_drop = 0
		room.enemies.add_child(enemy)
		enemy.set_physics_process(false)
		crowd.append(enemy)
	await frames(16)
	check(crowd.all(func(enemy): return enemy.found_player == player), "all five wave mobs acquire concurrently")
	for enemy in crowd:
		enemy._on_body_exited(player)
	check(crowd.all(func(enemy): return enemy.found_player == player), "detector exit inside active room retains targets")
	var tutorial_provider := room.wave_spawner
	room.wave_spawner = null
	check(tutorial_provider._spawn_enemy(load("res://scenes/enemies/skeleton/skeleton_warrior.tscn"), Vector3(-24, 0.04, 18)), "Tutorial-style provider spawns outside room node")
	var sample := room.enemies.get_child(room.enemies.get_child_count() - 1) as EnemyCharacter
	await frames(16)
	check(sample._combat_wave_spawner == tutorial_provider and sample.has_wave_pursuit() and sample.found_player == player, "Tutorial sample inherits explicit provider and room-wide pursuit")
	sample.queue_free()
	room.wave_spawner = tutorial_provider
	player.health = 0.0
	await frames(16)
	check(crowd.all(func(enemy): return enemy.found_player == null), "dead player releases all wave mobs")
	player.health = player.max_health
	room.wave_spawner._started = false
	await frames(16)
	check(crowd.all(func(enemy): return enemy.found_player == null), "unstarted wave retains local detection rules")
	for enemy in crowd: enemy.queue_free()
	await frames(4)
	await balance()
	progression()
	print("WAVE_PURSUIT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures, " ROSTER=", roster.size())
	get_tree().quit(0 if failures == 0 else 1)

func obstacle() -> void:
	if room.has_meta(&"wave_pursuit_graphs"): room.remove_meta(&"wave_pursuit_graphs")
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2, 4, 8)
	collider.shape = shape
	wall.position = Vector3(-14, 2, 0)
	wall.add_child(collider)
	add_child(wall)
	await frames(3)
	for path in ["skeleton_warrior", "skeleton_mage"]:
		var enemy := load("res://scenes/enemies/skeleton/%s.tscn" % path).instantiate() as EnemyCharacter
		enemy.position = Vector3(-28, 0.04, 0)
		enemy.exp_point_drop = 0
		room.enemies.add_child(enemy)
		enemy.anim_player.animation_started.connect(on_animation)
		attacks = 0
		var detour := 0.0
		for frame in 1200:
			detour = maxf(detour, absf(enemy.global_position.z))
			if attacks > 0: break
			await frames(1)
		check(detour > 4.0 and attacks > 0, path + " walks around 8m wall then attacks stationary player; detour=" + str(detour))
		enemy.queue_free()
		await frames(4)
	wall.queue_free()
	# Clear fixture-only graphs because its geometry intentionally changes here.
	room.remove_meta(&"wave_pursuit_graphs")
	await frames(4)

func balance() -> void:
	for slot in GameManager.inventory.equipped: GameManager.inventory.equipped[slot] = ""
	for rank in 4:
		GameManager.skill_allocations["char_attack"] = rank
		player._apply_skill_bonuses()
		check(is_equal_approx(player.attack_damage, player._base_attack_damage + rank * 0.5), "Attack rank %d adds %d display damage" % [rank, rank * 5])
		check(is_equal_approx(player.roll_weapon_damage(player.attack_damage), player.attack_damage), "rank %d damage roll retains half units" % rank)
		var dummy := load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
		dummy.position = Vector3(15, 0, 15)
		dummy.max_health = 100
		dummy.exp_point_drop = 0
		room.enemies.add_child(dummy)
		dummy.set_physics_process(false)
		dummy.get_node("Direction/HurtArea3D").take_damage(Vector3.ZERO, player.roll_weapon_damage(player.attack_damage), player)
		check(is_equal_approx(dummy.health, 100.0 - player.attack_damage), "rank %d real enemy hurt delivery preserves half damage" % rank)
		dummy.queue_free()
		await frames(2)
	for tier in 3:
		check(is_equal_approx(float(CATALOG.item("spear", tier).reach), 1.9 * 0.9), "spear tier %d reach reduced exactly 10%%" % tier)
	for kind in {"sword": 1.0, "axe": 1.2, "dagger": 0.8}:
		check(is_equal_approx(float(CATALOG.item(kind).reach), {"sword": 1.0, "axe": 1.2, "dagger": 0.8}[kind]), kind + " reach preserved")
	GameManager.inventory.equip(GameManager.inventory.grant("spear"))
	player._apply_skill_bonuses()
	player.fsm.change_state(player.fsm.states.attack)
	player.fsm._update(0.001)
	var attack: Variant = player.fsm.states.attack
	attack._start_combo()
	check(is_equal_approx(attack._hit_shape.scale.z, attack._previous_shape_scale.z * 1.71 * Player.NORMAL_MELEE_RANGE_SCALE), "actual spear combo hitbox depth uses reduced reach")
	check(is_equal_approx(attack._hit_shape.position.z, attack._previous_shape_position.z * 1.71 * Player.NORMAL_MELEE_RANGE_SCALE), "actual spear combo hitbox center uses reduced reach")
	check(is_equal_approx(attack._hit_shape.scale.x, attack._previous_shape_scale.x * 0.7 * Player.NORMAL_MELEE_RANGE_SCALE), "spear hitbox width unchanged")
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0.001)

func progression() -> void:
	var census: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://campaign-census.json"))
	check(census is Array, "resource census available for progression cross-check")
	if not census is Array: return
	GameManager.reset()
	# Match new_game()'s explicit initial grant without requesting a scene transition.
	GameManager.skill_points = GameManager.PROGRESSION.INITIAL_SKILL_POINTS
	check(GameManager.player_level == 1 and GameManager.experience == 0 and GameManager.skill_points == 3, "prepared fresh-run progression starts Lv1 / 0 EXP / 3 SP")
	var total := 0
	for map in census:
		for encounter in map.rooms:
			for wave in encounter.waves:
				for entry in wave:
					var units := int(entry.drop)
					if str(entry.scene).ends_with("darkfairy.tscn"): units = 5
					if str(entry.scene).ends_with("demon_slime.tscn"): units = 10
					var amount := units * int(entry.count) * GameManager.PROGRESSION.EXP_PER_POINT
					total += amount
					GameManager.award_experience(amount)
		# Static Castle bosses are counted once, using actual stage actor data.
		for entry in map.other:
			if str(entry.scene).get_file() in ["bringer_of_death.tscn", "nightborne.tscn"]:
				var amount := int(entry.exp_point_drop) * GameManager.PROGRESSION.EXP_PER_POINT
				total += amount
				GameManager.award_experience(amount)
	check(total == 2500, "all finite authored encounters total 2500 EXP including boss defeat rewards")
	check(GameManager.player_level == 8 and GameManager.experience == 400 and GameManager.skill_points == 24, "real award_experience API matches report: Lv8 / 400 of 540 EXP / 24 total SP")
