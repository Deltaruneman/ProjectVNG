extends Node

var failures := 0
var checks := 0
var manager: Node
var dialogue: Node

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func wait_frames(count: int = 1) -> void:
	for i in count:
		await get_tree().process_frame

func finish_timeline() -> void:
	for i in 500:
		if dialogue.current_timeline == null:
			return
		if dialogue.current_state == 1:
			dialogue.Text.skip_text_reveal()
		elif dialogue.current_state == 0:
			dialogue.handle_next_event()
		await get_tree().create_timer(0.02).timeout
	check(false, "timeline finishes")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaWaveN87"):
		get_tree().quit(2)
		return
	manager = get_tree().root.get_node("GameManager")
	dialogue = get_tree().root.get_node("Dialogic")
	manager.reset()
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	manager.flags["story_b2_arrival"] = true
	for stage_number in [1, 2]:
		var path := "res://levels/level_1/basement_%d.tscn" % stage_number
		var stage := (load(path) as PackedScene).instantiate()
		stage.get_node("BasementStory").set_process(false)
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		await wait_frames(3)
		var story := stage.get_node("BasementStory")
		story.set_process(false)
		var room := stage.get_node("B%d/Room3" % stage_number) as BasementRoom
		var spawner := room.wave_spawner
		stage.player.set_physics_process(false)
		stage.player.global_position = room.get_node("Trigger").global_position
		spawner._started = true
		spawner.spawn_reveal_duration = 0.1
		spawner._run_wave(spawner.config.waves.size() - 1)
		for i in 600:
			if dialogue.current_timeline != null:
				break
			await get_tree().create_timer(0.01).timeout
		var flag := "story_b1_executioner_intro" if stage_number == 1 else "story_b2_necromancer_intro_seen"
		var active_event := "basement_executioner_intro" if stage_number == 1 else "basement_necromancer_intro"
		var expected_boss_path := "res://scenes/enemies/arcane/undead_executioner.tscn" if stage_number == 1 else "res://scenes/enemies/arcane/necromancer.tscn"
		check(dialogue.current_timeline != null and story._active == active_event, "B%d real final wave starts mini boss dialogue" % stage_number)
		check(spawner.enemies_container.get_child_count() == 0 and not manager.flags.get(flag, false), "dialogue precedes boss and completed flag")
		if stage_number == 1:
			dialogue.end_timeline(true)
			await wait_frames(3)
			check(not manager.flags.get(flag, false), "interrupted dialogue remains unseen")
			for i in 600:
				if dialogue.current_timeline != null:
					break
				await get_tree().create_timer(0.01).timeout
			check(dialogue.current_timeline != null, "interrupted intro is retried")
		await finish_timeline()
		for i in 600:
			if spawner.enemies_container.get_child_count() > 0:
				break
			await get_tree().create_timer(0.01).timeout
		check(manager.flags.get(flag, false) and spawner.enemies_container.get_child_count() == 1, "completed dialogue saves own flag and spawns boss")
		if spawner.enemies_container.get_child_count() == 1:
			check(spawner.enemies_container.get_child(0).scene_file_path == expected_boss_path, "B%d final wave instantiates its configured boss" % stage_number)
		check(not story.busy and not stage.player.is_talking, "player control restored after intro")
		stage.queue_free()
		await wait_frames(3)
	manager.flags["story_b3_arrival"] = true
	var stage := (load("res://levels/level_1/basement_3.tscn") as PackedScene).instantiate()
	stage.get_node("BasementStory").set_process(false)
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await wait_frames(3)
	var room := stage.get_node("B3/BossRoom") as BasementRoom
	room.wave_spawner._started = true
	room.wave_spawner.spawn_reveal_duration = 0.1
	stage.player.set_physics_process(false)
	stage.player.global_position = room.get_node("Trigger").global_position
	room.wave_spawner._run_wave(0)
	var boss: Node3D
	for i in 1000:
		if room.enemies.get_child_count() > 0:
			boss = room.enemies.get_child(0)
			break
		await get_tree().create_timer(0.01).timeout
	check(boss != null, "B3 real wave spawns Dark Fairy")
	if boss != null:
		stage.player.global_position = boss.global_position + Vector3(0, 0, 3)
		for i in 1000:
			if dialogue.current_timeline != null:
				break
			await get_tree().create_timer(0.01).timeout
		check(dialogue.current_timeline != null and stage.get_node("BasementStory")._active == "dark_fairy_intro", "approaching Dark Fairy triggers her real intro")
		await finish_timeline()
		check(manager.flags.get("story_dark_fairy_intro", false), "Dark Fairy intro completion saved")
	stage.queue_free()
	await wait_frames(3)
	print("BOSS_DIALOGUE_CHECKS=", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
