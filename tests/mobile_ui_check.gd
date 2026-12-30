extends "res://tests/basement_fixture_helpers.gd"
## Run on a disposable project copy with mobile detection enabled.
const GARDEN := "res://levels/level_1/garden.tscn"

func touch(point: Vector2, pressed: bool, index := 1) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)


func drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 1
	event.position = point
	root.push_input(event, true)


func run() -> void:
	if not OS.get_user_data_dir().contains("Fix17"):
		quit(3)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(844, 390)
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://ui17.json"
	manager.reset()
	manager.flags["story_garden_first_arrival_seen"] = true
	manager.flags["bsm1_room1"] = true
	manager.change_stage(GARDEN, "", false)
	stage = await loaded(GARDEN)
	await ticks(20)
	var player = stage.player
	var hud = player.get_node("Hud")
	var controls = hud.get_node("MobileLayer/MobileControls")
	if not controls.visible:
		check(false, "enable mobile profile")
		quit(2)
		return
	var buttons: Dictionary = controls._button_nodes
	check(not controls._joystick_zone.visible and not buttons.core_of_time.visible, "no idle stick or locked power")
	manager.weapon_form = "fire"
	for skill in ["active_fire_1", "active_fire_2", "ultimate_fire_1"]:
		if not manager.unlocked_skills.has(skill):
			manager.unlocked_skills.append(skill)
	manager.equip_active_skill("active_fire_1", 0)
	manager.equip_active_skill("active_fire_2", 1)
	manager.selected_ultimate_skill = "ultimate_fire_1"
	manager.flags["castle_summit_chronos_defeated"] = true
	await ticks(6)
	var centers: Dictionary = controls._button_centers
	var sizes: Dictionary = controls._button_sizes
	check(buttons.core_of_time.visible and not hud._core_badge.visible and centers.core_of_time.y < centers.attack.y, "equipped power above attack replaces E badge")
	check(centers.defend.distance_to(centers.dash) < sizes.dash * 1.3, "guard next to dash")
	for a in centers:
		for b in centers:
			if a != b and centers[a].distance_to(centers[b]) < (sizes[a] + sizes[b]) * 0.5:
				check(false, "overlap " + a + " " + b)
	var enemy = load("res://scenes/enemies/castle/bringer_of_death.tscn").instantiate()
	enemy.position = player.global_position + Vector3.RIGHT * 7.0
	stage.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.enraged = true
	await ticks(3)
	# Isolate the combat HUD after the intro, with the boss AI held still.
	enemy.get_node("BossPresentation").process_mode = Node.PROCESS_MODE_DISABLED
	enemy.set_meta("boss_intro_pending", false)
	var boss = enemy.get_node("BossHUD")
	var initial_hp: float = enemy.health
	await ticks(3)
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540), Vector2i(844, 390)]:
		root.size = dimensions
		await ticks(8)
		var health: Rect2 = hud.health_frame_bounds()
		var clear: bool = boss.bar.position.x > health.end.x or boss.bar.position.y > health.end.y + health.size.y * 2.0
		var centered: bool = absf(boss.bar.get_rect().get_center().x - root.get_visible_rect().size.x / 2.0) < 1.0
		print(dimensions, " HP ", health, " bar ", boss.bar.get_rect(), " visible ", boss.bar.visible)
		check(boss.bar.visible and clear and centered, "boss centered clear of HP " + str(dimensions))
		await capture("boss-" + str(dimensions.x))
	var point: Vector2 = controls.size * Vector2(0.18, 0.67)
	touch(point, true)
	drag(point + Vector2(25, -25))
	var alpha: float = buttons.attack.modulate.a
	touch(centers.attack, true, 2)
	await ticks(5)
	check(controls._joystick_zone.visible and controls.get_movement_vector().length() > 0.8 and buttons.attack.modulate.a > alpha, "floating stick and bright pressed attack")
	await capture("combat")
	touch(centers.attack, false, 2)
	touch(point, false)
	await ticks(45)
	check(not controls._joystick_zone.visible and controls.get_movement_vector() == Vector2.ZERO, "release clears movement")
	check(enemy.health == initial_hp and boss.bar.max_value == enemy.max_health, "boss HP matches source")
	enemy.queue_free()
	touch(centers.core_of_time, true)
	touch(centers.core_of_time, false)
	await ticks(5)
	check(player.time_core.active and player.time_core.cooldown > 0.0, "tap activates Core of Cronos")
	if player.time_core.active:
		player.time_core._release(false)
	await ticks(6)
	var book = hud.get_node("SkillTreeLayer/SkillTree")
	book.set_open(true)
	await ticks(90)
	var at: Vector2 = book._book_body.position
	var close_at: Vector2 = book._book_close.position
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	book._on_book_drag_input(press)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 180)
	root.push_input(motion, true)
	book._set_graph_zoom(1.3)
	await ticks(6)
	check(book._is_open and book._book_body.position == at and close_at == book._book_close.position and not book._page_content.get_node("BookDragHandle").visible and is_equal_approx(book._graph_zoom, 1.3), "book and close fixed while graph zooms")
	await capture("book")
	root.size = Vector2i(540, 960)
	await ticks(8)
	await capture("portrait-book")
	check(book._book_close.is_visible_in_tree() and root.get_visible_rect().encloses(book._book_close.get_global_rect()), "portrait close in bounds")
	root.size = Vector2i(844, 390)
	await ticks(8)
	book.set_open(false)
	await ticks(80)
	var inventory = root.get_node("InventoryMenu")
	inventory.open_menu()
	await ticks(8)
	await capture("inventory")
	check(inventory.is_open, "inventory opened")
	await inventory.close_menu()
	await ticks(10)
	var pause = root.get_node("PauseMenu")
	check(pause.open_menu(), "pause opened")
	pause._show_help()
	await ticks(20)
	await capture("help")
	await pause.close_menu()
	await ticks(12)
	var farm = stage.get_node("ItemMerchant")
	player.global_position = farm.get_node("SeedMerchant").global_position + Vector3.BACK
	manager.gold = 200
	await ticks(10)
	farm._talk()
	await ticks(10)
	check(farm.opened and farm.choices.get_theme_constant("v_separation") > 10, "shop has wider gaps")
	var card := farm.choices.get_child(0) as Button
	var center: Vector2 = card.get_global_transform_with_canvas() * (card.size * 0.5)
	await capture("shop")
	touch(center, true)
	drag(center - Vector2(0, 75))
	touch(center - Vector2(0, 75), false)
	await ticks(5)
	check(farm.scroll.scroll_vertical > 0 and not farm.sell_modal.visible and manager.gold == 200, "swipe over card scrolls without buying")
	farm.scroll.scroll_vertical = 0
	await ticks(3)
	touch(center, true)
	touch(center, false)
	await ticks(3)
	check(farm.sell_modal.visible and manager.gold == 200, "tap opens confirmation")
	print("UI17 checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
