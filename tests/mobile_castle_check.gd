extends "res://tests/castle_b2_check.gd"
## Run only on a disposable project copy with Fix17 in its application name.

func run() -> void:
	if not OS.get_user_data_dir().contains("Fix17"):
		quit(3)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(844, 390)
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://castle17.json"
	manager.reset()
	setup_progress()
	manager.flags["bsm1_room1"] = true
	manager.flags["b1_practice_v2"] = {"step": 9}
	manager.change_stage(B2, "", false)
	stage = await loaded(B2)
	var actor = stage.player
	for room in ["Alchemy", "Treasury"]:
		var door = stage.get_node("SecretPassages/" + room)
		var side := Vector3.RIGHT if room == "Alchemy" else Vector3.LEFT
		var start: Vector3 = door.global_position + side * 1.0
		actor.global_position = start + Vector3.UP * 0.15
		actor.velocity = Vector3.ZERO
		stage.camera_rig.snap_to_target()
		await ticks(20)
		await press_f()
		check(door.opened, room + " wall open")
		for target in [start - side * 13.0, start]:
			var level := true
			var path := PackedVector3Array([actor.global_position, target])
			check(actor.start_automatic_stairs(path), room + " starts crossing")
			for i in 200:
				await ticks(1)
				level = level and absf(actor.global_position.y - start.y) < 0.15
				if not actor.is_climbing_stairs(): break
			actor.stop_automatic_stairs()
			check(level and actor.global_position.distance_to(target) < 0.55, room + " level crossing " + str(actor.global_position))
	var tower = stage.get_node("TowerAscent")
	actor.global_position = tower.route[0] + Vector3.UP * 0.15
	actor.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await ticks(25)
	await press_f()
	check(actor.is_climbing_stairs(), "starts ascent")
	var hud = actor.get_node("Hud")
	var map = stage.get_node("MiniMapHUD")
	var clock = stage.get_node("WorldCycle/ClockHUD")
	var mobile: bool = hud.get_node("MobileLayer/MobileControls").visible
	await ticks(30)
	check(not stage.get_node("AreaNameHUD").visible and not stage.get_node("RouteGuide/ObjectiveHUD").visible, "area and objectives hidden")
	check(not clock.visible and not hud.visible and not map.visible and not hud.get_node("MobileLayer").visible, "climb hides overlays")
	if hud.get_node("MobileLayer/MobileControls").visible:
		var cancel := InputEventScreenTouch.new()
		cancel.position = root.get_visible_rect().size * 0.5
		cancel.pressed = true
		root.push_input(cancel, true)
		cancel.pressed = false
		root.push_input(cancel, true)
	else:
		await press_f()
	await ticks(10)
	check(not actor.is_climbing_stairs() and hud.visible and map.visible, "cancel restores overlays")
	await press_f()
	for i in 2060:
		if not actor.is_climbing_stairs(): break
		if i % 150 == 0:
			await capture("stairs-%04d" % i)
		await ticks(1)
	await ticks(5)
	check(actor.global_position.distance_to(tower.route[-1]) < 0.9, "reaches landing")
	check(clock.visible and hud.visible and map.visible and hud.get_node("MobileLayer").visible, "restores overlays on landing")
	check(stage.get_node("AreaNameHUD").visible == (not mobile) and stage.get_node("RouteGuide/ObjectiveHUD").visible == (not mobile), "area and objective platform rules restored")
	print("CASTLE17 checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
