extends SceneTree
## Run in the documented lightweight private project; real BaseCharacter/UI/phase code,
## with an EnemyCharacter adapter that deliberately excludes AI, art and map loading.
const BALANCE := preload("res://scripts/basement_mob_balance.gd")
const CATALOG := preload("res://scripts/boss_catalog.gd")
const PHASE := preload("res://scripts/day_night_enemy.gd")
const NUMBERS := preload("res://ui/combat_damage_number.gd")
const STATS := preload("res://scripts/combat_stats.gd")
const HEALTH := [12.0, 8.0, 30.0, 20.0, 2.0, 25.0, 25.0]
var world: Node3D
var checks := 0
var failures := 0
var rows: Array = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func actor_for(scene: String, maximum: float, damage := 1.0) -> EnemyCharacter:
	var actor := EnemyCharacter.new()
	actor.scene_file_path = scene
	actor.max_health = maximum
	actor.attack_damage = damage
	actor.kind = "wizard_1" if scene.ends_with("evil_wizard_1.tscn") else ("wizard_2" if scene.ends_with("evil_wizard_2.tscn") or scene.ends_with("wizard_grandlunar.tscn") else "")
	var direction := Node3D.new()
	direction.name = "Direction"
	actor.add_child(direction)
	var sprite := Sprite3D.new()
	sprite.name = "Sprite3D"
	sprite.position.y = 0.7
	var art := Image.create(16,16,false,Image.FORMAT_RGBA8)
	art.fill(Color("869eaf"))
	sprite.texture = ImageTexture.create_from_image(art)
	sprite.pixel_size = 0.08
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	actor.add_child(sprite)
	var animation := AnimationPlayer.new()
	animation.name = "AnimationPlayer"
	actor.add_child(animation)
	world.add_child(actor)
	actor.set_physics_process(false)
	return actor

func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaBasementBalance-"):
		quit(3)
		return
	world = Node3D.new()
	root.add_child(world)
	current_scene = world
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(0, 4, 8)
	camera.look_at(Vector3(0,0.7,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.0
	camera.make_current()
	await process_frame
	for stage_path in BALANCE.STAGES:
		for i in BALANCE.REGULAR_MOBS.size():
			var path: String = BALANCE.REGULAR_MOBS[i]
			var actor := actor_for(path, HEALTH[i])
			check(BALANCE.apply(actor, stage_path), "eligible regular mob in " + stage_path.get_file() + ": " + path.get_file())
			actor.health = actor.max_health # Spawn initialization occurs after the profile.
			check(is_equal_approx(actor.max_health, HEALTH[i] * 0.6) and is_equal_approx(actor.health, actor.max_health) and is_equal_approx(actor.attack_damage, 0.8), "exact 60 percent HP and 80 percent ATK, starts full")
			check(not BALANCE.apply(actor, stage_path) and is_equal_approx(actor.max_health, HEALTH[i] * 0.6) and is_equal_approx(actor.attack_damage,0.8), "profile cannot stack on repeat initialization")
			var original := actor_for(path, HEALTH[i])
			PHASE.apply(original, true)
			PHASE.apply(actor, true)
			check(is_equal_approx(actor.max_health, original.max_health * 0.6), "night HP remains exactly 60 percent of original night HP")
			actor.health -= 0.25
			var damaged := actor.health
			PHASE.apply(actor, false)
			check(actor.health <= damaged and is_equal_approx(actor.attack_damage,0.8) and is_equal_approx(actor.max_health, HEALTH[i] * 0.6), "day transition preserves damage and does not heal")
			if stage_path == BALANCE.STAGES[0]: rows.append({"scene":path,"base_hp":HEALTH[i],"balanced_hp":HEALTH[i]*0.6,"base_atk":1.0,"balanced_atk":0.8})
			original.free()
			actor.free()
	for stage_path in ["res://levels/tutorial/tutorial.tscn","res://levels/level_1/garden.tscn","res://levels/level_1/castle.tscn","res://levels/level_1/castle_b2.tscn","res://levels/level_1/castle_summit.tscn"]:
		for i in BALANCE.REGULAR_MOBS.size():
			var actor := actor_for(BALANCE.REGULAR_MOBS[i], HEALTH[i], 3.25)
			check(not BALANCE.apply(actor,stage_path) and actor.max_health == HEALTH[i] and actor.attack_damage == 3.25 and not actor.has_meta(BALANCE.BASELINE_META), "outside Basement unchanged: " + stage_path.get_file() + "/" + actor.scene_file_path.get_file())
			actor.free()
	for scene in CATALOG.PROFILES:
		var boss := actor_for(scene,200.0,3.25)
		check(not BALANCE.apply(boss,BALANCE.STAGES[0]) and boss.max_health == 200.0 and boss.attack_damage == 3.25, "catalog boss unchanged: " + str(scene).get_file())
		boss.free()
	for group in ["bosses","mini_bosses"]:
		var marked := actor_for(BALANCE.REGULAR_MOBS[0],10.0,3.25)
		marked.add_to_group(group)
		check(not BALANCE.apply(marked,BALANCE.STAGES[0]) and marked.max_health == 10.0 and marked.attack_damage == 3.25, "group-marked boss excluded even with regular scene: " + group)
		marked.free()
	for path in ["res://scenes/enemies/training_dummy.tscn","res://scenes/enemies/crab/barrel.tscn","res://scenes/enemies/arcane/executioner_summon.tscn","res://scenes/enemies/darkfairy/darkfairy_spirit.tscn"]:
		var excluded := actor_for(path,50.0,3.25)
		check(not BALANCE.apply(excluded,BALANCE.STAGES[1]) and excluded.max_health == 50.0 and excluded.attack_damage == 3.25, "dummy/boss-specific summon excluded: " + path.get_file())
		excluded.free()
	var caster := actor_for(BALANCE.REGULAR_MOBS[4],2.0)
	BALANCE.apply(caster,BALANCE.STAGES[0])
	caster.health = caster.max_health
	check(STATS.text(caster.max_health) == "12" and STATS.text(caster.attack_damage) == "8", "low-HP caster is 12 displayed HP and 8 stage-scaled attack before basic override")
	var latest: Array[float] = []
	caster.health_changed.connect(func(current: float, maximum: float) -> void: latest.assign([current,maximum]))
	caster.take_damage(0.8)
	check(is_equal_approx(caster.health,0.4) and latest.size() == 2 and is_equal_approx(latest[0],0.4) and is_equal_approx(latest[1],1.2), "real BaseCharacter carries fractional current/maximum through signal")
	var numbers := get_nodes_in_group(NUMBERS.GROUP)
	check(numbers.size() == 1 and numbers[0].text == "8", "actual popup displays confirmed damage without scale change")
	check(numbers.size() == 1 and numbers[0].get_theme_font_size("font_size") == 12 and numbers[0].get_theme_constant("outline_size") == 2, "actual damage number uses smaller 12px font and 2px outline")
	check(numbers.size() == 1 and numbers[0].get_theme_color("font_color") == Color("ffe08a"), "enemy number stays gold")
	await capture("smaller-enemy-hit")
	for label in get_nodes_in_group(NUMBERS.GROUP): label.free()
	caster.add_to_group("player")
	caster.take_damage(0.4)
	numbers = get_nodes_in_group(NUMBERS.GROUP)
	check(numbers.size() == 1 and numbers[0].text == "4" and numbers[0].get_theme_color("font_color") == Color("ff625a"), "player damage color and fractional text unchanged")
	await capture("smaller-player-hit")
	for label in get_nodes_in_group(NUMBERS.GROUP): label.free()
	caster.health = 50.0
	check(is_equal_approx(caster.health,1.2), "health setter clamps to reduced fractional capacity")
	var bar: TextureProgressBar = load("res://scenes/ui/enemy_health_bar.gd").new()
	caster.add_child(bar)
	caster.health = 0.6
	bar._process(0.0)
	await create_timer(0.3).timeout # Allow the health bar drain tween to finish.
	check(is_equal_approx(bar.max_value,1.2) and is_equal_approx(bar.value,0.6), "real enemy health bar keeps fractional capacity/current value")
	caster.max_health = 1.5
	caster.health = 1.0
	bar._process(0.0)
	check(is_equal_approx(bar.max_value,1.5) and is_equal_approx(bar.value,1.0), "health bar follows capacity changes after initialization")
	caster.free()
	FileAccess.open("user://balance-results.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"rows":rows},"  "))
	print("BASEMENT_MOB_BALANCE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(1 if failures else 0)

func capture(title: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://" + title + ".png")
