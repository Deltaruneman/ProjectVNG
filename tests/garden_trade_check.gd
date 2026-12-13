extends Node3D
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://garden-trade-" + name + ".png")
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run.call_deferred()
func dialogue_choices() -> bool:
	for i in 200:
		if Dialogic.current_state == 3:
			await frames(25)
			return true
		if Dialogic.current_state == 1:
			Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state == 0:
			Dialogic.handle_next_event()
		await frames(1)
	return false
func run() -> void:
	SaveSystem.save_path = "user://garden-trade-n135-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	var stage := preload("res://levels/level_1/garden.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(4)
	var player := stage.player as Player
	var seeds = stage.get_node("Farm")
	var farm = stage.get_node("ItemMerchant")
	GameManager.gold = 200
	player.invincible = true
	player.global_position = seeds.get_node("SeedMerchant").global_position + Vector3(0, 0, 1)
	player.stop_move()
	await frames(8)
	check(farm.offers_trading() and not seeds.offers_trading() and seeds.offers_brewing(), "separate Garden trade and crafting entries")
	check(not InventoryMenu.open_menu("trade"), "backpack cannot open the removed trade page")
	var action := InputEventAction.new()
	action.action = "interact"
	action.pressed = true
	get_viewport().push_input(action, true)
	await frames(2)
	action = InputEventAction.new()
	action.action = "interact"
	action.pressed = false
	get_viewport().push_input(action, true)
	check(await dialogue_choices(), "actual near-NPC interact reaches merchant dialogue choices")
	check(Dialogic.Choices.get_current_question_info().choices.size() == 4, "Garden NPC shows four choices without a duplicate chat")
	check(Dialogic.Choices.get_choice_button(1).text == "Trò chuyện" and Dialogic.Choices.get_choice_button(2).text == "Mua hạt giống", "Garden NPC keeps chat and seed shop")
	check(Dialogic.Choices.get_choice_button(3).text == "Hướng dẫn" and Dialogic.Choices.get_choice_button(4).text == "Rời đi", "Garden NPC offers tutorial and exit")
	Dialogic.Choices.select_choice(4)
	await frames(20)
	player.global_position = farm.get_node("SeedMerchant").global_position + Vector3(0, 0, 1)
	await frames(4)
	action = InputEventAction.new()
	action.action = "interact"
	action.pressed = true
	get_viewport().push_input(action, true)
	await frames(2)
	check(farm.opened and farm.menu_page == "trade" and player.is_talking and Dialogic.current_timeline == null, "F opens the separate item merchant")
	check(farm.shop_wallet.text.contains("200") and farm.choices.has_node("Buy_healing_potion"), "merchant displays current Gold and priced items")
	farm.scroll.scroll_vertical = 10000
	await frames(2)
	check(farm.panel.get_global_rect().encloses(farm.title.get_global_rect()), "merchant title and Gold stay visible while trading list scrolls")
	await capture("npc-shop")
	var buy := farm.choices.get_node("Buy_healing_potion") as Button
	buy.pressed.emit()
	check(farm.sell_no.has_focus() and GameManager.gold == 200, "buy confirms with No focused before spending")
	farm._accept_trade()
	await frames(2)
	check(GameManager.gold == 160 and farm.shop_wallet.text.contains("160"), "actual buy button charges existing40 Gold and refreshes balance")
	(farm.choices.get_node("Buy_healing_potion") as Button).pressed.emit()
	farm._accept_trade()
	await frames(2)
	var uid := ""
	for key: String in GameManager.inventory.items:
		if GameManager.inventory.items[key].definition == "healing_potion": uid = key
	check(uid != "" and GameManager.inventory.items[uid].count == 2 and GameManager.gold == 120, "repeat buy uses existing stack and prices")
	check(farm.trade_mode == "buy" and farm.trade_tabs.visible, "trade defaults to fixed Buy subtab")
	(farm.trade_tabs.get_node("SellTab") as Button).pressed.emit()
	await frames(2)
	check(farm.trade_mode == "sell" and not farm.choices.has_node("Buy_healing_potion"), "Sell subtab hides purchase list")
	farm._trade_item("buy", "healing_potion")
	farm._accept_trade()
	check(GameManager.gold == 120, "stale hidden Buy callback cannot trade on Sell subtab")
	await capture("sell-tab")
	var starter: String = GameManager.inventory.equipped.main
	check(not farm.choices.has_node("Sell_" + starter), "equipped starter never appears as a sale")
	(farm.choices.get_node("Sell_" + uid) as Button).pressed.emit()
	await frames(2)
	check(farm.sell_no.has_focus() and farm.sell_question.text == "Bạn có xác nhận bán vật phẩm này không?", "sale defaults to No")
	check(get_viewport().get_visible_rect().encloses(farm.sell_dialog.get_global_rect()), "confirmation fits viewport")
	farm.sell_no.pressed.emit()
	await frames(2)
	check(GameManager.gold == 120 and GameManager.inventory.items[uid].count == 2, "cancel preserves the selected stack")
	(farm.choices.get_node("Sell_" + uid) as Button).pressed.emit()
	await frames(2)
	(farm.sell_no.get_parent().get_child(0) as Button).pressed.emit()
	await frames(2)
	check(GameManager.inventory.items[uid].count == 1 and GameManager.gold == 130, "actual sell button sells exactly one stack item at existing quarter price")
	(farm.choices.get_node("Sell_" + uid) as Button).pressed.emit()
	await frames(2)
	(farm.sell_no.get_parent().get_child(0) as Button).pressed.emit()
	await frames(2)
	check(not GameManager.inventory.items.has(uid) and GameManager.gold == 140, "last item sale removes stack exactly once")
	farm._trade_item("sell", uid)
	check(GameManager.gold == 140, "stale sale cannot pay twice")
	var saved: Dictionary = SaveSystem.load_data()
	check(saved.gold == 140 and not saved.inventory.items.has(uid), "merchant trade persists Gold and inventory together")
	GameManager.gold = 0
	(farm.trade_tabs.get_node("BuyTab") as Button).pressed.emit()
	farm._refresh_menu()
	check((farm.choices.get_node("Buy_healing_potion") as Button).disabled, "insufficient Gold disables purchase")
	farm._trade_item("buy", "healing_potion")
	farm._accept_trade()
	check(GameManager.gold == 0, "purchase handler rechecks affordability")
	GameManager.gold = 200
	var checkpoint_stage: String = GameManager.checkpoint_stage
	var checkpoint_id: String = GameManager.checkpoint_id
	GameManager.checkpoint_stage = ""
	GameManager.checkpoint_id = "invalid"
	farm._refresh_menu()
	check((farm.choices.get_node("Buy_healing_potion") as Button).disabled, "checkpoint conflict disables shop")
	farm._trade_item("buy", "healing_potion")
	farm._accept_trade()
	check(GameManager.gold == 200, "checkpoint guard prevents merchant mutation")
	GameManager.checkpoint_stage = checkpoint_stage
	GameManager.checkpoint_id = checkpoint_id
	farm._back()
	check(not farm.opened, "back from the item merchant returns to gameplay")
	player.global_position = seeds.get_node("SeedMerchant").global_position + Vector3(0, 0, 1)
	await frames(4)
	seeds._talk()
	check(await dialogue_choices(), "Mushroom can still open its seed shop")
	Dialogic.Choices.select_choice(2)
	await frames(18)
	check(seeds.opened and seeds.menu_page == "shop", "seed shop remains available from Mushroom")
	var seeds_before := int(seeds.data.seeds.get("broccoli", 0))
	(seeds.choices.get_child(0) as Button).pressed.emit()
	seeds._accept_trade()
	check(int(seeds.data.seeds.broccoli) == seeds_before + 1 and GameManager.gold == 190, "seed shop retains 10 Gold purchase")
	seeds._close()
	stage.get_node("BrewingTable")._interact()
	await frames(18)
	check(seeds.opened and seeds.menu_page == "brew", "brewing table opens recipes directly")
	seeds._close()
	var gold_before: int = GameManager.gold
	farm._trade_item("buy", "sword")
	check(not player.is_talking and not farm.opened and GameManager.gold == gold_before, "close releases movement and stale closed-shop callbacks cannot trade")
	check(InventoryMenu.open_menu("equipment"), "ordinary backpack still opens")
	await frames(2)
	check(InventoryMenu._tabs.get_child_count() == 3, "backpack has only equipment/consumables/farm tabs")
	await capture("backpack")
	await InventoryMenu.close_menu()
	check(not get_tree().paused, "backpack close releases pause")
	get_tree().current_scene = self
	stage.queue_free()
	await frames(4)
	# A second seed seller in a plain test world must not receive Garden item trading.
	var world := Node3D.new()
	add_child(world)
	var other_player := preload("res://scenes/player/player.tscn").instantiate() as Player
	other_player.name = "Player"
	world.add_child(other_player)
	other_player.set_physics_process(false)
	var markers := Node3D.new()
	markers.name = "Markers"
	world.add_child(markers)
	var other_farm = load("res://levels/sketch/farm_controller.gd").new()
	world.add_child(other_farm)
	check(not other_farm.offers_trading(), "non-Garden seed NPC does not offer item trading")
	other_farm.talking = true
	other_farm._on_merchant_signal("item_trade")
	check(other_farm.requested_merchant_page == "", "non-Garden merchant signal cannot request item shop")
	other_farm.talking = false
	other_farm._show_panel(null, "trade")
	check(not other_farm.opened, "non-Garden trade panel is rejected")
	world.queue_free()
	await frames(3)
	print("GARDEN_TRADE_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
