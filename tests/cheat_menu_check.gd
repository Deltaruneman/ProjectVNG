extends Node

const POWERS := preload("res://scripts/divine_powers.gd")
const PROGRESSION := preload("res://scripts/skill_progression.gd")
const CHECKPOINTS := preload("res://scripts/checkpoint_registry.gd")

var passed := 0
var failed := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		get_tree().quit(3)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(120.0, true).timeout.connect(func() -> void: get_tree().quit(2))
	run.call_deferred()


func tick(n: int = 4) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func find_btn(root: Node, text_part: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		if node is Button and node.text.contains(text_part):
			return node
	return null


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://cheat-menu-check.json"
	get_tree().current_scene = null
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	GameManager.change_stage("res://levels/level_1/garden.tscn", "garden_start", false)
	var stage: Stage = null
	for i in 600:
		await get_tree().process_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage):
			stage = GameManager.current_stage
			break
	await tick(8)
	check(stage != null, "loaded garden stage")
	if stage == null:
		get_tree().quit(2)
		return
	var player := stage.player
	var cheat: CanvasLayer = InventoryMenu._cheat_menu
	var press := InputEventAction.new()
	press.action = "cheat_menu"
	press.pressed = true
	Input.parse_input_event(press)
	await tick(6)
	check(cheat.is_open and get_tree().paused, "P opens cheat menu and pauses")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://cheat_menu_check.png")

	# Verify removed redundant buttons are absent.
	var has_redundant := false
	for node in cheat._actions.find_children("*", "Button", true, false):
		var t: String = (node as Button).text.to_lower()
		if t.contains("enchant") or t.contains("test hệ") or t.contains("không nguyên tố"):
			has_redundant = true
	check(not has_redundant, "no redundant or retired buttons remain")

	# Level up +1 and max level.
	var lv_before := GameManager.player_level
	find_btn(cheat._actions, "+1 Cấp").pressed.emit()
	check(GameManager.player_level == lv_before + 1, "+1 level increases player_level")
	find_btn(cheat._actions, "Lên cấp tối đa").pressed.emit()
	check(GameManager.player_level == PROGRESSION.maximum_level(), "max level reaches cap")

	# SP and Gold.
	var sp_before := GameManager.skill_points
	find_btn(cheat._actions, "+10 Điểm kỹ năng").pressed.emit()
	check(GameManager.skill_points == sp_before + 10, "+10 SP adds skill points")
	var gold_before := GameManager.gold
	find_btn(cheat._actions, "+500 Vàng").pressed.emit()
	check(GameManager.gold == gold_before + 500, "+500 Gold adds gold")

	# Restore vitals.
	player.health = 1.0
	player.stamina = 10.0
	player.rage = 0.0
	find_btn(cheat._actions, "Hồi đầy Máu").pressed.emit()
	check(is_equal_approx(player.health, player.max_health) and is_equal_approx(player.stamina, Player.MAX_STAMINA) and is_equal_approx(player.rage, Player.MAX_RAGE), "restore vitals refills HP/stamina/rage")

	# Grant items (verify clean filtering: no quest key, no offhand).
	find_btn(cheat._actions, "Nhận tất cả vật phẩm").pressed.emit()
	var defs: Array[String] = []
	for item in GameManager.inventory.items.values():
		defs.append(str(item.definition))
	check("sword" in defs and "armor_heavy" in defs and "brimstone_rune" in defs and "healing_potion" in defs and "moon_herb" in defs, "all playable item categories granted")
	check("dark_fairy_cell_key" not in defs and "bow" not in defs, "quest key and retired offhands excluded")

	# Divine powers + cooldown clear.
	check(POWERS.owned().is_empty(), "divine powers locked initially")
	find_btn(cheat._actions, "Mở & mang Portal of Astral").pressed.emit()
	check("astral" in POWERS.owned() and POWERS.equipped() == "astral", "unlock & equip Portal of Astral works")
	find_btn(cheat._actions, "Mở & mang Core of Cronos").pressed.emit()
	check("cronos" in POWERS.owned() and POWERS.equipped() == "cronos", "unlock & equip Core of Cronos works")
	player.time_core.cooldown = 15.0
	player.astral_power.cooldown = 4.0
	find_btn(cheat._actions, "Xóa hồi chiêu Thần lực").pressed.emit()
	check(player.time_core.cooldown == 0.0 and player.astral_power.cooldown == 0.0, "clear power cooldowns zeroes both")

	# Unlock all checkpoints & toggle day/night.
	find_btn(cheat._actions, "Mở khóa tất cả điểm lưu").pressed.emit()
	check(GameManager.visited_checkpoints().size() == CHECKPOINTS.ENTRIES.size(), "unlock all checkpoints unlocks every area for Astral")
	var night_before := GameManager.is_night()
	find_btn(cheat._actions, "Đổi Ngày / Đêm").pressed.emit()
	check(GameManager.is_night() != night_before, "toggle day/night flips world cycle")

	# Close via Esc.
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await tick(10)
	check(not cheat.is_open and not get_tree().paused, "Esc closes cheat menu and unpauses")

	print("CHEAT_MENU_RESULT ", passed, "/", passed + failed, " FAILURES=", failed)
	get_tree().quit(0 if failed == 0 else 1)
