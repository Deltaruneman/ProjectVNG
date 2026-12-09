extends Node

var checks := 0
var failures := 0
var contacts: Array[float] = []

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaN116-review":
		push_error("Disposable ArcanaN116-review project required.")
		get_tree().quit(2)
		return
	SaveSystem.save_path = "user://n117-fixture.json"
	GameManager.reset()
	GameManager.skill_points = GameManager.PROGRESSION.INITIAL_SKILL_POINTS
	check(GameManager.skill_points == 3 and GameManager.gold == 50, "fresh budget: 3 SP / 50 Gold")
	check(GameManager.exp_to_next_level() == 120, "first EXP threshold 120")
	check(GameManager.award_experience(10, "test-pickup"), "reward accepted")
	check(GameManager.experience == 10 and GameManager.gold == 50, "pickup grants EXP without Gold")
	check(not GameManager.award_experience(10, "test-pickup") and GameManager.gold == 50, "duplicate source cannot mint Gold")
	GameManager.award_experience(300)
	check(GameManager.player_level == 3 and GameManager.experience == 10 and GameManager.skill_points == 9, "multi-level overflow awards 3 SP per level")
	GameManager.reset()
	GameManager.skill_points = 3
	check(GameManager.spend_skill_point("form_wind"), "form purchase")
	check(not GameManager.can_purchase_skill("active_wind_2"), "cannot skip first active")
	check(GameManager.spend_skill_point("active_wind_1") and not GameManager.can_purchase_skill("active_wind_2"), "level one opens only first active")
	check(not GameManager.can_purchase_skill("active_wind_3"), "third active waits for character level and funds")
	GameManager.award_experience(120)
	check(not GameManager.can_purchase_skill("active_wind_2") and GameManager.total_skill_points() == 6, "level two still locks second active despite earned SP")
	GameManager.award_experience(180)
	check(GameManager.spend_skill_point("active_wind_2"), "level three opens second active")
	GameManager.player_level = 5
	check(GameManager.spend_skill_point("active_wind_3"), "level five opens third active")
	GameManager.skill_points = 20
	check(not GameManager.can_purchase_skill("ultimate_wind_2"), "second ultimate requires active four")
	GameManager.player_level = 8
	check(GameManager.spend_skill_point("active_wind_4") and not GameManager.can_purchase_skill("ultimate_wind_2"), "level eight fourth active cannot bypass ultimate level ten")
	GameManager.player_level = 10
	check(GameManager.can_purchase_skill("ultimate_wind_2"), "level ten and prerequisite open ultimate")
	GameManager.skill_spending["char_attack"] = 6
	GameManager.skill_allocations["char_attack"] = 3
	var refund := GameManager.total_skill_points()
	GameManager.reset_skill_tree()
	check(GameManager.skill_points == refund and GameManager.unlocked_skills.is_empty(), "respec refunds exact legacy spending")
	var legacy := {"skill_points": 2, "weapon_form": "fire", "unlocked_skills": ["active_fire_4"], "skill_allocations": {"active_fire_4": 1}, "skill_spending": {"active_fire_4": 5}, "inventory": {"enchant_spent": 3}, "flags": {"farm_seed_spent": 4, "garden_farm_v1": {"seeds": {"broccoli": 2}}}, "checkpoint_progress": {"skill_points": 1, "inventory": {"enchant_spent": 2}}}
	SaveSystem.save_data(legacy)
	GameManager.load_game()
	check(GameManager.skill_points == 9 and GameManager.gold == 50, "old commerce SP refunded on load")
	check(GameManager.unlocked_skills.has("active_fire_4") and GameManager.skill_spending.active_fire_4 == 5, "legacy skills and refund ledger preserved")
	check(GameManager._checkpoint_progress.skill_points == 7 and GameManager._checkpoint_progress.gold == 50, "checkpoint commerce refund migrated")
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.skill_points == 9 and GameManager.inventory.enchant_spent == 0, "save roundtrip does not repeat refund")
	GameManager.reset()
	GameManager.skill_points = 7
	check(not GameManager.buy_trade_item("invalid") and not GameManager.buy_trade_item("sword"), "invalid and unaffordable trade rejected")
	check(GameManager.buy_trade_item("healing_potion") and GameManager.gold == 10 and GameManager.skill_points == 7, "purchase spends Gold only")
	var potion := GameManager.inventory.grant("healing_potion")
	check(GameManager.sell_trade_item(potion) and GameManager.inventory.items[potion].count == 1 and GameManager.gold == 20, "sell one item from stack at quarter price")
	check(GameManager.sell_trade_item(potion) and not GameManager.inventory.items.has(potion), "last sold item removed")
	check(not GameManager.sell_trade_item(potion), "stale sale cannot pay twice")
	var starter := str(GameManager.inventory.equipped.main)
	check(not GameManager.sell_trade_item(starter), "equipped starter protected")
	GameManager.gold = 200
	GameManager.buy_trade_item("sword")
	var sword := ""
	for uid: String in GameManager.inventory.items:
		if GameManager.inventory.items[uid].definition == "sword":
			sword = uid
	GameManager.inventory.equip(sword)
	check(not GameManager.sell_trade_item(sword), "equipped purchased weapon protected")
	var offers := GameManager.prepare_enchants(sword)
	check(not offers.is_empty() and offers[0].cost == 20, "first enchant costs 20 Gold")
	var epoch := GameManager.inventory.offer_epoch
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.inventory.offers == offers and GameManager.inventory.offer_epoch == epoch, "enchant quotes survive reload at Gold prices")
	check(not GameManager.enchant_weapon(sword, 0, epoch - 1) and GameManager.gold == 120, "stale enchant rejected without payment")
	check(GameManager.enchant_weapon(sword, 0, epoch) and GameManager.gold == 100 and GameManager.skill_points == 7, "enchant spends Gold only")
	GameManager.flags["garden_farm_v1"] = {"seeds": {"broccoli": 2}, "produce": {}, "plots": {}}
	GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
	GameManager.buy_trade_item("healing_potion")
	GameManager.flags.garden_farm_v1.seeds.broccoli = 9
	GameManager._restore_checkpoint_progress()
	check(GameManager.gold == 100 and GameManager.flags.garden_farm_v1.seeds.broccoli == 2, "checkpoint restores Gold and farm atomically")
	var has_potion := false
	for item: Dictionary in GameManager.inventory.items.values():
		has_potion = has_potion or item.definition == "healing_potion"
	check(not has_potion, "checkpoint cannot retain post-checkpoint purchased goods")
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.gold == 100 and GameManager.skill_points == 7, "new economy persists")
	GameManager.reset()
	GameManager._booted = true
	for flag in ["story_possession", "story_dark_fairy_intro", "story_b1_executioner_intro", "story_basement_practice"]:
		GameManager.flags[flag] = true
	var stage := load("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	await get_tree().process_frame
	var player := stage.player
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	var dummy: EnemyCharacter = stage.find_child("TrainingDummy", true, false)
	dummy.set_physics_process(false)
	dummy.fsm.set_physics_process(false)
	var area := dummy.find_child("HurtArea3D", true, false) as HurtArea3D
	area.hurt.connect(func(_direction: Vector3, damage: float) -> void: contacts.append(damage))
	GameManager.weapon_form = "wind"
	GameManager.unlocked_skills.assign(["active_wind_1", "active_wind_2"])
	player.stamina = 30.0
	player._on_skill_hit(area, "wind")
	var mark := dummy.get_node("ArcanaComboMark") as Timer
	check(not mark.is_stopped() and dummy.get_node("ComboMarkLabel").visible, "actual projectile callback marks target visibly")
	var hit := player.get_node("Direction/HitArea3D") as HitArea3D
	var base: float = hit.damage_modifier.call(hit.damage) if hit.damage_modifier.is_valid() else hit.damage
	hit.hit(area)
	check(is_equal_approx(contacts[-1], base + ceili(base * 0.5)), "melee delivers combo bonus in one damage event")
	check(mark.is_stopped() and not dummy.get_node("ComboMarkLabel").visible and player.stamina == 46.0, "wind consumes mark and restores 16 stamina")
	hit.hit(area)
	check(is_equal_approx(contacts[-1], base) and player.stamina == 46.0, "same mark cannot explode twice")
	player._prime_combo(dummy, "fire")
	check(mark.is_stopped(), "other element cannot prime current build")
	player.cast_active_skill("active_wind_2")
	player._on_attack_hit(area)
	check(not mark.is_stopped() and player.get_node("ComboAttunement").is_stopped(), "support cast primes next melee once")
	mark.start(0.05)
	get_tree().paused = true
	await get_tree().create_timer(0.1).timeout
	check(not mark.is_stopped(), "pause preserves combo window")
	get_tree().paused = false
	await get_tree().create_timer(0.1).timeout
	check(mark.is_stopped() and not dummy.get_node("ComboMarkLabel").visible, "expired mark hides and cannot detonate")
	for form: String in ["ice", "fire", "lightning"]:
		GameManager.weapon_form = form
		GameManager.unlocked_skills.assign(["active_%s_1" % form])
		player.get_node("ComboRewardLock").stop()
		player.stamina = 20.0
		player._active_skill_cooldowns = {"active_lightning_2": 4.0}
		player._prime_combo(dummy, form)
		check(player._consume_combo(dummy, 3) == 2 and player.stamina == 28.0, form + " consumes one mark and restores 8 stamina")
		if form == "ice":
			check(dummy.is_skill_frozen(), "ice finisher freezes")
		elif form == "fire":
			check(dummy._skill_burn_running, "fire finisher burns")
		else:
			check(player._active_skill_cooldowns.active_lightning_2 == 3.5, "lightning finisher reduces cooldown")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.assign(["active_fire_1", "active_fire_2"])
	GameManager.skill_allocations["evo_fire_ember"] = 1
	player._prime_combo(dummy, "fire")
	check(mark.time_left > 4.5, "fire evolution extends combo window")
	player.health = 1
	check(not player.cast_active_skill("active_fire_3") and player.health == 1, "rage cannot bypass HP cost at one HP")
	player.health = player.max_health
	player.global_position = dummy.global_position + Vector3(0, 0, 2)
	player.cast_active_skill("active_fire_2")
	await get_tree().create_timer(1.35).timeout
	check(mark.is_stopped(), "Ma Hoa detonates projectile mark before timeout")
	player._prime_combo(dummy, "fire")
	GameManager.reset_skill_tree()
	check(player._consume_combo(dummy, 3) == 0, "respec disables stale mark")
	GameManager.weapon_form = "ice"
	GameManager.unlocked_skills.assign(["active_ice_1"])
	player._prime_combo(dummy, "ice")
	get_tree().root.content_scale_size = Vector2i(480, 270)
	get_tree().root.size = Vector2i(960, 540)
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://n117-combo.png")
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://n117-mark.png")
	var plots := Node3D.new()
	plots.name = "N117Plots"
	stage.add_child(plots)
	var farm: Node = load("res://levels/sketch/farm_controller.gd").new()
	farm.plots_path = NodePath("../N117Plots")
	stage.add_child(farm)
	farm.set_process(false)
	farm.opened = true
	farm.menu_page = "shop"
	GameManager.gold = 10
	var sp_before := GameManager.skill_points
	farm._choose(0)
	check(GameManager.gold == 0 and GameManager.skill_points == sp_before and farm.data.seeds.broccoli == 1, "actual seed shop spends 10 Gold only")
	farm._choose(0)
	check(farm.data.seeds.broccoli == 1 and GameManager.gold == 0, "seed shop rejects insufficient Gold")
	check(SaveSystem.load_data().flags.garden_farm_v1.seeds.broccoli == 1, "seed transaction persisted together")
	farm.opened = false
	farm.queue_free()
	GameManager.gold = 200
	GameManager.inventory.grant("healing_potion", 3)
	GameManager.inventory.grant("dagger")
	check(not InventoryMenu.open_menu("trade"), "backpack no longer exposes merchant trading")
	check(InventoryMenu.open_menu("equipment"), "backpack equipment opens and pauses safely")
	await get_tree().process_frame
	await get_tree().process_frame
	var bounds: Rect2 = InventoryMenu._panel.get_global_rect()
	check(bounds.position.x >= 0 and bounds.position.y >= 0 and bounds.end.x <= 480 and bounds.end.y <= 270, "backpack panel fits gameplay viewport")
	check(InventoryMenu._balance.text.contains("Vàng") and InventoryMenu._tabs.get_child_count() == 3, "backpack currencies and three non-trade tabs visible")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://n117-trade.png")
	await InventoryMenu.close_menu()
	check(not get_tree().paused, "backpack releases pause")
	var tree: Node = stage.find_child("SkillTree", true, false)
	check(tree != null, "actual stage skill tree available")
	if tree != null:
		GameManager.skill_points = 7
		GameManager.skill_allocations = {"form_ice": 1, "active_ice_1": 1}
		tree.set_open(true)
		await get_tree().create_timer(1.3).timeout
		check(tree._is_open and tree._description_body.text.contains("Lv1 / Lv3 / Lv5 / Lv8"), "tree displays new gates")
		for node: Node in tree._active_graph.find_children("*", "Control", true, false):
			if node is SkillTreeNode and node.title_text == "Hầm Băng":
				tree._on_skill_node_activated(node)
		check(tree._description_body.text.contains("Cần học: Băng Cầu") and tree._description_body.text.contains("+50%"), "selected skill explains named prerequisite and combo")
		await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://n117-skill-tree.png")
		tree.set_open(false)
		await get_tree().create_timer(1.3).timeout
		check(not get_tree().paused, "skill tree releases pause")
	print("N117 RESULT: ", checks, " checks / ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
