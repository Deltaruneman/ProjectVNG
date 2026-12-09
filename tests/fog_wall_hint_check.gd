extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var prefix := "n215-after"

func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	if OS.get_cmdline_user_args().has("--baseline"): prefix = "n215-before"
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	manager.stage_changed.connect(_suppress_reward_ui)
	root.get_node("SaveSystem").save_path = "user://n215-fog-hints.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","bsm1_room2","bsm1_room3"]:
		manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	var player: Node = stage.player
	player.invincible = true
	player.set_physics_process(true)
	await ticks(30)
	var guide: Node = stage.get_node_or_null("MentorGuide")
	if guide == null: quit(2); return
	if guide.has_method("_present_hint"):
		guide._shown_hints.clear()
		guide._hint_id = ""
		guide._hint_remaining = 0.0
	guide._refresh()
	check(guide.visible, "eligible contextual hint initially displayed")
	await create_timer(2.4).timeout
	check(guide.visible, "hint remains visible before three displayed seconds")
	await create_timer(0.8).timeout
	check(not guide.visible, "whole hint card disappears after about three seconds")
	await screenshot("hint-expired")
	for i in 4: guide._refresh(); await ticks(2)
	await create_timer(0.4).timeout
	check(not guide.visible, "polling cannot re-show expired identical hint")
	var fog: Node = stage.get_node("ExplorationFog")
	var walls: GridMap = stage.get_node("B1/World/Wall")
	var helper: Node = stage.camera_rig._wall_occlusion
	var record: Dictionary = {}
	var approach := Vector3.ZERO
	var bounds := AABB()
	var nearest := INF
	# Painted wall cells can move. Keep testing the current corridor geometry,
	# selecting a real wall with authored walkable floor immediately to its north.
	for candidate: Dictionary in helper._grids[walls].records:
		var candidate_bounds: AABB = candidate.node.global_transform * candidate.node.mesh.get_aabb()
		var point := Vector3(candidate_bounds.get_center().x,player.global_position.y,candidate_bounds.get_center().z-2)
		var floor_exists := false
		for floor in fog._floors:
			if floor.points.any(func(at):return absf(at.x-point.x)<0.01 and absf(at.z-point.z)<0.01 and absf(at.y-point.y)<1): floor_exists = true; break
		var distance := point.distance_squared_to(Vector3(43,1,45))
		if floor_exists and distance < nearest:
			nearest = distance
			record = candidate
			approach = point
			bounds = candidate_bounds
	check(not record.is_empty(), "native corridor wall with adjacent floor exists")
	if record.is_empty(): quit(1); return
	await place(approach)
	player.set_physics_process(true)
	await ticks(40)
	check(fog.is_discovered(approach), "walking corridor floor is discovered")
	check(record.node.layers != 0, "structural wall bordering discovered floor stays rendered despite own collider")
	await screenshot("corridor-wall-border")
	await place(Vector3(bounds.get_center().x,approach.y,bounds.position.z-0.3))
	player.set_physics_process(false)
	await ticks(30)
	print("OCCLUDER_BLEND ",record.blend," mesh=",record.node.global_position)
	check(record.blend == 0.0 and record.material.is_empty(), "foreground low wall stays opaque without occlusion fade")
	check(not stage.camera_rig.wall_occlusion_fade_enabled and (record.node.global_transform*record.node.mesh.get_aabb()).size.y <= 1.21, "short wall replaces opacity fade")
	await screenshot("foreground-faded")
	await place(Vector3(bounds.get_center().x,approach.y,bounds.position.z-6.0))
	player.set_physics_process(false)
	await ticks(30)
	check(record.blend < 0.01, "wall remains opaque when it no longer covers Player")
	await screenshot("wall-restored")
	await place(approach)
	player.set_physics_process(false)
	var hit: KinematicCollision3D = player.move_and_collide(Vector3(0,0,3),true)
	check(hit != null, "wall remains physically solid throughout visibility/fade changes")
	var prop := MeshInstance3D.new()
	prop.mesh = BoxMesh.new()
	stage.add_child(prop)
	prop.global_position = Vector3(74,1,90)
	fog._scan_visuals()
	fog._visibility_due = true
	fog._update_visuals(0.5)
	check(prop.layers == 0 and prop.process_mode != Node.PROCESS_MODE_DISABLED, "wall border visibility does not reveal distant props or alter processing")
	var boss: Node = load("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate()
	stage.add_child(boss)
	boss.global_position = player.global_position + Vector3(21,0,0)
	await ticks(2)
	boss.set_physics_process(false)
	boss.get_node("BossPresentation").set_physics_process(false)
	fog.reveal_encounter(boss)
	guide._refresh()
	check(guide.visible and guide._context_label.text.contains("DEMON SLIME"), "distinct newly eligible boss hint appears after earlier hint expired")
	await screenshot("new-boss-hint")
	await create_timer(3.3).timeout
	check(not guide.visible, "boss hint also disappears after three seconds")
	boss.queue_free()
	await ticks(20)
	guide._refresh()
	check(not guide.visible, "return to previously seen generic hint does not loop")
	print("N215_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func screenshot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://" + prefix + "-" + label + ".png")


func _suppress_reward_ui(scene: Node) -> void:
	var controller := scene.get_node_or_null("ArcanaRewards")
	if controller != null: controller.set_process(false)


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
