extends "res://tests/basement_expansion_check.gd"
## Real B2 wave-spawned boss; synthetic positioning isolates each combat contract.
var boss: Node
var player: Node

func prepare(target: Vector3 = Vector3(-46, 1.2, 45)) -> void:
	boss._cancel_attack()
	boss.state = &"idle"
	boss.anim_player.play("idle")
	boss.global_position = Vector3(-49, 1.2, 45)
	boss.found_player = player
	boss.velocity = Vector3.ZERO
	boss.cooldown = 999
	boss.set_physics_process(false)
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0)
	player.global_position = target
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	player.invincible = false
	player.is_invulnerable = false
	player.ice_shield = 0
	player._brimstone_grace_remaining = 0
	player.set_physics_process(false)
	stage.camera_rig.snap_to_target()

func start() -> void:
	boss.begin_attack(&"attack") # These probes measure the committed cleave, not the skill rotation.
	boss.cooldown = 0
	boss.set_physics_process(true)

func done() -> void:
	for i in 300:
		if boss.state in [&"idle", &"walk"]: break
		await ticks(1)
	boss.set_physics_process(false)

func spawn_boss(room: Node) -> Node:
	await wait_wave(room)
	check(room.wave_spawner._remaining.size() == 2, "secret Slime arena starts with two guards")
	for enemy in room.enemies.get_children():
		if "health" in enemy and enemy.health > 0: lethal(enemy)
	for i in 1200:
		if room.wave_spawner._active_wave == 1 and not room.wave_spawner._spawning_wave and room.wave_spawner._remaining.size() == 1: break
		await ticks(1)
	for enemy in room.enemies.get_children():
		if "health" in enemy and enemy.health > 0:
			check(enemy.scene_file_path.ends_with("demon_slime.tscn"), "exact supplied-asset boss spawned by native wave")
			return enemy
	check(false, "Demon Slime spawned")
	return null

func run() -> void:
	if not ("BasementN187" in OS.get_user_data_dir() or "CompactN190" in OS.get_user_data_dir()):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n189-boss.json"
	manager.reset()
	manager.flags["bsm3_boss"] = true
	manager.flags["story_basement_annex_opened"] = true
	for key in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_void_descent", "orbit_boss_defeated", "story_void_roll"]: manager.flags[key] = true
	Engine.time_scale = 3
	manager.change_stage("res://levels/level_1/basement_2.tscn", "f2_start", false)
	stage = await loaded("res://levels/level_1/basement_2.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	player = stage.player
	player.invincible = true
	player.set_physics_process(false)
	var door = annex().get_node("SealedArenaDoor")
	await place(Vector3(-30.8, 1.2, 45))
	check(not door._someone_can_interact() and not door.reveal_root.visible, "B2 Slime arena sealed before RitualStudy clear")
	await press_f()
	check(not door.opened, "early F cannot reveal boss")
	manager.flags["b2_annex_1"] = true
	manager.flags["b2_annex_2"] = true
	check(door._someone_can_interact(), "F discovery eligible after RitualStudy")
	check(player.test_move(player.global_transform, Vector3.LEFT * 3), "concealed wall physically blocks boss entrance")
	await press_f()
	check(door.opened and door.reveal_root.visible and manager.flags.get("b2_secret_warden_open", false), "actual F persistently reveals B2 boss arena")
	await walk(PackedVector3Array([player.global_position, Vector3(-49, 1.2, 45)]), "B2 Slime entrance")
	var room = annex().get_node("SealedArena/DemonSlime")
	check(room._locked_in, "actual overlap locks Slime arena")
	await probe(room.entry_gates[0], true, "Slime arena entrance")
	boss = await spawn_boss(room)
	if boss == null:
		quit(2)
		return
	await finish_intro()
	prepare()
	await ticks(4)
	check(boss.max_health == 200 and boss.phase == 1 and boss.is_in_group("bosses"), "phase1 boss native HP/group")
	var finder = stage.get_node("B2/Pathfinder")
	check(GridPathfinder.find(boss) == finder and finder.find_path(Vector3(-57, 1, 45), Vector3(-49, 1, 45)).size() > 2, "B2 union navigation covers hidden boss arena inside locked combat gate")
	var total := 0
	for name in ["idle", "walk", "attack", "hurt", "death"]:
		var animation: Animation = boss.anim_player.get_animation(name)
		var count := animation.track_get_key_count(0)
		total += count
		check(count == {"idle":6, "walk":12, "attack":15, "hurt":5, "death":22}[name], "complete supplied frames " + name)
		check(is_equal_approx(animation.length, count * 0.1), "authored100ms timing " + name)
	check(total == 60, "all60 supplied animation frames included")
	var hud = boss.get_node("BossHUD")
	check(not boss.has_node("EnemyHealthBar"), "dedicated boss bar replaces generic overhead mob bar")
	check(hud.bar.visible and hud.title.text == "DEMON SLIME / PHASE 1", "Dark Fairy-style named phase1 boss bar visible")
	check(hud.bar.texture_progress == load("res://ui/healthbar_full.tres") and hud.bar.texture_under == load("res://ui/healthbar_empty.tres"), "boss uses exact Dark Fairy HP textures")
	check(hud.bar.value == boss.health and hud.bar.max_value == boss.max_health, "native boss HP values match")
	await capture("demon-slime-phase1")
	start()
	check(boss.state == &"windup" and is_instance_valid(boss._warning), "Cleave has hollow blinking committed warning")
	boss.set_physics_process(false)
	var alpha: float = boss._warning.material_override.albedo_color.a
	boss._warning.advance(0.2)
	check(not is_equal_approx(alpha, boss._warning.material_override.albedo_color.a), "hollow Cleave warning visibly pulses")
	await capture("demon-slime-warning")
	boss.set_physics_process(true)
	var before: float = player.health
	await ticks(4)
	check(player.health == before, "no damage in warning")
	await done()
	check(is_equal_approx(player.health, before - 1), "authored Cleave impact deals one real hit")
	check(boss.cooldown > 0, "Cleave has recovery")
	await finish_intro()
	prepare()
	start()
	player.global_position = Vector3(-52, 1.2, 45)
	await done()
	check(player.health == player.max_health, "dodge behind committed Cleave avoids damage")
	prepare(Vector3(-41, 1.2, 45))
	start()
	await done()
	check(player.health == player.max_health, "out-of-range target is not hit")
	await finish_intro()
	prepare()
	start()
	player.global_position.y += 5
	await done()
	check(player.health == player.max_health and not is_instance_valid(boss._warning), "different floor cancels tell and avoids damage")
	await finish_intro()
	prepare()
	var blocker := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 4, 4)
	shape.shape = box
	blocker.add_child(shape)
	stage.add_child(blocker)
	blocker.global_position = Vector3(-47.5, 2.5, 45)
	await ticks(3)
	start()
	await done()
	check(player.health == player.max_health, "Cleave cannot damage through a wall")
	blocker.queue_free()
	await ticks(3)
	await finish_intro()
	prepare()
	start()
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT, 2.5, player)
	check(boss.health == 197.5 and boss.state == &"windup", "ordinary hits damage without boss stun lock")
	for i in 200:
		if boss.state == &"attack" and boss.anim_player.current_animation_position >= 0.9: break
		await ticks(1)
	player.change_direction("left")
	player._check_changed_direction()
	player.fsm.change_state(player.fsm.states.parry)
	player.fsm._update(0)
	player.set_physics_process(true)
	before = player.health
	for i in 100:
		if boss.state == &"hurt": break
		await ticks(1)
	check(player.health == before and boss.state == &"hurt", "actual Player parry interrupts Cleave into supplied hurt animation")
	check(not is_instance_valid(boss._warning) and boss._combo_left == 0, "parry clears warning and combo")
	await ticks(20)
	await finish_intro()
	prepare()
	start()
	boss.apply_skill_freeze(0.25)
	var tell: float = boss._windup
	await ticks(4)
	check(not boss.is_skill_frozen() and boss._windup < tell, "freeze cannot stop the Slime warning")
	await done()
	await finish_intro()
	prepare()
	start()
	boss.apply_skill_stun(0.8) # Bound stays above multiple catch-up physics frames in rendered runs.
	tell = boss._windup
	await ticks(3)
	check(is_equal_approx(boss._windup, tell), "stun suspends boss AI and animation")
	await done()
	await finish_intro()
	prepare()
	var speed: float = boss.movement_speed
	boss.apply_skill_slow(0.5, 0.5)
	check(is_equal_approx(boss.movement_speed, speed * 0.5), "native slow applies")
	await ticks(15)
	check(is_equal_approx(boss.movement_speed, speed), "native slow restores speed")
	before = boss.health
	boss.apply_skill_burn(player)
	await ticks(25)
	check(is_equal_approx(boss.health, before - 0.5), "native burn damage reaches boss")
	prepare(Vector3(-39, 1.2, 45))
	boss.set_physics_process(true)
	var initial: Vector3 = boss.global_position
	await ticks(20)
	var phase1_distance: float = boss.global_position.distance_to(initial)
	check(boss.global_position.distance_to(initial) > 1 and boss.state == &"walk", "natural native chase uses supplied walk animation")
	boss.set_physics_process(false)
	await finish_intro()
	prepare()
	start()
	tell = boss._windup
	var changes := [0]
	boss.phase_changed.connect(func(_p): changes[0] += 1)
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT, boss.health - 100, player)
	check(boss.phase == 2 and boss.health == 100 and changes[0] == 1, "real damage at50percent enters phase2 without healing")
	check(is_equal_approx(tell, boss._windup), "phase transition does not shorten an active tell")
	await done()
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.LEFT, 1, player)
	check(boss.phase == 2 and changes[0] == 1 and boss.health == 99, "phase2 transition is one-way and non-stacking")
	await finish_intro()
	prepare()
	await ticks(10) # Allow the HUD drain tween to reach its target.
	check(hud.title.text.ends_with("PHASE 2") and hud.bar.value == 99, "boss HP/name update to phase2")
	await capture("demon-slime-phase2")
	var count: int = boss.attack_count
	start()
	await done()
	check(boss.attack_count == count + 2, "phase2 performs two separately warned Cleaves")
	check(is_equal_approx(player.health, player.max_health - 2), "phase2 has two distinct native impacts")
	check(boss.cooldown > 0.5 and boss.cooldown <= boss.attack_cooldown * 0.7, "phase2 has shorter finite recovery")
	prepare(Vector3(-39, 1.2, 45))
	boss.set_physics_process(true)
	initial = boss.global_position
	await ticks(20)
	check(boss.global_position.distance_to(initial) > phase1_distance * 1.1, "phase2 natural chase is faster")
	boss.set_physics_process(false)
	await place(Vector3(-24, 1.2, 45))
	await ticks(3)
	check(not hud.bar.visible and not hud.title.visible, "boss HUD hides outside arena")
	# Actual mid-boss death must not grant a false victory or lose the discovered passage.
	player.invincible = false
	player.is_invulnerable = false
	player._brimstone_grace_remaining = 0
	player.set_physics_process(true)
	var old_id: int = player.get_instance_id()
	lethal(player)
	for i in 200:
		if stage.has_node("ReviveMenu"): break
		await ticks(1)
	check(stage.has_node("ReviveMenu"), "death offers revival")
	if stage.has_node("ReviveMenu"):
		stage.get_node("ReviveMenu")._revive.pressed.emit()
	for i in 1800:
		if is_instance_valid(manager.current_stage) and manager.current_stage.player.get_instance_id() != old_id and not manager.is_changing(): break
		await ticks(1)
	stage = manager.current_stage
	player = stage.player
	player.invincible = true
	player.set_physics_process(false)
	room = annex().get_node("SealedArena/DemonSlime")
	check(manager.checkpoint_id == "f2_start" and player.get_instance_id() != old_id, "mid-boss death uses native B2 checkpoint")
	check(annex().get_node("SealedArenaDoor").opened and not room.is_cleared and not room.wave_spawner._started and room.clear_reward.get_child_count() == 0, "discovery persists while incomplete boss resets without rewards")
	await place(Vector3(-30.8, 1.2, 45))
	await walk(PackedVector3Array([player.global_position, Vector3(-49, 1.2, 45)]), "Slime retry")
	boss = await spawn_boss(room)
	check(boss.phase == 1 and boss.health == 200, "retry starts a fresh phase1 boss")
	await finish_intro()
	prepare()
	start()
	var deaths := [0]
	boss.defeated.connect(func(): deaths[0] += 1)
	lethal(boss)
	check(boss.state == &"death" and not is_instance_valid(boss._warning) and not room.is_cleared, "lethal hit cleans tell and waits for full death animation")
	await ticks(3)
	check(not boss.get_node("BossHUD").bar.visible and deaths[0] == 0, "HP bar hides during death before once-only defeat")
	for i in 300:
		if room.is_cleared: break
		await ticks(1)
	await ticks(5)
	check(deaths[0] == 1 and room.is_cleared and room.entry_gates[0].is_open, "final death frame emits defeat once and opens arena")
	check(room.clear_reward.get_child_count() == 1, "secret Slime has exactly one reward chest")
	room.clear_reward.get_child(0)._open()
	await ticks(30)
	manager.save_game()
	manager.flags.erase("b2_secret_warden_open")
	manager.load_game()
	check(manager.flags.get("b2_secret_warden_open", false) and manager.flags.get("b2_secret_warden_clear", false) and manager.flags.has("chest_loot:b2_secret_warden_reward"), "native disk load restores discovery/defeat/unique loot")
	check(not manager.is_door_unlocked("bsm1_room3"), "secret Slime victory never bypasses main boss")
	manager.change_stage(stage.scene_file_path, "f2_start", false)
	stage = await loaded("res://levels/level_1/basement_2.tscn")
	check(annex().get_node("SealedArena/DemonSlime").is_cleared and annex().get_node("SealedArena/DemonSlime/Enemies").get_child_count() == 0, "completed Slime never respawns after reload")
	print("N189_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)

func finish_intro() -> void:
	for frame in 900:
		var intro = boss.get_node_or_null("BossPresentation")
		if intro != null and intro.completed: return
		await ticks(1)
	check(false,"native Slime showcase finishes before mechanics probes")
