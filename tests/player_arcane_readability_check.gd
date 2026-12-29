extends "res://tests/weapon_combo_check.gd"
const FX := preload("res://scenes/player/battle_vfx.gd")
func _ready() -> void:
	if not "ArcanaReadability" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run.call_deferred()

func spawn_actor(path: String, at: Vector3) -> EnemyCharacter:
	var actor := load(path).instantiate() as EnemyCharacter
	actor.position = at
	add_child(actor)
	actor.found_player = player
	return actor

func run() -> void:
	SaveSystem.save_path = "user://readability-fixture.json"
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
	box.size = Vector3(40, 0.2, 40)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4, 8, 10)
	camera.look_at(Vector3(0, 0.8, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12
	camera.current = true
	await fresh("sword")
	# Spawn art uses a separate CanvasLayer; let its native one-shot finish
	# before comparing body/held pixels against a hidden-Player reference.
	for tick in 180:
		if get_node_or_null("PixelFXOverlay/PlayerSpawnBeam") == null: break
		await frames()
	check(get_node_or_null("PixelFXOverlay/PlayerSpawnBeam") == null, "native spawn overlay finished before occlusion measurement")
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	player.anim_player.pause()
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	check(not player.sprite.no_depth_test and player.sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED, "native Player art respects world depth")
	check(not player.get_node("Direction/Blade/Sprite3D").no_depth_test, "held weapon respects wall depth")
	var extra := Sprite3D.new()
	extra.name = "OffhandCastWeapon"
	extra.texture = player.sprite.texture
	player.add_child(extra)
	await frames(2)
	check(not extra.no_depth_test and extra.render_priority < player.sprite.render_priority, "dynamic offhand retains wall depth and body layering")
	extra.queue_free()
	var transient := Sprite3D.new()
	transient.name = "OffhandCastWeapon"
	player.add_child(transient)
	transient.free()
	await frames(2)
	check(is_instance_valid(player.sprite), "transient art freed before deferred setup is safe")
	await pixels_visible("unobstructed")
	var cover := MeshInstance3D.new()
	cover.mesh = BoxMesh.new()
	cover.mesh.size = Vector3(5,5,1)
	cover.position = Vector3(0,0.8,0).lerp(camera.position,0.45)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("355541")
	cover.material_override = material
	add_child(cover)
	await frames(3)
	await pixels_visible("opaque-cover", true)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.8
	await pixels_visible("transparent-cover")
	check(is_equal_approx(material.albedo_color.a,0.8), "world material opacity untouched")
	cover.queue_free()
	var point := preload("res://levels/objects/checkpoint/checkpoint.tscn").instantiate()
	add_child(point)
	point.position = Vector3(0,0,-1.6)
	await frames(4)
	await pixels_visible("solid-checkpoint")
	check(not point.get_node("SolidBody/CollisionShape3D").disabled, "checkpoint remains solid")
	check(player.test_move(player.global_transform,Vector3(0,0,-2)), "Player movement still collides with checkpoint")
	point.queue_free()
	player.position = Vector3(7,0,0)
	var necro = spawn_actor("res://scenes/enemies/arcane/necromancer.tscn",Vector3.ZERO)
	necro.set_physics_process(false)
	await frames(3)
	var speed: float = necro.movement_speed
	var hp: float = necro.health
	necro.apply_skill_stun(2)
	necro.apply_skill_freeze(2)
	necro.apply_skill_slow(2,0.1)
	necro.apply_skill_burn(player)
	for id in ["burning","slowed","frozen","electrified"]: FX.enemy_status(necro,id,2)
	check(not necro._skill_stun_running and not necro.is_skill_frozen() and not necro.is_skill_slowed() and not necro._skill_burn_running, "Necromancer rejects all four native statuses")
	check(necro.movement_enabled and is_equal_approx(necro.movement_speed,speed), "immune statuses preserve movement")
	check(necro.find_children("BattleStatus*","",true,false).is_empty(), "immune statuses create no misleading art")
	necro._play(&"summon")
	necro._on_hurt_area_3d_hurt(Vector3.RIGHT,2)
	necro.on_parried(Vector3.RIGHT)
	check(necro.health == hp-2 and necro.state == &"summon", "direct damage lands without stagger or parry status")
	check(is_equal_approx(necro.anim_player.get_playing_speed(),1.8), "summon cast is faster")
	await frames(42)
	check(necro.summons.size() == 3, "real animation impact summons three units")
	for unit in necro.summons: unit.set_physics_process(false)
	for cast in 3:
		necro._spawn_summon()
		await frames(2)
		for unit in necro.summons: unit.set_physics_process(false)
	check(necro.summons.size() == 3, "repeated casts stay at three live summons")
	var variants := {}
	var valid := true
	for unit in necro.summons:
		variants[unit.scene_file_path] = true
		valid = valid and unit.exp_point_drop == 0 and absf(unit.position.y) < 0.2
	check(variants.keys().all(func(path): return path in necro.SUMMON_VARIANTS.map(func(scene): return scene.resource_path)), "random summons use only existing skeleton variants")
	check(valid, "summons placed on floor and yield no XP")
	necro._spawn_summon()
	check(necro.summons.size() == 3 and is_equal_approx(necro.summon_timer,4.5), "live cap and authored summon cooldown enforced")
	await capture("necro-army")
	var blockers := StaticBody3D.new()
	var block_shape := CollisionShape3D.new()
	var block_box := BoxShape3D.new()
	block_box.size = Vector3(10,4,10)
	block_shape.shape = block_box
	blockers.add_child(block_shape)
	blockers.position = Vector3(0,2,0)
	add_child(blockers)
	var old: Node = necro.summons[0]
	old.queue_free()
	await frames(3)
	necro._spawn_summon()
	check(necro.summons.size() == 2, "blocked floor/body probes reject invalid summon positions")
	blockers.queue_free()
	await frames(3)
	old = necro.summons[0]
	old.queue_free()
	await frames(2)
	necro._spawn_summon()
	check(necro.summons.size() == 3, "freed reference releases a summon slot")
	var live: Array = necro.summons.duplicate()
	necro._die()
	await frames(3)
	check(live.all(func(unit): return not is_instance_valid(unit)), "boss death cleans up the entire army")
	necro.queue_free()
	await frames(2)
	var mob = spawn_actor("res://scenes/enemies/skeleton/skeleton_warrior.tscn",Vector3(-4,0,0))
	mob.apply_skill_stun(0.2)
	mob.apply_skill_slow(1,0.5)
	check(mob._skill_stun_running and mob.is_skill_slowed(), "ordinary enemies still accept statuses")
	mob.queue_free()
	player.position = Vector3(0,0,2)
	var boss = spawn_actor("res://scenes/enemies/arcane/undead_executioner.tscn",Vector3.ZERO)
	boss.set_physics_process(false)
	boss.attack_direction = Vector3.BACK
	boss._play(&"attack")
	boss.anim_player.pause()
	check(is_instance_valid(boss.attack_warning), "Executioner normal attack has visible sector")
	check(is_equal_approx(boss.attack_warning.mesh.get_aabb().end.z,boss.attack_range * 1.12), "sector reaches exact damage range")
	await capture("executioner-sector")
	var warning: Node = boss.attack_warning
	var elapsed: float = warning._charge_elapsed
	get_tree().paused = true
	await get_tree().create_timer(0.1,true).timeout
	get_tree().paused = false
	check(is_equal_approx(warning._charge_elapsed,elapsed), "pause holds danger warning")
	boss.apply_skill_freeze(0.2)
	boss._physics_process(0.1)
	check(not boss.is_skill_frozen() and warning._charge_elapsed > elapsed, "freeze cannot stop Executioner's attack warning")
	await frames(15)
	var hits := [0]
	player.get_node("Direction/HurtArea3D").hurt.connect(func(_dir,_damage): hits[0] += 1)
	boss.attack()
	check(hits[0] == 1, "player inside sector receives native impact")
	player.position = Vector3(0,0,-2)
	boss.attack()
	check(hits[0] == 1, "player behind sector escapes damage")
	boss._play(&"skill")
	boss.anim_player.pause()
	check(is_equal_approx(boss.attack_warning.mesh.get_aabb().size.x,(boss.attack_range+1.1)*2), "skill ring matches full radial damage range")
	boss.attack()
	check(hits[0] == 2, "skill ring damages behind as authored")
	await capture("executioner-ring")
	boss.on_parried(Vector3.RIGHT)
	boss._sync_attack_warning(0)
	await frames(2)
	check(not is_instance_valid(boss.attack_warning), "parry removes attack danger art")
	boss._play(&"attack")
	boss._die()
	await frames(2)
	check(not is_instance_valid(boss.attack_warning), "death removes attack danger art")
	print("READABILITY_RESULT ",checks," FAILURES=",failures)
	get_tree().quit(1 if failures else 0)

func pixels_visible(label: String, occluded: bool = false) -> void:
	await frames(3)
	await RenderingServer.frame_post_draw
	var shown := get_viewport().get_texture().get_image()
	player.hide()
	await frames(2)
	await RenderingServer.frame_post_draw
	var hidden := get_viewport().get_texture().get_image()
	player.show()
	var ratio := Vector2(shown.get_size()) / get_viewport().get_visible_rect().size
	var center := Vector2i(camera.unproject_position(player.position+Vector3.UP*0.8) * ratio)
	var differences := 0
	for y in range(center.y-70,center.y+70):
		for x in range(center.x-60,center.x+60):
			if absf(shown.get_pixel(x,y).r-hidden.get_pixel(x,y).r)+absf(shown.get_pixel(x,y).g-hidden.get_pixel(x,y).g)+absf(shown.get_pixel(x,y).b-hidden.get_pixel(x,y).b) > 0.1: differences += 1
	print("VISIBLE_PIXELS ",label," ",differences)
	check(differences < 10 if occluded else differences > 80, label + (" hides native Player behind opaque wall" if occluded else " retains visible Player pixels"))
	await capture(label)
