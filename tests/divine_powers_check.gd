extends Node
const POWERS := preload("res://scripts/divine_powers.gd")
const MAP := "res://levels/level_1/"
var stage: Stage
var passed := 0
var failed := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		get_tree().quit(3)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()


func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func shot(key: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://divine_" + key + ".png")


func wait_stage(file_suffix: String) -> Stage:
	for i in 600:
		await tick(1)
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) \
				and GameManager.current_stage.scene_file_path.ends_with(file_suffix):
			await tick(12)
			return GameManager.current_stage
	return null


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://divine-powers-check.json"
	GameManager.reset()
	GameManager._booted = true
	for key in ["possession", "basement_practice", "b1_clear", "b2_arrival", "b2_clear", "b3_arrival", "garden_first_arrival_seen", "garden_before_castle", "castle_first_arrival_seen"]:
		GameManager.flags["story_" + key] = true
	GameManager.flags["arcana_inscriptions:slots"] = ["ember", "fury", "tempo"]
	get_tree().current_scene = null
	GameManager.change_stage(MAP + "garden.tscn", "garden_start")
	stage = await wait_stage("garden.tscn")
	check(stage != null, "loaded garden stage")
	if stage == null:
		get_tree().quit(2)
		return
	check(not stage.has_node("ArcanaRewards"), "inscription controller removed even with legacy slots")
	var book = stage.find_child("SkillTree", true, false)
	check(book != null, "spellbook exists")
	if book == null:
		get_tree().quit(2)
		return
	book._refresh()
	check(not book._tabs.divine.visible, "chapter hidden before divine ownership")
	check(POWERS.owned().is_empty(), "no unearned powers")
	GameManager.flags["castle_summit_chronos_defeated"] = true
	check(POWERS.owned() == ["cronos"], "legacy Chronos clear grants Core ownership")
	check(POWERS.equipped() == "cronos", "legacy equipped fallback is Core")
	book.set_open(true)
	await tick(80)
	book._tabs.divine.pressed.emit()
	await tick(80)
	check(book._tab == "divine", "real chapter button turns to divine")
	check(not book._divine_list.visible and book._description_scroll.visible and book._content.has_node("DivineSigil"), "left description and right sketch sigil")
	check(book._confirm_button.disabled, "current power marked equipped")
	await shot("core")
	GameManager.flags["space_regent_defeated"] = true
	book._refresh()
	book._content.get_node("DivineSigil/Power_astral").pressed.emit()
	check(POWERS.equipped() == "cronos", "preview does not equip")
	book._confirm_button.pressed.emit()
	check(POWERS.equipped() == "astral", "equip button changes carried power")
	await shot("astral")
	GameManager.flags[POWERS.KEY] = "cronos"
	GameManager.load_game()
	check(POWERS.equipped() == "astral", "equipped selection survives save/load")
	book._tabs.weapon.pressed.emit()
	await tick(80)
	check(book._tab == "weapon" and not book._divine_list.visible, "normal chapter restores layout")
	book.set_open(false)
	await tick(80)
	check(not get_tree().paused, "closing book returns gameplay")

	var hero := stage.player
	var portal = hero.astral_power
	var press := InputEventAction.new()
	press.action = "core_of_time"
	press.pressed = true
	Input.parse_input_event(press)
	await tick(4)
	check(portal.active and get_tree().paused and stage.has_node("AstralTeleportMenu"), "E opens Portal of Astral checkpoint map")
	check(not POWERS.equip("cronos"), "cannot swap while Astral map is open")
	var menu := stage.get_node("AstralTeleportMenu")
	await shot("astral_map_garden")
	var dropdown := menu.find_child("AreaDropdownButton", true, false) as Button
	check(dropdown != null, "Astral map has AreaDropdownButton")
	dropdown.pressed.emit()
	await tick(4)
	await shot("astral_map_dropdown")
	var b1_area := menu.find_child("Area_basement_1", true, false) as Button
	check(b1_area != null, "dropdown lists visited Basement 1 area")
	b1_area.pressed.emit()
	await tick(4)
	await shot("astral_map_b1")
	portal.cancel()
	await tick(4)
	check(not portal.active and not get_tree().paused and not stage.has_node("AstralTeleportMenu"), "cancelling Astral map restores gameplay")
	check(portal.cooldown <= 0.0, "cancelling Astral map does not consume cooldown")
	check(not portal.teleport_to(MAP + "basement_2.tscn", "b2_annex_entry"), "unvisited annex checkpoint is refused")

	check(portal.activate(), "re-opening Astral map succeeds")
	await tick(4)
	menu = stage.get_node("AstralTeleportMenu")
	dropdown = menu.find_child("AreaDropdownButton", true, false) as Button
	dropdown.pressed.emit()
	await tick(2)
	var space_area := menu.find_child("Area_space_castle", true, false) as Button
	check(space_area != null, "visited Space Castle area listed in dropdown")
	space_area.pressed.emit()
	await tick(4)
	await shot("astral_map_space")
	var btn := menu.find_child("Dest_space_crystal", true, false) as Button
	check(btn != null, "Space Castle checkpoint pin appears on map")
	if btn != null:
		btn.pressed.emit()
	stage = await wait_stage("space_castle.tscn")
	check(stage != null, "Astral menu teleports to Space Castle")
	if stage != null:
		var cp: Node3D = stage.get_node("WestCheckpoint")
		check(stage.player.global_position.distance_to(cp.get_node("Spawn").global_position) < 0.7, "arrived at Space Castle checkpoint Spawn")
		check(not stage.has_node("ArcanaRewards"), "Space stage has no inscriptions")
		check(POWERS.equipped() == "astral", "carried power survives Astral teleport")
	print("DIVINE RESULT ", passed, "/", passed + failed)
	await tick(10)
	get_tree().quit(1 if failed else 0)
