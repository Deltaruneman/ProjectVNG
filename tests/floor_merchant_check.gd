extends Node3D
const CATALOG := preload("res://scripts/item_catalog.gd")
var checks := 0
var failures := 0
var stage: Stage
var player: Player
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func action(name: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = name
		event.pressed = pressed
		get_viewport().push_input(event, true)
		await frames(2)
func capture(label: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n164-" + label + ".png")
func item_uid(definition: String) -> String:
	for uid: String in GameManager.inventory.items:
		if GameManager.inventory.items[uid].definition == definition: return uid
	return ""
func load_floor(index: int) -> void:
	GameManager.set_process(false)
	if is_instance_valid(stage):
		stage.queue_free()
		await frames(4)
	GameManager.reset()
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b1_clear", "story_b2_arrival", "story_b3_arrival"]:
		GameManager.flags[flag] = true
	GameManager.flags["garden_farm_v1"] = {"seeds": {"pineapple": 2}, "produce": {"spinach": 3}, "plots": {}}
	stage = (load("res://levels/level_1/basement_%d.tscn" % index) as PackedScene).instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	player = stage.player
	player.invincible = true
	await frames(14)
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
func floor_near(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2, point + Vector3.DOWN * 2, 1)
	var hit := stage.get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y > 0.7 and absf(hit.position.y - point.y) < 0.4
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-N164-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n164-floor-merchants-fixture.json"
	for index in [1, 2, 3]:
		await load_floor(index)
		if index == 1:
			check(not stage.has_node("FloorMerchant"), "B1 has no floor merchant after user removal")
			continue
		var merchant := stage.get_node("FloorMerchant")
		var npc := merchant.get_node("SeedMerchant") as Node3D
		check(stage.find_children("FloorMerchant", "Node3D", true, false).size() == 1 and merchant.offers_trading() and not merchant.offers_brewing(), "B%d has one trade-only production merchant" % index)
		check(merchant.merchant_title == ("Thương nhân Garden" if index == 3 else "Thương nhân B%d" % index) and merchant.find_children("*", "StaticBody3D", true, false).is_empty(), "B%d merchant is identified and introduces no solid route obstacle" % index)
		check(floor_near(npc.global_position), "B%d merchant stands on real floor at authored entry position" % index)
		player.global_position = npc.global_position + Vector3(-1, 0, 0)
		stage.camera_rig.snap_to_target()
		await frames(10)
		var from := player.global_position
		Input.action_press("right")
		await frames(16)
		Input.action_release("right")
		check(player.global_position.distance_to(from) > 0.35 and player.is_on_floor(), "B%d actual Player walks across the merchant area without getting blocked" % index)
		player.global_position = npc.global_position + Vector3(-1, 0, 0)
		player.stop_move()
		await frames(8)
		check(merchant._shop_is_safe() and merchant.hint.text.contains("thương nhân"), "B%d quiet entry exposes native interact hint" % index)
		await capture("b%d-npc" % index)
		GameManager.gold = 500
		GameManager.set_process(true)
		await frames(6)
		await action("interact")
		check(merchant.opened and merchant.menu_page == "trade" and merchant.trade_mode == "buy" and player.is_talking and Dialogic.current_timeline == null, "B%d actual F action opens Buy/Sell directly" % index)
		var elapsed := float(GameManager.cycle_state().elapsed)
		await frames(8)
		check(is_equal_approx(float(GameManager.cycle_state().elapsed), elapsed), "B%d day/night clock freezes during shopping" % index)
		check(merchant.choices.has_node("Buy_armor_light") and merchant.choices.has_node("Buy_armor") and merchant.choices.has_node("Buy_armor_heavy") and merchant.choices.has_node("Buy_sword"), "B%d real shop lists all new armor and main weapons" % index)
		(merchant.choices.get_node("Buy_armor_light") as Button).pressed.emit()
		check(merchant.sell_no.has_focus() and GameManager.gold == 500, "buy awaits confirmation with No focused")
		merchant._accept_trade()
		var armor := item_uid("armor_light")
		check(armor != "" and GameManager.gold == 440 and CATALOG.texture("armor_light") != null, "B%d native buy button grants generated armor and charges60Gold" % index)
		GameManager.equip_item(armor)
		check(player.max_health == player._base_max_health + 1 and is_equal_approx(player.movement_speed, player._base_movement_speed + 0.5), "B%d new armor is immediately usable with accepted stats" % index)
		(merchant.choices.get_node("Buy_healing_potion") as Button).pressed.emit()
		merchant._accept_trade()
		(merchant.choices.get_node("Buy_healing_potion") as Button).pressed.emit()
		merchant._accept_trade()
		var healing := item_uid("healing_potion")
		check(healing != "" and GameManager.inventory.items[healing].count == 2 and GameManager.gold == 360, "B%d potion purchase preserves native stack and prices" % index)
		var disk := SaveSystem.load_data()
		check(disk.gold == 360 and disk.inventory.items[armor].definition == "armor_light", "B%d purchase is persisted atomically in real save" % index)
		(merchant.trade_tabs.get_node("SellTab") as Button).pressed.emit()
		await frames(2)
		check(not merchant.choices.has_node("Sell_" + armor) and not merchant.choices.has_node("Sell_" + str(GameManager.inventory.equipped.main)), "B%d equipped armor and Kiếm cũ stay protected from sale" % index)
		merchant._trade_item("buy", "armor_heavy")
		check(GameManager.gold == 360, "B%d stale Buy callback cannot transact on Sell tab" % index)
		(merchant.choices.get_node("Sell_" + healing) as Button).pressed.emit()
		merchant._accept_trade()
		check(GameManager.gold == 370 and GameManager.inventory.items[healing].count == 1, "B%d native Sell callback sells exactly one potion at existing10Gold" % index)
		await action("ui_cancel")
		await frames(5)
		check(not merchant.opened and not player.is_talking and not PauseMenu.is_open, "B%d Escape closes once without reopening dialogue or pause menu" % index)
		await frames(6)
		check(float(GameManager.cycle_state().elapsed) > elapsed, "B%d clock resumes after shop closes" % index)
		merchant._trade_item("buy", "armor_heavy")
		check(GameManager.gold == 370, "B%d closed shop callback cannot spend Gold" % index)
		GameManager.set_process(false)
		GameManager.load_game()
		GameManager._publish_skill_progress()
		check(GameManager.gold == 370 and GameManager.inventory.items[armor].definition == "armor_light", "B%d saved purchase/sale roundtrip keeps same armor UID and Gold" % index)
		check(GameManager.flags.garden_farm_v1.seeds.pineapple == 2 and GameManager.flags.garden_farm_v1.produce.spinach == 3, "B%d trading never mutates Garden crop stock" % index)
		var room := stage.get_node("B%d/" % index + ("BossRoom" if index == 3 else "Room1")) as BasementRoom
		var locked := room._locked_in
		var cleared := room.is_cleared
		room._locked_in = true
		room.is_cleared = false
		merchant._talk()
		check(not merchant.opened and not player.is_talking, "B%d merchant refuses an active encounter" % index)
		room._locked_in = locked
		room.is_cleared = cleared
		merchant._talk()
		await frames(2)
		check(merchant.opened, "B%d safe merchant can reopen" % index)
		room._locked_in = true
		room.is_cleared = false
		await frames(2)
		check(not merchant.opened and not player.is_talking, "B%d encounter activation automatically closes open shop" % index)
		room._locked_in = locked
		room.is_cleared = cleared
		player.start_talk()
		merchant._talk()
		check(not merchant.opened and player.is_talking, "B%d merchant cannot steal another interaction" % index)
		player.finish_talk()
		var enemy := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
		stage.add_child(enemy)
		enemy.global_position = npc.global_position + Vector3.RIGHT
		await frames(10)
		check(enemy.found_player == player, "B%d real nearby enemy acquires player for combat guard" % index)
		merchant._talk()
		check(not merchant.opened and not player.is_talking, "B%d engaged non-room enemy blocks shopping" % index)
		enemy.queue_free()
		await frames(3)
		merchant._talk()
		var health := player.health
		var gold := GameManager.gold
		player.health = 0
		merchant._trade_item("buy", "armor_heavy")
		check(not merchant.opened and not player.is_talking and GameManager.gold == gold, "B%d death blocks transactions and closes shop" % index)
		player.health = health
		merchant._talk()
		get_tree().paused = true
		await frames(2)
		check(not merchant.opened and not player.is_talking and get_tree().paused, "B%d external pause closes shop without releasing pause ownership" % index)
		get_tree().paused = false
		player.global_position = npc.global_position + Vector3.UP * 5
		merchant._talk()
		check(not merchant.opened, "B%d NPC cannot be used from another elevation" % index)
		player.global_position = npc.global_position + Vector3(-1, 0, 0)
		merchant._talk()
		player.global_position += Vector3(5, 0, 0)
		await frames(2)
		check(not merchant.opened and not player.is_talking, "B%d leaving range closes and releases player" % index)
		player.global_position = npc.global_position + Vector3(-1, 0, 0)
		merchant._talk()
		GameManager._changing = true
		await frames(2)
		check(not merchant.opened and not player.is_talking, "B%d loading guard closes shop" % index)
		GameManager._changing = false
		merchant._show_panel(null, "brew")
		check(not merchant.opened and not GameManager.flags.has("farm_seed_spent"), "B%d merchant cannot open farming/brewing services" % index)
		GameManager.player_level = 10
		GameManager.skill_points = 100
		for skill in ["form_wind", "active_wind_1", "active_wind_2", "ultimate_wind_1", "active_wind_3", "active_wind_4", "ultimate_wind_2"]:
			check(GameManager.spend_skill_point(skill), "B%d progression purchases " % index + skill)
		merchant._talk()
		check((merchant.choices.get_node("Buy_sword") as Button).text.contains(str(CATALOG.item("sword", 2).name)) and (merchant.choices.get_node("Buy_sword").find_child("ItemArtwork", true, false) as TextureRect).texture == CATALOG.texture("sword", false, 2), "B%d shop displays ultimate-derived evolved weapon name and art" % index)
		(merchant.choices.get_node("Buy_sword") as Button).pressed.emit()
		var sword := item_uid("sword")
		GameManager.equip_item(sword)
		check(GameManager.inventory.definition_for_slot("main").evolution_tier == 2 and (player.get_node("Direction/Blade/Sprite3D") as Sprite3D).texture == CATALOG.texture("sword", false, 2), "B%d new merchant weapon equips as evolved form in actual gameplay" % index)
		merchant.scroll.scroll_vertical = 10000
		await capture("b%d-shop" % index)
		var original_size: Vector2i = get_viewport().size
		for size in [Vector2i(844, 390), Vector2i(540, 960)]:
			get_viewport().size = size
			await frames(5)
			var panel_rect: Rect2 = merchant.panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, merchant.panel.size)
			check(get_viewport().get_visible_rect().encloses(panel_rect), "B%d native shop fits viewport " % index + str(size))
			await capture("b%d-shop-%dx%d" % [index, size.x, size.y])
		get_viewport().size = original_size
		merchant._back()
		await frames(3)
	print("N164_FLOOR_MERCHANT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
