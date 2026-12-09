extends Node3D
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(n: int = 5) -> void:
	for i in n:
		await get_tree().process_frame
		await get_tree().physics_frame
func _ready() -> void:
	run.call_deferred()
func dialogue() -> bool:
	await frames(40)
	for i in 200:
		if Dialogic.current_state == 3:
			await frames(30)
			return true
		if Dialogic.current_state == 1: Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state == 0: Dialogic.handle_next_event()
		await frames(1)
	return false
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://" + label + ".png")
func run() -> void:
	SaveSystem.save_path = "user://garden-menus-qa.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_garden_first_arrival_seen"] = true
	var stage := load("res://levels/level_1/garden.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(15)
	var farm = stage.get_node("Farm")
	var player = stage.player
	player.invincible = true
	player.global_position = farm.get_node("SeedMerchant").global_position + Vector3(0,0,1)
	GameManager.gold = 20
	farm._talk()
	check(await dialogue(), "NPC reaches dialogue choices")
	check(Dialogic.Choices.get_choice_button(2).text == "Mua hạt giống" and Dialogic.Choices.get_choice_button(3).text == "Điều chế Thuốc", "NPC seed and brew choices restored")
	Dialogic.Choices.select_choice(2)
	await frames(40)
	check(farm.opened and farm.menu_page == "shop" and farm.shop_detail.visible and farm.shop_wallet.visible and farm.choices.get_child_count() == 4, "dialogue opens new seed cards and shop detail")
	farm.choices.get_node("Seed_broccoli").pressed.emit()
	await frames()
	check(GameManager.gold == 10 and int(farm.data.seeds.broccoli) == 1 and farm.shop_item_count.text.contains("1 hạt"), "seed buy charges ten Gold and refreshes detail")
	farm.choices.get_node("Seed_cucumber").pressed.emit()
	await frames()
	farm._choose(1)
	check(GameManager.gold == 0 and int(farm.data.seeds.cucumber) == 1 and farm.choices.get_node("Seed_cucumber").disabled, "seed insufficient-Gold and stale callback protection")
	var saved: Dictionary = SaveSystem.load_data()
	check(saved.gold == 0, "seed transaction saves Gold")
	for resolution in [Vector2i(1280,720), Vector2i(720,1280)]:
		get_window().size = resolution
		get_viewport().size = resolution
		await frames(15)
		check(farm.choices.columns == (2 if resolution.y > resolution.x else 3), "seed responsive columns " + str(resolution))
		await capture("seeds-%dx%d" % [resolution.x,resolution.y])
	farm._back()
	check(await dialogue(), "seed back returns to dialogue")
	Dialogic.Choices.select_choice(3)
	await frames(40)
	check(farm.menu_page == "brew" and farm.choices.get_child_count() == 5 and farm.shop_detail.visible, "dialogue opens five recipe cards")
	check(farm.choices.get_node("healing_potion").disabled, "recipe disabled without produce")
	farm.data.produce.cucumber = 1
	farm.data.produce.pineapple = 2
	farm._refresh_menu()
	await frames()
	var before: int = farm._inventory_count("healing_potion")
	farm.choices.get_node("healing_potion").pressed.emit()
	await frames()
	check(farm._inventory_count("healing_potion") == before + 1 and farm._produce_count("cucumber") == 0 and farm._produce_count("pineapple") == 1, "recipe grants one potion and consumes exact produce")
	farm._brew("healing_potion")
	check(farm._inventory_count("healing_potion") == before + 1, "repeat recipe callback cannot overspend produce")
	GameManager.inventory.grant("moon_herb")
	farm._refresh_menu()
	farm.choices.get_node("moon_brew").pressed.emit()
	await frames()
	check(farm._inventory_count("healing_potion") == before + 3 and farm._inventory_count("moon_herb") == 0 and farm._produce_count("pineapple") == 0, "moon recipe grants two and consumes herb plus pineapple")
	farm.data.produce = {"cucumber":2,"pineapple":2,"broccoli":2,"spinach":2}
	farm._refresh_menu()
	for resolution in [Vector2i(1280,720), Vector2i(720,1280)]:
		get_window().size = resolution
		get_viewport().size = resolution
		await frames(15)
		check(farm.choices.columns == (2 if resolution.y > resolution.x else 3), "brew responsive columns " + str(resolution))
		await capture("brew-%dx%d" % [resolution.x,resolution.y])
	farm._close()
	check(not player.is_talking and not farm.opened, "close releases player control")
	stage.get_node("BrewingTable")._interact()
	await frames()
	check(farm.opened and farm.menu_page == "brew", "Garden table opens new brewing view")
	farm._close()
	GameManager.gold = 100
	farm._start_interaction()
	farm._show_panel(null,"trade")
	farm.choices.get_node("Buy_healing_potion").pressed.emit()
	await frames()
	check(GameManager.gold == 60 and farm.trade_tabs.visible, "existing item trade still charges forty Gold")
	farm._close()
	print("GARDEN_MENUS_RESULT ",checks-failures,"/",checks)
	get_tree().quit(1 if failures else 0)


