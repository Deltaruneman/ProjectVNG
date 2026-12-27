extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if not ProjectSettings.get_setting("application/config/use_custom_user_dir", false) \
			or not OS.get_user_data_dir().get_file().begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run_growth.call_deferred()


func run_growth() -> void:
	SaveSystem.save_path = "user://elemental-growth.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.set_process(false)
	GameManager.skill_points = GameManager.PROGRESSION.INITIAL_SKILL_POINTS
	_obstacle(Vector3.DOWN * 0.1, Vector3(80, 0.2, 80))
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 3, 6)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	await fresh("starter_blade")
	check(is_equal_approx(player.attack_damage, 1.3), "starter wand begins with 13 attack")
	check(GameManager.skill_points == 1 and not GameManager.spend_skill_point("char_attack"), "one point and no manual stats")
	check(GameManager.spend_skill_point("form_wind") and GameManager.skill_points == 1, "free element")
	check(not GameManager.spend_skill_point("passive_wind_stride") and not GameManager.spend_skill_point("active_wind_2"), "only Z first")
	check(GameManager.spend_skill_point("active_wind_1") and GameManager.skill_points == 0, "learn Z at level 1")
	player.health = 4.0
	GameManager.award_experience(120)
	check(GameManager.player_level == 2 and GameManager.skill_points == 1 and is_equal_approx(player.attack_damage, 1.4) and player.max_health == 5.5 and player.health == 4, "level 2 grows base without a heal")
	check(GameManager.spend_skill_point("active_wind_2") and not GameManager.spend_skill_point("ultimate_wind_2"), "X at level 2")
	GameManager.award_experience(180 + 240 + 7)
	check(GameManager.player_level == 4 and GameManager.experience == 7 and GameManager.skill_points == 2 and GameManager.spend_skill_point("ultimate_wind_2"), "overflow earns two points and C at 4")
	GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
	GameManager.award_experience(600)
	GameManager._restore_checkpoint_progress()
	check(GameManager.player_level == 4 and player.max_health == 6.5 and is_equal_approx(player.attack_damage, 1.6), "checkpoint restores base growth")
	GameManager.reset_skill_tree()
	check(GameManager.skill_points == 4 and player.max_health == 6.5 and is_equal_approx(player.attack_damage, 1.6), "respec preserves earned growth")
	for i in 9:
		GameManager.award_experience(GameManager.exp_to_next_level())
	check(GameManager.skill_points == 13 and player.max_health == 9 and is_equal_approx(player.attack_damage, 2.1), "growth cap and one SP per level")
	var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	add_child(dummy)
	dummy.position = Vector3.BACK * 1.6
	dummy.max_health = 10000
	dummy.health = 10000
	await frames(8)
	var speed := player.movement_speed
	var guard := player.parry_window
	for form: String in GameManager.PROGRESSION.FORMS:
		GameManager.spend_skill_point("form_" + form)
		GameManager.spend_skill_point("active_%s_1" % form)
		GameManager.spend_skill_point("active_%s_2" % form)
		check(not GameManager.spend_skill_point("passive_lightning_surge"), form + " cross-form or missing crit rejected")
		for key in GameManager.PROGRESSION.PASSIVES[form]:
			var id := "passive_%s_%s" % [form, key]
			for i in 3:
				check(GameManager.spend_skill_point(id), id + " rank " + str(i + 1))
			check(not GameManager.spend_skill_point(id), id + " rank limit")
		check(GameManager.skill_points == 2 and GameManager.spend_skill_point("ultimate_%s_2" % form), form + " full tree costs 13")
		check(is_equal_approx(player.projectile_bonus(form), 0.6 if form == "wind" else 0.9), form + " projectile bonus")
		await frames(36)
		match form:
			"wind":
				player.dash_cooldown_timer = 1.0
				player._prime_combo(dummy, form)
				player._consume_combo(dummy, 1)
				check(is_equal_approx(player.movement_speed, speed + 0.9) and is_equal_approx(player.dash_cooldown_timer, 0.55), "Wind speed and dash refund")
				check(has_node("PixelFXOverlay/ComboBurst"), "combo spawns a single burst")
			"fire":
				dummy.health = 2000
				dummy.apply_skill_burn(player)
				var area := dummy.get_node("Direction/HurtArea3D")
				check(is_equal_approx(player._combo_contact_damage(area, 1), 1.3), "Fire burning and execute bonuses add")
				dummy.health = 10000
			"ice":
				player._prime_combo(dummy, form)
				player._consume_combo(dummy, 1)
				check(is_equal_approx(player.parry_window, guard + 0.09) and is_equal_approx(player._ward_hp, 1.2), "Ice parry and shield")
				check(is_equal_approx(player.absorb_passive_ward(1.5), 0.3), "Ice shield only absorbs capacity")
				player._prime_combo(dummy, form)
				player._consume_combo(dummy, 1)
				check(is_zero_approx(player._ward_hp), "no instant shield refresh")
			"lightning":
				GameManager.equip_item(GameManager.grant_item("dagger"))
				check(is_equal_approx(player.melee_crit_chance(), 0.32), "legacy dagger uses Wind Wand 20% crit plus three Lightning ranks")
				player._active_skill_cooldowns["active_lightning_1"] = 1.5
				player.on_melee_critical(dummy.global_position)
				player.on_melee_critical(dummy.global_position)
				check(is_equal_approx(player._active_skill_cooldowns["active_lightning_1"], 0.9) and has_node("PixelFXOverlay/CriticalFlash"), "crit flash and 2s refund lock")
				await frames(55)
				check(not has_node("PixelFXOverlay/CriticalFlash") and not has_node("PixelFXOverlay/ComboBurst"), "combat effects clean up")
		GameManager.save_game()
		GameManager.load_game()
		check(GameManager.passive_rank(form, "focus") == 3 and GameManager.skill_points == 0, form + " passive saved")
		GameManager.reset_skill_tree()
		check(GameManager.skill_points == 13 and is_equal_approx(player.movement_speed, speed) and is_equal_approx(player.parry_window, guard) and is_zero_approx(player._ward_hp), form + " exact refund and cleanup")
	print("ELEMENTAL_GROWTH_RESULT %d/%d FAILURES=%d" % [checks - failures, checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
