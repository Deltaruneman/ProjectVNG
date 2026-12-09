extends Node3D
const CATALOG := preload("res://scripts/item_catalog.gd")
var checks := 0
var failures := 0
var stage: Stage
var player: Player
var weapons: Dictionary = {}
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func capture(label: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n163-" + label + ".png")
func buy(id: String) -> void:
	check(GameManager.spend_skill_point(id), "actual skill purchase " + id)
func equip(kind: String) -> void:
	check(GameManager.equip_item(str(weapons[kind])), "equip owned " + kind)
func load_stage(scene: String) -> void:
	if is_instance_valid(stage):
		stage.queue_free()
		await frames(4)
	GameManager.player_health = -1
	stage = (load(scene) as PackedScene).instantiate() as Stage
	for node in stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom: GameManager.flags[node.clear_flag] = true
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	for name in ["BasementStory", "GardenStory"]:
		var story := stage.get_node_or_null(name)
		if story != null: story.set_process(false)
	player = stage.player
	player.invincible = true
	await frames(12)
	for guide in get_tree().get_nodes_in_group("control_guide"):
		guide._close.pressed.emit()
	var arcana := stage.get_node("ArcanaRewards")
	arcana._toast.hide()
	arcana._toast_time = 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-N163-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n163-equipment-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_garden_first_arrival_seen", "story_garden_before_castle"]:
		GameManager.flags[flag] = true
	await load_stage("res://levels/level_1/basement_1.tscn")
	var legacy := str(GameManager.inventory.equipped.main)
	var legacy_image := (player.get_node("Direction/Blade/Sprite3D") as Sprite3D).texture
	for kind in ["sword", "axe", "spear", "dagger"]:
		weapons[kind] = GameManager.grant_item(kind)
		var base := CATALOG.item(kind)
		for tier in [1, 2]:
			var evolved := CATALOG.item(kind, tier)
			var texture := CATALOG.texture(kind, false, tier)
			check(evolved.bonus == int(base.bonus) + tier and evolved.tempo == base.tempo and evolved.reach == base.reach and evolved.width == base.width, kind + " evolution adds only the accepted damage bonus at tier" + str(tier))
			check(texture != null and texture.get_image().get_width() == 128 and texture.get_image().get_pixel(0, 0).a < 0.01, kind + " tier" + str(tier) + " generated referenced art imports128px/alpha")
		check(not base.has("evolution_tier") and not base.has("texture_path"), kind + " base catalog remains immutable")
	check(CATALOG.item("starter_blade", 2) == CATALOG.item("starter_blade") and CATALOG.texture("starter_blade", false, 2) == CATALOG.texture("starter_blade"), "Kiếm cũ catalog art/stats never evolve")
	for armor in ["armor_light", "armor", "armor_heavy"]:
		var image := CATALOG.texture(armor)
		check(image != null and image.get_image().get_width() == 128, armor + " generated armor art imports128px")
	GameManager.inventory.items[weapons.sword].enchants = {"sharpness": 2}
	await equip("sword")
	var original_damage := player.attack_damage
	var original_count: int = GameManager.inventory.items.size()
	GameManager.player_level = 10
	GameManager.skill_points = 100
	await buy("form_wind")
	await buy("active_wind_1")
	await buy("active_wind_2")
	check(GameManager.weapon_evolution_tier() == 0, "learning ordinary skills alone never evolves weapons")
	await buy("ultimate_wind_1")
	check(GameManager.weapon_evolution_tier() == 1 and GameManager.inventory.weapon_evolution_tier == 1 and player.attack_damage == original_damage + 1, "first ultimate immediately updates derived inventory tier and equipped damage")
	check(GameManager.inventory.items.size() == original_count and GameManager.inventory.items[weapons.sword].enchants.sharpness == 2, "evolution retains same items/UIDs/enchant with no duplicate grants")
	for kind in weapons:
		await equip(kind)
		var sprite := player.get_node("Direction/Blade/Sprite3D") as Sprite3D
		check(sprite.texture == CATALOG.texture(kind, false, 1) and is_equal_approx(sprite.texture.get_width() * sprite.pixel_size, 1.4), kind + " tier1 held weapon has new art at 125 percent world scale")
		check(GameManager.inventory.items[weapons[kind]].definition == kind and InventoryMenu._equipment_data(kind).evolution_tier == 1, kind + " retains canonicalID and resolves evolved inventory presentation")
		await capture(kind + "-tier1-held")
	var late := GameManager.grant_item("sword")
	GameManager.equip_item(late)
	check(GameManager.inventory.definition_for_slot("main").evolution_tier == 1, "weapon acquired after unlock inherits current character tier")
	await equip("sword")
	var light := GameManager.grant_item("armor_light")
	GameManager.equip_item(light)
	GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
	await buy("active_wind_3")
	await buy("active_wind_4")
	await buy("ultimate_wind_2")
	check(GameManager.weapon_evolution_tier() == 2 and player.attack_damage == original_damage + 2, "second ultimate applies final+2damage without stacking prior bonus")
	player.position = Vector3(65, 1, 44)
	stage.camera_rig.snap_to_target()
	await frames(12)
	for kind in weapons:
		await equip(kind)
		check((player.get_node("Direction/Blade/Sprite3D") as Sprite3D).texture == CATALOG.texture(kind, false, 2), kind + " final evolution refreshes actual held art")
		var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
		stage.add_child(dummy)
		dummy.position = player.position + Vector3(2, 0, 0)
		dummy.max_health = 10000
		dummy.health = 10000
		await frames(3)
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		for tick in 100:
			await frames()
			if dummy.health < 10000: break
		var dealt := 10000.0 - dummy.health
		check(dealt == player.attack_damage or dealt == player.attack_damage * 2, kind + " evolved normal attack lands native damage or native critical on real target")
		await capture(kind + "-tier2-swing")
		player.fsm.change_state(player.fsm.states.idle)
		dummy.queue_free()
		await frames(20)
		await capture(kind + "-tier2-held")
		if kind == "sword":
			for direction in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
				player.face_movement(direction)
				await capture("sword-final-facing-" + str(direction))
	GameManager.select_ultimate_skill("ultimate_wind_1")
	check(GameManager.weapon_evolution_tier() == 2, "selecting first ultimate does not downgrade two unlocked ultimates")
	GameManager.equip_item(legacy)
	check((player.get_node("Direction/Blade/Sprite3D") as Sprite3D).texture == legacy_image and not GameManager.inventory.definition_for_slot("main").has("evolution_tier"), "actual equipped Kiếm cũ keeps its original sprite at tier2")
	await equip("sword")
	GameManager.save_game()
	var disk := SaveSystem.load_data()
	check(disk.inventory.items[weapons.sword].definition == "sword" and not disk.inventory.has("weapon_evolution_tier"), "save stores original item identity, not derived evolution duplicates")
	GameManager.reset_skill_tree()
	check(GameManager.weapon_evolution_tier() == 0 and player.attack_damage == original_damage and GameManager.inventory.items[weapons.sword].enchants.sharpness == 2, "respec reverses tier/art/damage while retaining weapon/enchant")
	SaveSystem.save_data(disk)
	GameManager.reset()
	GameManager.load_game()
	GameManager._publish_skill_progress()
	check(GameManager.weapon_evolution_tier() == 2 and GameManager.inventory.definition_for_slot("main").evolution_tier == 2, "real save/load restores derived final evolution from unlocked ultimates")
	GameManager._restore_checkpoint_progress()
	check(GameManager.weapon_evolution_tier() == 1 and GameManager.inventory.definition_for_slot("main").evolution_tier == 1 and GameManager.inventory.id_for_slot("armor") == "armor_light", "native checkpoint rollback restores matching ultimate tier and armor inventory")
	await buy("active_wind_3")
	await buy("active_wind_4")
	await buy("ultimate_wind_2")
	await equip("spear")
	var thrown_uid: String = weapons.spear
	GameManager.flags["thrown_main_weapon"] = {"flight_version": 2, "uid": thrown_uid, "stage": stage.scene_file_path, "position": [player.position.x, player.position.y, player.position.z]}
	GameManager.inventory.equipped.main = ""
	GameManager.notify_inventory_changed()
	GameManager._restore_thrown_weapon(stage)
	await frames(3)
	var drop := get_tree().get_first_node_in_group("thrown_weapons")
	check(drop != null and drop.visual.texture == CATALOG.texture("spear", false, 2) and is_equal_approx(drop.visual.texture.get_width() * drop.visual.pixel_size, 1.4), "actual saved-floor-weapon restore uses evolved art at correct world scale")
	GameManager.reset_skill_tree()
	check(drop.visual.texture.get_image().get_data() == CATALOG.texture("spear").get_image().get_data() and drop.item_uid == thrown_uid, "respec updates the existing floor weapon instead of replacing its UID")
	check(drop.pickup() and GameManager.inventory.equipped.main == thrown_uid, "native floor pickup recovers exactly the same evolved-family weapon")
	await frames(3)
	GameManager.player_level = 10
	GameManager.skill_points = 100
	await buy("form_fire")
	for id in ["active_fire_1", "active_fire_2", "active_fire_3", "active_fire_4"]: await buy(id)
	await buy("ultimate_fire_2")
	check(GameManager.weapon_evolution_tier() == 1, "buying ultimate slot2 first still means exactly one learned ultimate")
	await buy("ultimate_fire_1")
	check(GameManager.weapon_evolution_tier() == 2, "two learned ultimates in a different element give tier2 to every weapon family")
	await load_stage("res://levels/level_1/garden.tscn")
	var farm := stage.get_node("Farm")
	player.position = farm.get_node("SeedMerchant").position + Vector3(0, 0, 1)
	player.stop_move()
	await frames(6)
	GameManager.gold = 1000
	for armor in ["armor_light", "armor", "armor_heavy"]:
		farm._show_panel(null, "trade")
		await frames(3)
		var button := farm.choices.get_node("Buy_" + armor) as Button
		check(not button.disabled and button.text.contains(str(CATALOG.item(armor).short_stats)), armor + " real merchant button shows its stats before purchase")
		if armor == "armor_heavy":
			farm.scroll.scroll_vertical = 10000
			await capture("armor-merchant")
		var before := GameManager.gold
		button.pressed.emit()
		check(GameManager.gold == before - int(GameManager.TRADE_PRICES[armor]), "native Garden button purchase atomically grants " + armor)
		farm._finish_interaction()
		await frames(3)
		var uid := ""
		for owned: String in GameManager.inventory.items:
			if GameManager.inventory.items[owned].definition == armor: uid = owned
		player.health = 2
		GameManager.equip_item(uid)
		var health_bonus: int = CATALOG.item(armor).health
		check(player.max_health == player._base_max_health + health_bonus and player.health == 2, armor + " contributes maxHP without healing on equip")
		var speed_bonus := 0.5 if armor == "armor_light" else 0.0
		check(is_equal_approx(player.movement_speed, player._base_movement_speed + speed_bonus), armor + " speed bonus is bounded and replaces previous armor")
		var cooldown := 0.25 if armor == "armor" else 0.0
		check(is_equal_approx(player._flat_skill_cooldown_reduction(), cooldown), armor + " cooldown bonus is bounded and replaces previous armor")
		GameManager.equip_item(uid)
		check(player.health == 2 and player.max_health == player._base_max_health + health_bonus, armor + " repeated equip does not heal or stack")
		check(InventoryMenu.open_menu("equipment"), "actual inventory opens for " + armor)
		InventoryMenu._select(uid)
		await capture(armor + "-inventory")
		InventoryMenu.close_menu()
		await frames(5)
	GameManager._publish_skill_progress()
	check(farm._equipment_data("sword").evolution_tier == 2 and farm._equipment_texture("sword") == CATALOG.texture("sword", false, 2), "Garden buy/sell resolves current evolved weapon name/art")
	GameManager.unequip_item("armor")
	check(player.max_health == player._base_max_health and is_equal_approx(player.movement_speed, player._base_movement_speed) and is_zero_approx(player._flat_skill_cooldown_reduction()), "unequipping armor removes all secondary bonuses once")
	GameManager.save_game()
	var saved := SaveSystem.load_data()
	var heavy_found := false
	for entry: Dictionary in saved.inventory.items.values():
		if entry.definition == "armor_heavy": heavy_found = true
	check(heavy_found, "new armor definition persists in real save payload")
	print("N163_EQUIPMENT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
