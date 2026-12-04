extends "res://tests/weapon_combo_check.gd"

var rig: CameraRig

func _ready() -> void:
	if not "N201" in OS.get_user_data_dir():
		get_tree().quit(2)
		return
	run_range_checks.call_deferred()

func active_window() -> bool:
	for i in 90:
		await frames(1)
		if player.fsm.current_state == state and bool(state.get("_hit_active")):
			return true
	return false

func footprint_matches(shape: CollisionShape3D, mesh: MeshInstance3D) -> bool:
	var size := (shape.shape as BoxShape3D).size
	var plane := mesh.mesh as PlaneMesh
	if not plane.size.is_equal_approx(Vector2(size.x, size.z)):
		return false
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var actual := mesh.global_transform * Vector3(x * plane.size.x * 0.5, 0, z * plane.size.y * 0.5)
			var expected := shape.global_transform * Vector3(x * size.x * 0.5, -size.y * 0.5 + 0.025, z * size.z * 0.5)
			if actual.distance_to(expected) > 0.001:
				return false
	return true

func bright_blade_width(mesh: MeshInstance3D) -> float:
	var material := mesh.material_override as ShaderMaterial
	var texture := material.get_shader_parameter("slash_sheet") as Texture2D
	var frame: Vector4 = material.get_shader_parameter("frame_rect")
	var image := texture.get_image()
	var rect := Rect2i(roundi(frame.x * image.get_width()), roundi(frame.y * image.get_height()), roundi(frame.z * image.get_width()), roundi(frame.w * image.get_height()))
	var first := rect.size.y
	var last := -1
	for y in rect.size.y:
		for x in rect.size.x:
			var pixel := image.get_pixel(rect.position.x + x, rect.position.y + y)
			if pixel.a >= 0.55 and pixel.g >= 0.62 and pixel.b >= 0.78:
				first = mini(first, y)
				last = maxi(last, y)
	return float(last - first + 1) / float(rect.size.y)

func run_range_checks() -> void:
	SaveSystem.save_path = "user://ground-element-sweep-n134-fixture.json"
	GameManager.reset()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("202735")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var ground := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 0.2, 40)
	collision.shape = box
	ground.add_child(collision)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = box.size
	floor_mesh.mesh = floor_box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("273745")
	floor_mesh.material_override = material
	ground.add_child(floor_mesh)
	ground.position.y = -0.1
	add_child(ground)
	rig = preload("res://scenes/camera/camera_rig.tscn").instantiate() as CameraRig
	add_child(rig)
	camera = rig.camera
	camera.make_current()
	# Warm the initial Player/HUD/render pipelines before timing short hit windows.
	await fresh("sword")
	rig.target = player
	rig.snap_to_target()
	Input.action_press("attack")
	await frames(25)
	Input.action_release("attack")
	await frames(65)
	var colors := {"sword": Color("ffe04a"), "axe": Color("75cfff"), "spear": Color("ff6b32"), "dagger": Color("62eacb"), "starter_blade": Color("c7e7ff")}
	var directions := {"down": Vector3.BACK, "right": Vector3.RIGHT, "up": Vector3.FORWARD, "left": Vector3.LEFT, "up_right":Vector3(1,0,-1).normalized(), "up_left":Vector3(-1,0,-1).normalized(), "down_right":Vector3(1,0,1).normalized(), "down_left":Vector3(-1,0,1).normalized()}
	for kind in ["sword", "axe", "spear", "dagger", "starter_blade"]:
		for facing: String in directions:
			await fresh(kind)
			rig.target = player
			rig.snap_to_target()
			player._melee_pointer_input = false
			player.face_movement(directions[facing])
			await frames(2)
			Input.action_press("attack")
			await frames(2)
			Input.action_release("attack")
			check(await active_window(), kind + " " + facing + " reaches real physics hit window")
			var shape := player.get_node("Direction/HitArea3D/CollisionShape3D") as CollisionShape3D
			var visual := shape.get_node_or_null("MeleeRangeFX") as Node3D
			var mesh := visual.get_node("RangeSlash") as MeshInstance3D
			check(visual.get_child_count() == 1 and absf(mesh.global_basis.y.normalized().dot(Vector3.UP)) > 0.999, kind + " " + facing + " uses exactly one horizontal slash plane")
			var fx_material := mesh.material_override as ShaderMaterial
			check((fx_material.get_shader_parameter("range_tint") as Color).is_equal_approx(colors[kind]), kind + " " + facing + " uses actual equipped elemental color")
			check(bright_blade_depth(mesh) >= 0.90, kind + " " + facing + " bright blade also covers actual hitbox depth")
			check(bright_blade_width(mesh) >= 0.9, kind + " " + facing + " bright blade covers at least90 percent of hitbox width")
			check(visual.visible and float(fx_material.get_shader_parameter("strength")) == 1, kind + " " + facing + " slash is bright only at confirmed active window")
			check(footprint_matches(shape, mesh), kind + " " + facing + " visual corners match actual hitbox width/reach/rotation")
			check(player.forward().dot(directions[facing]) > 0.99, kind + " " + facing + " visual follows the committed attack direction")
			if kind == "sword":
				await capture("range-sword-" + facing)
			elif facing == "right":
				await capture("range-" + kind)
	# Changing reach enchant before entry must stretch the same real footprint.
	await fresh("spear")
	rig.target = player
	rig.snap_to_target()
	GameManager.inventory.items[GameManager.inventory.equipped.main].enchants["reach"] = 3
	player._melee_pointer_input = false
	player.face_movement(Vector3.RIGHT)
	await frames(2)
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	check(await active_window(), "enchanted spear reaches active window")
	var shape := player.get_node("Direction/HitArea3D/CollisionShape3D") as CollisionShape3D
	var visual := shape.get_node("MeleeRangeFX") as Node3D
	var mesh := visual.get_node("RangeSlash") as MeshInstance3D
	check(footprint_matches(shape, mesh) and shape.scale.z > 1.3, "range enchant automatically expands slash with real hitbox")
	await capture("range-enchanted-spear")
	var shader_material := mesh.material_override as ShaderMaterial
	var frame_before: Vector4 = shader_material.get_shader_parameter("frame_rect")
	await frames(2)
	check(shader_material.get_shader_parameter("frame_rect") != frame_before, "slash atlas visibly advances through sweep frames")
	frame_before = shader_material.get_shader_parameter("frame_rect")
	get_tree().paused = true
	await get_tree().create_timer(0.08, true).timeout
	check(shader_material.get_shader_parameter("frame_rect") == frame_before, "pause freezes slash animation with attack timeline")
	get_tree().paused = false
	player.stamina = Player.MAX_STAMINA
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	check(player.fsm.current_state == player.fsm.states.dash and not visual.visible, "dash cancellation immediately hides range slash")
	await fresh("sword")
	rig.target = player
	rig.snap_to_target()
	player._melee_pointer_input = false
	Input.action_press("attack")
	var idle_visible := false
	var max_nodes := 0
	var seen_active := false
	for i in 150:
		await frames(1)
		var nodes := player.find_children("MeleeRangeFX", "Node3D", true, false)
		max_nodes = maxi(max_nodes, nodes.size())
		if not nodes.is_empty():
			idle_visible = idle_visible or (nodes[0].visible and player.fsm.current_state != state)
			seen_active = seen_active or nodes[0].visible
	Input.action_release("attack")
	await frames(75)
	check(seen_active and max_nodes == 1, "held attacks reuse one range effect without accumulating meshes")
	check(not idle_visible and not player.get_node("Direction/HitArea3D/CollisionShape3D/MeleeRangeFX").visible, "release/combo end hides the range instead of leaving a damage indicator")
	# Every native active texture frame gets both axes measured, not only its plane corners.
	var visual_range = player.get_node("Direction/HitArea3D/CollisionShape3D/MeleeRangeFX")
	var atlas_rows: Array = []
	for index in range(1,12):
		visual_range._set_frame((float(index)+0.5)/visual_range._frames.get_animation_speed("default"))
		var frame_mesh = visual_range.get_node("RangeSlash")
		var depth := bright_blade_depth(frame_mesh)
		check(depth >= 0.90,"opaque blade depth matches footprint in frame "+str(index))
		atlas_rows.append({"frame":index,"depth_coverage":depth})
	var data := FileAccess.open("user://n201-blade-coverage.json",FileAccess.WRITE)
	data.store_string(JSON.stringify(atlas_rows,"  "))
	print("GROUND_ELEMENT_SWEEP_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func bright_blade_depth(mesh: MeshInstance3D) -> float:
	var material := mesh.material_override as ShaderMaterial
	var image := (material.get_shader_parameter("slash_sheet") as Texture2D).get_image()
	var frame: Vector4 = material.get_shader_parameter("frame_rect")
	var rect := Rect2i(roundi(frame.x*image.get_width()),roundi(frame.y*image.get_height()),roundi(frame.z*image.get_width()),roundi(frame.w*image.get_height()))
	var first := rect.size.x
	var last := -1
	for y in rect.size.y:
		for x in rect.size.x:
			var pixel := image.get_pixel(rect.position.x+x,rect.position.y+y)
			if pixel.a >= 0.55 and pixel.g >= 0.62 and pixel.b >= 0.78: first = mini(first,x); last = maxi(last,x)
	return float(last-first+1)/float(rect.size.x)

func fresh(kind: String) -> void:
	Input.action_release("attack")
	if is_instance_valid(player):
		for frame in 180:
			if player.fsm.current_state == player.fsm.states.idle: break
			await frames(1)
		# Let native transient sound/feedback callbacks finish before destroying this actor.
		await frames(40)
	await super.fresh(kind)
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
