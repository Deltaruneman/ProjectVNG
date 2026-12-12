extends Node3D

const INVENTORY := preload("res://scripts/inventory_state.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int = 4) -> void:
	for i in count:
		await get_tree().process_frame
		await get_tree().physics_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-Removal-"):
		get_tree().quit(2)
		return
	_run.call_deferred()

func _run() -> void:
	SaveSystem.save_path = "user://removal-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	var legacy := {"items": {
		"item_7": {"definition": "spear_fire", "count": 1, "enchants": {"sharpness": 3, "critical": 3, "vampirism": 3, "haste": 3, "reach": 3, "impact": 3, "resonance": 3, "affliction": 3}, "inactive_enchants": {"haste": 2}},
		"item_8": {"definition": "healing_potion", "count": 5},
		"item_9": {"definition": "armor", "count": 1}},
		"equipped": {"main": "item_7", "consumable": "item_8", "armor": "item_9"},
		"enchant_spent": 12, "offers": [{"id": "reach", "rank": 4, "cost": 80}], "offer_weapon": "item_7", "offer_epoch": 23}
	var payload := {"economy_version": 2, "inventory": legacy, "skill_points": 7, "gold": 137,
		"flags": {"story_garden_first_arrival_seen": true, "story_possession": true},
		"checkpoint_progress": {"inventory": legacy.duplicate(true), "skill_points": 5, "gold": 101}, "sentinel": {"keep": 42}}
	SaveSystem.save_data(payload)
	GameManager.load_game()
	check(GameManager.inventory.equipped.main == "item_7" and GameManager.inventory.id_for_slot("main") == "spear", "old weapon UID/equipment and canonical type survive")
	check(GameManager.inventory.items.item_8.count == 5 and GameManager.inventory.equipped.consumable == "item_8", "old potion stack and quick slot survive")
	check(GameManager.gold == 137 and GameManager.skill_points == 7, "current economy Gold and SP unchanged")
	var clean := GameManager.inventory.serialize()
	check(not clean.has("offers") and not clean.has("enchant_spent") and not clean.items.item_7.has("enchants") and not clean.items.item_7.has("inactive_enchants"), "old ranks and purchase quotes discarded")
	check(not GameManager._checkpoint_progress.inventory.items.item_7.has("enchants") and not GameManager._checkpoint_progress.inventory.has("offers"), "old checkpoint also discards removed feature")
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.inventory.serialize() == clean and SaveSystem.load_data().sentinel.keep == 42, "repeat save/load stable and unrelated progress retained")
	check(not GameManager.has_method("enchant_weapon") and not GameManager.has_method("prepare_enchants"), "removed purchase API absent")
	var stage: Stage = load("res://levels/level_1/garden.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(20)
	var player: Player = stage.player
	player.invincible = true
	check(not stage.has_node("EnchantTable") and stage.has_node("BrewingTable/Interaction"), "Garden loads without enchant station and retains brewing interaction")
	player.global_position = Vector3(25.5, 1.2, 17)
	await frames(20)
	player.set_physics_process(false)
	var before_crossing := player.global_position
	player.move_and_collide(Vector3(3.0, 0.0, 0.0))
	check(player.global_position.x - before_crossing.x > 2.9, "actual Player crosses former table footprint without a blocker")
	var old_weapon: String = GameManager.inventory.equipped.main
	var old_damage := player.attack_damage
	var old_cooldown := player._flat_skill_cooldown_reduction()
	GameManager.equip_item(GameManager.grant_item("spear"))
	check(player.attack_damage == old_damage and is_equal_approx(player._flat_skill_cooldown_reduction(), old_cooldown), "legacy max-rank weapon has same damage/cooldown as fresh weapon")
	GameManager.equip_item(old_weapon)
	GameManager.weapon_form = "fire"
	check(player.scaled_skill_damage(10) == 12 and player.elemental_status_duration_bonus() == 0.0, "fixed weapon resonance retained without enchant damage/status bonus")
	check(is_equal_approx(player._flat_skill_cooldown_reduction(), 0.25) and player.max_health == player._base_max_health + 2, "armor HP/cooldown bonuses retained")
	var target: EnemyCharacter = load("res://scenes/enemies/crab/crab.tscn").instantiate()
	stage.add_child(target)
	target.global_position = player.global_position + Vector3(2, 0, 0)
	target.set_physics_process(false)
	target.set_process(false)
	target.health = 100
	player.health = 1
	var unexpected_effect := false
	seed(12345)
	for i in 30:
		player._weapon_hit_effect(target.get_node("Direction/HurtArea3D"), "main")
		unexpected_effect = unexpected_effect or player.health != 1 or target.is_skill_frozen() or player.roll_weapon_damage(2) != 2
	check(not unexpected_effect, "old ranks cannot heal/stagger/crit on actual weapon contacts")
	target.queue_free()
	check(not InventoryMenu.open_menu("enchant") and not get_tree().paused, "removed inventory route rejects without taking pause")
	check(InventoryMenu.open_menu(), "ordinary bag opens")
	InventoryMenu._select(old_weapon)
	await frames()
	check(InventoryMenu._title.text == "TÚI ĐỒ" and InventoryMenu._detail_actions.get_child_count() > 0, "old weapon has ordinary equipment actions")
	await InventoryMenu.close_menu()
	await frames()
	var cheat := InventoryMenu._cheat_menu
	cheat._open_menu()
	await frames()
	var removed_action := false
	for button in cheat._actions.get_children():
		if button is Button and button.text.to_lower().contains("enchant"):
			removed_action = true
	check(cheat.is_open and not removed_action, "cheat opens with no enchant entry")
	await cheat.close_menu()
	await frames()
	var farm: Node = stage.get_node("Farm")
	stage.get_node("BrewingTable/Interaction").interacted.emit()
	await frames()
	check(farm.opened and farm.menu_page == "brew", "remaining station opens actual brewing recipes")
	farm._close()
	await frames()
	check(not player.is_talking and not get_tree().paused, "brewing close releases gameplay")
	GameManager._restore_checkpoint_progress()
	check(GameManager.gold == 101 and GameManager.skill_points == 5 and not GameManager.inventory.items.item_7.has("enchants"), "death rollback retains old checkpoint economy without removed ranks")
	stage.queue_free()
	await frames()
	var menu: Control = load("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await frames()
	var achievement_button := false
	for button in menu.find_children("*", "Button", true, false):
		if button.text == "Thành tựu":
			achievement_button = true
	check(not achievement_button and not menu.has_method("_show_achievements"), "main menu has no achievements entry or screen")
	check(not menu.continue_button.disabled and menu.new_button.visible and menu.settings_button.visible, "Continue/New Game/settings remain available")
	menu.settings_button.pressed.emit()
	await frames()
	check(PauseMenu.is_open and PauseMenu._page == "settings", "title settings still opens")
	PauseMenu._cancel_settings()
	for i in 60:
		await frames(1)
		if not PauseMenu.is_open and not get_tree().paused:
			break
	check(not PauseMenu.is_open and not get_tree().paused, "settings returns to title")
	menu.new_button.pressed.emit()
	await frames()
	check(menu.confirmation_panel.visible and menu.confirmation_start.is_visible_in_tree() and menu.confirmation_back.is_visible_in_tree(), "New Game still confirms before overwriting progress")
	for viewport_size in [Vector2i(960, 540), Vector2i(440, 720), Vector2i(720, 440)]:
		get_window().size = viewport_size
		await frames(8)
		var bounds := get_viewport().get_visible_rect()
		check(bounds.encloses(menu.confirmation_panel.get_global_rect()) and menu.confirmation_panel.get_global_rect().encloses(menu.confirmation_start.get_global_rect()) and menu.confirmation_panel.get_global_rect().encloses(menu.confirmation_back.get_global_rect()), "confirmation/actions fit " + str(viewport_size))
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://confirmation-" + str(viewport_size.x) + "x" + str(viewport_size.y) + ".png")
	menu.confirmation_back.pressed.emit()
	await frames()
	menu._ask_quit()
	await frames()
	check(menu.confirmation_panel.visible and menu.confirmation_panel.get_meta("action") == "quit" and menu.confirmation_start.text == "Thoát", "quit confirmation retained")
	menu.confirmation_back.pressed.emit()
	await frames()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://main-menu.png")
	var old_economy := payload.duplicate(true)
	old_economy.erase("economy_version")
	old_economy.flags.farm_seed_spent = 4
	SaveSystem.save_data(old_economy)
	GameManager.load_game()
	check(GameManager.skill_points == 23 and GameManager._checkpoint_progress.skill_points == 21, "existing pre-v2 commerce SP refund still runs")
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.skill_points == 23, "legacy SP refund remains one-time")
	print("FEATURE_REMOVAL_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
