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
	if not "N207" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n207-art-combat.json"
	manager.reset()
	stage = Node3D.new()
	stage.name = "N207NativeWizards"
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
	var paths := ["evil_wizard_1", "wizard_grandsolar", "evil_wizard_2", "wizard_grandlunar"]
	for i in paths.size():
		var actor = load("res://scenes/enemies/arcane/"+paths[i]+".tscn").instantiate()
		stage.add_child(actor)
		actor.position = Vector3(-6.0+i*4.0, 0, 0)
		actor.set_physics_process(false)
		actor.found_player = null
		actors.append(actor)
		label_at(actor.position + Vector3(0,-0.1,1.2), paths[i])
	await ticks(150)
	await capture("n207-day-solar-lunar-comparison")
	var metrics: Array = []
	for index in [1,3]:
		var actor = actors[index]
		var native = actors[index-1]
		check(actor.get_script() == native.get_script() and actor.kind == native.kind, "evolved wizard retains native AI/kind")
		check(actor.max_health == native.max_health and actor.attack_damage == native.attack_damage and actor.attack_range == native.attack_range and actor.attack_cooldown == native.attack_cooldown, "evolved wizard preserves native combat stats")
		check(actor.get_node("CollisionShape3D").shape == native.get_node("CollisionShape3D").shape, "native body collider unchanged")
		var image: Image = actor.sprite.texture.get_image()
		check(image.detect_alpha() != Image.ALPHA_NONE and image.get_pixel(0,0).a < 0.02, "real alpha and near-transparent outer background")
		var native_image: Image = native.sprite.texture.get_image()
		var native_rect := Rect2i(0,0,native_image.get_width()/native.sprite.hframes,native_image.get_height())
		var original_height := opaque_height(native_image,native_rect)*float(native.sprite.pixel_size)
		var new_height := opaque_height(image,Rect2i(actor.sprite.region_rect))*float(actor.sprite.pixel_size)
		check(absf(new_height/original_height-1.25)<0.01, "evolved visible silhouette is25percent taller")
		metrics.append({"kind":actor.kind,"native_height":original_height,"evolved_height":new_height})
		var states: Array[String] = ["idle","walk","attack","hurt","death"]
		if index == 3: states.append("attack2")
		for animation in states:
			var clip: Animation = actor.anim_player.get_animation(animation)
			var original: Animation = native.anim_player.get_animation(animation)
			check(clip != null and is_equal_approx(clip.length,original.length) and clip.loop_mode == original.loop_mode, animation+" retains native duration/loop")
			actor.anim_player.play(animation)
			for col in 8:
				actor.anim_player.seek((float(col)+0.1)*clip.length/8.0,true)
				var rect := Rect2i(actor.sprite.region_rect)
				check(rect.position.x>=0 and rect.position.y>=0 and rect.end.x<=image.get_width() and rect.end.y<=image.get_height() and opaque_height(image,rect)>0,animation+" valid nonempty cell"+str(col))
			if animation in ["attack","attack2"]:
				var expected := 0.625 if index == 1 else 0.555556
				check(clip.track_get_type(2) == Animation.TYPE_METHOD and clip.track_get_key_count(2) == 1 and absf(clip.track_get_key_time(2,0)-expected)<0.00001,animation+" fires once at native impact time")
				actor.anim_player.seek(expected,true)
				await capture("n207-"+paths[index]+"-"+animation)
		actor.anim_player.play("idle")
		actor.anim_player.advance(0)
		var phase = load("res://scripts/day_night_enemy.gd")
		actor.found_player = null
		phase.apply(actor,true)
		check(actor.get_meta("phase_profile") == ("mage_night" if index == 1 else "heavy_night"), "existing native night profile recognizes inherited kind")
		var after_night: float = actor.health
		phase.apply(actor,false)
		check(actor.get_meta("phase_profile") == ("mage_day" if index == 1 else "heavy_day") and actor.health<=after_night, "native return to day does not heal wizard")
	FileAccess.open("user://n207-metrics.json",FileAccess.WRITE).store_string(JSON.stringify(metrics,"	"))
	for actor in actors:
		actor.hide()
		actor.get_node("Direction/HurtArea3D").collision_layer = 0
	var solar = actors[1]
	solar.show()
	solar.position = Vector3(0,0,0)
	player.position = Vector3(5,0,0)
	player.invincible = true
	solar.attack_target = player.global_position+Vector3.UP*0.7
	solar.attack_count = 1
	solar.state = &"idle"
	var bullets := [0]
	var attributed := [false]
	stage.child_entered_tree.connect(func(node):
		if node.scene_file_path.ends_with("skeleton_bullet.tscn"):
			bullets[0]+=1
			check_source.call_deferred(node,solar,attributed))
	solar._play(&"attack")
	await ticks(85)
	check(bullets[0] == 1 and attributed[0], "Solar native cast spawns one attributed projectile")
	solar.attack_count = 2
	solar.state = &"idle"
	solar._play(&"attack")
	await ticks(65)
	check(solar.zones.size() == 1 and is_instance_valid(solar.zones[0]) and solar.zones[0].source == solar, "Solar preserves alternating native ground spell/source")
	solar.apply_skill_freeze(0.2)
	solar.set_physics_process(true)
	await ticks(3)
	check(solar.is_skill_frozen() and not solar.anim_player.is_playing(), "Solar native freeze pauses new animation")
	await ticks(20)
	check(not solar.is_skill_frozen() and solar.anim_player.is_playing(), "Solar native thaw resumes animation")
	solar.set_physics_process(false)
	solar.hide()
	var lunar = actors[3]
	lunar.show()
	lunar.position = Vector3(0,0,0)
	player.position = Vector3(1.5,0,0)
	var hits := [0]
	player.get_node("Direction/HurtArea3D").hurt.connect(func(_d,_n):hits[0]+=1)
	for attack_index in [1,2]:
		player.fsm._update(1.0)
		player.fsm._update(0.0)
		player.invincible = false
		player.is_invulnerable = false
		player._brimstone_grace_remaining = 0
		player.health = player.max_health
		lunar.found_player = player
		lunar.attack_direction = Vector3.RIGHT
		lunar.attack_target = player.global_position
		lunar.attack_count = attack_index
		lunar.state = &"idle"
		var before: int = hits[0]
		lunar._play(&"attack" if attack_index == 1 else &"attack2")
		await ticks(65)
		check(hits[0] == before+1 and player.health<player.max_health,"Lunar native attack"+str(attack_index)+" hits once at visible animation impact")
	lunar.found_player = null
	lunar.on_parried(Vector3.LEFT)
	check(lunar.state == &"hurt" and lunar.anim_player.current_animation == "hurt", "Lunar native parry plays new hurt state")
	var deaths := [0]
	for actor in [solar,lunar]:
		actor.defeated.connect(func():deaths[0]+=1)
		actor._on_hurt_area_3d_hurt(Vector3.RIGHT,999)
		check(actor.state == &"death" and actor.anim_player.current_animation == "death", "native lethal hit uses evolved death animation")
	await ticks(80)
	check(deaths[0] == 2 and not is_instance_valid(solar) and not is_instance_valid(lunar), "native death signals once each and both evolved actors free")
	print("N207_WIZARD_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func opaque_height(image: Image, rect: Rect2i) -> int:
	var first := rect.end.y
	var last := rect.position.y
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if image.get_pixel(x,y).a>=0.2:
				first=mini(first,y)
				last=maxi(last,y)
	return maxi(0,last-first+1)

func check_source(node: Node, source: Node, result: Array) -> void:
	if is_instance_valid(node):result[0]=node.get_node("HitArea3D").attacker==source