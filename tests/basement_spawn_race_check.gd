extends Node

var failures := 0
var entered_counts := [0, 0]
var removed_during_reveal := false
var clear_notifications := 0
var checked_pending_waves: Dictionary = {}
var spawner: RoomWaveSpawner
var room: BasementRoom

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func _on_actor_entered(actor: Node) -> void:
	if not actor is EnemyCharacter:
		return
	entered_counts[spawner._active_wave] += 1
	# A gameplay cleanup/skill can remove an actor before the old reveal await
	# returns. This used to abort every later spawn in that wave.
	if spawner._active_wave == 1 and not removed_during_reveal:
		removed_during_reveal = true
		actor.queue_free()

func _on_completed() -> void:
	clear_notifications += 1
	if DisplayServer.get_name() != "headless":
		Engine.time_scale = 1.0
	check(entered_counts == [2, 3], "room completes only after all five configured actors entered")
	check(spawner.get("_pending_spawns") == 0, "no unresolved spawn slots at clear")
	check(spawner._remaining.is_empty(), "no tracked living enemy at clear")
	check(spawner._wave_label.text == "Đã dọn sạch phòng!" and spawner._wave_label.visible, "clear uses the centered wave announcement")

func _run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaWaveN87"):
		get_tree().quit(2)
		return
	var manager := get_tree().root.get_node("GameManager")
	manager.reset()
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	manager.flags["story_aside_art"] = true
	var stage := (load("res://levels/level_1/basement_1.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await get_tree().process_frame
	stage.get_node("BasementStory").set_process(false)
	room = stage.get_node("B1/Room2")
	spawner = room.wave_spawner
	spawner.inter_wave_delay = 0.1
	spawner.spawn_reveal_duration = 0.1
	spawner.enemies_container.child_entered_tree.connect(_on_actor_entered)
	spawner.waves_completed.connect(_on_completed)
	var player := stage.get_node("Player") as Player
	player.set_physics_process(false)
	player.fsm._update(0.0)
	player.invincible = true
	player.global_position = room.get_node("Trigger").global_position
	Engine.time_scale = 8.0
	var deadline := Time.get_ticks_msec() + 15000
	while not room.is_cleared and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		for actor in spawner.enemies_container.get_children():
			if not actor is EnemyCharacter or not actor.visible or actor.is_queued_for_deletion() or actor.health <= 0:
				continue
			# Exercise the real hurt/death animation, rather than freeing every kill.
			actor.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD, 1000.0, player)
		if spawner.get("_pending_spawns") != null and int(spawner.get("_pending_spawns")) > 0 \
				and spawner._remaining.is_empty() and not checked_pending_waves.has(spawner._active_wave):
			check(not room.is_cleared, "pending spawns keep room locked despite early kills")
			checked_pending_waves[spawner._active_wave] = true
	check(removed_during_reveal, "early-removal race exercised in wave2")
	check(room.is_cleared and spawner._completed, "second wave completes and clears")
	await get_tree().process_frame
	check(room.clear_reward.get_child_count() == 0, "regular fight grants no boss chest")
	check(clear_notifications == 1, "clear notification emitted once")
	for gate in room.entry_gates + room.exit_gates:
		check(gate.is_open, "room gate opens")
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		check(spawner._wave_label.modulate.a > 0.9, "clear banner fades into view")
		get_viewport().get_texture().get_image().save_png("user://n90-room-clear.png")
		print("POPUP_IMAGE=", ProjectSettings.globalize_path("user://n90-room-clear.png"))
	await get_tree().create_timer(2.1).timeout
	check(spawner._ui_layer == null, "clear announcement fades and removes its layer")
	print("RACE_COUNTS=", entered_counts, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
