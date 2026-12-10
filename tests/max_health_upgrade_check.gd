extends "res://tests/weapon_combo_check.gd"
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMobileN173" and not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-SkillTree-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n174-max-hp-fixture.json"
	GameManager.reset()
	GameManager.skill_points = 100
	GameManager.player_level = 10
	await fresh("sword")
	player.set_physics_process(false)
	var hud := player.get_node("Hud") as PlayerHUD
	check(player.health == player.max_health, "fresh Player still starts at full HP")
	var original_max := player.max_health
	player.health = 2.5
	check(GameManager.spend_skill_point("char_health"), "purchase first max-HP rank through real progression")
	check(player.max_health == original_max + 1 and player.health == 2.5, "damaged fractional HP stays 2.5 when capacity increases")
	check(hud._bar.max_value == player.max_health and hud._label.text == "25 / %d" % (10 * player.max_health), "actual HUD refreshes max HP while preserving current HP text")
	var old_full := player.max_health
	player.health = old_full
	check(GameManager.spend_skill_point("char_health"), "purchase second max-HP rank")
	check(player.max_health == old_full + 1 and player.health == old_full, "previously full HP remains unchanged rather than filling new capacity")
	player.health = 0.0
	check(GameManager.spend_skill_point("char_health"), "purchase third max-HP rank")
	check(player.max_health == original_max + 3 and player.health == 0.0, "capacity increase cannot revive zero HP")
	player.health = player.max_health
	GameManager.reset_skill_tree()
	check(player.max_health == original_max and player.health == original_max, "respec clamps HP to reduced capacity")
	player.health = 2.5
	player._apply_skill_bonuses()
	check(player.health == 2.5, "ordinary equipment/stat refresh does not heal")
	print("MAX_HEALTH_UPGRADE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)