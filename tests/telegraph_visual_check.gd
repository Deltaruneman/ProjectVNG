extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "BossN199" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n200-visual.json"
	manager.reset()
	manager.flags["castle_b2_sanctum"] = true
	manager.change_stage("res://levels/level_1/castle_b2.tscn","castle_b2_entry",false)
	stage = await loaded("res://levels/level_1/castle_b2.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.set_physics_process(false)
	await place(Vector3(54,1.2,14))
	var room = stage.get_node("Rooms/Sanctum")
	var actor = load("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate()
	actor.position = Vector3(51,1,14)
	room.enemies.add_child(actor)
	actor.found_player = stage.player
	actor.set_physics_process(false)
	# Step anticipation manually without the room-awareness tick clearing the injected target.
	actor.set_process(false)
	actor.tactics.begin(Vector3.RIGHT*3)
	var warning = actor.tactics.warning
	var rune = warning.get_node("ChargeRunes")
	check(not warning.mesh is BoxMesh and warning._chevrons.size() == 3,"solid debug box replaced by beveled lane and directional marks")
	check(rune.hframes == 10 and rune.vframes == 12 and rune.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,"existing pixelfx metadata/filter preserved")
	check(is_equal_approx(actor.tactics.windup,0.26) and is_equal_approx(actor.tactics.dash_speed,10.8 * float(actor.get_meta("phase_dash_scale", 1.0))),"Warrior timing/speed unchanged")
	await capture("n200-warrior-start")
	actor.tactics.update(0.1)
	check(rune.frame == 3,"rune advances at exported30fps with owning anticipation")
	await capture("n200-warrior-middle")
	var phase: float = warning._charge_elapsed
	paused = true
	await create_timer(0.12,true,false,true).timeout
	check(is_equal_approx(warning._charge_elapsed,phase),"paused warning has no independent animation clock")
	paused = false
	actor.tactics.update(0.1)
	check(is_equal_approx(actor.tactics.windup,0.06),"late cue preserves attack release deadline")
	await capture("n200-warrior-late")
	actor.on_parried(Vector3.LEFT)
	await ticks(3)
	check(not is_instance_valid(warning) and not is_instance_valid(rune),"native parry removes lane and child VFX together")
	actor.queue_free()
	var template = load("res://scenes/enemies/castle/boss_telegraph.gd")
	for index in 3:
		var cue = template.new()
		if index == 0: cue.setup_rectangle(2,5.5,Color(1,0.7,0.12))
		elif index == 1: cue.setup_sector(3,1.1,Color(1,0.5,0.12))
		else: cue.setup_ring(1.8,Color(0.8,0.25,1))
		stage.add_child(cue)
		cue.global_position = Vector3(48+index*5,1.06,9)
		cue.advance(0.3)
		check(cue.mesh != null and cue.get_child_count() > 0,"shared boss cue layered edging "+str(index))
	await place(Vector3(53,1.2,14))
	await capture("n200-boss-cues")
	print("N200_VISUAL_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
