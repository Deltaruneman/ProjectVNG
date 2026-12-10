extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaRoomAggroN156":
		get_tree().quit(2)
		return
	run_room_checks.call_deferred()

func run_room_checks() -> void:
	SaveSystem.save_path = "user://room-awareness-fixture.json"
	GameManager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_dark_fairy_intro"]:
		GameManager.flags[flag] = true
	GameManager.flags["b1_practice_v2"] = {"step": 9}
	var stage := preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(10)
	stage.get_node("BasementStory").set_process(false)
	player = stage.player
	player.invincible = true
	player.set_physics_process(false)
	var room := stage.get_node("B1/Room2") as BasementRoom
	# Hold wave scheduling here; the separate wave regression exercises real finite waves.
	room.wave_spawner.mark_completed()
	var container := room.enemies
	player.position = room.get_node("SpawnPoints/Point1").position
	var warrior := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	warrior.position = room.get_node("SpawnPoints/Point4").position
	var corner_distance := warrior.position.distance_to(player.position)
	container.add_child(warrior)
	var mage := preload("res://scenes/enemies/skeleton/skeleton_mage.tscn").instantiate() as EnemyCharacter
	mage.position = room.get_node("SpawnPoints/Point2").position
	container.add_child(mage)
	await frames(14)
	check(corner_distance > warrior.detect_player_area.get_node("CollisionShape3D").shape.radius, "authored spawn points are farther apart than melee sight")
	check(warrior._combat_room == room and mage._combat_room == room, "actual enemies bind authored BasementRoom")
	check(not warrior.detect_player_area.get_overlapping_bodies().has(player), "player is outside warrior local detection sphere")
	check(warrior.found_player == null and warrior.state == &"idle", "melee remains idle outside its detector even inside the room")
	warrior.set_physics_process(false)
	mage.set_physics_process(false)
	player.position = warrior.position + Vector3(0, 0, -1)
	await frames(5)
	check(warrior.detect_player_area.get_overlapping_bodies().has(player), "player naturally enters local detector")
	check(warrior.found_player == player, "melee acquires on actual detector entry")
	player.position = room.get_node("SpawnPoints/Point1").position
	await frames(14)
	check(not warrior.detect_player_area.get_overlapping_bodies().has(player) and warrior.found_player == null, "melee releases target on detector exit within the same room")
	stage.camera_rig.snap_to_target()
	await frames(2)
	await capture("room-corner-awareness")
	var boss := preload("res://scenes/enemies/darkfairy/darkfairy.tscn").instantiate() as EnemyCharacter
	boss.position = room.get_node("SpawnPoints/Point4").position
	container.add_child(boss)
	boss.set_physics_process(false)
	# The real Stage installs its own deferred showcase even when boss AI is disabled.
	var hold_showcase := func() -> void:
		var showcase := boss.get_node_or_null("BossPresentation")
		if showcase != null:
			showcase.process_mode = Node.PROCESS_MODE_DISABLED
	hold_showcase.call_deferred()
	await frames(12)
	check(boss.found_player == player and boss.call("_target_in_range"), "boss acquires across the room while melee remains out of sight")
	var remaining: float = warrior._room_awareness_remaining
	get_tree().paused = true
	for i in 5: await get_tree().process_frame
	check(is_equal_approx(warrior._room_awareness_remaining, remaining), "pause freezes enemy awareness timing")
	get_tree().paused = false
	player.position = warrior.position + Vector3(0, 0, -1)
	await frames(14)
	check(warrior.found_player == player, "returning to melee sight reacquires the player")
	mage.position = warrior.position + Vector3(-2, 0, -2)
	var guard := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	guard.position = warrior.position + Vector3(2, 0, -2)
	container.add_child(guard)
	guard.set_physics_process(false)
	await frames(16)
	var nearby: Array[EnemyCharacter] = [warrior, mage, guard]
	var engaged := nearby.filter(func(actor: EnemyCharacter) -> bool: return actor.found_player == player)
	check(engaged.size() == 2 and boss.found_player == player, "two nearby mobs engage while the boss keeps its target")
	if engaged.size() == 2:
		var waiting: EnemyCharacter = nearby.filter(func(actor: EnemyCharacter) -> bool: return actor.found_player == null)[0]
		for actor: EnemyCharacter in engaged:
			if actor != warrior:
				actor.queue_free()
		await frames(16)
		check(waiting.found_player == player, "the next nearby mob takes the freed spot")
	player.position = Vector3(48, 1, 40)
	await frames(12)
	check(warrior.found_player == null and not boss.call("_target_in_range"), "leaving authored room clears normal and boss target")
	warrior._on_body_entered(player)
	check(warrior.found_player == null, "local area callback cannot acquire player from adjacent corridor")
	player.position = Vector3(66, 12, 44)
	await frames(12)
	check(warrior.found_player == null and not boss.call("_target_in_range"), "same horizontal room on another floor is excluded")
	stage.queue_free()
	await frames(5)
	print("ROOM_AGGRO_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
