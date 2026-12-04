extends Node3D

var checks := 0
var failures := 0
var stage: Stage
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().process_frame
		if not get_tree().paused:
			await get_tree().physics_frame
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://opening-" + label + ".png")
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaAccessibleN151":
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://opening-fixture.json"
	GameManager.reset()
	GameManager.flags.story_possession = true
	GameManager.flags.story_basement_practice = true
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(20)
	stage.get_node("BasementStory").set_process(false)
	var player := stage.player
	player.invincible = true
	var tutorial := stage.get_node("B1/Onboarding")
	var dummy := stage.get_node("B1/TrainingDummy") as EnemyCharacter
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null:
		guide._close.pressed.emit()
	check(tutorial.step == 0 and tutorial._board_body.text.contains("1/3"), "new arrival receives first practice objective")
	check(tutorial._signs.size() == 1 and tutorial._info_points.size() == 3 and tutorial._board.visible, "one nearby information box reused at three guidance locations")
	check(not dummy.get_node("Sprite3D").visible and dummy.get_node("PracticeBody").get_child_count() > 0, "practice target uses actual 3D model instead of flat sprite")
	check(dummy.max_health == 1000 and dummy.exp_point_drop == 0, "dummy health and no-reward mechanics retained")
	var camera := stage.camera_rig.camera
	var projected: Vector2 = camera.unproject_position(tutorial._board.global_position)
	check(get_viewport().get_visible_rect().has_point(projected) and not camera.is_position_behind(tutorial._board.global_position), "welcome board projects inside actual spawn camera")
	check(tutorial._board.global_position.distance_to(player.global_position) < 8, "first instruction sits near player spawn")
	await capture("arrival")
	var second_point: Vector3 = tutorial._info_points[1]
	var info_id: int = tutorial._board.get_instance_id()
	check(tutorial._active_info_point == 0, "arrival selects nearby welcome location")
	check(tutorial._board_body.text.to_lower().contains("chém") and tutorial._board_body.text.contains("mở sách") and tutorial._board_body.text.split("\n").size() <= 6, "welcome shows concise main controls and next step in at most six lines")
	check(is_equal_approx(tutorial._info_points[1].x, dummy.position.x) and is_equal_approx(tutorial._info_points[1].z, dummy.position.z) and tutorial._info_points[1].y > dummy.position.y + 2.0, "combat guidance anchor is directly above dummy")
	var arrival := player.position
	player.set_physics_process(false)
	player.position = Vector3(second_point.x + 4.8, 1, second_point.z)
	await frames(2)
	check(tutorial._board.visible and tutorial._active_info_point == 1, "box reveals within five horizontal meters of spell guidance")
	check(tutorial._board.get_instance_id() == info_id and tutorial._signs.size() == 1, "approaching a different location reuses the same information box")
	check(tutorial._board.get_node("Title").text == "TẬP CHIẾN ĐẤU" and tutorial._board_body.text.contains("giữ để nhắm riêng") and tutorial._board_body.text.split("\n").size() <= 6, "dummy location has distinct concise combat instructions")
	player.position.x = second_point.x + 5.5
	await frames(2)
	check(tutorial._board.visible, "visible box remains stable in five-to-six meter band")
	player.position.x = second_point.x + 6.2
	await frames(2)
	check(not tutorial._board.visible and not tutorial._board_body.is_visible_in_tree(), "leaving six meters hides box and attached text")
	player.position.x = second_point.x + 5.5
	await frames(2)
	check(not tutorial._board.visible, "hidden box stays hidden in hysteresis band")
	player.position.x = second_point.x + 4.8
	await frames(2)
	check(tutorial._board.visible, "approaching again reveals information box")
	player.position = arrival
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	await frames(3)
	for prop_name in ["PracticeTable", "PracticeChair", "PracticeCrates", "PracticeBarrels"]:
		var prop := stage.get_node("B1/Decor/Room1/" + prop_name) as DecorProp
		check(prop.is_in_group("path_blockers") and prop.collision_size != Vector3.ZERO, prop_name + " has real collision and path membership")
	# Walk the route with the real Player body instead of teleporting through furniture.
	Input.action_press("right")
	for i in 260:
		await frames()
		if player.position.x >= 19.3: break
	Input.action_release("right")
	await frames(3)
	check(player.position.x >= 19.3 and absf(player.position.z - 13) < 1.2, "real movement from spawn reaches practice position without obstruction")
	var hp := dummy.health
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(35)
	check(dummy.health < hp and tutorial.step == 1, "actual automatic melee hit advances practice objective")
	await capture("practice")
	Input.action_press("down")
	Input.action_press("dash")
	await frames(3)
	Input.action_release("dash")
	Input.action_release("down")
	check(tutorial.step == 2, "actual dash advances to skill book objective")
	await frames(25)
	var book := player.get_node("Hud/SkillTreeLayer/SkillTree")
	book.set_open(true)
	await frames(8)
	check(get_tree().paused and tutorial.step == 3, "actual skill book opening is observed while gameplay paused")
	book.set_open(false)
	for i in 100:
		await frames()
		if not get_tree().paused: break
	check(not get_tree().paused and tutorial._board_body.text.contains("SẴN SÀNG"), "closing book restores control and clear next destination")
	# Exit is available independently of whether optional practice was completed.
	var tutorial_room := stage.get_node("B1/Room1") as BasementRoom
	var doorway := tutorial_room.get_node("Doorway") as GridMap
	check(tutorial_room.exit_gates.is_empty() and doorway.get_cell_item(Vector3i.ZERO) == 198, "practice exit is a static KayKit doorway")
	await capture("exit-wayfinding")
	Input.action_press("down")
	for i in 180:
		await frames()
		if player.position.z >= 21.5: break
	Input.action_release("down")
	Input.action_press("left")
	for i in 90:
		await frames()
		if player.position.x <= 17.1: break
	Input.action_release("left")
	Input.action_press("down")
	for i in 180:
		await frames()
		if player.position.z >= 26: break
	Input.action_release("down")
	await frames(2)
	check(player.position.z >= 26 and absf(player.position.x - 17) < 1.2, "real Player walks from practice through open exit without new prop obstruction")
	player.position = Vector3(20.5, 1, 17)
	await frames(3)
	check(tutorial._board.visible, "box is visible near exit before pause test")
	var count_before := tutorial.get_child_count()
	get_tree().paused = true
	await frames(8)
	check(not tutorial._board.visible and not tutorial._goal.visible, "pause hides practice overlays without intercepting input")
	get_tree().paused = false
	await frames(3)
	check(tutorial.get_child_count() == count_before and tutorial.step == 3, "pause/resume preserves objective and reuses board nodes")
	player.start_talk()
	await frames(2)
	check(not tutorial._board.visible, "dialogue hides world hints")
	player.finish_talk()
	var marker_managers := stage.find_children("EnemyIndicators", "Control", true, false)
	check(marker_managers.size() == 2 and marker_managers.filter(func(m: Node): return m.is_processing()).size() == 1, "only Player HUD owns enemy arrows despite Stage fallback HUD")
	# A progressed arrival skips the practice suggestions without requiring a new save field.
	GameManager.flags["bsm1_room2"] = true
	stage.queue_free()
	await frames(5)
	stage = preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(10)
	check(stage.get_node("B1/Onboarding").step == 3, "existing progressed room flag skips basic practice suggestions")
	stage.queue_free()
	await frames(4)
	print("OPENING_ONBOARDING_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
