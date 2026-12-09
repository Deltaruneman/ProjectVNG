extends Node3D
var checks := 0
var failures := 0
var menu: Node
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count := 16) -> void:
	for i in count: await get_tree().process_frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not "CompactN190" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run.call_deferred()
func check_layout(label: String) -> void:
	var panel: Control = menu._panel
	check(Rect2(Vector2.ZERO, menu._root.size).encloses(panel.get_rect()), label + " panel contained")
	var frame := panel.find_child("InventoryHeader", true, false) as Control
	check(frame != null, label + " title frame is layout row")
	if frame != null:
		var row := frame.get_child(0) as Control
		var inside := true
		for child in row.get_children():
			inside = inside and Rect2(Vector2.ZERO, row.size).encloses(child.get_rect())
		check(inside, label + " title/balance/Close inside padded header")
	var grid: GridContainer
	for child in menu._list.get_children():
		if child is GridContainer: grid = child
	if grid != null:
		var square := true
		var contained := true
		var centered := true
		var side := (grid.get_child(0) as Control).size
		for tile in grid.get_children():
			square = square and tile.size.is_equal_approx(side) and absf(tile.size.x - tile.size.y) < 0.1
			for content in tile.get_children():
				if content is Control:
					contained = contained and Rect2(Vector2.ZERO, tile.size).encloses(content.get_rect())
					if content is TextureRect: centered = centered and absf(content.get_rect().get_center().x - tile.size.x * 0.5) < 0.1
		check(square, label + " all cells equal squares " + str(side))
		check(contained, label + " icons/captions/counts inside cells")
		check(centered, label + " icons horizontally centered")
	var loadout_ok := true
	for tile in menu._loadout.find_children("*", "Button", true, false):
		for child in tile.get_children():
			if child is TextureRect:
				loadout_ok = loadout_ok and absf(child.get_rect().get_center().x - tile.size.x * 0.5) < 0.1
	check(loadout_ok, label + " loadout artwork centered")
	check(menu._loadout.size.y <= menu._loadout.get_parent().size.y + 1.0, label + " complete loadout and stats visible without scrolling")
	var rows_ok := true
	for row in menu._loadout.get_children():
		if row is HBoxContainer:
			var first: Control = row.get_child(0).get_child(1)
			var second: Control = row.get_child(1).get_child(1)
			print("LOADOUT_ROW ", label, " first=", first.get_global_rect(), " second=", second.get_global_rect())
			# Container allocation can differ by one logical pixel for an odd row width.
			rows_ok = rows_ok and absf(first.global_position.y - second.global_position.y) < 0.1 and absf(first.size.x - second.size.x) <= 1.0 and absf(first.size.y - second.size.y) < 0.1
	check(rows_ok, label + " loadout frames align despite Q key hint")
	var buttons_ok := true
	for button in menu._root.find_children("*", "Button", true, false):
		buttons_ok = buttons_ok and button.alignment == HORIZONTAL_ALIGNMENT_CENTER
		if button.text == "Đóng túi đồ": buttons_ok = buttons_ok and button.size.x >= 132
	check(buttons_ok, label + " action/tab/Close labels centered")
	var tabs_ok := true
	for tab in menu._tabs.get_children(): tabs_ok = tabs_ok and tab.tooltip_text.is_empty()
	check(tabs_ok, label + " no duplicate tooltip over tabs")
func run() -> void:
	menu = InventoryMenu
	SaveSystem.save_path = "user://inventory-alignment-n196.json"
	GameManager.reset()
	GameManager.gold = 178
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(5, 6, 8)
	camera.look_at(Vector3.ZERO)
	var player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	player.movement_enabled = false
	await frames()
	for definition in ["sword", "armor_heavy", "charm"]:
		GameManager.equip_item(GameManager.grant_item(definition))
	var potion := GameManager.grant_item("healing_potion", 5)
	GameManager.equip_item(potion)
	GameManager.flags["garden_farm_v1"] = {"seeds": {"broccoli": 12}, "produce": {"cucumber": 3}}
	check(menu.open_menu("consumables"), "open inventory")
	for size in [Vector2i(1280,720), Vector2i(1836,935), Vector2i(720,720), Vector2i(720,1280)]:
		get_window().size = size
		await frames(25)
		for page in ["consumables", "equipment", "farm_items"]:
			menu._show_page(page)
			await frames(25)
			check_layout(page + " " + str(size))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://n196-"+page+"-%dx%d.png" % [size.x,size.y])
	await menu.close_menu()
	check(not get_tree().paused, "close releases pause")
	print("INVENTORY_ALIGNMENT_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)
