extends Node
const CATALOG := preload("res://scripts/item_catalog.gd")
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-N169-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func prepare_progress(form: String, level: int) -> void:
	GameManager.reset()
	GameManager.player_level = level
	GameManager.weapon_form = form
	GameManager.skill_points = 100
func _run() -> void:
	SaveSystem.save_path = "user://n169-level-fixture.json"
	GameManager.set_process(false)
	for form in ["wind", "fire", "ice", "lightning"]:
		for prefix in ["active", "ultimate"]:
			var gates := [1, 3, 5, 8] if prefix == "active" else [5, 10]
			for i in gates.size():
				var id := "%s_%s_%d" % [prefix, form, i + 1]
				var data := GameManager.PROGRESSION.definition(id)
				prepare_progress(form, gates[i] - 1)
				GameManager.skill_allocations[str(data.requires)] = 1
				check(not GameManager.can_purchase_skill(id) and not GameManager.spend_skill_point(id) and GameManager.skill_points == 100, id + " below level rejects excess SP without spending")
				GameManager.player_level = gates[i]
				check(GameManager.can_purchase_skill(id), id + " exact level allows purchase")
				GameManager.skill_points = 0
				check(not GameManager.can_purchase_skill(id), id + " still needs SP")
				GameManager.skill_points = 100
				GameManager.skill_allocations.clear()
				check(not GameManager.can_purchase_skill(id), id + " still needs prerequisite")
				GameManager.skill_allocations[str(data.requires)] = 1
				GameManager.weapon_form = "other"
				check(not GameManager.can_purchase_skill(id), id + " still needs correct element")
				GameManager.weapon_form = form
				var cost := GameManager.skill_point_cost(id)
				check(GameManager.spend_skill_point(id) and GameManager.skill_points == 100 - cost and GameManager.unlocked_skills.has(id) and not GameManager.can_purchase_skill(id), id + " spends exact SP once")
	prepare_progress("wind", 2)
	GameManager.skill_points = 0
	check(not GameManager.can_purchase_skill("char_element"), "character level does not waive SP cost")
	GameManager.skill_points = 1
	check(GameManager.can_purchase_skill("char_element"), "character level2 uses level rather than total SP")
	prepare_progress("wind", 2)
	GameManager.skill_allocations["active_wind_1"] = 1
	check(not GameManager.can_purchase_skill("evo_wind_return"), "evolution level gate blocks excess SP")
	GameManager.player_level = 3
	check(GameManager.can_purchase_skill("evo_wind_return"), "evolution opens at retained numeric level3")
	prepare_progress("wind", 10)
	GameManager.skill_allocations["active_wind_4"] = 1
	check(GameManager.spend_skill_point("ultimate_wind_2"), "buy ultimate at level10")
	GameManager.player_level = 1
	GameManager.save_game()
	GameManager.load_game()
	check(GameManager.unlocked_skills.has("ultimate_wind_2"), "legacy learned ultimate retained below new threshold")
	var refund := GameManager.total_skill_points()
	GameManager.reset_skill_tree()
	check(GameManager.skill_points == refund and GameManager.unlocked_skills.is_empty(), "respec refunds recorded costs exactly")
	prepare_progress("wind", 1)
	GameManager.skill_allocations["form_wind"] = 1
	GameManager.skill_allocations["active_wind_1"] = 1
	GameManager.unlocked_skills.assign(["active_wind_1"])
	var menu := SkillTreeUI.new()
	add_child(menu)
	menu._refresh()
	check(menu._description_body.text.contains("Lv1 / Lv3 / Lv5 / Lv8") and menu._description_body.text.contains("Lv5 / Lv10"), "actual UI overview uses requested levels")
	for level in [2, 3]:
		GameManager.player_level = level
		menu._refresh()
		for node in menu._active_graph.find_children("*", "Control", true, false):
			if node is SkillTreeNode and node.title_text == "Phong Bộc":
				check(node.locked == (level < 3) and node.action_available == (level >= 3) and node.description_text.contains("Yêu cầu Lv3"), "actual second active lock/affordance/tooltip at level" + str(level))
	menu._reset_skill_description()
	check(menu._description_body.text.contains("Lv5 / Lv10"), "deselected UI overview retains ultimate levels")
	menu.queue_free()
	for kind in ["sword", "axe", "spear", "dagger"]:
		var base := CATALOG.item(kind)
		check(is_equal_approx(CATALOG.weapon_pixel_size(kind, 0), 0.035), kind + " base scale unchanged")
		for tier in [1, 2]:
			var texture := CATALOG.texture(kind, false, tier)
			var data := CATALOG.item(kind, tier)
			check(is_equal_approx(texture.get_width() * CATALOG.weapon_pixel_size(kind, tier), 1.4) and data.reach == base.reach and data.width == base.width, kind + " tier" + str(tier) + " 25 percent larger, reach/hitbox unchanged")
	await get_tree().process_frame
	print("N169/N170 RESULT: ", checks, " checks / ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
