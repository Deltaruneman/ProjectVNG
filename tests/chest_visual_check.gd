extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n194-chest-visual.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "bsm1_room2", "bsm1_room3"]: manager.flags[flag] = true
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	stage.player.set_physics_process(false)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	# Art comparison only: hide HUD in this disposable run and use the actual room lighting.
	for node in root.find_children("*", "CanvasLayer", true, false): node.visible = false
	var old := Sprite3D.new()
	old.texture = load("res://assets/sprites/object/chest/chest_gold_close_01.png")
	old.pixel_size = 0.035
	old.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	old.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stage.add_child(old)
	old.global_position = Vector3(63.8, 1.6, 44)
	var chest = load("res://levels/objects/experience_point/floor_clear_chest.tscn").instantiate()
	chest.chest_id = "n194_art"
	chest.offscreen_indicator_enabled = false
	stage.add_child(chest)
	chest.global_position = Vector3(68.2, 1, 44)
	stage.player.global_position = Vector3(66, 1.2, 46.5)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.global_position = Vector3(66, 8, 54)
	camera.look_at(Vector3(66, 1.5, 44))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10
	camera.make_current()
	for item in [["CŨ", old.global_position], ["MỚI", chest.global_position]]:
		var label := Label3D.new()
		label.text = item[0]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 40
		label.pixel_size = 0.01
		stage.add_child(label)
		label.global_position = item[1] + Vector3.UP * 2
	await ticks(6)
	check(chest.get_node("Visual").lid != null, "existing CC0 chest contains separate hinged lid")
	await capture("chest-comparison")
	camera.global_position = chest.global_position + Vector3(2.5, 3.7, 5)
	camera.look_at(chest.global_position + Vector3.UP * 0.6)
	camera.size = 4
	await ticks(4)
	await capture("chest-new-closeup")
	chest._open()
	await ticks(10)
	check(chest.get_node("Visual").lid.rotation.x < -1.0, "lid rotates around authored native hinge")
	await capture("chest-new-open")
	var loot: Dictionary = manager.flags.get("chest_loot:n194_art", {}).duplicate(true)
	chest._open()
	check(not loot.is_empty() and loot == manager.flags.get("chest_loot:n194_art", {}), "repeat open cannot reroll saved reward")
	await ticks(40)
	check(not is_instance_valid(chest), "normal chest cleanup and native pickups remain")
	print("N194_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
