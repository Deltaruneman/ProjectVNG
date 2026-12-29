extends Node

var failures := 0
var _entry_frames: Dictionary = {}

func _record_spawn_frame(actor: Node) -> void:
	if actor is EnemyCharacter:
		_entry_frames[actor.get_instance_id()] = Engine.get_process_frames()

func _verify_batch(current: int, total: int, provider: RoomWaveSpawner) -> void:
	var actors: Array[EnemyCharacter] = []
	for child in provider.enemies_container.get_children():
		if child is EnemyCharacter and child.health > 0:
			actors.append(child)
	check(actors.size() == total and provider._pending_spawns == 0, "complete wave batch is alive before combat")
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for actor in actors:
		check(not actor.scene_file_path.contains("grand") and not actor.get_node("Sprite3D").texture.resource_path.contains("/evolved/") and not actor.is_in_group("castle_elites"), "Basement native batch uses only ordinary enemies or authored boss")
		check(player == null or provider._flat_distance(player.global_position, actor.global_position) >= provider.min_player_distance, "spawn keeps initial clearance when the player stays still")
	var frames: Array = []
	for actor in actors:
		frames.append(_entry_frames.get(actor.get_instance_id(), -1))
	check(not frames.is_empty() and frames.all(func(value): return value == Engine.get_process_frames()), "all actors enter in the same frame")
	for i in actors.size():
		for j in range(i + 1, actors.size()):
			check(provider._flat_distance(actors[i].global_position, actors[j].global_position) >= 1.59, "batch positions do not overlap")
	var flag: String = provider.get_parent().clear_flag
	var expected_sizes := {
		"bsm1_room2": [2, 3], "bsm1_room3": [3, 1],
		"bsm2_room1": [3, 4], "bsm2_room2": [3, 3], "bsm2_room3": [4, 1],
		"b1_annex_1": [3], "b2_annex_1": [4],
		"void_defeated": [1], "b2_secret_warden_clear": [2, 1],
		"bsm3_boss": [1],
	}
	var sizes: Array = expected_sizes.get(flag, [])
	check(provider.config.waves.size() == sizes.size() and current > 0 and current <= sizes.size() and total == sizes[current - 1], "%s wave %d size %d" % [flag, current, total])
	var composition := {}
	for actor in actors:
		var kind := actor.scene_file_path.get_file().get_basename()
		composition[kind] = composition.get(kind, 0) + 1
		if actor.scene_file_path in EnemyCharacter.BASEMENT_MOB_BALANCE.REGULAR_MOBS:
			var base_hp := EnemyCharacter.BASEMENT_MOB_BALANCE.unscaled_health(actor)
			check(is_equal_approx(actor.max_health, base_hp * 0.6 * 1.2) and is_equal_approx(actor.health, actor.max_health), kind + " spawns full with 20% more HP")
			check(is_equal_approx(actor.basic_attack_damage(), 1.2), kind + " keeps Basement basic damage")
	if flag == "bsm2_room2":
		var expected := [
			{"skeleton_mage": 2, "evil_wizard_2": 1},
			{"skeleton_warrior": 2, "evil_wizard_1": 1},
		]
		check(current in [1, 2] and composition == expected[current - 1], "B2 Room2 wave %d composition %s" % [current, composition])
	if flag == "bsm1_room2" and current == 2:
		check(composition == {"skeleton_warrior": 1, "skeleton_mage": 1, "evil_wizard_1": 1}, "B1 mixed second wave")

func _ready() -> void:
	get_tree().root.unfocusable = true
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func _run() -> void:
	if not ProjectSettings.get_setting("application/config/custom_user_dir_name", "").begins_with("ArcanaWaveN87") and not ProjectSettings.get_setting("application/config/custom_user_dir_name", "").begins_with("ArcanaMentorN210CompactN190"):
		push_error("Run only in the isolated ArcanaWaveN87 project.")
		get_tree().quit(2)
		return
	Engine.time_scale = 10.0
	var manager := get_tree().root.get_node("GameManager")
	manager.stage_changed.connect(_suppress_reward_presentation)
	manager.flags.clear()
	manager.flags["story_possession"] = true
	manager.flags["story_dark_fairy_intro"] = true
	manager.flags["story_b1_executioner_intro"] = true
	manager.flags["story_b2_executioner_intro"] = true
	manager.flags["story_b2_necromancer_intro_seen"] = true
	manager.flags["story_basement_practice"] = true
	manager.flags["story_aside_art"] = true
	manager.flags["story_aside_slime"] = true
	manager.flags["story_aside_warden"] = true
	manager.flags["story_b2_arrival"] = true
	manager.flags["story_b3_arrival"] = true
	for stage_path in ["res://levels/level_1/basement_1.tscn", "res://levels/level_1/basement_2.tscn", "res://levels/level_1/basement_3.tscn"]:
		var stage := (load(stage_path) as PackedScene).instantiate()
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		await get_tree().process_frame
		stage.get_node("BasementStory").set_process(false)
		var player := stage.get_node("Player") as Player
		check(is_equal_approx(player._base_attack_damage, 1.3), "player starts with 13 base attack")
		player.set_physics_process(false)
		player.fsm._update(0.0)
		player.invincible = true
		player.global_position = Vector3(-100, 1, -100)
		var spawners := stage.find_children("WaveSpawner", "RoomWaveSpawner", true, false).filter(func(provider: Node): return provider.get_parent() is BasementRoom)
		check(spawners.size() == (4 if stage_path.ends_with("basement_1.tscn") else (5 if stage_path.ends_with("basement_2.tscn") else 1)), stage_path + " spawner count")
		for spawner: RoomWaveSpawner in spawners:
			spawner.enemies_container.child_entered_tree.connect(_record_spawn_frame)
			spawner.wave_spawned.connect(_verify_batch.bind(spawner))
			check(spawner.spawn_points != null and spawner.enemies_container != null, str(spawner.get_path()) + " Node references")
			spawner.inter_wave_delay = 0.1
			spawner.spawn_reveal_duration = 0.1
			var room := spawner.get_parent() as BasementRoom
			check(room.clear_reward != null and room.clear_reward.get_child_count() == 0, "no reward before room clear")
			player.global_position = room.get_node("Trigger").global_position
			for frame in 10:
				await get_tree().physics_frame
				if room._locked_in:
					break
			check(room._locked_in and spawner._started, "physical player overlap starts wave")
			check(not room.is_cleared, str(room.get_path()) + " starts uncleared")
			for gate in room.entry_gates + room.exit_gates:
				check(not gate.is_open, "gate closes on entry")
			var seen := {}
			var deadline := Time.get_ticks_msec() + 18000
			while not spawner._completed and Time.get_ticks_msec() < deadline:
				await get_tree().process_frame
				for enemy: Node3D in spawner.enemies_container.get_children():
					if not enemy is EnemyCharacter or not enemy.visible or enemy.is_queued_for_deletion():
						continue
					var key := enemy.scene_file_path
					if not seen.has(enemy.get_instance_id()):
						seen[enemy.get_instance_id()] = key
						print("SPAWN ", spawner._active_wave + 1, " ", key, " health=", enemy.health)
						check(enemy.health > 0, "revealed enemy has positive HP")
						if "darkfairy.tscn" in key:
							check(enemy.spawn_position.is_equal_approx(enemy.global_position), "boss caches actual marker position in ready")
						enemy.process_mode = Node.PROCESS_MODE_DISABLED
						# Alternate lethal-signal and queue_free-only accounting.
						if seen.size() % 2 == 1:
							enemy.health = 0
						enemy.queue_free()
			var expected := 0
			for wave in spawner.config.waves:
				for entry in wave.entries:
					expected += entry.count
			check(seen.size() == expected, "all configured enemies revealed %d/%d" % [seen.size(), expected])
			check(spawner._completed and room.is_cleared, "all waves completed")
			await get_tree().process_frame
			var chest_count := 1 if room._boss_encounter else 0
			check(room.clear_reward.get_child_count() == chest_count, "boss-only combat chest after final enemy")
			room._complete(true)
			await get_tree().process_frame
			check(room.clear_reward.get_child_count() == chest_count, "repeated clear cannot duplicate chest")
			for gate in room.entry_gates + room.exit_gates:
				check(gate.is_open, "gate opens after final death")
			if room.name in ["Room3", "BossRoom", "TheVoid", "DemonSlime"]:
				var boss_count := 0
				for path in seen.values():
					if "executioner" in path or "necromancer.tscn" in path or "darkfairy.tscn" in path or "demon_slime.tscn" in path or "the_void.tscn" in path:
						boss_count += 1
				check(boss_count == 1, "exactly one boss revealed")
		stage.queue_free()
		await get_tree().process_frame
		var restored := (load(stage_path) as PackedScene).instantiate()
		get_tree().root.add_child(restored)
		get_tree().current_scene = restored
		await get_tree().process_frame
		restored.get_node("BasementStory").set_process(false)
		for provider: RoomWaveSpawner in restored.find_children("WaveSpawner", "RoomWaveSpawner", true, false).filter(func(candidate: Node): return candidate.get_parent() is BasementRoom):
			check(provider._completed and provider.get_parent().is_cleared, "saved clear skips completed encounter")
			check(provider.enemies_container.get_child_count() == 0, "saved clear does not respawn boss or mobs")
			check(provider.get_parent().clear_reward.get_child_count() == (1 if provider.get_parent()._boss_encounter else 0), "boss-only unopened reward restored exactly once")
		restored.queue_free()
		await get_tree().process_frame
	# Reproduce Stage removal while a full living wave is still being tracked.
	manager.flags.erase("bsm1_room2")
	manager.flags.erase("bsm1_room3")
	var unloading := (load("res://levels/level_1/basement_1.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(unloading)
	get_tree().current_scene = unloading
	unloading.get_node("BasementStory").set_process(false)
	var leaving_room := unloading.get_node("B1/Room2") as BasementRoom
	var leaving_player := unloading.get_node("Player") as Player
	leaving_player.set_physics_process(false)
	leaving_player.fsm._update(0.0)
	leaving_player.invincible = true
	leaving_player.global_position = leaving_room.get_node("Trigger").global_position
	var provider := leaving_room.wave_spawner
	# Move into the first warning. Capture entry positions before AI or physics can move actors.
	var warnings: Array[Vector3] = []
	var arrivals: Array[Vector3] = []
	unloading.child_entered_tree.connect(func(child: Node):
		if child is MeshInstance3D and child.mesh is TorusMesh:
			warnings.append(child.global_position)
			if warnings.size() == 2:
				check(arrivals.is_empty(), "warnings appear before the first enemy")
				check(provider._flat_distance(leaving_player.global_position, warnings[0]) >= provider.min_player_distance, "initial ring respects player clearance")
				leaving_player.global_position = warnings[0]
	)
	provider.enemies_container.child_entered_tree.connect(func(child: Node):
		if child is EnemyCharacter:
			arrivals.append(child.global_position)
	)
	var end_time := Time.get_ticks_msec() + 5000
	while (not provider._started or provider._spawning_wave) and Time.get_ticks_msec() < end_time:
		await get_tree().process_frame
	check(warnings.size() == 2, "entering a warning does not replay the wave reveal")
	check(arrivals.size() == 2, "one enemy enters per original ring")
	for i in mini(arrivals.size(), warnings.size()):
		check(arrivals[i].is_equal_approx(warnings[i]), "enemy %d spawns at its original ring" % i)
	check(provider._remaining.size() == 2, "teardown fixture starts with two tracked living enemies")
	# Complete the Player's bounded spawn-presentation coroutine before synthetic detachment.
	for frame in 35:
		await get_tree().physics_frame
		await get_tree().process_frame
	get_tree().root.remove_child(unloading)
	# The detached fixture still exists for assertions, but is no longer a live Stage.
	manager.current_stage = null
	await get_tree().process_frame
	await get_tree().process_frame
	check(provider._exiting and provider._active_wave == 0, "detached Stage cannot advance wave or create timer")
	check(not leaving_room.is_cleared and not manager.flags.has("bsm1_room2"), "unloading living enemies does not falsely clear/save room")
	unloading.free()
	await get_tree().process_frame
	print("WAVE_FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func _suppress_reward_presentation(stage: Node) -> void:
	var guide := stage.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: stage.child_entered_tree.connect(_configure_fixture_mentor)
	var rewards := stage.get_node_or_null("ArcanaRewards")
	if rewards != null: rewards.set_process(false) # Auto book flow has its own live reward fixture.


func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
