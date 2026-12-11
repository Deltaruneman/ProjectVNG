extends "res://tests/basement_fixture_helpers.gd"
func shown(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func run() -> void:
	if not "N204" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n206-objective-rage.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "bsm1_room2"]: manager.flags[flag] = true
	for floor in [2, 1]:
		var path := "res://levels/level_1/basement_%d.tscn" % floor
		manager.change_stage(path, "f%d_start" % floor, false)
		stage = await loaded(path)
		var route = stage.get_node("RouteGuide")
		for size in [Vector2i(1280,720), Vector2i(720,720), Vector2i(720,1280)]:
			root.size = size
			await ticks(8)
			route._update_goal()
			await ticks(2)
			var meter := stage.player.get_node("Hud/RageMeter") as Control
			var panel := route._objective as PanelContainer
			var rage_rect := shown(meter)
			var frame: Rect2 = stage.player.get_node("Hud").health_frame_bounds()
			var objective_rect := shown(panel)
			check(panel.visible and objective_rect.position.y > rage_rect.end.y, "B%d objective below HP/rage at %s" % [floor,size])
			check(absf(objective_rect.position.x-frame.position.x)<0.5 and absf(objective_rect.end.x-frame.end.x)<0.5, "objective matches both outside HP edges")
			check(not objective_rect.intersects(rage_rect) and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(objective_rect), "wrapped objective fits viewport without rage overlap")
			check(not panel._body.visible, "objective starts collapsed and stays collapsed across resize")
			panel._header.button_pressed = true
			await ticks(4)
			var expanded_rect := shown(panel)
			check(expanded_rect.position.is_equal_approx(objective_rect.position) and is_equal_approx(expanded_rect.size.x, objective_rect.size.x) and expanded_rect.size.y > objective_rect.size.y, "objective opens downward without moving or widening")
			panel._header.button_pressed = false
			check(get_first_node_in_group("control_guide") == null, "legacy guide stays absent")
			await capture("n206-b%d-objective-%dx%d" % [floor,size.x,size.y])
	root.size = Vector2i(1280,720)
	await ticks(8)
	var player = stage.player
	await place(Vector3(66,1.2,44))
	await ticks(20)
	manager.equip_item(manager.grant_item("sword"))
	player.rage = 0
	var dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
	dummy.max_health = 10000
	stage.add_child(dummy)
	dummy.global_position = player.global_position + Vector3.RIGHT*1.5
	var hits := [0]
	var values: Array[float] = []
	player.get_node("Direction/HitArea3D").hitted.connect(func(area):
		if area == dummy.get_node("Direction/HurtArea3D"):
			hits[0] += 1
			values.append(player.rage))
	Input.action_press("attack")
	for i in 1200:
		await ticks(1)
		if hits[0] >= 10: break
	Input.action_release("attack")
	check(hits[0] >= 10, "actual held normal attacks land ten native contacts")
	for i in mini(10, values.size()):
		check(is_equal_approx(values[i], float(i+1)*10.0), "actual normal hit %d adds exactly10rage" % (i+1))
	check(is_equal_approx(player.rage,100.0), "ten successful normal hits fill the100rage meter")
	await ticks(100)
	dummy.global_position = player.global_position + Vector3.RIGHT*15
	player.rage = 0
	await ticks(4)
	Input.action_press("attack")
	await ticks(90)
	Input.action_release("attack")
	check(is_zero_approx(player.rage), "normal swings that miss grant zero rage")
	player._gain_rage(99)
	player._on_attack_hit(dummy.get_node("Direction/HurtArea3D"))
	check(is_equal_approx(player.rage,100), "normal hit still clamps rage at100")
	var rewards = stage.get_node("ArcanaRewards")
	rewards.slots.assign(["fury"])
	rewards.cooldowns.clear()
	player.rage = 0
	player._on_attack_hit(dummy.get_node("Direction/HurtArea3D"))
	check(is_equal_approx(player.rage,15), "existing Fury adds its5bonus to new10base rage")
	player._on_attack_hit(dummy.get_node("Direction/HurtArea3D"))
	check(is_equal_approx(player.rage,25), "Fury cooldown keeps next contact at10base without repeated bonus")
	print("N206_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
