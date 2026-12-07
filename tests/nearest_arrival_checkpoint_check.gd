extends Node3D
var checks := 0
var failed := 0
var stage: Stage
const CASES := {"basement_2":"f2_start", "basement_3":"f3_start", "garden":"garden_start", "castle":"castle_start", "castle_b2":"castle_b2_start", "castle_summit":"castle_summit_start"}
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("PASS " if ok else "FAIL ",label)
func frames(count: int = 5) -> void:
	for i in count: await get_tree().process_frame
	await RenderingServer.frame_post_draw
func quiet() -> void:
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
	stage.player.invincible = true
	stage.get_node("ArcanaRewards").set_process(false)
func wait_arrival(path: String) -> bool:
	var deadline := Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<deadline:
		if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == path and not GameManager.is_changing(): break
		await frames(1)
	stage = GameManager.current_stage
	var arrived := is_instance_valid(stage) and stage.scene_file_path == path and not GameManager.is_changing()
	check(arrived,"native transition reaches " + path.get_file())
	if arrived:
		quiet()
		await frames()
	return arrived
func point(id: String) -> Area3D:
	for candidate in get_tree().get_nodes_in_group("checkpoints"):
		if stage.is_ancestor_of(candidate) and candidate.id == id: return candidate as Area3D
	return null
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://nearest-arrival-fixture.json"
	GameManager.reset()
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b2_arrival", "story_b3_arrival", "story_garden_first_arrival_seen", "story_castle_arrival", "b2_cleared"]: GameManager.flags[flag] = true
	GameManager.flags["arcana_inscriptions:slots"] = ["ember","resolve"]
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	quiet()
	await frames(8)
	check(GameManager.checkpoint_id == "f1_start", "first split-floor checkpoint behavior retained")
	var amount := 110
	for level: String in CASES:
		amount += 10
		GameManager.gold = amount
		var path := "res://levels/level_1/" + level + ".tscn"
		GameManager.change_stage(path)
		if not await wait_arrival(path): get_tree().quit(2); return
		var id: String = CASES[level]
		var disk := SaveSystem.load_data()
		check(GameManager.checkpoint_stage == path and GameManager.checkpoint_id == id, level + " automatically selects actual nearest checkpoint")
		check(disk.stage == path and disk.checkpoint == id, level + " writes destination checkpoint to disk immediately")
		check(int(disk.checkpoint_progress.gold) == amount and int(disk.gold) == amount, level + " snapshots current progress at arrival")
		check(stage.get_node("ArcanaRewards").slots == ["ember","resolve"],level + " keeps inherited inscriptions")
		var checkpoint := point(id)
		check(checkpoint != null and bool(checkpoint.call("_is_current")),level + " saved ID resolves to active authored pillar")
		var overlaps: bool = checkpoint.overlaps_body(stage.player)
		print("ARRIVAL_CONTACT ",level," overlaps=",overlaps," distance=",stage.player.global_position.distance_to(checkpoint.global_position))
		# Hurt/reset Gold after arrival: death must restore the newly saved snapshot.
		GameManager.gold = 0
		GameManager.respawn()
		if not await wait_arrival(path): get_tree().quit(2); return
		check(GameManager.gold == amount,level + " actual respawn restores new-floor snapshot")
		check(stage.player.global_position.distance_to(point(id).get_node("Spawn").global_position)<1.0,level + " actual respawn uses nearest saved Spawn")
	# Same-scene vertical Castle floor, while all contact saving is disabled.
	GameManager.change_stage("res://levels/level_1/castle.tscn")
	if not await wait_arrival("res://levels/level_1/castle.tscn"): get_tree().quit(2); return
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		if stage.is_ancestor_of(checkpoint): checkpoint.monitoring = false
	await frames()
	var upper := point("castle_f2_start")
	stage.player.global_position = upper.get_node("Spawn").global_position + Vector3(2.5,0.3,0)
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	GameManager.gold = 321
	for i in 100: await get_tree().physics_frame
	await frames()
	check(stage.current_level() == 1 and GameManager.checkpoint_id == "castle_f2_start", "grounded Castle F2 arrival saves same-floor checkpoint without contact")
	check(SaveSystem.load_data().checkpoint == "castle_f2_start" and int(SaveSystem.load_data().checkpoint_progress.gold)==321, "stacked-floor checkpoint/snapshot reach disk")
	get_viewport().get_texture().get_image().save_png("user://pixel-auto-checkpoint-castle-f2.png")
	var valid_id := GameManager.checkpoint_id
	stage.player.health = 0
	check(not GameManager.save_nearest_checkpoint(stage) and GameManager.checkpoint_id == valid_id, "dead Player cannot overwrite arrival checkpoint")
	stage.player.health = stage.player.max_health
	GameManager.continue_game()
	if not await wait_arrival("res://levels/level_1/castle.tscn"): get_tree().quit(2); return
	check(GameManager.checkpoint_id == "castle_f2_start" and stage.player.global_position.distance_to(point("castle_f2_start").get_node("Spawn").global_position)<1.0, "disk continue reloads new Castle floor at saved checkpoint")
	check(GameManager.gold == 321 and stage.get_node("ArcanaRewards").slots == ["ember","resolve"], "continue retains arrival snapshot and inscriptions")
	print("NEAREST_ARRIVAL_RESULT ",checks-failed,"/",checks," failed=",failed)
	get_tree().quit(1 if failed else 0)
