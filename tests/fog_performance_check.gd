extends "res://tests/basement_fixture_helpers.gd"
## Run only in a disposable project with a private custom user directory.
var fog: Node
var baseline := false
var measurements: Dictionary = {}

func run() -> void:
	if not "ArcanaFogPerf-" in OS.get_user_data_dir():
		quit(3)
		return
	baseline = OS.get_cmdline_user_args().has("--baseline")
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://fog-performance.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "bsm1_room1", "bsm1_room2", "bsm1_room3"]:
		manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step": 9}
	manager.change_stage("res://levels/level_1/basement_1.tscn", "f1_start", false)
	stage = await loaded("res://levels/level_1/basement_1.tscn")
	stage.player.invincible = true
	await ticks(40)
	stage.player.set_physics_process(false)
	fog = stage.get_node("ExplorationFog")
	fog.set_process(false)
	check(not paused, "benchmark runs with game unpaused")
	benchmark()
	if not baseline:
		await dynamic_and_static_checks()
		await annex_checks()
		await distant_room_checks()
		await scenery_checks()
	FileAccess.open("user://fog-performance-results.json", FileAccess.WRITE).store_string(JSON.stringify({"baseline": baseline, "checks": checks, "failures": failures, "measurements": measurements}, "\t"))
	print("FOG_PERFORMANCE_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	quit(1 if failures else 0)

func distant_room_checks() -> void:
	var room: Node = stage.get_node("B1/Room3")
	var start: Vector3 = stage.player.global_position
	var inside: Vector3 = room.get_node("Trigger").global_position
	await place(inside)
	fog._process(0.0)
	var mode := room.process_mode
	var gate: Node3D = room.entry_gates[0]
	var opened: bool = gate.is_open
	var chest: Node = room.clear_reward.get_child(0)
	var count: int = room.enemies.get_child_count()
	check(room.is_cleared and fog.is_visible_at(inside) and chest != null, "visited cleared room has its original reward")
	for cycle in 2:
		await place(start)
		fog._process(0.0)
		check(not room.visible and not room.can_process() and not chest.can_process(), "far room and reward sleep")
		check(fog.is_discovered(inside) and not fog.is_visible_at(inside), "sleep masks floor without forgetting discovery")
		await place(gate.global_position + gate.global_position.direction_to(start) * 10.0)
		fog._process(0.0)
		check(room.visible and room.process_mode == mode and room.can_process() and fog.is_visible_at(inside), "room wakes before gate")
		await place(inside)
		fog._process(0.0)
		check(room.is_cleared and gate.is_open == opened and room.enemies.get_child_count() == count, "gate and enemies unchanged on return")
		check(room.clear_reward.get_child_count() == 1 and room.clear_reward.get_child(0) == chest and chest.can_process(), "same single reward resumes on return")

func scenery_checks() -> void:
	# Leave a visited corridor in memory while only its decorative layers sleep.
	var start: Vector3 = stage.player.global_position
	var destination := start
	for key in fog._regions.regions:
		var point: Vector3 = fog._regions.points[key]
		var id: int = fog._regions.regions[key]
		if id in fog._room_regions.values() or fog._annex_locked(point): continue
		if fog._region_bounds[id].grow(36.0).has_point(start): continue
		destination = point
		break
	check(destination != start, "found distant corridor outside cleared room sleep")
	if destination == start: return
	var prop: Node3D = load("res://levels/objects/decor/decor_prop.gd").new()
	stage.add_child(prop)
	prop.global_position = destination
	var art := MeshInstance3D.new()
	art.mesh = BoxMesh.new()
	art.layers = 5
	prop.add_child(art)
	await place(destination)
	fog._process(0.0)
	var id: int = fog._active_region
	check(art.layers == 5 and fog._render_regions.has(id), "current area retains scenery layers")
	await place(start)
	fog._process(0.0)
	check(fog._visible_regions.has(id) and fog.is_discovered(destination), "distant area remains discovered")
	check(not fog._render_regions.has(id) and art.layers == 0, "distant scenery leaves render layers")
	await place(destination)
	fog._process(0.0)
	check(art.layers == 5 and fog._render_regions.has(id), "return restores original scenery layers")
	prop.queue_free()

func benchmark() -> void:
	for i in 30: fog._process(1.0 / 60.0)
	var samples: Array[float] = []
	for batch in 7:
		fog._save_timer = 0.0
		fog._dirty = false
		var start := Time.get_ticks_usec()
		for frame in 120: fog._process(1.0 / 60.0)
		samples.append(float(Time.get_ticks_usec() - start) / 120.0)
	var sorted := samples.duplicate()
	sorted.sort()
	var cells := 0
	for floor in fog._floors: cells += floor.points.size()
	measurements = {"scene": stage.scene_file_path, "samples_usec_per_call": samples, "median_usec_per_call": sorted[3], "calls_per_batch": 120, "floor_cells": cells, "visuals": fog._visuals.size()}
	if not baseline:
		measurements["static_visuals"] = fog._static_visuals.size()
		measurements["dynamic_visuals"] = fog._dynamic_visuals.size()
	print("FOG_BENCHMARK ", JSON.stringify(measurements))

func dynamic_and_static_checks() -> void:
	check(fog._static_visuals.size() > 100, "authored walls/decor use static cache")
	var shown: Vector3 = stage.player.global_position
	var hidden := Vector3.ZERO
	for key in fog._regions.points:
		var point: Vector3 = fog._regions.points[key]
		if fog._regions.regions.has(key) and not fog.is_content_visible_at(point) and not fog._annex_locked(point):
			hidden = point + Vector3.UP * 0.5
			break
	check(hidden != Vector3.ZERO, "unentered unlocked region exists")
	var enemy: Node3D = load("res://scenes/enemies/arcane/evil_wizard_1.tscn").instantiate()
	stage.add_child(enemy)
	enemy.global_position = hidden
	enemy.set_physics_process(false)
	var bullet := MeshInstance3D.new()
	bullet.mesh = SphereMesh.new()
	bullet.layers = 5
	stage.get_node("Bullets").add_child(bullet)
	bullet.global_position = hidden
	var light := OmniLight3D.new()
	light.layers = 3
	light.light_cull_mask = 7
	bullet.add_child(light)
	await ticks(2)
	fog._process(1.0 / 60.0)
	check(bullet.layers == 0 and light.light_cull_mask == 0 and enemy.get_node("Sprite3D").layers == 0, "deferred spawn registration hides unseen mesh/light/enemy")
	for destination: Vector3 in [shown, hidden, shown]:
		bullet.global_position = destination
		enemy.global_position = destination
		fog._scan_timer = 0.5
		fog._process(1.0 / 60.0)
		var visible: bool = fog.is_content_visible_at(destination)
		check((bullet.layers == 5) == visible and (light.light_cull_mask == 7) == visible and (enemy.get_node("Sprite3D").layers != 0) == visible and bool(enemy.get_meta("mentor_fog_hidden", false)) != visible, "moving content and targeting update before next static scan")
		assert_full_refresh_parity("moving content")
	bullet.global_position = hidden
	fog._process(0.0)
	bullet.reparent(stage)
	await ticks(2)
	fog._process(0.0)
	bullet.global_position = shown
	fog._process(0.0)
	check(bullet.layers == 5 and light.layers == 3 and light.light_cull_mask == 7, "hidden content reparent preserves original render/light masks")
	var prop: Node3D = load("res://levels/objects/decor/decor_prop.gd").new()
	stage.add_child(prop)
	prop.global_position = shown
	var art := MeshInstance3D.new()
	art.mesh = BoxMesh.new()
	prop.add_child(art)
	await ticks(2)
	fog._process(0.0)
	check(fog._static_visuals.has(art) and not fog._dynamic_visuals.has(art), "static decoration registered separately")
	prop.hide()
	check(fog._visibility_due, "hidden parent invalidates static wall support")
	fog._process(0.0)
	check(not art.is_visible_in_tree(), "fog does not show authored hidden parent")
	prop.show()
	prop.global_position = hidden
	fog._scan_timer = 0.0
	fog._process(0.0)
	check(art.layers == 0, "fallback scan detects repositioned static decoration")
	assert_full_refresh_parity("repositioned static decoration")
	var dynamic_count: int = fog._dynamic_visuals.size()
	bullet.queue_free()
	enemy.queue_free()
	prop.queue_free()
	await ticks(2)
	fog._process(0.0)
	check(fog._dynamic_visuals.size() < dynamic_count and not fog._visibility_due, "freed content removed and static invalidation consumed")
	assert_full_refresh_parity("content removal")
	await capture("fog-optimized-B1")

func annex_checks() -> void:
	manager.flags["orbit_boss_defeated"] = true
	manager.flags["story_void_descent"] = true
	manager.flags["b2_secret_warden_clear"] = false
	await ticks(2)
	fog._process(0.0)
	var annex_region := -1
	for id in fog._annex_regions:
		annex_region = id
		break
	check(annex_region >= 0, "annex region exists")
	if annex_region < 0: return
	# Existing visited history must stay hidden while locked, then restore without
	# player movement when the existing story unlock flag changes.
	fog._visited_seeds[fog._regions.seed_key(annex_region)] = true
	manager.flags[fog._visited_key] = fog._visited_seeds
	fog._process(0.0)
	check(annex_alpha(annex_region, 1.0), "locked annex remains masked even with entered history")
	assert_full_refresh_parity("locked annex")
	manager.flags["b2_secret_warden_clear"] = true
	await ticks(2)
	fog._process(0.0)
	check(annex_alpha(annex_region, 0.0), "annex unlock refreshes mask without player movement")
	assert_full_refresh_parity("annex unlock")
	manager.flags["b2_secret_warden_clear"] = false
	await ticks(2)
	fog._process(0.0)
	check(annex_alpha(annex_region, 1.0), "annex relock restores mask")
	assert_full_refresh_parity("annex relock")

func annex_alpha(region: int, alpha: float) -> bool:
	var found := false
	for floor in fog._floors:
		for i in floor.points.size():
			var key: Vector3i = fog._regions.cell(floor.points[i])
			if fog._regions.regions.get(key, -1) != region: continue
			# Annex ownership can cover only part of a connected region. The
			# public side must retain its existing visibility while locked.
			if not fog._annex_cells.has(key) and not fog._annex_side(floor.points[i]): continue
			found = true
			if not is_equal_approx(float(floor.alpha[i]), alpha): return false
	return found

func snapshot() -> Array:
	var state: Array = []
	for visual in fog._visuals:
		state.append([visual.get_instance_id(), visual.layers, visual.light_cull_mask if visual is Light3D else 0])
	for floor in fog._floors:
		state.append(floor.alpha.duplicate())
		state.append(floor.mask_image.get_data())
	state.append(fog._visible_wall_floor.duplicate())
	return state

func assert_full_refresh_parity(label: String) -> void:
	var before := snapshot()
	fog._visibility_due = true
	fog._update_visuals(0.0)
	check(snapshot() == before, label + " matches forced full visibility/floor-mask refresh")

func _quiet(scene: Node) -> void:
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)
