extends "res://tests/basement_fixture_helpers.gd"
const BASE := "res://levels/level_1/basement_%d.tscn"

func load_floor(f: int, spawn := "") -> void:
	manager.change_stage(BASE % f, spawn, false)
	stage = await loaded(BASE % f)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.invincible = true
	stage.player.set_physics_process(false)

func travel(node: Node, target: int, at: Vector3) -> void:
	stage.player.set_physics_process(true)
	await ticks(8)
	await place(node.global_position + Vector3.UP * 0.2)
	check(node._someone_can_interact() and node._prompt.visible, str(node.name) + " actual overlap offers F")
	check(not node.get_node("Door/Sign").visible, "only the interact prompt remains at the stairs")
	await ticks(9)
	await capture("n203-use-" + str(node.name))
	var hp: float = stage.player.health
	await press_f()
	stage = await loaded(BASE % target)
	check(stage.player.global_position.distance_to(at) < 0.5, "F correct named arrival in B%d annex" % target)
	check(stage.player.health == hp, "stair transition preserves health")
	if target != 3:
		var entry = load("res://scripts/checkpoint_registry.gd")
		var visited: bool = entry.is_entry_visited(entry.find_entry(BASE % target, "b%d_annex_entry" % target), manager.flags, manager.checkpoint_stage, manager.checkpoint_id, stage.scene_file_path)
		check(visited, "registered arrival checkpoint")
	await ticks(12)
	check(stage.scene_file_path == BASE % target and not manager.is_changing(), "no automatic return bounce")

func run() -> void:
	if not "ArcanaVisualTrial" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n203-annex.json"
	manager.reset()
	Engine.time_scale = 2.0
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "bsm1_room2", "bsm1_room3", "bsm2_room1", "bsm2_room2", "bsm2_room3"]: manager.flags[flag] = true
	if OS.get_cmdline_user_args().has("boss-only"):
		for key in ["bsm3_boss", "orbit_boss_defeated", "story_void_call", "story_void_descent", "story_void_roll", "b2_secret_warden_clear", "story_void_workshop"]:
			manager.flags[key] = true
		await void_battle()
		return
	if OS.get_cmdline_user_args().has("void-only"):
		manager.flags["bsm3_boss"] = true
		await after_fairy()
		return
	if OS.get_cmdline_user_args().has("stairs-only"):
		for key in ["bsm3_boss", "orbit_boss_defeated", "story_void_call", "story_void_descent", "story_void_roll", "b2_annex_1", "b2_annex_2", "b2_secret_warden_open", "b2_secret_warden_clear"]:
			manager.flags[key] = true
		await load_floor(2, "b2_annex_entry")
		await travel(stage.get_node("B2/Expansion/ToAnnexB1"), 1, Vector3(10, 1.2, 43))
		await skip_movie("void_workshop")
		print("STAIRS_CHECKS=", checks, " FAILURES=", failures)
		quit(0 if failures == 0 else 1)
		return
	# Early defeat story is deliberately insufficient; actual cinematic/combat must finish.
	manager.flags["story_dark_fairy_defeat"] = true
	for f in [1, 2]:
		await load_floor(f, "f%d_start" % f)
		var seal = stage.get_node("B%d/FairySeal" % f)
		check(not seal.is_open and not seal._shape.disabled, "B%d stays sealed after main-room clear/early story flag" % f)
		await probe(seal, true, "B%d locked seal" % f)
		var previous: Vector3 = stage.player.global_position
		stage.player.global_position = seal.to_global(Vector3(0, 5, -2))
		check(stage.player.test_move(stage.player.global_transform, seal.global_basis * Vector3(0, 0, 4)), "B%d double-jump height cannot bypass seal" % f)
		stage.player.global_position = previous
		if f == 1:
			check(not stage.has_node("B1/Expansion/ReturnToAnnexB2") and not stage.get_node("B1/Expansion/AnnexArrival").has_method("_travel"), "B1 arrival is one-way with no return stair")
		else:
			var locked_link = stage.get_node("B2/Expansion/ToAnnexB1")
			check(not locked_link.get_node("Door").visible and not locked_link._prompt.visible and not locked_link._someone_can_interact(), "B2 hidden stairs have no early prompt/interaction")
		await press_f()
		check(not manager.is_changing(), "F cannot use locked passage")
		await capture("n203-b%d-locked" % f)
	manager.flags.erase("story_dark_fairy_defeat")
	await load_floor(3, "f3_start")
	check(not stage.has_node("B3/ToAnnexB2"), "no B3 descent before Fairy")
	var room = stage.get_node("B3/BossRoom")
	await place(Vector3(24, 1.2, 20))
	await wait_wave(room)
	var fairy = room.enemies.get_child(0)
	for frame in 1800:
		if stage.has_node("ChapterFilm"): stage.get_node("ChapterFilm")._skip.pressed.emit()
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		if fairy.get_node("BossPresentation").completed: break
		await ticks(1)
	check(fairy.get_node("BossPresentation").completed, "native Fairy intro and full attack showcase finish")
	fairy.phase = 2 # Terminal-phase damage probe, preserving native defeat/cinematic/room completion.
	fairy.shield_hits = 0
	fairy.state = &"idle"
	fairy.invincible = false
	lethal(fairy)
	await skip_movie("basement_annex_opened")
	check(manager.is_door_unlocked("bsm3_boss") and room.is_cleared, "stone door follows native Fairy victory")
	check(room.clear_reward.get_child_count() == 1, "one Fairy chest")
	check(not stage.has_node("B3/ToAnnexB2") and not stage.has_node("RouteGuide/Annex"), "no B3 shortcut or purple arrow")
	await after_fairy()


func after_fairy() -> void:
	manager.flags["story_garden_first_arrival_seen"] = true
	for f in [1, 2]:
		await load_floor(f, "f%d_start" % f)
		await probe(stage.get_node("B%d/FairySeal" % f), true, "Fairy alone keeps B%d sealed" % f)
	const GARDEN := "res://levels/level_1/garden.tscn"
	const GATE := "Transitions/Door_from_basement"
	manager.change_stage(GARDEN, "garden_from_basement")
	stage = await loaded(GARDEN)
	check(stage.get_node(GATE).target_stage == BASE % 3, "Garden returns to B3 before Orbit")
	for key in ["castle_summit_chronos_defeated", "space_visited", "space_regent_defeated", "orbit_boss_defeated", "story_orbit_ending", "b2_cleared"]:
		manager.flags[key] = true
	manager.change_stage(GARDEN, "garden_sealed")
	stage = await loaded(GARDEN)
	await skip_movie("void_call")
	var gate = stage.get_node(GATE)
	check(gate.target_stage == BASE % 2 and gate.target_door == "b2_annex_from_b3", "Garden targets The Void I after Orbit")
	await place(gate.global_position + Vector3(0, 0.1, 1.5))
	check(gate.get_node("InteractiveArea3D/Prompt").text.contains("Tower of Void"), "new portal title")
	await capture("void-gate")
	await press_f()
	stage = await loaded(BASE % 2)
	await skip_movie("void_descent")
	check(stage.player.position.distance_to(Vector3(22, 1.2, 45)) < 0.6, "B2 arrival inside expansion")
	check(stage.get_node("B2/FairySeal").is_open, "B2 opens after descent")
	await ticks(16)
	check(stage.get_node("AreaNameHUD").stage_title == "THE VOID · I", "Void I title at arrival")
	check(not stage.get_node("B2/Expansion/ToAnnexB1").is_unlocked(), "Slime gates The Void II")
	for key in ["b2_annex_1","b2_annex_2","b2_secret_warden_open"]:
		manager.flags[key] = true
	await load_floor(2, "b2_annex_entry")
	await place(Vector3(-49, 1.2, 45))
	var room = stage.get_node("B2/Expansion/SealedArena/DemonSlime")
	var saw_slime := false
	for i in 1600:
		if room.is_cleared: break
		for enemy in room.enemies.get_children():
			if not "health" in enemy or enemy.health <= 0 or enemy.invincible or enemy.get_meta("boss_intro_pending", false): continue
			if enemy.scene_file_path.ends_with("demon_slime.tscn"):
				if not saw_slime:
					await capture("slime")
				saw_slime = true
			lethal(enemy)
		await ticks(2)
	check(saw_slime and room.is_cleared, "actual Demon Slime wave clears B2")
	await skip_movie("void_roll")
	await travel(stage.get_node("B2/Expansion/ToAnnexB1"), 1, Vector3(10, 1.2, 43))
	await skip_movie("void_workshop")
	check(stage.get_node("B1/FairySeal").is_open, "B1 opens after Slime")
	await ticks(16)
	check(stage.get_node("AreaNameHUD").stage_title == "THE VOID · II", "Void II title at arrival")
	await void_battle()


func void_battle() -> void:
	const GARDEN := "res://levels/level_1/garden.tscn"
	# Old B1 Slime progress must not skip the new boss.
	for key in ["b1_annex_1","b1_annex_2","b1_secret_slime_open","b1_secret_slime_clear"]:
		manager.flags[key] = true
	await load_floor(1, "b1_annex_entry")
	await skip_movie("void_imprint")
	var door = stage.get_node("B1/Expansion/SlimeArena/ExitToGarden")
	var room = stage.get_node("B1/Expansion/SlimeArena/TheVoid")
	check(not door.is_unlocked(), "Void gates return even on former Slime saves")
	stage.player.set_physics_process(true)
	await place(Vector3(-49, 1.2, 43))
	await skip_movie("void_ascent")
	check(room._locked_in and room.enemies.get_child_count() == 1, "B1 summons The Void")
	if room.enemies.get_child_count() == 0:
		quit(1)
		return
	var boss = room.enemies.get_child(0)
	check(boss.has_node("BossHUD") and boss.scene_file_path.ends_with("the_void.tscn"), "Void has own health bar")
	stage.player.invincible = false
	var hp: float = stage.player.health
	var strikes := 0
	var previous: int = boss.step
	for i in 400:
		await ticks(1)
		if boss.step == boss.Step.WINDUP and previous != boss.step and strikes == 0:
			check(boss._darkness > 0.9 and is_instance_valid(boss._warning), "eclipse and target warning")
			await ticks(7)
			await capture("eclipse")
		if boss.step == boss.Step.SLASH and previous != boss.step:
			strikes += 1
			if strikes == 1:
				await ticks(2)
				await capture("slash")
				check(stage.player.health < hp, "claws damage player in marked area")
				stage.player.invincible = true
		previous = boss.step
		if boss.step == boss.Step.RECOVER: break
	check(strikes == 3, "three consecutive ambushes then recovery")
	boss.take_damage(boss.max_health * 0.55)
	for i in 300:
		await ticks(1)
		if boss.step == boss.Step.WINDUP: break
	check(boss.phase == 2, "enraged ambush")
	var combo := 0
	previous = boss.step
	for i in 480:
		await ticks(1)
		if boss.step == boss.Step.SLASH and previous != boss.step:
			combo += 1
		previous = boss.step
		if boss.step == boss.Step.RECOVER: break
	check(combo == 5, "five consecutive ambushes in phase two")
	for i in 200:
		await ticks(1)
		if boss.step == boss.Step.WINDUP: break
	await ticks(5)
	manager.flags["divine_power_equipped"] = "orbit"
	stage.player.stamina = stage.player.max_stamina
	var core = stage.player.orbit_core
	var ground: float = boss.global_position.y
	var before: float = boss.health
	check(core.activate(), "Core activates against The Void")
	await ticks(17)
	check(boss._darkness == 0.0 and not is_instance_valid(boss._warning), "Orbit breaks eclipse and claw warning")
	check(boss.global_position.y > ground + 2.0, "Void lifted")
	await capture("lift")
	await ticks(16)
	check(boss.health < before and boss._skill_stun_running and is_equal_approx(boss.global_position.y, ground), "Void takes slam damage and stun")
	await capture("slam")
	lethal(boss)
	await ticks(46)
	check(room.is_cleared and door.is_unlocked() and room.clear_reward.get_child_count() == 1, "death clears darkness and unlocks chest and exit")
	await place(door.global_position + Vector3.UP * 0.2)
	await press_f()
	await skip_movie("void_release")
	stage = await loaded(GARDEN)
	check(manager.is_door_unlocked("void_defeated"), "Fourth seal recorded")
	await skip_movie("book_betrayal")
	check(not paused and not stage.player.is_talking, "Garden playable after betrayal")
	manager.save_game()
	manager.flags.clear()
	manager.load_game()
	check(manager.flags.get("story_book_betrayal", false) and manager.flags.get("bsm3_boss", false), "disk reload retains both milestones")
	manager.change_stage(GARDEN, "garden_start")
	stage = await loaded(GARDEN)
	await ticks(35)
	check(not stage.has_node("ChapterFilm") and not paused, "no replay after reload")
	print("N203_DARK_FAIRY_ANNEX_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)


func skip_movie(key: String) -> void:
	for frame in 600:
		if stage.has_node("ChapterFilm"): break
		await ticks(1)
	var movie = stage.get_node_or_null("ChapterFilm")
	check(movie != null and movie.key == key and paused, "playing " + key)
	if movie != null:
		movie._skip.pressed.emit()
		await ticks(10)
	check(manager.flags.get("story_" + key, false), "recorded " + key)
