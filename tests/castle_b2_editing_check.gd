extends SceneTree
var manager: Node
var checks := 0
var failures := 0
const EDITED := "res://levels/level_1/castle_b2_editor_fixture.tscn"
func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(120,true,false,true).timeout
	quit(2)
func ticks(n := 3) -> void:
	for i in n:
		await physics_frame
		await process_frame
func check(okay: bool, label: String) -> void:
	checks += 1
	if not okay: failures += 1
	print("PASS " if okay else "FAIL ",label)
func loaded(path: String) -> Node:
	for i in 3600:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks()
			return manager.current_stage
		await process_frame
	check(false,"load edited scene")
	quit(2)
	return null
func probe(stage: Node, expected: bool) -> void:
	var actor = stage.player
	actor.set_physics_process(false)
	for height in [1.2,6.0]:
		actor.global_position = Vector3(201,height,198)
		await ticks()
		check(actor.test_move(actor.global_transform,Vector3(0,0,4)) == expected,"painted wall collision at height"+str(height)+" expected="+str(expected))
func run() -> void:
	if not "N184" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n184-editing.json"
	manager.reset()
	for id in ["hall","armory","archives","observatory","sanctum"]: manager.flags["castle_b2_"+id] = true
	manager.change_stage(EDITED,"",false)
	var stage = await loaded(EDITED)
	if stage == null: return
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	check(stage.get_node("World/Floor").get_cell_item(Vector3i(100,0,100)) == 26,"editor-painted floor survives runtime load")
	var walls: GridMap = stage.get_node("World/WallsNorthSouth")
	check(walls.get_cell_item(Vector3i(100,0,100)) == 0,"editor-painted wall survives runtime load")
	check(walls.get_node("PaintedWallSafety").get_child_count() == walls.get_used_cells().size(),"upper safety follows every painted wall cell")
	var blocked = stage.get_node("Pathfinder")._blocked_cells()
	check(blocked.has(Vector3i(100,0,100)) and blocked.has(Vector3i(100,0,99)),"native path graph excludes both sides of painted wall")
	var controller = stage.get_node("TowerAscent")
	check(controller.route.size() == controller.route_points.get_child_count(),"ordered editable markers supply all stair route points")
	check(controller.route[1] == controller.route_points.get_child(1).global_position,"editor-moved route marker supplies runtime position")
	check(controller.route[-1]+Vector3.UP*0.2 == stage.get_node("Transitions/FromSummit/Spawn").global_position,"return spawn follows edited route endpoint")
	check(stage.get_node("TowerFlights").get_child_count() == 12,"twelve saved stair/landing GridMaps")
	for map in stage.get_node("TowerFlights").get_children():
		check(map is GridMap and map.visible and map.get_used_cells().size() == 1,"editable visible stair module "+str(map.name))
		var mesh: Mesh = map.mesh_library.get_item_mesh(map.get_cell_item(Vector3i.ZERO))
		var bounds := mesh.get_aabb()
		check(bounds.size.x > 0 and bounds.size.x < 30 and bounds.size.y > 0 and bounds.size.y < 12 and bounds.size.z > 0 and bounds.size.z < 16,"stair visual stays within its physical module "+str(map.name))
	stage.player.global_position = controller.route[0]+Vector3.UP*0.2
	stage.camera_rig.snap_to_target()
	await ticks(5)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://n184-gridmap-stairs.png")
	await probe(stage,true)
	# Re-save another edited copy before it enters the tree: no runtime HUD/FX baked.
	var modified: Node = load(EDITED).instantiate()
	modified.get_node("World/WallsNorthSouth").set_cell_item(Vector3i(100,0,100),-1)
	var packed := PackedScene.new()
	check(packed.pack(modified) == OK,"edited copy repacks successfully")
	check(ResourceSaver.save(packed,"user://n184-removed-wall.tscn") == OK,"edited copy saves successfully")
	modified.free()
	manager.change_stage("user://n184-removed-wall.tscn","",false)
	stage = await loaded("user://n184-removed-wall.tscn")
	if stage == null: return
	check(stage.get_node("World/WallsNorthSouth").get_cell_item(Vector3i(100,0,100)) == -1,"erased wall remains erased after save/load")
	check(stage.get_node("World/Floor").get_cell_item(Vector3i(100,0,100)) == 26,"floor paint retained independently")
	await probe(stage,false)
	print("N184_EDITING_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
