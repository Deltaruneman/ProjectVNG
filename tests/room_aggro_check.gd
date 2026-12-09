extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaRoomAggroN156":
		get_tree().quit(2)
		return
	run_room_checks.call_deferred()

func run_room_checks() -> void:
	SaveSystem.save_path = "user://room-awareness-fixture.json"
	GameManager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro"]:
		GameManager.flags[flag] = true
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
	check(corner_distance > 25, "opposite room corners exceed previous local sight radius")
	check(warrior._combat_room == room and mage._combat_room == room, "actual enemies bind authored BasementRoom")
	check(not warrior.detect_player_area.get_overlapping_bodies().has(player), "player is outside warrior local detection sphere")
	check(warrior.found_player == player and mage.found_player == player, "whole room acquisition reaches melee and ranged enemies")
	check(warrior.state == &"walk" and mage.state == &"walk", "both real enemy AIs start approaching from distant room positions")
	var distance_before := warrior.global_position.distance_to(player.global_position)
	await frames(35)
	check(warrior.global_position.distance_to(player.global_position) < distance_before - 0.8, "actual authored-room physics pursuit closes distance")
	warrior.set_physics_process(false)
	mage.set_physics_process(false)
	player.position = warrior.position + Vector3(0, 0, -1)
	await frames(5)
	check(warrior.detect_player_area.get_overlapping_bodies().has(player), "player naturally enters local detector")
	player.position = room.get_node("SpawnPoints/Point1").position
	await frames(14)
	check(not warrior.detect_player_area.get_overlapping_bodies().has(player) and warrior.found_player == player, "natural detector exit retains target while player remains in same room")
	stage.camera_rig.snap_to_target()
	await frames(2)
	await capture("room-corner-awareness")
	var boss := preload("res://scenes/enemies/darkfairy/darkfairy.tscn").instantiate() as EnemyCharacter
	boss.position = room.get_node("SpawnPoints/Point4").position
	container.add_child(boss)
	boss.set_physics_process(false) # Do not start cinematic in this controlled logic/geometry fixture.
	await frames(12)
	check(boss.found_player == player and boss.global_position.distance_to(player.global_position) > 18 and boss.call("_target_in_range"), "boss uses whole authored room instead of old eighteen-meter cap")
	var remaining: float = warrior._room_awareness_remaining
	get_tree().paused = true
	for i in 5: await get_tree().process_frame
	check(is_equal_approx(warrior._room_awareness_remaining, remaining), "pause freezes enemy awareness timing")
	get_tree().paused = false
	player.position = Vector3(48, 1, 40)
	await frames(12)
	check(warrior.found_player == null and mage.found_player == null and not boss.call("_target_in_range"), "leaving authored room clears normal and boss target")
	warrior._on_body_entered(player)
	check(warrior.found_player == null, "local area callback cannot acquire player from adjacent corridor")
	player.position = Vector3(56, 12, 36)
	await frames(12)
	check(warrior.found_player == null and not boss.call("_target_in_range"), "same horizontal room on another floor is excluded")
	player.position = room.get_node("SpawnPoints/Point1").position
	await frames(12)
	check(warrior.found_player == player and mage.found_player == player and boss.call("_target_in_range"), "room re-entry reacquires player for normal and boss enemies")
	warrior._on_body_exited(player)
	check(warrior.found_player == player, "late local detector exit cannot cancel room-wide target")
	stage.queue_free()
	await frames(5)
	print("ROOM_AGGRO_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
