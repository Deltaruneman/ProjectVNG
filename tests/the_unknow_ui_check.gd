extends Node3D
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
const Faces := preload("res://dialog/portraits/story_faces.gd")
var checks := 0
var failures := 0
var menu: Control
var player: Player

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func capture(label: String) -> void:
	await frames()
	get_viewport().get_texture().get_image().save_png("user://unknow-" + label + ".png")

func fits(node: Control) -> bool:
	return get_viewport().get_visible_rect().encloses(node.get_global_rect())

func _ready() -> void:
	if not "ArcanaTheUnknow" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run.call_deferred()

func find_portrait(id: String = "foxy") -> Sprite2D:
	var character := load("res://dialog/characters/" + id + ".dch") as DialogicCharacter
	for container in get_tree().get_nodes_in_group("dialogic_portrait_con_speaker"):
		for node in container.get_children():
			if node.get_meta("character", null) == character:
				for child in node.find_children("Portrait", "Sprite2D", true, false):
					if child.is_visible_in_tree(): return child
	return null

func check_dialogue(label: String) -> void:
	await frames(45)
	var sprite := find_portrait()
	check(is_instance_valid(sprite), label + " actual Dialogic custom speaker portrait mounted")
	if is_instance_valid(sprite):
		var atlas := sprite.texture as AtlasTexture
		var expected := Faces.current(VISUALS.DISPLAY_NAME, Faces.Mood.HAPPY)
		check(atlas != null and atlas.atlas == expected.atlas and atlas.region == expected.region and player.sprite.texture == VISUALS.current_sheet(), label + " happy portrait matches actual Player form")
		check(atlas != null and not atlas.get_image().is_invisible(), label + " portrait contains visible pixels")
		var rect := sprite.get_global_transform_with_canvas() * sprite.get_rect()
		check(get_viewport().get_visible_rect().encloses(rect) and rect.size.y >= 30, label + " portrait readable and within viewport")
	var named := false
	for node in get_tree().get_nodes_in_group("dialogic_name_label"):
		if "The Unknown" in str(node.text): named = true
	check(named, label + " actual speaker name is The Unknown")
	Dialogic.Text.skip_text_reveal()

func buy(id: String) -> void:
	check(GameManager.spend_skill_point(id), "native purchase " + id)

func run() -> void:
	SaveSystem.save_path = "user://unknow-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	var placeholder := FileAccess.open(SaveSystem.save_path, FileAccess.WRITE)
	placeholder.store_string("{}")
	placeholder.close()
	get_viewport().size = Vector2i(1280,720)
	menu = preload("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(20)
	menu.set_process(false)
	var before := GameManager.weapon_form
	var skills := GameManager.unlocked_skills.duplicate()
	var saved := FileAccess.get_file_as_string(SaveSystem.save_path) if FileAccess.file_exists(SaveSystem.save_path) else ""
	for index in range(10):
		menu._elapsed = index * menu.FORM_SECONDS + 0.12
		menu._process(0.0)
		var slot := index % 9
		var element := "" if slot == 0 else str(VISUALS.ELEMENTS[(slot - 1) / 2])
		var tier := 0 if slot == 0 else 1 + (slot - 1) % 2
		check((menu._portrait.texture as AtlasTexture).atlas == VISUALS.sheet(element,tier), "menu showcase " + str(index))
		check(float((menu._form_flash.material as ShaderMaterial).get_shader_parameter("pulse")) > 0.5, "brief matching transition " + str(index))
		if index in [0,2,4,6,8]: await capture("menu-" + (element if element != "" else "neutral"))
	var first_region: Rect2 = menu._portrait.texture.region
	menu._process(0.15)
	check(menu._portrait.texture.region != first_region, "new six-frame idle animation advances")
	menu._elapsed = 9 * menu.FORM_SECONDS + 1.0
	menu._process(0.0)
	check(float((menu._form_flash.material as ShaderMaterial).get_shader_parameter("pulse")) == 0.0, "transition ends instead of continuous flashing")
	check(GameManager.weapon_form == before and GameManager.unlocked_skills == skills, "showcase never changes selected element/unlocks")
	var after := FileAccess.get_file_as_string(SaveSystem.save_path) if FileAccess.file_exists(SaveSystem.save_path) else ""
	check(saved == after, "showcase leaves saved bytes unchanged")
	for size in [Vector2i(1280,720),Vector2i(540,960)]:
		get_viewport().size = size
		menu._layout()
		await frames()
		check(fits(menu._portrait) and fits(menu._form_caption), "menu character/caption bounds " + str(size))
		check(fits(menu.new_button) and fits(menu.settings_button), "menu actions bounds " + str(size))
		menu._ask_new_game()
		await frames()
		check(menu.confirmation_panel.visible and fits(menu.confirmation_panel) and fits(menu.confirmation_start), "New Game confirmation retained " + str(size))
		check("The Unknown" in menu._confirmation_message.text, "confirmation uses new name")
		await capture("confirmation-" + str(size.x))
		menu._close_confirmation()
		await capture("menu-layout-" + str(size.x))
	menu.hide()
	get_viewport().size = Vector2i(1280,720)
	player = preload("res://scenes/player/player.tscn").instantiate() as Player
	add_child(player)
	await frames(5)
	player.set_physics_process(false)
	player.get_node("Hud").hide()
	Dialogic.start("castle_shovel")
	await check_dialogue("neutral")
	await capture("dialogue-neutral")
	for element: String in VISUALS.ELEMENTS:
		GameManager.reset_skill_tree()
		GameManager.player_level = 10
		GameManager.skill_points = 100
		buy("form_" + element)
		await check_dialogue(element + " chosen immediately tier2")
		await capture("dialogue-" + element + "-tier2")
		for index in [1,2]: buy("active_%s_%d" % [element,index])
		buy("ultimate_%s_2" % element)
		await check_dialogue(element + " ultimate immediately tier3")
		await capture("dialogue-" + element + "-tier3")
		if element == "ice":
			get_viewport().size = Vector2i(540,960)
			await check_dialogue("portrait ice")
			await capture("dialogue-portrait-ice")
			get_viewport().size = Vector2i(1280,720)
	# End/restart uses the same legacy timeline without changing NPC portrait resources.
	Dialogic.end_timeline(true)
	await frames()
	Dialogic.start("castle_shovel")
	await check_dialogue("reopened wind")
	var original_save := FileAccess.get_file_as_string(SaveSystem.save_path)
	GameManager.reset_skill_tree()
	await check_dialogue("respec returns neutral")
	var restore := FileAccess.open(SaveSystem.save_path,FileAccess.WRITE)
	restore.store_string(original_save)
	restore.close()
	GameManager.load_game()
	# Native load precedes scene/Player recreation; it does not publish to an old Player.
	player.queue_free()
	await frames()
	player = preload("res://scenes/player/player.tscn").instantiate() as Player
	add_child(player)
	await frames()
	player.set_physics_process(false)
	player.get_node("Hud").hide()
	await check_dialogue("native load recreates wind Player")
	check(player.sprite.texture == VISUALS.sheet("wind",2), "native load restores previous tier")
	GameManager.reset_skill_tree()
	await check_dialogue("second respec neutral")
	Dialogic.end_timeline(true)
	await frames()
	Dialogic.start("seed_merchant")
	await frames(20)
	var mushroom := find_portrait("mushroom")
	check(is_instance_valid(mushroom) and mushroom.texture == preload("res://dialog/portraits/mushroom.tres"), "NPC retains original native portrait")
	await capture("dialogue-npc-unchanged")
	Dialogic.end_timeline(true)
	await frames()
	var loader := preload("res://ui/scene_loading.gd").new()
	add_child(loader)
	await frames()
	loader.busy = true
	loader._process(0.12)
	check(loader._portrait.texture.atlas == player.sprite.texture, "loading portrait uses current neutral")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills = ["ultimate_fire_2"]
	GameManager.skill_progress_changed.emit()
	loader._process(0.12)
	check(loader._portrait.texture.atlas == player.sprite.texture and loader._portrait.texture.atlas == VISUALS.sheet("fire",2), "loading refresh follows restored elemental state")
	loader._root.show()
	await capture("loading-fire")
	loader.queue_free()
	player.queue_free()
	menu.queue_free()
	await frames()
	print("THE_UNKNOWN_UI_RESULT ", checks-failures, "/", checks, " FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)
