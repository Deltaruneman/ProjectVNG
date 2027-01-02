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
	# Keep Castle B2's arrival/room-clear dialogue from pausing the native
	# gate-raising animation while this fixture checks the route above it.
	for aside in ["castle_b2","Hall","Armory","Archives","Observatory","Sanctum"]:
		GameManager.flags["story_aside_"+aside] = true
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
	check(trail.points.size() > 12 and trail.points.size() <= trail.LIMIT,"connected B2 trail extends past the old twelve-point limit")
	var route_path: PackedVector3Array = stage.get_node("B2/Pathfinder").find_path(stage.player.global_position,route.current_target.global_position)
	check(trail.points[-1].distance_to(route_path[-1]) < 3.1,"B2 trail reaches its actual objective approach")
	var fog := stage.get_node("ExplorationFog")
	fog._scan_visuals()
	check(not fog._visuals.has(trail.get_child(0)),"trail keeps nearby guidance fog exclusion")
	var map := stage.get_node("MiniMapHUD").get_child(0)
	await frames(130)
	check(map.size.x >= 64 and map.size.x <= 80 and map.size.y >= 48 and map.size.y <= 62,"compact minimap has sleek modern footprint")
	check(ART.minimap_frame() != null and ART.worldmap_frame() != null and ART.icon("merchant") != null and ART.icon("boss_necromancer") != null,"generated map frames and extra marker atlas load")
	check(map._arrow.visible and map._arrow.texture == ART.icon("player"),"player icon is live")
	await shot("b2-compact")
	map._toggle_map()
	await frames(8)
	check(map.expanded and map.size.x <= 360 and map.size.y <= 230 and map._area.has_point(map._arrow.position),"expanded map is balanced and contains live player")
	await shot("b2-expanded")
	map._toggle_map()
	var corner := PackedVector3Array([Vector3(0,1,0),Vector3(3,1,0),Vector3(3,1,4)])
	trail.set_path(corner,corner[0])
	var corners_ok := true
	for at: Vector3 in trail.points:
		corners_ok = corners_ok and (absf(at.z) < 0.01 or absf(at.x-3) < 0.01)
	check(corners_ok and trail.points.size() >= 6,"trail follows both legs of a corner without diagonal shortcuts")
	var pool := trail.get_child_count()
	for i in 30:
		trail.set_path(corner,corner[0])
	check(trail.get_child_count() == pool,"path updates reuse the existing sprite pool")
	var long_path := PackedVector3Array([Vector3(0,1,0),Vector3(0,1,300),Vector3(300,1,300)])
	trail.set_path(long_path,long_path[0])
	check(trail.points.size() <= trail.LIMIT and trail.points[-1].distance_to(long_path[-1]+Vector3.UP*0.09)<0.001,"very long trail adapts spacing and reaches its endpoint within the pool limit")
	var bent := true
	for point: Vector3 in trail.points:
		bent = bent and (absf(point.x)<0.01 or absf(point.z-300)<0.01)
	check(bent,"long trail keeps its right-angle bend instead of cutting the corner")
	trail.set_path(PackedVector3Array([Vector3(0,1,0),Vector3(0.2,1,0)]),Vector3(0,1,0))
	check(trail.points.size()==1 and trail.points[0].distance_to(Vector3(0.2,1.09,0))<0.001,"short final approach still displays its destination")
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
	check(trail.points.size() > 0 and trail.points.size() <= trail.LIMIT,"full trail rebuilds for the new native target")
	GameManager.change_stage(BASE + "castle.tscn","castle_from_garden",false)
	await travel("castle")
	stage.player.invincible = true
	await frames(20)
	var castle_route := stage.get_node("RouteGuide")
	check(castle_route._arrow.material_override.albedo_texture == ART.SHEET,"Castle shares generated navigation art")
	var castle_trail: Node3D = castle_route._arrow.get_node("NavigationTrail")
	check(castle_trail.points.size()>3,"Castle uses its connected path beyond the old short bearing trail")
	if not castle_trail.points.is_empty():
		print("CASTLE_TRAIL_END ",castle_trail.points[-1]," GOAL ",castle_route._objective().global_position)
	await shot("castle")
	GameManager.flags["castle_executioner_defeated"] = true
	GameManager.change_stage(BASE + "castle.tscn","castle_f2_start",false)
	await travel("castle")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	castle_route = stage.get_node("RouteGuide")
	castle_route._process(0.25)
	castle_trail = castle_route._arrow.get_node("NavigationTrail")
	check(castle_trail.points.size()>3,"Castle F2 also uses the connected route")
	await shot("castle-f2")
	GameManager.change_stage(BASE + "castle_b2.tscn","",false)
	await travel("castle_b2")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	castle_route = stage.get_node("RouteGuide")
	castle_route._process(0.25)
	castle_trail = castle_route._arrow.get_node("NavigationTrail")
	check(castle_trail.points.size()>3,"Castle B2 painted-wall graph supplies a full route")
	await shot("castle-b2")
	for tower_name in castle_route.B2_ROOMS:
		stage.get_node("Rooms/"+tower_name)._complete(false)
	# Gate collision toggles are deferred to the idle/message flush, which may
	# follow several physics ticks in one rendered frame during scene loading.
	for gate_frame in 120:
		await get_tree().process_frame
		if stage.tower_passage_open(): break
	for tower_name in castle_route.B2_ROOMS:
		print("TOWER_ROOM ",tower_name," cleared=",stage.get_node("Rooms/"+tower_name).is_cleared)
	print("TOWER_GATE open=",stage.get_node("TowerGate").is_open," disabled=",stage.get_node("TowerGate")._shape.disabled)
	check(stage.tower_passage_open(),"native B2 completion opens the tower route")
	var climb: PackedVector3Array = stage.get_node("TowerAscent").route
	await place(climb[0] + Vector3.BACK * 4.0)
	var tower: PackedVector3Array = castle_route._destination_path(stage.player,climb[-1])
	check(tower.size()>climb.size() and tower[-1].distance_to(climb[-1])<4.1,"tower trail includes the approach and full authored climb through the summit")
	castle_trail.set_path(tower,stage.player.global_position)
	check(castle_trail.points.size()>50 and castle_trail.points.size()<=castle_trail.LIMIT and castle_trail.points[-1].y>40,"tower trail preserves elevation and reaches the top within its pool bound")
	await shot("tower")
	for region_index in 3:
		GameManager.change_stage(BASE + PATHS[region_index] + ".tscn",["space_entry","space_archive_entry","space_bastion_entry"][region_index],false)
		await travel(PATHS[region_index])
		stage.player.invincible = true
		stage.player.set_physics_process(false)
		await frames(10)
		var chart: Control = stage._chart
		if region_index == 0:
			# The arrival film owns input and hides the chart until the reader exits.
			for i in 120:
				if stage.has_node("ChapterFilm") and not chart.visible:
					break
				await get_tree().process_frame
			var film = stage.get_node_or_null("ChapterFilm")
			check(film != null and film.key == "space_arrival" and get_tree().paused and not chart.visible, "arrival hides Space chart")
			if film != null:
				film._skip.pressed.emit()
			for i in 120:
				if chart.visible and not get_tree().paused:
					break
				await get_tree().process_frame
			check(chart.visible and not get_tree().paused and GameManager.flags.get("story_space_arrival_seen", false), "skip restores Space chart before M")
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
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(not chart.visible and not chart.expanded,"dialogue hides and closes Space chart " + str(region_index))
		stage.player.is_talking = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(chart.visible,"Space chart restores " + str(region_index))
	print("NAVIGATION_RESULT ",passed,"/",passed+failed," FAILURES=",failed)
	get_tree().quit(0 if failed == 0 else 1)
