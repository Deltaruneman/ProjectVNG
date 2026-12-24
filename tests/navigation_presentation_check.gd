extends "res://tests/space_regions_check.gd"
const ART := preload("res://ui/navigation_art.gd")
var pictures := "res://navigation-check-"

func shot(key: String) -> void:
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(pictures + key + ".png") == OK,"saved " + key)

func _quiet(scene: Node) -> void:
	var story := scene.get_node_or_null("BasementStory")
	if story:
		story.set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)

func run() -> void:
	get_window().size = Vector2i(1152,648)
	SaveSystem.save_path = "user://navigation-presentation-check.json"
	GameManager.reset()
	GameManager._booted = true
	get_tree().current_scene = null
	GameManager.stage_changed.connect(_quiet)
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b2_clear","story_castle_first_arrival_seen","story_garden_first_arrival_seen"]:
		GameManager.flags[flag] = true
	GameManager.flags["b1_practice_v2"] = {"step":9}
	check(ART.SHEET.get_size() == Vector2(512,512),"navigation atlas imports at bounded 512px resolution")
	GameManager.change_stage(BASE + "basement_2.tscn", "f2_start", false)
	await travel("basement_2")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	await place(Vector3(-13,1,13))
	var route := stage.get_node("RouteGuide")
	route._update_goal()
	check(route._arrow.visible and route.current_target.name == "Main1","B2 keeps native first goal")
	check(route._arrow.material_override.albedo_texture == ART.SHEET and route._arrow.material_override.uv1_scale == Vector3(0.25,0.25,1),"generated gold arrow uses correct spatial atlas UVs")
	check(route._arrow.material_override.no_depth_test and not route._door.material_override.no_depth_test,"arrow and goal preserve depth policies")
	var trail: Node3D = route._arrow.get_node("NavigationTrail")
	check(trail.points.size() > 2 and trail.points.size() <= 12 and trail.get_child_count() == 12,"connected B2 trail uses a bounded reusable pool")
	var fog := stage.get_node("ExplorationFog")
	fog._scan_visuals()
	check(not fog._visuals.has(trail.get_child(0)),"trail keeps nearby guidance fog exclusion")
	var map := stage.get_node("MiniMapHUD").get_child(0)
	await frames(130)
	check(map.size.x >= 98 and map.size.y >= 80,"compact minimap has readable footprint")
	check(map._arrow.visible and map._arrow.texture == ART.icon("player"),"player icon is live")
	await shot("b2-compact")
	map._toggle_map()
	await frames(8)
	check(map.expanded and map._area.has_point(map._arrow.position),"expanded map contains live player")
	await shot("b2-expanded")
	map._toggle_map()
	var corner := PackedVector3Array([Vector3(0,1,0),Vector3(3,1,0),Vector3(3,1,4)])
	trail.set_path(corner,corner[0])
	var corners_ok := true
	for at: Vector3 in trail.points:
		corners_ok = corners_ok and (absf(at.z) < 0.01 or absf(at.x-3) < 0.01)
	check(corners_ok and trail.points.size() >= 6,"trail follows both legs of a corner without diagonal shortcuts")
	for i in 30:
		trail.set_path(corner,corner[0])
	check(trail.get_child_count() == 12,"path updates do not allocate new sprites")
	route._update_goal()
	stage.player.is_talking = true
	route._update_goal()
	check(not route._arrow.visible and not trail.is_visible_in_tree(),"dialogue suppresses arrow and inherited trail")
	stage.player.is_talking = false
	stage.player.health = 0
	route._update_goal()
	check(not route._arrow.visible and not trail.is_visible_in_tree(),"death suppresses trail")
	stage.player.health = 5
	get_tree().paused = true
	route._process(0.016)
	check(not route._arrow.visible,"pause suppresses route")
	get_tree().paused = false
	var room := stage.get_node("B2/Room1")
	room._locked_in = true
	route._process(0.25)
	check(not route._arrow.visible and not trail.is_visible_in_tree(),"engaged combat suppresses trail")
	room._locked_in = false
	route._process(0.25)
	check(route._arrow.visible,"route restores after suppression")
	stage.get_node("B2/Room1")._complete(false)
	await frames(3)
	await place(Vector3(27,1,11))
	route._process(0.25)
	check(route.current_target.name == "Main2" and route._arrow.visible,"native room completion advances arrow target")
	check(trail.points.size() > 0 and trail.points.size() <= 12,"trail rebuilds for the new native target")
	GameManager.change_stage(BASE + "castle.tscn","castle_from_garden",false)
	await travel("castle")
	stage.player.invincible = true
	await frames(20)
	var castle_route := stage.get_node("RouteGuide")
	check(castle_route._arrow.material_override.albedo_texture == ART.SHEET,"Castle shares generated navigation art")
	check(castle_route._arrow.get_node("NavigationTrail").points.size() <= 3,"Castle bearing trail remains short")
	await shot("castle")
	for region_index in 3:
		GameManager.change_stage(BASE + PATHS[region_index] + ".tscn",["space_entry","space_archive_entry","space_bastion_entry"][region_index],false)
		await travel(PATHS[region_index])
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		await frames(10)
		var chart: Control = stage._chart
		check(chart.get_parent().layer == 28,"expanded Space chart renders above gameplay HUD " + str(region_index))
		check(not chart.expanded,"Space starts compact " + str(region_index))
		var fits := true
		for rect: Rect2 in stage.data.rects:
			fits = fits and chart._area.grow(0.01).has_point(chart._point(rect.position)) and chart._area.grow(0.01).has_point(chart._point(rect.end))
		check(fits,"all authored islands fit inside chart " + str(region_index))
		await shot("space-" + str(region_index))
		var input := InputEventKey.new()
		input.pressed = true
		input.keycode = KEY_M
		input.physical_keycode = KEY_M
		chart._unhandled_key_input(input)
		await frames(3)
		check(chart.expanded,"M expands Space chart " + str(region_index))
		if region_index == 2:
			check(chart.expanded,"expanded capture is an actual open chart")
			await shot("space-expanded")
			get_window().size = Vector2i(648,1152)
			await frames(10)
			check(chart.get_viewport_rect().encloses(Rect2(chart.position,chart.size)),"portrait expanded chart stays on screen")
			await shot("space-portrait")
			get_window().size = Vector2i(1152,648)
			await frames(8)
		stage.player.is_talking = true
		await frames(3)
		check(not chart.visible and not chart.expanded,"dialogue hides and closes Space chart " + str(region_index))
		stage.player.is_talking = false
		await frames(3)
		check(chart.visible,"Space chart restores " + str(region_index))
	print("NAVIGATION_RESULT ",passed,"/",passed+failed," FAILURES=",failed)
	get_tree().quit(0 if failed == 0 else 1)
