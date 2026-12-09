extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not "N208-RoomRevive" in OS.get_user_data_dir(): quit(2); return
	var manager := root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://baseline-spawn-beam.json"
	manager.reset()
	manager.flags["story_garden_first_arrival_seen"] = true
	manager.change_stage("res://levels/level_1/garden.tscn", "", false)
	await scene_changed
	while manager.is_changing(): await process_frame
	for i in 6:
		await physics_frame
		await process_frame
	var stage: Node = manager.current_stage
	var effect: Node = stage.get_node_or_null("PixelFXOverlay/PlayerSpawnBeam")
	for i in 40:
		if effect != null: break
		await physics_frame
		await process_frame
		effect = stage.get_node_or_null("PixelFXOverlay/PlayerSpawnBeam")
	if effect == null:
		print("BASELINE_BEAM missing")
		quit(1)
		return
	var distance: float = effect.get("world_position").distance_to(stage.player.global_position)
	print("BASELINE_BEAM distance=", distance, " anchored=", distance < 0.02)
	quit(0)
