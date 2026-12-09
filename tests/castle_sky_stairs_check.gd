extends SceneTree
var manager: Node
var stage: Node
var checks := 0
var failures := 0
const B2 := "res://levels/level_1/castle_b2.tscn"
func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(120,true,false,true).timeout
	quit(2)
func ticks(count := 3) -> void:
	for i in count:
		await physics_frame
		await process_frame
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://n185-"+label+".png")
func pose(at: Vector3,label: String) -> void:
	stage.player.global_position = at
	stage.player.velocity = Vector3.ZERO
	stage.player.invincible = true
	stage.player.fsm.change_state(stage.player.fsm.states.idle)
	stage.camera_rig.snap_to_target()
	await ticks(100)
	await capture(label)
func run() -> void:
	if not "N185" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n185-scenery.json"
	manager.reset()
	for id in ["hall","armory","archives","observatory","sanctum"]:
		manager.flags["castle_b2_"+id] = true
		manager.flags["chest_loot:castle_b2_"+id] = {"items":[],"claimed":["0","1","2","3","4","5","6","7","8","9"]}
	manager.change_stage(B2,"",false)
	for i in 2400:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == B2 and not manager.is_changing(): break
		await process_frame
	stage = manager.current_stage
	if stage == null:
		quit(2)
		return
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	var sky = stage.get_node("SkyAscent")
	check(sky.get_node("CloudSea").mesh_library.resource_path.ends_with("cloud_tiles.tres"),"cloud GridMap library is an editable external resource")
	check(stage.get_node("TowerFlights/Flight3_tiles").mesh_library.resource_path.ends_with("heaven_stair_tiles.tres"),"polished stair library is an editable external resource")
	var edited: Node = load(B2).instantiate()
	edited.get_node("SkyAscent/CloudSea").set_cell_item(Vector3i(100,0,100),2)
	var packed := PackedScene.new()
	check(packed.pack(edited) == OK and ResourceSaver.save(packed,"user://n185-sky-edit.tscn") == OK,"edited sky scene saves without a layout generator")
	edited.free()
	var restored: Node = load("user://n185-sky-edit.tscn").instantiate()
	check(restored.get_node("SkyAscent/CloudSea").get_cell_item(Vector3i(100,0,100)) == 2 and restored.get_node("SkyAscent").reflection_probe == restored.get_node("SkyAscent/SkyReflection"),"cloud paint and reflection references survive scene save/reopen")
	restored.free()
	var old: MeshLibrary = load("res://levels/level_1/castle_b2/stair_tiles.tres")
	for map: GridMap in stage.get_node("TowerFlights").get_children():
		var id := map.get_cell_item(Vector3i.ZERO)
		var before := old.get_item_shapes(id)
		var after := map.mesh_library.get_item_shapes(id)
		var equal := before.size() == after.size()
		for j in range(0,before.size(),2): equal = equal and before[j].size.is_equal_approx(after[j].size) and before[j+1].is_equal_approx(after[j+1])
		check(equal,"original stair physics preserved "+str(map.name))
		check(map.get_node("CloudBed").collision_layer == 0,"underfoot cloud decoration adds no blocker "+str(map.name))
	check(sky.get_node("CloudSea").collision_layer == 0 and sky.get_node("CloudHorizon").collision_layer == 0,"cloud banks noncolliding")
	check(stage.get_node("Rooms").get_child_count() == 5 and stage.get_node("SecretRooms").get_child_count() == 4,"native rooms/secret vaults retained")
	await pose(Vector3(20,1.2,76),"entry")
	check(sky._blend == 0.0,"castle entry retains its original background")
	await pose(Vector3(40,1.2,-18),"bottom")
	check(stage.player.is_on_floor(),"sky entrance remains grounded")
	await pose(Vector3(52,21.5,-38),"middle")
	check(stage.player.is_on_floor() and sky._blend > 0.9,"middle grounded with local sky backdrop")
	await reflection_check(sky)
	var phase: float = sky._age
	var sea_at: Vector3 = sky.get_node("CloudSea").position
	paused = true
	await create_timer(0.3,true,false,true).timeout
	check(sky._age == phase and sky.get_node("CloudSea").position == sea_at,"global pause freezes cosmetic cloud drift")
	paused = false
	await pose(Vector3(36,49.2,-68),"top")
	check(stage.player.is_on_floor(),"top cloud landing remains grounded")
	await pose(Vector3(20,1.2,76),"return-entry")
	check(sky._blend < 0.1,"return from sky restores castle background")
	check(not sky.reflection_probe.visible and stage.get_node("WorldEnvironment").environment.sky == sky._base_sky and stage.get_node("WorldEnvironment").environment.background_mode == sky._base_background_mode,"return restores original reflection/background state")
	print("N185_SCENERY_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func reflection_check(sky: Node) -> void:
	var environment: Environment = stage.get_node("WorldEnvironment").environment
	check(sky.reflection_probe.visible and sky.reflection_probe.update_mode == ReflectionProbe.UPDATE_ONCE,"local sky probe settles to on-demand capture")
	check(environment.sky == sky.reflection_sky and environment.reflected_light_source == Environment.REFLECTION_SOURCE_SKY,"sky radiance supplies material reflections")
	var material: StandardMaterial3D = stage.get_node("TowerFlights/Flight3_tiles").mesh_library.get_item_mesh(4).surface_get_material(0)
	check(material.roughness < 0.25 and material.clearcoat_enabled and material.metallic > 0.1,"stairs use polished pearl PBR material")
	var roughness := material.roughness
	var metal := material.metallic
	var coat := material.clearcoat_enabled
	stage.player.set_physics_process(false)
	sky.set_process(false)
	await ticks(4)
	await RenderingServer.frame_post_draw
	var glossy := root.get_texture().get_image()
	glossy.save_png("user://n185-glossy.png")
	sky.reflection_probe.hide()
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	material.roughness = 1.0
	material.metallic = 0.0
	material.clearcoat_enabled = false
	await ticks(8)
	await RenderingServer.frame_post_draw
	var matte := root.get_texture().get_image()
	matte.save_png("user://n185-matte.png")
	var difference := 0.0
	var samples := 0
	for x in [44.0,46.0,48.0,56.0,58.0,60.0]:
		var y: float = 17.0+(x-41.8)*8.0/20.4+0.12
		var pixel: Vector2 = stage.camera_rig.camera.unproject_position(Vector3(x,y,-38))
		pixel *= Vector2(glossy.get_width(),glossy.get_height())/root.get_visible_rect().size
		if pixel.x < 2 or pixel.y < 2 or pixel.x > glossy.get_width()-3 or pixel.y > glossy.get_height()-3: continue
		for dx in range(-1,2):
			for dy in range(-1,2):
				var a := glossy.get_pixel(int(pixel.x)+dx,int(pixel.y)+dy)
				var b := matte.get_pixel(int(pixel.x)+dx,int(pixel.y)+dy)
				difference += (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))/3.0
				samples += 1
	difference /= maxf(samples,1)
	print("N185_REFLECTION_PIXEL_DELTA=",difference," SAMPLES=",samples)
	check(samples > 0 and difference > 0.015,"rendered stair surface visibly differs with sky reflections enabled")
	material.roughness = roughness
	material.metallic = metal
	material.clearcoat_enabled = coat
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	sky.reflection_probe.show()
	sky.set_process(true)
	stage.player.set_physics_process(true)
