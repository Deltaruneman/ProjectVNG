extends "res://tests/basement_fixture_helpers.gd"

func settle() -> void:
	await ticks(14)

func run() -> void:
	if not "CompactN190" in OS.get_user_data_dir():
		quit(3)
		return
	root.mode = Window.MODE_WINDOWED
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n195-area-name.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "castle_arrival", "castle_roof_arrival", "castle_b2_arrival"]: manager.flags[flag] = true
	for key in ["bsm1_room1", "bsm1_room2", "bsm1_room3", "bsm2_room1", "bsm2_room2", "bsm2_room3", "bsm3_boss", "b1_annex_1", "b1_annex_2", "b2_annex_1", "b2_annex_2", "castle_f1_arena", "castle_f2_room_a", "castle_f2_room_b", "castle_f2_room_c", "castle_f2_cleared"]: manager.flags[key] = true
	for f in [1, 2]:
		manager.change_stage("res://levels/level_1/basement_%d.tscn" % f, "f%d_start" % f, false)
		stage = await loaded("res://levels/level_1/basement_%d.tscn" % f)
		var guide := get_first_node_in_group("control_guide")
		if guide != null: guide._close.pressed.emit()
		stage.player.set_physics_process(false)
		stage.player.invincible = true
		var hud = stage.get_node("AreaNameHUD")
		check(stage.find_children("AreaNameHUD", "CanvasLayer", true, false).size() == 1, "one stage-local area HUD")
		check(stage.find_children("Nameplate", "Label3D", true, false).is_empty() and stage.find_children("Wayfinding*", "Label3D", true, false).is_empty(), "old world room/area name tags removed")
		await place(Vector3(66 if f == 1 else 46, 1.2, 44))
		await settle()
		check(hud.current_name == ("Ngục đá" if f == 1 else "Nhà giam"), "existing room bounds select correct room name")
		await place(Vector3(-15, 1.2, 65 if f == 1 else 67))
		await settle()
		check(hud.current_name == ("Kho niêm phong" if f == 1 else "Phòng ấn cổ"), "puzzle chamber has its own area name")
		for size in [Vector2i(1280, 720), Vector2i(720, 720), Vector2i(720, 1280)]:
			root.size = size
			await settle()
			var rect: Rect2 = hud._panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, hud._panel.size)
			var viewport := root.get_visible_rect()
			check(viewport.encloses(rect) and rect.position.x < viewport.size.x * 0.1 and rect.position.y > viewport.size.y * 0.5, "name stays in lower-left at " + str(size))
			var rail = stage.get_node("Player/Hud/MenuShortcuts")
			var toolbar: Rect2 = rail.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,rail.size)
			check(rect.end.x+3 <= toolbar.position.x and absf(rect.end.y-toolbar.end.y) < 1,"compact name sits left of toolbar on same bottom row")
			check(rect.position.x <= 4.1 and rect.size.x <= 96.1 and rect.size.y <= 28,"compact plaque hugs left edge with reduced text/height")
			await capture("area-b%d-%dx%d" % [f, size.x, size.y])
		var vault_z := 25 if f == 1 else 27
		await place(Vector3(-11, 1.2, vault_z))
		await settle()
		check(hud.current_name != "Hầm thánh vật", "unrevealed hidden room name never leaks")
		await place(Vector3(-11, 1.2, vault_z + 7))
		await press_f()
		await place(Vector3(-11, 1.2, vault_z))
		await settle()
		check(hud.current_name == "Hầm thánh vật", "actual F reveal enables named secret room")
		await place(Vector3(17, 1.2, 43 if f == 1 else 45))
		await settle()
		check(hud.current_name == "Sảnh hầm ngục", "leaving room restores area name without stale room")
		stage.player.is_talking = true
		await ticks(2)
		check(not hud._panel.visible, "dialogue/talk hides area label")
		stage.player.is_talking = false
		root.get_node("InventoryMenu").open_menu()
		await ticks(2)
		check(not hud._panel.visible, "paused inventory hides area label")
		await root.get_node("InventoryMenu").close_menu()
		await settle()
		check(hud._panel.visible, "closing inventory restores current area")
	manager.flags["story_castle_first_arrival_seen"] = true
	manager.flags["castle_executioner_defeated"] = true
	manager.flags["castle_necromancer_defeated"] = true
	manager.change_stage("res://levels/level_1/castle.tscn", "", false)
	stage = await loaded("res://levels/level_1/castle.tscn")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	var main_hud = stage.get_node("AreaNameHUD")
	var lower = stage.get_node("AreaNames/Executioner")
	await place(lower.source_bounds.global_position - Vector3.UP * 0.8)
	await settle()
	check(main_hud.current_name == "Đấu trường Tử Thần", "Castle ground-floor boss room name")
	var upper = stage.get_node("AreaNames/UpperB")
	await place(upper.source_bounds.global_position - Vector3.UP * 0.8)
	stage.player.set_physics_process(true)
	await settle()
	stage.player.set_physics_process(false)
	check(not lower.contains_actor(stage.player) and upper.contains_actor(stage.player), "stacked Castle floors have distinct name regions")
	check(main_hud.current_name == "Đại sảnh phía đông" and main_hud._section.text.contains("LẦU TRÊN"), "Castle upper-floor room and floor heading change together")
	manager.change_stage("res://levels/level_1/basement_3.tscn", "f3_start", false)
	stage = await loaded("res://levels/level_1/basement_3.tscn")
	stage.player.set_physics_process(false)
	await place(stage.get_node("AreaNames/Boss").source_bounds.global_position - Vector3.UP * 0.8)
	await settle()
	check(stage.get_node("AreaNameHUD").current_name == "Điện Hắc Tiên", "Basement B3 boss room has stage-local name")
	# Castle B2 reuses all five native combat room shapes; secrets stay hidden.
	for name in ["hall", "armory", "archives", "observatory", "sanctum"]: manager.flags["castle_b2_" + name] = true
	manager.change_stage("res://levels/level_1/castle_b2.tscn", "castle_b2_start", false)
	stage = await loaded("res://levels/level_1/castle_b2.tscn")
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	var hud = stage.get_node("AreaNameHUD")
	for name in ["Hall", "Armory", "Archives", "Observatory", "Sanctum"]:
		var bounds = stage.get_node("Rooms/%s/Trigger/CollisionShape3D" % name)
		await place(bounds.global_position - Vector3.UP * 0.8)
		await settle()
		check(hud.current_name == stage.get_node("AreaNames/" + name).display_name, "Castle B2 " + name + " actual room name")
	await capture("area-castle-b2")
	check(stage.find_children("Sign05", "Label3D", true, false).is_empty(), "Castle room world name tag removed")
	check(stage.has_node("World/Sign04") and stage.has_node("SkyAscent/SummitSunArch/MistHint"), "F ascent and mist action hints retained")
	# Bounds height rejects another physical floor; Stage transition owns HUD lifetime.
	var region = stage.get_node("AreaNames/Hall")
	stage.player.global_position.y += 20
	check(not region.contains_actor(stage.player), "room naming rejects a different floor height")
	var prior = weakref(hud)
	manager.change_stage("res://levels/level_1/castle_summit.tscn", "summit_from_b2", false)
	stage = await loaded("res://levels/level_1/castle_summit.tscn")
	await settle()
	check(prior.get_ref() == null and stage.get_node("AreaNameHUD").current_name == "Đỉnh tháp", "scene transition frees prior HUD and shows summit name")
	print("N195_CHECKS=", checks, " FAILURES=", failures)
	quit(0 if failures == 0 else 1)
