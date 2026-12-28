extends Node3D
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
const DESCRIPTIONS := preload("res://ui/skill_descriptions.gd")
var checks := 0
var failures := 0
var player: Player
var menu: SkillTreeUI

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-SkillTree-"):
		get_tree().quit(3)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(110.0, true).timeout.connect(func() -> void: get_tree().quit(4))
	run.call_deferred()

func skill_nodes() -> Array[SkillTreeNode]:
	var result: Array[SkillTreeNode] = []
	for node in menu._active_graph._nodes:
		if node.has_meta("guided_skill_id"): result.append(node)
	return result

func choose(title: String) -> void:
	for node in menu._active_graph._nodes:
		if node.title_text == title:
			menu._on_skill_node_activated(node)
			menu._confirm_selected_node_action()
			await frames()
			return
	check(false, "missing book node " + title)

func run() -> void:
	SaveSystem.save_path = "user://simplified-tree-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 0.2, 40)
	collider.shape = shape
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.invincible = true
	var rig := preload("res://scenes/camera/camera_rig.tscn").instantiate()
	rig.target = player
	add_child(rig)
	menu = player.get_node("Hud/SkillTreeLayer/SkillTree")
	await frames(10)
	check(player.sprite.texture == VISUALS.DEFAULT, "fresh Player has neutral tier1")
	menu.set_open(true)
	await get_tree().create_timer(1.5, true).timeout
	check(menu.is_open() and get_tree().paused, "native book opens and pauses")
	for form in GameManager.PROGRESSION.FORMS:
		GameManager.reset_skill_tree()
		GameManager.skill_points = 20
		menu._refresh()
		var short_name: String = menu._form_data(form).short
		await choose(short_name)
		check(GameManager.weapon_form == form and GameManager.skill_points == 20, form + " form chosen via book is free")
		check(GameManager.weapon_evolution_tier() == 1 and GameManager.inventory.weapon_evolution_tier == 1 and player.sprite.texture == VISUALS.sheet(form,1), form + " form immediately changes Player/weapon to tier2")
		check(GameManager.selected_ultimate_skill == "" and GameManager.active_skill_loadout() == ["", ""], form + " selection does not invent learned skills")
		var nodes := skill_nodes()
		check(nodes.size() == 3 and menu._active_graph._nodes.size() == 8, form + " book shows the element, three active skills, Mana and three passives")
		check(not nodes[0].locked and nodes[1].locked and nodes[2].locked, form + " prerequisite locks follow three-skill chain")
		for id in ["active_%s_3" % form, "active_%s_4" % form, "ultimate_%s_1" % form]:
			check(not GameManager.can_purchase_skill(id) and not GameManager.spend_skill_point(id), id + " retired purchase rejected")
		await choose(menu.ACTIVE_SHORT_NAMES[form][0])
		var first := "active_%s_1" % form
		var second := "active_%s_2" % form
		var ultimate := "ultimate_%s_2" % form
		check(GameManager.skill_points == 19 and GameManager.active_skill_loadout() == [first,""], form + " first skill auto equipsZ with exact cost")
		check(player.get_active_skill_id_for_slot(1) == first and player.get_active_skill_id_for_slot(2) == "", form + " actual Player routesZ without slot picker")
		await choose(menu.ACTIVE_SHORT_NAMES[form][1])
		check(GameManager.skill_points == 18 and GameManager.active_skill_loadout() == [first,second], form + " second skill auto equipsX")
		check(player.get_active_skill_id_for_slot(2) == second and not GameManager.equip_active_skill(first,1), form + " actual Player routesX and refuses swapping")
		GameManager.skill_points = 1
		check(not GameManager.spend_skill_point(ultimate), form + " ultimate needs 2 SP")
		GameManager.skill_points = 18
		menu._refresh()
		await choose(menu.ULTIMATE_SHORT_NAMES[form][1])
		check(GameManager.skill_points == 16 and GameManager.selected_ultimate_skill == ultimate, form + " ultimate auto equipsC with exact cost")
		check(GameManager.weapon_evolution_tier() == 2 and player.sprite.texture == VISUALS.sheet(form,2), form + " ultimate immediately changes Player to tier3")
		check(not GameManager.can_purchase_skill(ultimate) and not GameManager.select_ultimate_skill("ultimate_" + form + "_1"), form + " no repeat spend or retired ultimate selection")
		player.stamina = player.max_stamina
		player._ultimate_cooldown_remaining = 0.0
		check(player._is_ultimate_ready(ultimate), form + " retainedC is ready with Mana and cooldown rules")
		GameManager.save_game()
		GameManager.load_game()
		check(GameManager.skill_points == 16 and GameManager.selected_ultimate_skill == ultimate and GameManager.active_skill_loadout() == [first,second] and GameManager.weapon_evolution_tier() == 2, form + " save/load retains all three fixed slots/tier")
		# Deliberately nonzero ranks/equipment/buff distinguish each scaling formula.
		var focus_id := "passive_%s_focus" % form
		for node in menu._active_graph._nodes:
			if node.get_meta("passive_id", "") == focus_id:
				menu._on_skill_node_activated(node)
				menu._confirm_selected_node_action()
				break
		await frames()
		check(GameManager.passive_rank(form, "focus") == 1 and GameManager.skill_points == 15, form + " buys projectile passive via book")
		var original_weapon: String = GameManager.inventory.equipped.main
		check(GameManager.equip_item(GameManager.grant_item("lightning_scepter")), form + " equip fractional tier 2 weapon")
		var charm_uid := GameManager.inventory.grant("charm")
		check(GameManager.inventory.equip(charm_uid), form + " equip +1 elemental damage charm")
		player._temp_attack_bonus += 2
		player._apply_skill_bonuses()
		var attack := player.skill_attack_power()
		var first_text := DESCRIPTIONS.describe(first,player)
		var second_text := DESCRIPTIONS.describe(second,player)
		var ultimate_text := DESCRIPTIONS.describe(ultimate,player)
		var z_factor := float({"wind": 0.45, "fire": 1.0, "ice": 0.85, "lightning": 0.55}[form])
		var z_damage := (player.scaled_skill_damage(attack, form) + player.projectile_bonus(form)) * z_factor
		check(first_text.contains("Sát thương: %s (" % DESCRIPTIONS.COMBAT_STATS.text(z_damage)) and first_text.contains("nội tại Z"), form + " Z description matches initial hit with focus")
		if form == "wind":
			check(second_text.contains("Tăng 10 Tấn công") and not second_text.contains("Sát thương:"), "Wind buff described as buff, not damage")
		else:
			check(second_text.contains("Sát thương: %s (" % DESCRIPTIONS.COMBAT_STATS.text(2 * player.scaled_skill_damage(attack, form))) and not second_text.contains("Sắc Bén"), form + " X description multiplies rank/gear bonus in correct order")
		var multiplier := 4 if form == "fire" else (1 if form == "wind" else 2)
		if form == "fire":
			check(ultimate_text.contains("Hỏa thần") and ultimate_text.contains("5% HP tối đa") and ultimate_text.contains("10 giây") and ultimate_text.contains("%d Mana" % int(Player.STAMINA_ULTIMATE_COST)), "fire C describes coordinated stand, percentage fee and finite duration")
		else:
			check(ultimate_text.contains("Sát thương: %s (" % DESCRIPTIONS.COMBAT_STATS.text(player.scaled_skill_damage(attack*multiplier, form))) and not ultimate_text.contains("Cộng Hưởng") and ultimate_text.contains("%d Mana" % int(Player.STAMINA_ULTIMATE_COST)), form + " C description uses actual ultimate multiplier/flat bonus without character element rank")
		for id in [first,second,ultimate]:
			check(DESCRIPTIONS.describe(id,player).contains("Hồi chiêu:") and DESCRIPTIONS.describe(id,player).length() < 500, id + " concise numeric cooldown description")
		# Restore test-only ranks/buff/equipment without affecting recorded SP expectations.
		GameManager.unequip_item("charm")
		GameManager.equip_item(original_weapon)
		player._temp_attack_bonus -= 2
		player._temp_speed_bonus = 0.0
		player._apply_skill_bonuses()
		menu._refresh()
		await frames()
		if form == "fire":
			for viewport_size in [Vector2i(1280,720),Vector2i(540,960)]:
				get_viewport().size = viewport_size
				menu._layout_book()
				await frames(12)
				var portrait: bool = viewport_size.y > viewport_size.x
				check(menu._portrait_paper.visible == portrait, "stacked paper follows orientation")
				# Convert the logical canvas size to the captured image's pixel grid.
				var capture := get_viewport().get_texture().get_image()
				var stretch := float(capture.get_height()) / get_viewport().get_visible_rect().size.y
				var label := menu._description_body as Label
				var pixels := stretch * label.get_global_transform_with_canvas().y.length() * label.get_theme_font_size("font_size")
				check(pixels >= 15.0, "book body effective size at least 15 px at test sizes, got " + str(pixels))
				for control in [menu._confirm_button, menu._reset_trigger_button, menu._description_scroll]:
					check(get_viewport().get_visible_rect().encloses(control.get_global_rect()), "book detail control inside viewport")
				for node in menu._active_graph._nodes:
					check(get_viewport().get_visible_rect().encloses(node.get_global_rect()), "book skill in bounds " + str(viewport_size) + " " + node.title_text)
				capture.save_png("user://tree-" + str(viewport_size.x) + ".png")
				for node in skill_nodes():
					if str(node.get_meta("guided_skill_id", "")) == ultimate:
						menu._on_skill_node_activated(node)
						check(menu._description_body.text.contains("Hỏa thần") and menu._description_body.text.contains("5% HP tối đa") and menu._description_body.text.contains("Nâng cấp C · 3 SP"), "selected fire ultimate shows stand, fee and same-node upgrade at " + str(viewport_size))
				await frames()
				get_viewport().get_texture().get_image().save_png("user://description-" + str(viewport_size.x) + ".png")
				menu._refresh()
			get_viewport().size = Vector2i(1280,720)
		await choose(menu.ACTIVE_SHORT_NAMES[form][0])
		var upgraded_text := DESCRIPTIONS.describe(first, player)
		check(upgraded_text.contains(GameManager.PROGRESSION.UPGRADE_NAMES[form][0]) and upgraded_text.contains("nội tại Z"), form + " upgraded Z named and scaled in book")
		GameManager.reset_skill_tree()
		check(GameManager.skill_points == 20 and player.sprite.texture == VISUALS.DEFAULT and GameManager.selected_ultimate_skill == "", form + " respec refunds 7 SP and restores neutral")
	menu._turn_to_tab("character")
	await frames(45)
	check(menu._active_graph == null and not menu._confirm_button.visible and menu._description_body.text.contains("1 SP"), "read-only character stats replace the purchasing graph")
	get_viewport().get_texture().get_image().save_png("user://growth-character.png")
	menu._turn_to_tab("weapon")
	await frames(45)
	# Authored old-save fixture: two removed actives, old ultimate and one side evolution.
	GameManager.weapon_form = "fire"
	GameManager.skill_points = 10
	GameManager.skill_allocations = {"form_fire":1,"active_fire_1":1,"active_fire_2":1,"ultimate_fire_2":1,"char_health":1,"active_fire_3":1,"active_fire_4":1,"ultimate_fire_1":1,"evo_fire_ember":1}
	GameManager.skill_spending = {"form_fire":1,"active_fire_1":1,"active_fire_2":1,"ultimate_fire_2":4,"char_health":1,"active_fire_3":2,"active_fire_4":2,"ultimate_fire_1":3,"evo_fire_ember":2}
	GameManager.unlocked_skills.assign(["active_fire_1","active_fire_2","active_fire_3","active_fire_4","ultimate_fire_1","ultimate_fire_2"])
	GameManager.selected_ultimate_skill = "ultimate_fire_1"
	GameManager.flags["combat_loadout:fire"] = ["active_fire_4","active_fire_3"]
	GameManager.flags["unrelated_fixture_flag"] = true
	GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.skill_points == 23 and GameManager.total_skill_points() == 27, "old save refunds 13 SP and retains total27")
	check(GameManager.skill_allocations.size() == 4 and not GameManager.skill_allocations.has("char_health") and GameManager.unlocked_skills.size() == 3, "old save preserves active skills and removes retired purchases")
	check(GameManager.selected_ultimate_skill == "ultimate_fire_2" and GameManager.active_skill_loadout() == ["active_fire_1","active_fire_2"], "old swapped slots/ultimate normalize toZXC")
	check(GameManager.flags.get("unrelated_fixture_flag",false), "unrelated save flags preserved")
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.skill_points == 23 and GameManager.total_skill_points() == 27, "saved migration cannot refund twice")
	GameManager._restore_checkpoint_progress()
	check(GameManager.skill_points == 23 and GameManager.total_skill_points() == 27 and player.sprite.texture == VISUALS.sheet("fire",2), "old room-entry snapshot normalizes/refunds exact once and publishes appearance")
	GameManager._restore_checkpoint_progress()
	check(GameManager.skill_points == 23 and GameManager.total_skill_points() == 27, "repeated checkpoint restore cannot accumulate refunds")
	GameManager.reset_skill_tree()
	check(GameManager.skill_points == 27, "respec after migration returns retained spending without double refund")
	GameManager.skill_points = 4
	GameManager.skill_allocations = {"active_ice_3":2}
	GameManager.skill_spending = {}
	GameManager._checkpoint_progress = {}
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.skill_points == 6 and GameManager.skill_allocations.is_empty(), "legacy save without spending refunds original rank basis")
	check(VISUALS.DISPLAY_NAME == "The Unknown", "shared identity is exactly The Unknown")
	menu.set_open(false)
	await get_tree().create_timer(1.0,true).timeout
	check(not get_tree().paused, "closing book releases owned pause")
	print("SIMPLIFIED_SKILL_TREE_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
