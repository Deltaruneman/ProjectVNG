extends Node3D
var checks := 0
var failures := 0
var stage: Stage
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func capture(name: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n165-" + name + ".png")
func portrait(id: String) -> void:
	var character := load("res://dialog/characters/" + id + ".dch") as DialogicCharacter
	var atlas := load("res://dialog/portraits/" + id + ".tres") as AtlasTexture
	check(character.default_portrait == "normal" and character.portraits.has("normal"), id + " has a default native portrait")
	check(Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region) and not atlas.get_image().is_invisible(), id + " crop is in source bounds and contains visible pixels")
	await frames(35)
	var sprite: Sprite2D
	for container in get_tree().get_nodes_in_group("dialogic_portrait_con_speaker"):
		for node in container.get_children():
			if node.get_meta("character", null) == character:
				for child in node.find_children("Portrait", "Sprite2D", true, false):
					if child.is_visible_in_tree(): sprite = child
	check(is_instance_valid(sprite) and sprite.texture == atlas and sprite.modulate.a > 0.9, id + " actual textbox displays the correct portrait")
	if is_instance_valid(sprite):
		if id == "undead_executioner": check(is_equal_approx(sprite.self_modulate.r, 2.8), "executioner portrait lifts source shadow detail in the dark textbox")
		var rect := sprite.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sprite.texture.get_size())
		check(get_viewport().get_visible_rect().encloses(rect) and rect.size.y > 30, id + " rendered portrait fits viewport at readable scale")
	Dialogic.Text.skip_text_reveal()
	await capture(id + "-dialogue")
func cleanup() -> void:
	GameManager.set_process(false)
	if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
	await frames(3)
	if is_instance_valid(stage): stage.queue_free()
	await frames(4)
func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-N164-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://n165-portraits-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	stage = preload("res://levels/level_1/garden.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(8)
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	var farm = stage.get_node("Farm")
	var npc := farm.get_node("SeedMerchant") as Node3D
	var body: Sprite3D
	for node in npc.get_children():
		if node is Sprite3D: body = node
	check(body.frame == 0 and body.billboard == BaseMaterial3D.BILLBOARD_ENABLED, "Garden mushroom uses original frontal frame")
	check(preload("res://dialog/portraits/mushroom.tres").region == Rect2(8, 8, 32, 36), "mushroom dialogue uses the same frontal atlas cell")
	stage.player.global_position = npc.global_position + Vector3(-1, 0, 0)
	stage.player.stop_move()
	stage.camera_rig.snap_to_target()
	await frames(8)
	await capture("mushroom-world")
	farm._talk()
	await frames(5)
	check(Dialogic.current_timeline != null and stage.player.is_talking, "real Garden merchant opens its dialogue")
	await portrait("mushroom")
	await cleanup()
	for index in [1, 2]:
		GameManager.reset()
		GameManager._booted = true
		for flag in ["story_possession", "story_basement_practice", "story_b2_arrival"]: GameManager.flags[flag] = true
		stage = (load("res://levels/level_1/basement_%d.tscn" % index) as PackedScene).instantiate() as Stage
		stage.get_node("BasementStory").set_process(false)
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		await frames(6)
		stage.get_node("BasementStory").set_process(false)
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		var room := stage.get_node("B%d/Room3" % index) as BasementRoom
		stage.player.global_position = room.get_node("Trigger").global_position
		stage.camera_rig.snap_to_target()
		room.wave_spawner._started = true
		room.wave_spawner.spawn_reveal_duration = 0.1
		room.wave_spawner._run_wave(room.wave_spawner.config.waves.size() - 1)
		for i in 500:
			if Dialogic.current_timeline != null: break
			await frames(1)
		check(Dialogic.current_timeline != null and room.enemies.get_child_count() == 0, "B%d real final wave shows intro before boss spawn" % index)
		await portrait("undead_executioner" if index == 1 else "necromancer")
		await cleanup()
	print("N165_PORTRAIT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
