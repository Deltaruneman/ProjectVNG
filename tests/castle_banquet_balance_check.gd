extends Node
## Actual actors, maps and persistence; run only in a disposable custom-user project.
const BALANCE := preload("res://scripts/castle_mob_balance.gd")
const PHASE := preload("res://scripts/day_night_enemy.gd")
var checks := 0
var failures := 0
var contacts: Dictionary = {}
var attacks: Dictionary = {}
var seen_ids: Array[int] = []

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial-CastleBanquet-"):
		get_tree().quit(3)
		return
	run.call_deferred()

func prepare_flags() -> void:
	GameManager.reset()
	for flag in ["story_castle_first_arrival_seen", "story_castle_executioner_intro_seen", "story_castle_necromancer_intro_seen"]:
		GameManager.flags[flag] = true

func add_castle() -> Stage:
	var stage := load("res://levels/level_1/castle.tscn").instantiate() as Stage
	for path in ["UndeadExecutionerEncounter", "NecromancerEncounter"]:
		stage.get_node(path).process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.player.invincible = true
	stage.player.is_invulnerable = true
	stage.player.set_physics_process(false)
	return stage

func contact(_direction: Vector3, damage: float, hurt: HurtArea3D) -> void:
	if hurt.attacker != null:
		contacts[str(hurt.attacker.name)] = damage

func animation_started(animation: StringName, actor_name: String) -> void:
	if "attack" in str(animation) or "cast" in str(animation):
		attacks[actor_name] = true

func check_glow(actor: EnemyCharacter, stage: Stage) -> void:
	var light := actor.get_node_or_null("EnemyAuraLight") as OmniLight3D
	var pool := actor.get_node_or_null("EnemyAuraLight/EnemyLightPool") as Sprite3D
	var hero := stage.player.get_node("PlayerAuraLight") as OmniLight3D
	var hero_pool := stage.player.get_node("PlayerLightPool") as Sprite3D
	check(light != null and pool != null, str(actor.name) + " light and pool present")
	if light == null or pool == null: return
	check(light.light_color == hero.light_color and light.light_energy > 0 and light.light_energy < hero.light_energy and light.omni_range < hero.omni_range, "enemy light weaker and narrower")
	check(pool.pixel_size < hero_pool.pixel_size and pool.material_override.albedo_color.a < hero_pool.material_override.albedo_color.a, "smaller, dimmer ground glow")
	check(not stage.get_node("WorldCycle/ActorLighting")._env_lights.has(light) and not stage.get_node("MapArt")._stage_omnis.has(light), "enemy light excluded from torch scans")

func run() -> void:
	SaveSystem.save_path = "user://castle-banquet-fixture.json"
	Engine.time_scale = 3.0
	prepare_flags()
	var stage := add_castle()
	await frames(15)
	var room := stage.get_node("F1/BanquetEncounter") as BasementRoom
	var hero := stage.player
	var hurt := hero.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.hurt.connect(contact.bind(hurt))
	check(room.wave_spawner == null and not room._locked_in and not room.is_cleared, "preplaced banquet has no wave provider and waits for arrival")
	check(room.enemies.get_child_count() == 4, "four authored enemies exist before entry")
	var alive: Array[EnemyCharacter] = []
	for actor: EnemyCharacter in room.enemies.get_children():
		alive.append(actor)
		check_glow(actor, stage)
		seen_ids.append(actor.get_instance_id())
		check(actor.is_visible_in_tree() and actor.scale.is_equal_approx(Vector3.ONE), str(actor.name) + " visible without spawn reveal")
		check(actor.found_player == null and actor._combat_room == room, str(actor.name) + " waits in its own room")
		var base_hp := BALANCE.unscaled_health(actor, 0.0)
		check(is_equal_approx(actor.max_health, base_hp * 1.2 * 1.2) and is_equal_approx(actor.health, actor.max_health) and is_equal_approx(actor.attack_damage, 2.4), str(actor.name) + " extra 20% only on HP at ready and phase init")
		var collider := actor.get_node("CollisionShape3D") as CollisionShape3D
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = collider.shape
		query.transform = collider.global_transform.translated(Vector3.UP * 0.03)
		query.collision_mask = 1
		query.margin = 0.001
		check(actor.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), str(actor.name) + " body clears tables and floor")
		actor.anim_player.animation_started.connect(animation_started.bind(str(actor.name)))
	for path in ["UndeadExecutionerEncounter/UndeadExecutioner", "NecromancerEncounter/Necromancer"]:
		var boss := stage.get_node(path) as EnemyCharacter
		check(is_equal_approx(boss.max_health, 180.0) and is_equal_approx(boss.health, 180.0) and boss.has_meta(BALANCE.BASELINE_META), path + " boss HP 150 to 180")
	for rpath in ["F2/Rooms/RoomA", "F2/Rooms/RoomB", "F2/Rooms/RoomC"]:
		var wave_room := stage.get_node(rpath) as BasementRoom
		check(wave_room.wave_spawner != null and not wave_room.preplaced_pursuit and not wave_room.wave_spawner._started, rpath + " existing wave scheduling retained")
	if DisplayServer.get_name() != "headless":
		hero.global_position = Vector3(90, 1.04, 18)
		stage.camera_rig.snap_to_target()
		await frames(2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://banquet-before-entry.png")
	hero.global_position = Vector3(87, 1.04, 29)
	hero.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await frames(15)
	check(room._locked_in, "real Area3D arrival starts preplaced encounter immediately")
	# The authored ambush pauses the guards until they gather around the table.
	for frame in 120:
		if alive.all(func(actor): return actor.can_process()): break
		await frames(1)
	for actor in alive:
		check(actor.found_player == hero and actor.has_wave_pursuit(), str(actor.name) + " acquires arriving player without two-mob cap")
	for frame in 600:
		if attacks.size() == 4: break
		await frames(1)
	for actor in alive:
		print("BANQUET_ACTOR ", actor.name, " pos=", actor.global_position, " target=", actor.found_player == hero, " state=", actor.get("state"), " action=", actor.get("action"), " cooldown=", actor.get("cooldown"), " player=", hero.global_position)
		check(attacks.has(str(actor.name)), str(actor.name) + " approaches and performs native attack")
	check(contacts.size() > 0, "native banquet attack reaches actual Player HurtArea")
	check_glow(alive[0], stage)
	print("BANQUET_CONTACTS ", contacts)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://banquet-combat.png")
	hero.global_position = Vector3(87, 9, 31)
	await frames(12)
	for actor in alive:
		check(actor.found_player == null, str(actor.name) + " releases target on another floor")
	hero.global_position = Vector3(90, 1.04, 6.5)
	await frames(12)
	for actor in alive:
		check(actor.found_player == null and actor.get_instance_id() in seen_ids, str(actor.name) + " same preplaced actor releases on leaving room")
	# Per-enemy defeat persists through the existing static-room path.
	var defeated_name := str(alive[0].name)
	alive[0].health = 0.0
	alive[0].emit_signal("defeated")
	await frames(2)
	check(room._remaining.size() == 3 and not room.is_cleared, "partial defeat records one static enemy only")
	var flags := GameManager.flags.duplicate(true)
	get_tree().current_scene = self
	stage.queue_free()
	await frames(8)
	GameManager.flags = flags
	stage = add_castle()
	await frames(15)
	room = stage.get_node("F1/BanquetEncounter") as BasementRoom
	check(room.enemies.get_child_count() == 3 and not room.enemies.has_node(NodePath(defeated_name)), "reload removes defeated actor and preserves three survivors")
	for actor: EnemyCharacter in room.enemies.get_children():
		actor.health = 0.0
		actor.emit_signal("defeated")
	check(room.is_cleared and GameManager.is_door_unlocked("castle_f1_banquet_cleared"), "all preplaced enemies defeated persists local clear")
	flags = GameManager.flags.duplicate(true)
	get_tree().current_scene = self
	stage.queue_free()
	await frames(8)
	GameManager.flags = flags
	stage = add_castle()
	await frames(15)
	room = stage.get_node("F1/BanquetEncounter") as BasementRoom
	check(room.is_cleared and room.enemies.get_child_count() == 0, "cleared banquet never respawns on reload")
	await profile_checks(stage)
	get_tree().current_scene = self
	stage.queue_free()
	await frames(8)
	print("CASTLE_BANQUET_BALANCE_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func profile_checks(stage: Stage) -> void:
	var paths := ["res://scenes/enemies/evolved/castle_grandwarrior.tscn", "res://scenes/enemies/evolved/castle_grandmage.tscn", "res://scenes/enemies/evolved/castle_solar.tscn", "res://scenes/enemies/evolved/castle_lunar.tscn", "res://scenes/enemies/castle/bringer_of_death.tscn", "res://scenes/enemies/castle/nightborne.tscn", "res://scenes/enemies/chronos/chronos.tscn", "res://scenes/enemies/arcane/undead_executioner.tscn", "res://scenes/enemies/arcane/necromancer.tscn", "res://scenes/enemies/darkfairy/darkfairy.tscn", "res://scenes/enemies/demon_slime/demon_slime.tscn", "res://scenes/enemies/skeleton/skeleton_warrior.tscn"]
	for path in paths:
		for stage_path in BALANCE.STAGES:
			var actor := load(path).instantiate() as EnemyCharacter
			var hp := actor.max_health
			var damage := actor.attack_damage
			check(BALANCE.apply(actor, stage_path) and is_equal_approx(actor.max_health, hp * 1.2) and is_equal_approx(actor.attack_damage, damage * 1.2), stage_path.get_file() + "/" + path.get_file() + " regular/boss/summon exact stats")
			check(not BALANCE.apply(actor, stage_path) and is_equal_approx(actor.max_health, hp * 1.2), path.get_file() + " no stacking")
			actor.free()
	var lunar := load("res://scenes/enemies/evolved/castle_lunar.tscn").instantiate() as EnemyCharacter
	lunar.position = Vector3(90, 1.1, 50)
	lunar.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(lunar)
	await frames(2)
	check_glow(lunar, stage)
	lunar.found_player = null
	PHASE.apply(lunar, true)
	check(is_equal_approx(lunar.max_health, 34.0 * 1.2 * 1.2), "Lunar rounds night HP before Castle and regular scaling")
	lunar.health = 4.0
	PHASE.apply(lunar, false)
	PHASE.apply(lunar, false)
	check(is_equal_approx(lunar.max_health, 54.0 * 1.2) and is_equal_approx(lunar.health, 4.0), "day return does not heal or stack buff")
	lunar.health = 0.0
	await frames(2)
	check(not lunar.get_node("EnemyAuraLight").visible, "no lingering glow on death")
	lunar.queue_free()
	for stage_path in ["basement_1", "basement_2", "basement_3", "garden", "tutorial"]:
		var actor := load(paths[0]).instantiate() as EnemyCharacter
		check(not BALANCE.apply(actor, "res://levels/level_1/%s.tscn" % stage_path) and is_equal_approx(actor.max_health, 27.0) and is_equal_approx(actor.attack_damage, 2.0), stage_path + " Castle profile excluded")
		actor.free()
	# Actual Chronos method emits scaled percent damage through the real HurtArea.
	var chronos := load(paths[6]).instantiate() as EnemyCharacter
	chronos.position = Vector3(90, 1.1, 50)
	chronos.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(chronos)
	await frames(2)
	check(is_equal_approx(chronos.max_health, 312.0), "Chronos receives only the Castle multiplier on 260 HP")
	chronos.set("active", true)
	chronos.set("_hero", stage.player)
	var hurt := stage.player.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.hurt.connect(contact.bind(hurt))
	chronos.call("strike", 0.2, &"", false)
	check(is_equal_approx(float(contacts.get(str(chronos.name), 0.0)), stage.player.max_health * 0.24), "Chronos real strike delivers 20% to 24% max HP damage")
	chronos.queue_free()
