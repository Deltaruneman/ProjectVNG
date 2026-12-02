extends Node
var checks := 0
var failures := 0
func frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n160-main-entry-fixture.json"
	SaveSystem.delete_save()
	GameManager.reset()
	var menu := preload("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await frames(4)
	menu.new_button.pressed.emit()
	for i in 400:
		await frames(1)
		if is_instance_valid(GameManager.current_stage) and not GameManager.is_changing():
			break
	var stage := GameManager.current_stage
	check(is_instance_valid(stage) and stage.scene_file_path == "res://levels/level_1/basement_1.tscn", "actual main-menu NewGame reaches production B1")
	if is_instance_valid(stage):
		check(stage.get_node("B1/Decor").get_meta("layout_version", 0) == 1, "normal gameplay entry uses the integrated layout")
		check(stage.has_node("WorldCycle/ClockHUD/DayNightIndicator") and GameManager.WORLD_CYCLE.CYCLE_SECONDS == 300.0, "normal game exposes the illustrated live five-minute cycle indicator")
		check(not GameManager.flags.get("bsm1_room2", false) and not GameManager.flags.get("bsm1_room3", false), "new game retains uncleared real encounters")
		await frames(18)
		get_viewport().get_texture().get_image().save_png("user://n160-main-new-game.png")
	check(is_instance_valid(stage) and not stage.has_node("FloorMerchant"), "normal NewGame B1 omits the removed floor merchant")
	print("N160_MAIN_ENTRY_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
