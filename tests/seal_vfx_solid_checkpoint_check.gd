extends "res://tests/basement_fixture_helpers.gd"
const B1 := "res://levels/level_1/basement_1.tscn"
var actor: Node
var rig: Node

func run() -> void:
	if not "SealSolid" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://seal-solid.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b2_arrival","story_b3_arrival"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	manager.flags["bsm1_room1"] = true
	await boot(B1)
	var point: Area3D = stage.get_node("B1/Checkpoint_start")
	var solid: CollisionShape3D = point.get_node("SolidBody/CollisionShape3D")
	var trigger: CollisionShape3D = point.get_node("CollisionShape3D")
	var foot: CollisionShape3D = point.get_node("SolidBody/FootClearance")
	check(not solid.disabled and solid.get_parent().collision_layer == 1, "checkpoint has separate active solid collider")
	check(solid.shape.size.is_equal_approx(Vector3(1.6,2.33,1.18)), "solid collider matches measured stone mesh")
	check(trigger.shape.size.is_equal_approx(Vector3(3.2,2,3.2)) and point.collision_layer == 0 and point.collision_mask == 2, "Area save trigger remains reachable outside the foot buffer")
	check(not rig.wall_occlusion_fade_enabled, "Basement wall fade opt-in reverted")
	var stone: MeshInstance3D = point.get_node("PillarVisual")
	var rune: ShaderMaterial = point.get_node("PillarVisual/Runes").material_override
	var original := stone.material_override
	var radius: float = actor.get_node("CollisionShape3D").shape.radius
	var f_count := [0]
	point.interacted.connect(func() -> void: f_count[0] += 1)
	for outward in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		await place(point.global_position + outward * 2.5)
		var action := "right" if outward.x < 0 else ("left" if outward.x > 0 else ("down" if outward.z < 0 else "up"))
		Input.action_press(action)
		await ticks(40)
		Input.action_release(action)
		await ticks(5)
		var extent: float = (foot.shape.size.x if outward.x != 0 else foot.shape.size.z) * 0.5 + radius - actor.get_node("CollisionShape3D").position.dot(outward)
		var distance: float = (actor.global_position-point.global_position).dot(outward)
		check(distance >= extent-0.08 and distance <= extent+0.2, "actual movement blocked at checkpoint foot buffer " + str(outward))
		check(point.overlaps_body(actor), "save Area reachable outside solid " + str(outward))
		await press_f()
		check(f_count[0] > 0 and manager.checkpoint_id == "f1_start", "native F saves outside solid " + str(outward))
		f_count[0] = 0
		check(is_equal_approx((stone.get_active_material(0) as BaseMaterial3D).albedo_color.a, point.get_node("CheckpointReadability")._alpha), "pillar follows local camera readability alpha " + str(outward))
	check(rune.shader.get_shader_uniform_list().any(func(uniform): return uniform.name == "visibility_alpha"), "rune supports checkpoint-local visibility alpha")
	check(rig._wall_occlusion._meshes.is_empty(), "no new prop fading registration remains")
	var disk: Dictionary = root.get_node("SaveSystem").load_data()
	check(disk.checkpoint == "f1_start" and disk.stage == B1, "real checkpoint save persists on disk")
	await capture("solid-checkpoint")
	await place(point.get_node("Spawn").global_position)
	await ticks(25)
	check(actor.is_on_floor() and actor.global_position.distance_to(point.global_position) > 1.5, "authored checkpoint Spawn remains safe outside solid")
	var legacy: Node3D = load("res://levels/objects/checkpoint/basement_checkpoint.tscn").instantiate()
	stage.add_child(legacy)
	check(not legacy.get_node("PillarVisual").visible and legacy.get_node("SolidBody/CollisionShape3D").disabled, "legacy hidden-pillar checkpoint has no invisible solid")
	legacy.queue_free()
	for config in [[B1,"B1"],["res://levels/level_1/basement_2.tscn","B2"]]:
		manager.flags["bsm3_boss"] = false
		await boot(config[0])
		var seal: Node3D = stage.get_node(config[1]+"/FairySeal")
		var fx: Node3D = seal.get_node("SealRunes")
		var fog: Node = stage.get_node("ExplorationFog")
		await place(seal.global_position + Vector3(3,0,0))
		await ticks(35)
		await check_background(fog,config[1])
		check(not seal.is_open and not seal._shape.disabled and seal.is_in_group("path_blockers"), config[1] + " native locked seal remains physical")
		check(fx.visible and fx.get_child_count() == ceili(seal.width / 4.0), config[1] + " public boundary shows rune loops across width")
		var sprites := fx.get_children()
		check(sprites.all(func(sprite): return sprite.is_visible_in_tree() and sprite.layers != 0 and sprite.is_playing()), config[1] + " rune/motes visible through local fog and animating")
		check(sprites.all(func(sprite): return sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST and sprite.sprite_frames.get_frame_count("default") == 96), config[1] + " exported96-frame pixel art retained")
		check(not seal._built.visible and fog._annex_gates.keys().all(func(gate): return not gate.visible), config[1] + " hidden gate/annex art stays concealed")
		check(seal.get_node("SealLabel").text == "Một sức mạnh kì lạ khiến bạn không thể bước qua" and seal.get_node("SealLabel").visible, config[1] + " exact warning retained")
		var facing: Basis = rig.camera.global_basis * Basis(Vector3.BACK, PI * 0.5)
		check(sprites.all(func(sprite): return sprite.global_basis.is_equal_approx(facing)), config[1] + " every seal effect rotated90degrees")
		var frame: int = sprites[0].frame
		await ticks(10)
		check(sprites[0].frame != frame, config[1] + " animation advances in gameplay")
		paused = true
		frame = sprites[0].frame
		await ticks(10)
		check(sprites[0].frame == frame, config[1] + " pause freezes ambient effect")
		paused = false
		Input.action_press("left")
		await ticks(36)
		Input.action_release("left")
		await ticks(4)
		check(actor.global_position.x >= seal.global_position.x + 0.3, config[1] + " real Player cannot cross locked boundary")
		await capture("seal-"+config[1]+"-locked")
		await place(seal.global_position + Vector3(23,0,0))
		await ticks(8)
		check(not fx.visible, config[1] + " remote seal effect hidden")
		await place(seal.global_position + Vector3(3,0,0))
		await ticks(8)
		check(fx.visible and fx.get_child_count() == sprites.size(), config[1] + " returning does not duplicate effects")
		manager.flags["bsm3_boss"] = true
		await ticks(10)
		check(seal.is_open and seal._shape.disabled and not fx.visible and not seal.get_node("SealLabel").visible, config[1] + " native boss unlock removes effect/warning and opens collision")
		Input.action_press("left")
		await ticks(36)
		Input.action_release("left")
		await ticks(3)
		check(actor.global_position.x < seal.global_position.x - 0.3, config[1] + " actual Player crosses existing route after unlock")
		await capture("seal-"+config[1]+"-open")
		manager.save_game()
		await boot(config[0])
		var restored: Node = stage.get_node(config[1]+"/FairySeal")
		check(restored.is_open and not restored.get_node("SealRunes").visible, config[1] + " unlocked reload has no stale VFX")
	manager.flags["story_b3_arrival"] = true
	await boot("res://levels/level_1/basement_3.tscn")
	await ticks(25)
	await check_background(stage.get_node("ExplorationFog"),"B3")
	await capture("background-B3")
	for arrival in [["res://levels/level_1/basement_2.tscn","b2_annex_from_b3","B2","b2_annex_entry"],[B1,"b1_annex_from_b2","B1","b1_annex_entry"]]:
		manager.change_stage(arrival[0],arrival[1],false)
		stage = await loaded(arrival[0])
		actor = stage.player
		actor.invincible = true
		rig = stage.camera_rig
		stage.get_node("ArcanaRewards").set_process(false)
		await ticks(60)
		var checkpoint: Node3D = stage.get_node(arrival[2]+"/Expansion/Checkpoint_entry")
		var center: Vector3 = checkpoint.to_local(actor.get_node("CollisionShape3D").global_position)
		var half: Vector3 = checkpoint.get_node("SolidBody/CollisionShape3D").shape.size * 0.5
		var r: float = actor.get_node("CollisionShape3D").shape.radius
		check(actor.is_on_floor() and (absf(center.x) >= half.x+r-0.08 or absf(center.z) >= half.z+r-0.08), arrival[1] + " named arrival settles safely outside solid pillar")
		check(manager.checkpoint_id == arrival[3] and checkpoint._is_current(), arrival[1] + " preserves native entry checkpoint")
		manager.respawn()
		stage = await loaded(arrival[0])
		actor = stage.player
		rig = stage.camera_rig
		await ticks(35)
		checkpoint = stage.get_node(arrival[2]+"/Expansion/Checkpoint_entry")
		check(actor.is_on_floor() and actor.global_position.distance_to(checkpoint.get_node("Spawn").global_position) < 0.7, arrival[1] + " native respawn uses safe checkpoint Spawn")

	print("SEAL_SOLID_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func boot(path: String) -> void:
	manager.change_stage(path,"",false)
	stage = await loaded(path)
	actor = stage.player
	rig = stage.camera_rig
	actor.invincible = true
	stage.get_node("ArcanaRewards").set_process(false)
	await ticks(12)

func _quiet(scene: Node) -> void:
	# Isolate controlled flag changes from unrelated annex-unlock story dialogue.
	var story := scene.get_node_or_null("BasementStory")
	if story != null: story.set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name == "MentorGuide": child._automatic_dialogue = false)



func check_background(fog: Node, label: String) -> void:
	check(not fog._floors.is_empty() and fog._floors.all(func(floor): return not floor.fog.visible), label + " opaque black floor covers disabled")
	var hidden := 0
	var shown := 0
	var consistent := true
	var collision_preserved := true
	var source_preserved := true
	var samples: Array[Vector2i] = []
	var camera: Camera3D = rig.camera
	var rectangle := Rect2(Vector2.ZERO,Vector2(root.size)).grow(-80)
	for floor: Dictionary in fog._floors:
		var source: MeshLibrary = floor.library
		var clipped: MeshLibrary = floor.grid.mesh_library
		collision_preserved = collision_preserved and clipped != source
		for cell in floor.grid.get_used_cells():
			var item: int = floor.grid.get_cell_item(cell)
			collision_preserved = collision_preserved and source.get_item_shapes(item) == clipped.get_item_shapes(item) and source.get_item_mesh_transform(item) == clipped.get_item_mesh_transform(item)
			var material: Material = source.get_item_mesh(item).surface_get_material(0)
			source_preserved = source_preserved and not (material is ShaderMaterial and material.shader.resource_path.ends_with("floor_visibility.gdshader"))
		for i in floor.points.size():
			var point: Vector3 = floor.points[i]
			var cell := Vector2i(floori(point.x/2),floori(point.z/2)) - (floor.mask_origin as Vector2i)
			var value: float = floor.mask_image.get_pixelv(cell).r
			consistent = consistent and is_equal_approx(value,1.0-floor.alpha[i])
			if floor.alpha[i] > 0.5:
				hidden += 1
				if not camera.is_position_behind(point):
					var screen := camera.unproject_position(point)
					if rectangle.has_point(screen): samples.append(Vector2i(screen))
			else: shown += 1
	check(consistent and hidden > 0 and shown > 0, label + " hidden floor alpha holes follow exact native visibility mask")
	check(collision_preserved, label + " floor library copies retain every used collider and item transform")
	check(source_preserved, label + " shared source floor materials unchanged")
	await RenderingServer.frame_post_draw
	var actual := root.get_texture().get_image()
	stage.hide()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var background := root.get_texture().get_image()
	stage.show()
	await ticks(3)
	var matches := 0
	for screen in samples:
		var a := actual.get_pixelv(screen)
		var b := background.get_pixelv(screen)
		if maxf(b.r,maxf(b.g,b.b)) > 0.12 and absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) < 0.04: matches += 1
	print("BACKGROUND_PIXELS ",label," matches=",matches," samples=",samples.size())
	check(matches >= 3, label + " actual concealed pixels show gameplay paint rather than black")
