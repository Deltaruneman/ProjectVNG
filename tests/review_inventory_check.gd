extends SceneTree
var checks := 0
var failures := 0
var stage: Node
var manager: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(n := 12) -> void:
	for i in n: await process_frame

func action(text: String) -> Button:
	for node in root.get_node("InventoryMenu")._root.find_children("*", "Button", true, false):
		if node.text == text: return node
	return null

func screen_rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func exposed(button: Button) -> bool:
	if button == null or not button.is_visible_in_tree(): return false
	var rect := screen_rect(button)
	var parent := button.get_parent()
	while parent != null:
		if parent is ScrollContainer and not screen_rect(parent).encloses(rect): return false
		parent = parent.get_parent()
	return root.get_visible_rect().encloses(rect)

func click(button: Button) -> void:
	check(exposed(button), "primary action visible/clickable without scrolling")
	if not exposed(button): return
	var point := screen_rect(button).get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	await frames(2)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
		await frames(2)
	await frames()

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n191-ui.json"
	manager.reset()
	for key in ["story_possession", "story_basement_practice", "story_b1_clear"]: manager.flags[key] = true
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	for i in 2400:
		if is_instance_valid(manager.current_stage) and not manager.is_changing(): break
		await process_frame
	stage = manager.current_stage
	stage.player.invincible = true
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await frames()
	var axe: String = manager.grant_item("axe")
	var potion: String = manager.grant_item("healing_potion", 3)
	var menu = root.get_node("InventoryMenu")
	for font_path in ["res://assets/fonts/Noto/NotoSans.ttf", "res://assets/fonts/Noto/NotoSerif.ttf"]:
		var font = load(font_path)
		var missing := ""
		for letter in "ăâđêôơưĂÂĐÊÔƠƯáàảãạắằẳẵặấầẩẫậéèẻẽẹếềểễệíìỉĩịóòỏõọốồổỗộớờởỡợúùủũụứừửữựýỳỷỹỵ":
			if not font.has_char(letter.unicode_at(0)): missing += letter
		check(missing.is_empty(), "Vietnamese glyph coverage " + font_path)
	# Stress the real description flow; no source/catalog mutation or saves outside fixture.
	var catalog = load("res://scripts/item_catalog.gd")
	catalog.definitions()["axe"].description += "\n" + "Dòng mô tả dài với đầy đủ dấu tiếng Việt và thông tin trang bị.\n".repeat(12)
	for size in [Vector2i(1280, 720), Vector2i(720, 720), Vector2i(720, 1280)]:
		root.size = size
		await frames()
		menu.open_menu("equipment")
		menu._select(axe)
		await frames(20)
		var scroll := menu._detail.get_parent() as ScrollContainer
		if scroll != null: scroll.scroll_vertical = 0
		await frames()
		check(exposed(action("Trang bị")), "equip stays visible above long description " + str(size))
		check(screen_rect(menu._panel).end.x <= root.get_visible_rect().size.x + 1 and screen_rect(menu._panel).end.y <= root.get_visible_rect().size.y + 1, "inventory panel remains within resized viewport")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://review-ui-%dx%d.png" % [size.x, size.y])
		await menu.close_menu()
		await frames()
	root.size = Vector2i(1280, 720)
	await frames()
	menu.open_menu("equipment")
	menu._select(axe)
	await frames()
	await click(action("Trang bị"))
	check(manager.inventory.equipped.main == axe, "actual unscrolled equip button equips selected weapon")
	menu._show_page("consumables")
	menu._select(potion)
	stage.player.health = 1
	await frames()
	await click(action("Sử dụng"))
	check(stage.player.health > 1 and manager.inventory.items[potion].count == 2, "actual visible use action heals and spends one potion")
	var close = action("Đóng · Esc")
	if close == null: close = action("Đóng túi đồ")
	await click(close)
	check(not menu.is_open and not paused, "explicit Close button releases menu pause")
	print("N191_UI_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
