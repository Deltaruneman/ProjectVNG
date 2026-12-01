extends Node
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://n118-" + name + ".png")
func _run() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaN116-review":
		get_tree().quit(2)
		return
	SaveSystem.save_path = "user://n118-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	for flag in ["story_possession", "story_dark_fairy_intro", "story_b1_executioner_intro", "story_basement_practice"]:
		GameManager.flags[flag] = true
	var stage := load("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	await get_tree().process_frame
	get_tree().root.content_scale_size = Vector2i(480,270)
	get_tree().root.size = Vector2i(960,540)
	var player := stage.player
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	var arcana: Node = stage.get_node("ArcanaRewards")
	arcana.set_process(false)
	var tree: Node = stage.find_child("SkillTree", true, false)
	arcana.pending.assign(["fixture1", "fixture2", "fixture3", "fixture4"])
	arcana.open_choice()
	check(tree._is_open and tree._transitioning and get_tree().paused, "seal opens animated book with pause")
	await get_tree().create_timer(0.5).timeout
	check(tree._transitioning, "Arcana flips multiple pages before revealing folio")
	await get_tree().create_timer(1.4).timeout
	check(tree._tab == "arcana" and arcana.is_open and not tree._transitioning, "five fast turns finish opening within 1.9 seconds")
	check(tree._book_art.modulate != Color.WHITE and not arcana._badge.visible, "violet folio replaces floating Arcana badge")
	check(arcana.offers.size() == 3 and tree._arcana_lines.get_child_count() == 3, "three offers and three inscription lines")
	await capture("choices")
	for index in 3:
		var id: String = arcana.offers[0]
		tree._arcana_selection = id
		tree._refresh()
		tree._choose_arcana_line(index)
		check(arcana.slots.size() == index, "choosing destination does not silently write")
		tree._confirm_selected_node_action()
		check(arcana.slots[index] == id and arcana.owns(id), "confirmed inscription activates line " + str(index + 1))
	var removed: String = arcana.slots[1]
	var replacement: String = arcana.offers[0]
	tree._arcana_selection = replacement
	tree._refresh()
	tree._choose_arcana_line(1)
	check(tree._confirm_button.text == "GHI ĐÈ DÒNG 2", "occupied destination asks explicit overwrite")
	await capture("overwrite")
	tree._confirm_selected_node_action()
	check(arcana.slots.size() == 3 and arcana.slots[1] == replacement and not arcana.owns(removed), "overwrite replaces effect and keeps max three")
	check(arcana.choices.size() == 4 and arcana.pending.is_empty(), "room claims separate from active three slots")
	check(not arcana.inscribe(replacement, 1), "stale double inscription rejected")
	var data := SaveSystem.load_data()
	check(data.flags[arcana._key + ":slots"] == arcana.slots, "three lines persisted in save")
	await get_tree().process_frame
	var line_bounds: Rect2 = tree._arcana_lines.get_child(2).get_global_rect()
	var scroll_bounds: Rect2 = tree._arcana_lines.get_parent().get_parent().get_global_rect()
	check(line_bounds.end.y <= scroll_bounds.end.y + 1, "three inscribed lines visible without scrolling")
	await capture("inscribed")
	for viewport_size: Vector2i in [Vector2i(270,480), Vector2i(360,270)]:
		get_tree().root.content_scale_size = viewport_size
		get_tree().root.size = viewport_size
		await get_tree().process_frame
		tree._layout_book()
		var bounds: Rect2 = tree._book_body.get_global_transform_with_canvas() * tree._frame_bounds
		check(bounds.position.x >= 0 and bounds.position.y >= 0 and bounds.end.x <= viewport_size.x + 1 and bounds.end.y <= viewport_size.y + 1, "Arcana book fits " + str(viewport_size))
	get_tree().root.content_scale_size = Vector2i(480,270)
	get_tree().root.size = Vector2i(960,540)
	tree.set_open(false)
	await get_tree().create_timer(1.2).timeout
	check(not get_tree().paused and not arcana.is_open, "closing restores pause ownership")
	arcana.open_choice()
	await get_tree().create_timer(3.2).timeout
	check(arcana.is_open and arcana.offers.is_empty() and arcana.slots.size() == 3, "revisit works without pending reward")
	tree._choose_arcana_line(1)
	check(tree._description_body.text == str(arcana.BLESSINGS[replacement][1]), "inscribed line can be read again")
	tree._turn_to_tab("weapon")
	await get_tree().create_timer(0.5).timeout
	check(tree._transitioning, "leaving Arcana also plays repeated turns")
	var elemental_exit_sheet: String = tree._transition_atlas.atlas.resource_path
	check(elemental_exit_sheet == tree.BOOK_TURN_RIGHT_SHEET, "Arcana to elemental skills uses existing right-turn sheet")
	await get_tree().create_timer(1.2).timeout
	check(tree._book_art.modulate == Color.WHITE and not arcana.is_open and not tree._transitioning, "five fast exit turns restore normal tab within 1.7 seconds")
	tree._turn_to_tab("arcana")
	await get_tree().create_timer(1.8).timeout
	tree._turn_to_tab("character")
	await get_tree().create_timer(0.5).timeout
	check(tree._transitioning and tree._transition_atlas.atlas.resource_path == elemental_exit_sheet, "Arcana to personal skills animates in the same direction as elemental skills")
	await capture("arcana-to-personal-turn")
	await get_tree().create_timer(1.2).timeout
	check(tree._tab == "character" and not tree._transitioning and tree._book_art.modulate == Color.WHITE and get_tree().paused, "personal skills completes with normal tint and book pause ownership")
	tree.set_open(false)
	await get_tree().create_timer(1.2).timeout
	var room: BasementRoom = stage.get_node("B1/Room3")
	room._locked_in = true
	arcana.open_choice()
	check(not tree._is_open, "encounter blocks external Arcana opening")
	room._locked_in = false
	var copy: Node = load("res://ui/arcana_rewards.gd").new()
	stage.add_child(copy)
	copy.set_process(false)
	check(copy.slots == arcana.slots and copy.choices == arcana.choices, "stage reload restores slots and reward claims")
	copy.queue_free()
	var saved_slots: Array = arcana.slots.duplicate()
	GameManager.flags.erase(arcana._key + ":slots")
	var legacy: Node = load("res://ui/arcana_rewards.gd").new()
	stage.add_child(legacy)
	legacy.set_process(false)
	check(legacy.slots.size() == 3 and legacy.choices.size() == 4, "old reward saves migrate to three active slots without deleting claims")
	legacy.queue_free()
	GameManager.flags[arcana._key + ":slots"] = saved_slots
	var dummy: EnemyCharacter = stage.find_child("TrainingDummy", true, false)
	dummy.set_physics_process(false)
	GameManager.weapon_form = "ice"
	GameManager.unlocked_skills.assign(["active_ice_1"])
	player._prime_combo(dummy, "ice")
	player.BattleFX.enemy_status(dummy, "slowed", 10.0)
	var bar: Control = dummy.get_node("EnemyHealthBar")
	await get_tree().process_frame
	var camera := get_viewport().get_camera_3d()
	var marker := dummy.get_node("ComboMarkLabel") as Label3D
	check(camera.unproject_position(marker.global_position).y < bar.position.y, "combo mark is above target health bar")
	var clock := dummy.get_node("BattleStatusSlowClock") as Node3D
	check(camera.unproject_position(clock.global_position).y < bar.position.y, "slow icon is above target health bar")
	arcana._toast.hide()
	arcana._toast_time = 0
	player._consume_combo(dummy, 2)
	check(not arcana._toast.visible, "combo damage no longer produces large toast")
	player._prime_combo(dummy, "ice")
	player.global_position = dummy.global_position + Vector3(0,0,2)
	get_tree().root.content_scale_size = Vector2i(480,270)
	get_tree().root.size = Vector2i(960,540)
	await get_tree().process_frame
	await capture("statuses")
	print("N118 RESULT: ", checks, " checks / ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
