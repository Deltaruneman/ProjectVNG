extends "res://tests/basement_fixture_helpers.gd"

func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://gravity-cast.json"
	manager.reset()
	manager._booted = true
	for flag in ["story_garden_first_arrival_seen", "story_orbit_ending", "story_void_call", "castle_summit_chronos_defeated", "space_regent_defeated"]:
		manager.flags[flag] = true
	const GARDEN := "res://levels/level_1/garden.tscn"
	manager.change_stage(GARDEN, "garden_start")
	stage = await loaded(GARDEN)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await ticks(16)
	var hero = stage.player
	var core = hero.orbit_core
	var powers = load("res://scripts/divine_powers.gd")
	check(not powers.equip("orbit") and not core.activate(), "locked before Orbit")
	manager.flags["orbit_boss_defeated"] = true
	check(powers.equip("orbit"), "select gravity")
	hero.stamina = hero.max_stamina
	check(not core.activate() and core.cooldown == 0 and hero.stamina == hero.max_stamina, "no target costs nothing")
	var mob = load("res://levels/level_1/orbit_art/gravity_mob.tscn")
	var actors := []
	for x in [-4, 0, 4, 120, 6]:
		var enemy = mob.instantiate()
		enemy.position = hero.global_position + Vector3(x, 0, -2)
		enemy.kind = actors.size() % 3
		stage.add_child(enemy)
		actors.append(enemy)
	actors[4].hide()
	await ticks(5)
	hero.stamina = 0.0
	check(not core.activate() and not core.active, "insufficient mana")
	hero.stamina = hero.max_stamina
	var floor_y: float = actors[0].position.y
	var health: float = actors[0].health
	var key := InputEventAction.new()
	key.action = "core_of_time"
	key.pressed = true
	Input.parse_input_event(key)
	await ticks(1)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	check(core.active and core._lifted.size() == 3 and hero.stamina <= hero.max_stamina - 39, "action casts once on three targets")
	check(not powers.equip("astral") and not core.activate(), "no switching or recast during lift")
	await ticks(32)
	for i in 3:
		check(actors[i].position.y > floor_y + 3.5 and actors[i].health == health, "airborne before slam " + str(i))
	await capture("air")
	await ticks(27)
	await capture("impact")
	for i in 3:
		check(is_equal_approx(actors[i].position.y, floor_y) and actors[i].health < health and actors[i]._skill_stun_running, "slam restores height, hurts and stuns " + str(i))
	for i in [3, 4]:
		check(actors[i].position.y == floor_y and actors[i].health == health and not actors[i]._skill_stun_running, "offscreen or hidden excluded " + str(i))
	check(powers.equip("cronos") and not hero.time_core.activate() and not hero.astral_power.activate(), "shared cooldown")
	await ticks(130)
	check(not actors[0]._skill_stun_running and actors[0].is_physics_processing(), "AI resumes")
	powers.equip("orbit")
	core.cooldown = 0.0
	hero.stamina = hero.max_stamina
	check(core.activate(), "second cast")
	await ticks(15)
	actors[1].queue_free()
	await ticks(2)
	core._release(false)
	check(not core.active and actors[0].can_process() and actors[0].position.y == floor_y, "cancel safely restores survivors")
	print("ORBIT_CAST_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
