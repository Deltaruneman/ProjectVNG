extends "res://tests/weapon_combo_check.gd"

# Run in a tools/run_visual_trial.ps1 copy at --fixed-fps 60.
const STATS := preload("res://scripts/combat_stats.gd")
const BASE := {"starter_blade": 10, "sword": 11, "axe": 19, "spear": 12, "dagger": 10}
const DESCRIPTIONS := preload("res://ui/skill_descriptions.gd")
const ICE_Z := {"sword": 13, "axe": 23, "spear": 13, "dagger": 12}
const ICE_POWER := {"sword": 12.5, "axe": 22.5, "spear": 13.0, "dagger": 12.0}
const TICKS := 1200


func _ready() -> void:
	if not ProjectSettings.get_setting("application/config/use_custom_user_dir", false) \
			or not OS.get_user_data_dir().get_file().begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run_tuning.call_deferred()


func run_tuning() -> void:
	SaveSystem.save_path = "user://combat-tuning.json"
	GameManager.reset()
	GameManager.skill_points = GameManager.PROGRESSION.INITIAL_SKILL_POINTS
	GameManager._booted = true
	GameManager.set_process(false)
	_obstacle(Vector3.DOWN * 0.1, Vector3(80, 0.2, 80))
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 8, 8)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	await fresh("starter_blade")
	player.fsm.debug = false
	await frames(16)
	var items := {"starter_blade": GameManager.inventory.equipped.main}
	for kind: String in ICE_Z:
		items[kind] = GameManager.grant_item(kind)
	var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	add_child(dummy)
	dummy.position = Vector3.BACK * 1.6
	dummy.max_health = 10000
	dummy.health = dummy.max_health
	await frames(10)
	for rank in [0, 8]:
		if rank == 8:
			for i in 8:
				GameManager.award_experience(GameManager.exp_to_next_level())
		for kind: String in BASE:
			GameManager.equip_item(items[kind])
			await frames(5)
			check(is_equal_approx(STATS.amount(player.attack_damage), BASE[kind] + 1.5 * rank), "%s Attack %d" % [kind, rank])
			await measure(dummy, kind, rank)
	GameManager.reset()
	GameManager._booted = true
	GameManager.skill_points = 2
	for kind: String in ICE_Z:
		items[kind] = GameManager.grant_item(kind)
	for id in ["form_ice", "active_ice_1", "active_ice_2"]:
		check(GameManager.spend_skill_point(id), "purchase " + id)
	for kind: String in ICE_Z:
		GameManager.equip_item(items[kind])
		await frames(4)
		var power := player.scaled_skill_damage(player.skill_attack_power())
		check(is_equal_approx(STATS.amount(power), ICE_POWER[kind]), kind + " skill power includes half gear and full resonance")
		var z_preview := DESCRIPTIONS.describe("active_ice_1", player)
		check(z_preview.contains("Sát thương: %d (" % ICE_Z[kind]), kind + " Ice Z preview is whole")
		dummy.global_position = player.global_position + player.get_skill_aim_direction() * 1.6
		var hp := dummy.health
		player.cast_active_skill("active_ice_2")
		check(is_equal_approx(STATS.amount(hp - dummy.health), 2.0 * ICE_POWER[kind]), kind + " Ice X hit")
	# Let Z hit without an existing combo mark, then measure the marked X separately.
	for kind: String in ICE_Z:
		GameManager.equip_item(items[kind])
		dummy.global_position = player.global_position + Vector3.BACK * 1.6
		await frames(6)
		var hp := dummy.health
		player._begin_skill_aim("skill")
		player._finish_skill_aim("skill")
		await frames(36)
		check(is_equal_approx(STATS.amount(hp - dummy.health), float(ICE_Z[kind])), kind + " Ice Z projectile hit")
		player.cast_active_skill("active_ice_2")
		print("BAL ", kind, " Ice Z + marked X=", STATS.amount(hp - dummy.health))
		await frames(90)
	for child in get_children():
		child.queue_free()
	await frames(4)
	await check_castle()
	print("TUNING_RESULT %d/%d FAILURES=%d" % [checks - failures, checks, failures])
	get_tree().quit(0 if failures == 0 else 1)


func measure(dummy: EnemyCharacter, kind: String, rank: int) -> void:
	var hits := 0
	var valid := true
	var valid_numbers := true
	var crits := 0
	var first_chain_hits := 0
	var base := player.attack_damage
	var crit := float(GameManager.inventory.definition_for_slot("main").get("crit", 0.0))
	Input.action_press("attack")
	for i in TICKS:
		# Follow the repeated spear lunges so the target stays on screen.
		camera.position = player.global_position + Vector3(0, 8, 8)
		dummy.global_position = player.global_position + Vector3.BACK * 1.6
		var hp := dummy.health
		await frames()
		if first_chain_hits == 0 and player.attack_input_cooldown > 0.0:
			first_chain_hits = hits
		var dealt := hp - dummy.health
		if dealt > 0:
			hits += 1
			var critical := is_equal_approx(dealt, base * 2)
			if critical:
				crits += 1
			var labels := get_tree().get_nodes_in_group(&"combat_damage_numbers")
			var expected := STATS.text(dealt) + ("!" if critical else "")
			if labels.is_empty() or labels.back().text != expected:
				valid_numbers = false
			if not (is_equal_approx(dealt, base) or (crit > 0 and is_equal_approx(dealt, base * 2))):
				valid = false
	Input.action_release("attack")
	var dps := STATS.amount(base) * hits * (1.0 + crit) * 60.0 / TICKS
	print("BAL ", kind, " rank=", rank, " hits=", hits, " expectedDPS=", dps)
	if kind == "dagger":
		check(first_chain_hits == 3, "dagger hits three times before first finisher cooldown")
	check(hits > 0 and valid, kind + " contacts deal normal or critical damage")
	check(valid_numbers, "%s popups match actual attacks including %d crits" % [kind, crits])
	if kind != "starter_blade":
		var in_range := (dps >= 25 and dps <= 30) if rank == 0 else (dps >= 45 and dps < 65)
		check(in_range, "%s level %d sustained DPS in tuning range" % [kind, rank + 1])
	await frames(60)
	player.position = Vector3.ZERO
	camera.position = Vector3(0, 8, 8)
	dummy.position = Vector3.BACK * 1.6
	await frames(8)


func check_castle() -> void:
	var warrior := preload("res://scenes/enemies/evolved/castle_grandwarrior.tscn").instantiate() as EnemyCharacter
	preload("res://scripts/castle_mob_balance.gd").apply(warrior, "res://levels/level_1/castle.tscn")
	check(is_equal_approx(STATS.amount(warrior.max_health), 324.0) and is_equal_approx(STATS.amount(warrior.attack_damage), 24.0), "Castle Grand Warrior HP and special damage")
	warrior.free()
	GameManager.reset()
	GameManager._booted = true
	var stage := preload("res://levels/level_1/castle_summit.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(30)
	var boss = stage.get_node("Arena/Chronos")
	var hero := stage.player as Player
	boss.begin_encounter(hero)
	boss.set_physics_process(false)
	hero.invincible = false
	hero.is_invulnerable = false
	hero.health = hero.max_health
	hero.fsm.change_state(hero.fsm.states.idle)
	hero.fsm._update(0.0)
	boss._start_final_hour()
	hero.global_position = boss.mark_position((boss.hour + 11) % 12) + Vector3.UP * 0.1
	await frames(15)
	boss._update_final_hour(12.01)
	check(hero.is_on_floor() and hero.health == hero.max_health and boss._final_mark == -1, "last grounded mark protects hero")
	hero.global_position = boss.global_position + Vector3.RIGHT * 0.8
	boss._start_final_hour()
	boss._update_final_hour(12.01)
	check(is_equal_approx(hero.health, hero.max_health * 0.14) and hero.fsm._next_state == hero.fsm.states.hurt, "missed Final Hour leaves 14 percent from full HP")
