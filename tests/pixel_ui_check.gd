extends Node3D
const FONTS := preload("res://ui/ui_fonts.gd")
var checks := 0
var failed := 0
var stage: Node3D
func check(ok: bool, caption: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ", caption)
func frames(count: int = 5) -> void:
	for i in count:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
func capture(label: String) -> void:
	await frames(8)
	get_viewport().get_texture().get_image().save_png("user://pixel-" + label + ".png")
func fits(control: Control) -> bool:
	return get_viewport().get_visible_rect().grow(1).encloses(control.get_global_rect())
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://pixel-ui-fixture.json"
	GameManager._booted = true
	var vietnamese := "ĂÂĐÊÔƠƯăâđêôơư"
	for code in range(0x1EA0, 0x1EFA): vietnamese += String.chr(code)
	var missing := ""
	for glyph in vietnamese:
		if not FONTS.BODY.has_char(glyph.unicode_at(0)): missing += glyph
	check(missing.is_empty(), "body font covers Vietnamese including all tone combinations: " + missing)
	check(ThemeDB.fallback_font == FONTS.BODY and InventoryMenu._panel.theme.default_font == FONTS.BODY, "global and menu readable Noto Sans body font")
	var active_font: Font = FONTS.BODY
	check(active_font.fallbacks.size() == 2 and active_font.has_char("⚡".unicode_at(0)), "bundled symbol fallback retained")
	check(FONTS.TITLE.get_height(18) <= 40, "Cormorant heading fits the 40-unit title strip")
	var menu := preload("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await frames()
	check(menu._sky.texture == preload("res://assets/ui/main_menu/day-night-tower.png"), "title uses illustrated day/night tower")
	check(menu.new_button.get_theme_font("font").get_font_name() == "VT323" and ThemeDB.fallback_font == FONTS.BODY, "pixel type stays local to title menu")
	await capture("title-landscape")
	get_window().size = Vector2i(720, 1280)
	get_viewport().size = Vector2i(720, 1280)
	await capture("title-portrait")
	check(fits(menu._title_panel), "title panel portrait fits")
	check(menu._form_caption.get_global_rect().end.y < menu._title_panel.get_global_rect().position.y, "portrait actions below the character")
	check(menu._language_en.disabled, "unavailable translation cannot be selected")
	menu.queue_free()
	await frames()
	get_window().size = Vector2i(1280, 720)
	get_viewport().size = Vector2i(1280, 720)
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	stage = preload("res://levels/level_1/garden.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(20)
	var player: Player = stage.get_node("Player")
	player.invincible = true
	var sprite: Sprite3D = player.get_node("Sprite3D")
	check(sprite.texture.resource_path.ends_with("foxy_hat_full_sheet.png") and sprite.vframes == 24, "actual Player restored to original Foxy sheet/animations")
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	var farm = stage.get_node("Farm")
	player.global_position = farm.get_node("SeedMerchant").global_position + Vector3(0, 0, 1)
	player.stop_move()
	GameManager.gold = 200
	await capture("foxy-gameplay")
	farm._start_interaction()
	farm._show_panel(null, "trade")
	await frames()
	check(farm.opened and farm.choices.columns == 3, "real Garden trade opens 3-column cards")
	check(farm.choices.get_child_count() == GameManager.TRADE_PRICES.size(), "all original offers retained")
	check(farm.shop_wallet.text.contains("200"), "wallet pinned outside scroll")
	check(farm.shop_backdrop.is_visible_in_tree(), "merchant shader visible only when panel opens")
	await capture("shop-opening-landscape")
	var buy: Button = farm.choices.get_node("Buy_armor_light")
	buy.grab_focus()
	await frames()
	check(farm.shop_item_name.text.contains("Lữ Hành") and farm.shop_item_description.text.contains("0,5"), "keyboard focus previews correct item description")
	await capture("shop-buy-landscape")
	# Native pointer click on a visible offer; navigation keeps it in view.
	farm.scroll.ensure_control_visible(buy)
	await frames()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = buy.get_global_rect().get_center()
	mouse.pressed = true
	get_viewport().push_input(mouse, true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	get_viewport().push_input(mouse, true)
	await frames()
	check(GameManager.gold == 140, "actual pointer click purchases armor for original 60 gold")
	var armor := ""
	for uid: String in GameManager.inventory.items:
		if GameManager.inventory.items[uid].definition == "armor_light": armor = uid
	check(not armor.is_empty(), "purchase grants real inventory item")
	farm._select_trade_tab("sell")
	await frames()
	check(farm.choices.has_node("Sell_" + armor), "sell lists unequipped purchased item")
	await capture("shop-sell-landscape")
	(farm.choices.get_node("Sell_" + armor) as Button).pressed.emit()
	await frames()
	check(GameManager.gold == 155 and not GameManager.inventory.items.has(armor), "sale grants original quarter price and removes exactly one")
	check(farm.shop_item_name.text == "Không có đồ dư", "empty sell detail resets correctly")
	farm._select_trade_tab("buy")
	GameManager.gold = 0
	farm._refresh_menu()
	await frames()
	var all_disabled := true
	for card: Button in farm.choices.get_children(): all_disabled = all_disabled and card.disabled
	check(all_disabled, "insufficient gold disables all offers")
	check(not GameManager.buy_trade_item("armor_light") and GameManager.gold == 0, "economy still rejects unaffordable buy")
	await capture("shop-poor-landscape")
	GameManager.gold = 200
	farm._refresh_menu()
	for resolution in [Vector2i(720,1280),Vector2i(844,390),Vector2i(1280,720)]:
		get_window().size = resolution
		get_viewport().size = resolution
		await frames(15)
		check(fits(farm.panel) and fits(farm.close_button) and fits(farm.shop_wallet), "shop panel/wallet/exit fit " + str(resolution))
		check(farm.panel.get_global_rect().grow(1).encloses(farm.scroll.get_global_rect()) and farm.panel.get_global_rect().grow(1).encloses(farm.shop_detail.get_global_rect()), "grid/detail fit panel " + str(resolution))
		check(farm.choices.columns == (2 if resolution.x < resolution.y else 3), "responsive card columns " + str(resolution))
		var content_fits := true
		for card: Button in farm.choices.get_children():
			for label: Label in card.find_children("*", "Label", true, false):
				content_fits = content_fits and card.get_global_rect().grow(1).encloses(label.get_global_rect())
		check(content_fits, "card names/stats/prices/actions stay inside frame " + str(resolution))
		farm.scroll.scroll_vertical = 0
		await capture("shop-" + str(resolution.x) + "x" + str(resolution.y))
	farm._close()
	await frames()
	check(not farm.shop_backdrop.is_visible_in_tree() and not player.is_talking, "closing shop restores world and interaction")
	farm._start_interaction()
	farm._show_panel(null, "shop")
	await frames()
	check(farm.choices.columns == 1 and farm.choices.get_child_count() == 4 and not farm.shop_detail.visible, "seed menu retains 4 native choices")
	farm._close()
	farm._start_interaction()
	farm._show_panel(null, "brew")
	await frames()
	check(farm.choices.has_node("healing_potion") and farm.choices.has_node("moon_brew"), "crafting retains native recipes/actions")
	await capture("brewing")
	farm._close()
	await frames()
	check(InventoryMenu.open_menu(), "inventory opens normally")
	await capture("inventory")
	check(InventoryMenu._root.has_node("ArcanaMenuBackdrop"), "inventory shared shader")
	InventoryMenu.close_menu()
	await frames(20)
	check(PauseMenu.open_menu(), "pause opens normally")
	await capture("pause")
	for resolution in [Vector2i(720,1280), Vector2i(844,390), Vector2i(1280,720)]:
		get_window().size = resolution
		get_viewport().size = resolution
		await frames(12)
		var brand: Label = PauseMenu._body.find_child("PauseBrand", true, false)
		var brand_frame: Control = PauseMenu._body.find_child("PauseBrandFrame", true, false)
		check(fits(PauseMenu._panel) and brand_frame.get_global_rect().grow(1).encloses(brand.get_global_rect()), "ESC Tower of Arcana title fits header " + str(resolution))
		var text_width := brand.get_theme_font("font").get_string_size(brand.text, HORIZONTAL_ALIGNMENT_LEFT, -1, brand.get_theme_font_size("font_size")).x
		check(text_width <= brand.size.x, "ESC complete title text fits inner width " + str(resolution))
		await capture("pause-" + str(resolution.x) + "x" + str(resolution.y))
	PauseMenu.open_settings()
	await capture("settings")
	check(PauseMenu._root.has_node("ArcanaMenuBackdrop"), "settings shared shader")
	PauseMenu.close_menu()
	await frames(30)
	var book = stage.find_child("SkillTree", true, false)
	if book == null:
		for node in stage.find_children("*", "Control", true, false):
			if node.has_method("set_open"): book = node; break
	check(book != null, "actual player spellbook found")
	if book != null:
		book.set_open(true)
		await frames(95)
		await capture("book")
		check(book._shade.has_node("ArcanaMenuBackdrop"), "book shared shader")
		book.set_open(false)
		await frames(95)
	var loading := preload("res://ui/scene_loading.gd").new()
	add_child(loading)
	loading._root.show()
	await capture("loading")
	check(loading._root.has_node("ArcanaMenuBackdrop"), "loading shared shader")
	loading.queue_free()
	await frames()
	print("PIXEL_UI_RESULT ", checks - failed, "/", checks, " failed=", failed)
	get_tree().quit(1 if failed else 0)
