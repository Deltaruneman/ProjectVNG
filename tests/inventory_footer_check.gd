extends Node3D

var checks := 0
var failures := 0
var player: Player

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int = 12) -> void:
	for i in count:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not (str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-") or "CompactN190" in OS.get_user_data_dir()):
		push_error("Run only in a disposable visual trial with an isolated user directory")
		get_tree().quit(2)
		return
	_run.call_deferred()

func button_in(parent: Node, title: String) -> Button:
	if parent == InventoryMenu._detail:
		for child in InventoryMenu._detail_actions.get_children():
			if child is Button and child.text == title: return child
	for child in parent.get_children():
		if child is Button and child.text == title:
			return child
	return null

func click(button: Button) -> void:
	check(is_instance_valid(button) and not button.disabled, "action button exists and is enabled")
	if not is_instance_valid(button) or button.disabled:
		return
	var scroll := button.get_parent().get_parent() as ScrollContainer
	if scroll != null:
		scroll.ensure_control_visible(button)
	await frames()
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion, true)
	await frames(2)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await frames(2)
	await frames()

func geometry(label: String) -> void:
	var menu := InventoryMenu
	var footer := menu._status.get_parent() as Control
	var panel := menu._panel
	var shortcut := footer.get_child(0) as Control
	print("GEOMETRY ", label, " panel=", panel.size, " footer=", footer.size,
		" status=", menu._status.size, " shortcut=", shortcut.size, " text=", menu._status.text)
	check(panel.position.x + panel.size.x <= menu._root.size.x + 1.0
		and panel.position.y + panel.size.y <= menu._root.size.y + 1.0, label + " panel stays inside viewport")
	check(footer.size.y <= 64.0 and shortcut.size.y <= 40.0, label + " feedback keeps guide boxes compact")
	check(menu._status.size.x >= 200.0, label + " feedback receives readable width")
	check(menu._detail.get_parent().size.y >= 120.0 and menu._detail_actions.get_parent().size.y >= 250.0,
		label + " pinned actions and description retain usable separate areas")

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://footer-" + label + ".png")

func _run() -> void:
	SaveSystem.save_path = "user://inventory-footer-fixture.json"
	GameManager.reset()
	GameManager.gold = 10000
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(5, 6, 8)
	camera.look_at(Vector3.ZERO)
	player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.movement_enabled = false
	await frames()
	var potion := GameManager.grant_item("healing_potion", 5)
	check(InventoryMenu.open_menu("consumables"), "bag opens on consumables")
	InventoryMenu._select(potion)
	await frames()
	geometry("before feedback")
	player.health = 1.0
	await click(button_in(InventoryMenu._detail, "Sử dụng"))
	check(InventoryMenu._status.text == "Đã sử dụng." and GameManager.inventory.items[potion].count == 4
		and player.health > 1.0, "actual mouse click consumes potion and shows success")
	geometry("potion success")
	await capture("potion-success")
	player.health = player.max_health
	await click(button_in(InventoryMenu._detail, "Sử dụng"))
	check(InventoryMenu._status.text != "Đã sử dụng." and GameManager.inventory.items[potion].count == 4,
		"actual mouse click reports full-health rejection without consumption")
	geometry("potion rejection")
	await capture("potion-rejection")
	for i in 2:
		player.health = 1.0
		await click(button_in(InventoryMenu._detail, "Sử dụng"))
	check(GameManager.inventory.items[potion].count == 2, "repeated potion clicks remain usable")
	await InventoryMenu.close_menu()
	var cheat := InventoryMenu._cheat_menu
	cheat.call("_open_menu")
	await frames()
	check(bool(cheat.get("is_open")), "cheat menu opens")
	await click(button_in(cheat.get("_actions"), "Mở bàn enchant"))
	await frames()
	check(InventoryMenu.is_open and InventoryMenu.page == "enchant" and not bool(cheat.get("is_open")),
		"actual cheat button opens enchant table and keeps pause ownership")
	var weapon: String = GameManager.inventory.equipped.main
	InventoryMenu._select(weapon)
	await frames()
	for i in 3:
		var offer_button: Button
		for child in InventoryMenu._detail.get_children():
			if child is Button and not child.disabled and child.text.contains("Vàng"):
				offer_button = child
				break
		var gold_before := GameManager.gold
		await click(offer_button)
		check(GameManager.gold < gold_before and InventoryMenu._status.text == "Đã enchant vũ khí.",
			"actual enchant click spends gold and refreshes choices " + str(i))
		geometry("enchant success " + str(i))
	await capture("enchant-success")
	InventoryMenu._enchant(weapon, 0, -1)
	await frames()
	check(InventoryMenu._status.text == "Lựa chọn hết hạn hoặc không đủ Vàng.", "stale enchant reports rejection")
	for size in [Vector2i(1280, 720), Vector2i(720, 720), Vector2i(720, 1280), Vector2i(1280, 720)]:
		get_window().size = size
		await frames()
		geometry("enchant rejection " + str(size))
		await capture("enchant-" + str(size.x) + "x" + str(size.y))
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await frames()
	check(not InventoryMenu.is_open and not get_tree().paused, "Escape closes and releases pause")
	print("INVENTORY_FOOTER_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
