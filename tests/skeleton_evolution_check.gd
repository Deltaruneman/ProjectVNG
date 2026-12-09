extends "res://tests/basement_fixture_helpers.gd"

func label_at(at: Vector3, text: String) -> void:
	var label := Label3D.new()
	stage.add_child(label)
	label.position = at
	label.text = text
	label.font_size = 32
	label.pixel_size = 0.009
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true

func run() -> void:
	if not "N204" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n204-art-combat.json"
	manager.reset()
	stage = Node3D.new()
	stage.name = "N204NativeActors"
	root.add_child(stage)
	current_scene = stage
	var floor := StaticBody3D.new()
	stage.add_child(floor)
	floor.position.y = -0.25
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3(40, 0.5, 30)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("363c49")
	mesh.material_override = material
	floor.add_child(mesh)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(40, 0.5, 30)
	floor.add_child(collision)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("171d2a")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.8
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-55, -35, 0)
	var player = load("res://scenes/player/player.tscn").instantiate()
	stage.add_child(player)
	player.fsm._update(0.0)
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	player.position = Vector3(0, 0, 6)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.position = Vector3(0, 10, 16)
	cam.look_at(Vector3(0, 1, 0))
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 17
	cam.make_current()
	var actors: Array = []
	var i := 0
	for kind in ["warrior", "grandwarrior", "mage", "grandmage"]:
		var actor = load("res://scenes/enemies/skeleton/skeleton_"+kind+".tscn").instantiate()
		stage.add_child(actor)
		actor.position = Vector3(-6.0+i*4.0, 0, 0)
		actor.set_physics_process(false)
		actor.found_player = null
		actors.append(actor)
		label_at(actor.position + Vector3(0, -0.1, 1.0), kind)
		i += 1
	await ticks(5)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await ticks(150)
	await capture("n204-native-comparison")
	for index in [1, 3]:
		var actor = actors[index]
		var native = actors[index-1]
		check(actor.get_script() == native.get_script(), "variant reuses native skeleton AI")
		check(actor.max_health == native.max_health and actor.attack_damage == native.attack_damage and actor.attack_range == native.attack_range, "variant retains current native stats")
		check(actor.get_node("CollisionShape3D").shape == native.get_node("CollisionShape3D").shape, "variant retains native collider resource")
		var source: Image = actor.sprite.texture.get_image()
		check(source.detect_alpha() != Image.ALPHA_NONE and source.get_pixel(0, 0).a < 0.02, "generated sheet has actual transparent alpha")
		var region: Rect2 = actor.sprite.region_rect
		var native_frame := Rect2i(0, 0, native.sprite.texture.get_width() / native.sprite.hframes, native.sprite.texture.get_height() / native.sprite.vframes)
		var base_height: float = native.sprite.texture.get_image().get_region(native_frame).get_used_rect().size.y * native.sprite.pixel_size
		check(region.size.y * actor.sprite.pixel_size > base_height * 1.2, "evolved visible sprite is larger than native")
		for animation in ["idle", "walk", "attack", "hurt", "death"]:
			var clip: Animation = actor.anim_player.get_animation(animation)
			check(clip != null, animation + " resource exists")
			var seen: Array = []
			actor.anim_player.play(animation)
			for col in 8:
				actor.anim_player.seek((float(col)+0.1)*clip.length/8.0, true)
				var rect: Rect2 = actor.sprite.region_rect
				check(rect.position.x >= 0 and rect.position.y >= 0 and rect.end.x <= source.get_width() and rect.end.y <= source.get_height(), animation + " crop stays inside sheet")
				seen.append(rect)
			check(seen[0] != seen[7], animation + " includes eight distinct authored frame regions")
			if animation in ["idle", "walk"]: check(clip.loop_mode == Animation.LOOP_LINEAR, animation + " loops")
			else: check(clip.loop_mode == Animation.LOOP_NONE, animation + " ends")
			if animation == "attack":
				check(clip.track_get_type(2) == Animation.TYPE_METHOD and clip.track_get_key_count(2) == 1, "exactly one native attack callback")
				actor.anim_player.seek(clip.length*0.52, true)
				await capture("n204-"+str(actor.name)+"-impact")
		actor.anim_player.play("idle")
		actor.anim_player.advance(0)
	# Actual rendered animation, native damage and projectile attribution.
	for actor in actors:
		actor.hide()
		actor.get_node("Direction/HurtArea3D").collision_layer = 0
	var warrior = actors[1]
	warrior.show()
	warrior.position = Vector3(0, 0, 0)
	player.position = Vector3(1.5, 0, 0)
	player.invincible = false
	player.is_invulnerable = false
	player._brimstone_grace_remaining = 0
	player.health = player.max_health
	warrior.found_player = player
	warrior.attack_direction = Vector3.RIGHT
	warrior.state = &"idle"
	var hits := [0]
	player.get_node("Direction/HurtArea3D").hurt.connect(func(_d, _n): hits[0] += 1)
	warrior._play(&"attack")
	await ticks(90)
	check(hits[0] == 1 and player.health < player.max_health, "Grand Warrior native animated impact damages exactly once")
	warrior.found_player = null
	warrior.apply_skill_freeze(0.2)
	warrior.set_physics_process(true)
	await ticks(3)
	check(warrior.is_skill_frozen() and not warrior.anim_player.is_playing(), "Grand Warrior freezes its animation through native AI")
	await ticks(20)
	check(not warrior.is_skill_frozen() and warrior.anim_player.is_playing(), "native freeze expiry resumes variant animation")
	warrior.set_physics_process(false)
	warrior.hide()
	player.fsm.change_state(player.fsm.states.idle)
	player.invincible = true
	var mage = actors[3]
	mage.show()
	mage.position = Vector3(0, 0, 0)
	player.position = Vector3(5, 0, 0)
	mage.found_player = player
	mage.attack_target = player.global_position + Vector3.UP*0.7
	mage.state = &"idle"
	var bullets := [0]
	var attributed := [false]
	stage.child_entered_tree.connect(func(node):
		if node.scene_file_path.ends_with("skeleton_bullet.tscn"):
			bullets[0] += 1
			check_source.call_deferred(node, mage, attributed))
	mage._play(&"attack")
	await ticks(130)
	check(bullets[0] == 1 and attributed[0], "Grand Mage animated cast spawns exactly one attributed native projectile")
	mage.found_player = null
	mage.on_parried(Vector3.LEFT)
	check(mage.state == &"hurt", "Grand Mage native parry uses new hurt animation")
	for actor in [warrior, mage]:
		actor.show()
		actor._on_hurt_area_3d_hurt(Vector3.RIGHT, 999)
		check(actor.state == &"death" and actor.anim_player.current_animation == "death", "native lethal damage plays variant death")
	await ticks(140)
	check(not is_instance_valid(warrior) and not is_instance_valid(mage), "both variants free only after native death animation completes")
	var wave = load("res://levels/level_1/basement_compact/b2_skirmish.tres")
	check(wave.waves.size() == 1 and wave.waves[0].entries.size() == 3, "B2 optional encounter retains one wave and three entry types")
	var total := 0
	var paths: Array[String] = []
	for entry in wave.waves[0].entries:
		total += entry.count
		paths.append(entry.enemy_scene.resource_path)
	check(total == 4 and paths[0].ends_with("skeleton_grandwarrior.tscn") and paths[1].ends_with("skeleton_grandmage.tscn"), "B2 retains four enemies and includes both evolved forms")
	print("N204_SKELETON_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func check_source(node: Node, mage: Node, result: Array) -> void:
	if is_instance_valid(node): result[0] = node.get_node("HitArea3D").attacker == mage
