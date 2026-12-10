extends "res://tests/castle_wall_foot_check.gd"
var measurements: Array[Dictionary] = []
func run() -> void:
	if not "ArcanaDoorVisibility-20261210" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://castle-door-visibility.json"
	manager.reset()
	for key in ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","castle_executioner_defeated","castle_f2_cleared","castle_f2_room_a","castle_f2_room_b","castle_f2_room_c","story_garden_first_arrival_seen"]:
		manager.flags[key] = true
	manager.change_stage(CASTLE, "", false)
	stage = await loaded(CASTLE)
	actor = stage.player
	actor.invincible = true
	await create_timer(4.0,true,false,true).timeout
	await close_reward_book()
	for form in ["neutral", "fire-tier2", "fire-tier3"]:
		if form != "neutral":
			manager.player_level = 10
			manager.skill_points = 100
			var purchases := ["form_fire","active_fire_1","active_fire_2","ultimate_fire_1"] if form == "fire-tier2" else ["active_fire_3","active_fire_4","ultimate_fire_2"]
			for key in purchases:
				check(manager.spend_skill_point(key), "native purchase " + key)
			await ticks(100)
			check(actor.get_node("ElementalAppearance")._appearance_key == ("fire:1" if form == "fire-tier2" else "fire:2"), "native evolved appearance selected " + form)
		for path in ["F1/Transitions/Door_from_garden", "F2/Transitions/Door_to_next"]:
			var door = stage.get_node(path)
			var art := door.get_node("AnimatedSprite3D") as AnimatedSprite3D
			var original := door.get_node("StaticBody3D/CollisionShape3D") as CollisionShape3D
			var foot := door.get_node_or_null("StaticBody3D/FootClearance") as CollisionShape3D
			check(foot != null and (foot.shape as BoxShape3D).size.is_equal_approx(Vector3(3.5,1.62,3.105)) and is_equal_approx(foot.position.y,0.81), str(door.id) + " low ground-anchored door buffer")
			check((original.shape as BoxShape3D).size.is_equal_approx(Vector3(2.8,3.5,0.5)) and original.position.is_equal_approx(Vector3(0,1.75,0)), str(door.id) + " original full-height door plane unchanged")
			check(not actor.sprite.no_depth_test and art.billboard == BaseMaterial3D.BILLBOARD_DISABLED and not art.no_depth_test, "native Player/door depth policy retained")
			actor.set_physics_process(false)
			actor.global_position = door.to_global(Vector3(0,0.05,4))
			actor.velocity = Vector3.ZERO
			actor.face_movement(-door.global_basis.z)
			await ticks(2)
			var hit: KinematicCollision3D = actor.move_and_collide(door.global_basis * Vector3(0,0,-6))
			check(hit != null and hit.get_collider() == door.get_node("StaticBody3D"), "native approach blocked by real door body " + str(door.id))
			actor.set_physics_process(true)
			stage.camera_rig.snap_to_target()
			await ticks(15)
			actor.set_physics_process(false)
			actor.anim_player.pause()
			var local: Vector3 = door.to_local(actor.global_position)
			check(local.z > 1.7 and local.z < 2.0, str(door.id) + " safe front contact " + str(local))
			check(door.get_node("InteractiveArea3D")._someone_can_interact() and door.get_node("InteractiveArea3D/Prompt").visible, str(door.id) + " F available at closest contact")
			var label: String = str(door.id) + "-" + form
			await capture("door-fixed-" + label)
			await verify_body_pixels(door,label)
	var sizes: Array[int] = []
	for path in ["F1/Transitions/Door_from_garden", "F2/Transitions/Door_to_next"]:
		sizes.append(stage.get_node(path + "/StaticBody3D").get_child_count())
	stage.get_node("WallFootBoxes")._pad_wall_collision()
	var index := 0
	for path in ["F1/Transitions/Door_from_garden", "F2/Transitions/Door_to_next"]:
		check(stage.get_node(path + "/StaticBody3D").get_child_count() == sizes[index], "door buffer setup idempotent " + path)
		index += 1
	# Travel from the same safe front stance using actual input and door animation.
	var entry = stage.get_node("F1/Transitions/Door_from_garden")
	actor.set_physics_process(true)
	await place(entry.to_global(Vector3(0,0.05,2.0)))
	await ticks(15)
	check(entry.get_node("InteractiveArea3D")._someone_can_interact(), "native F departure available")
	await press_f()
	stage = await loaded("res://levels/level_1/garden.tscn")
	actor = stage.player
	await ticks(30)
	check(stage.scene_file_path.ends_with("garden.tscn") and actor.is_on_floor(), "actual F Castle to Garden finishes with supported arrival")
	manager.change_stage(CASTLE,"castle_from_garden",false)
	stage = await loaded(CASTLE)
	actor = stage.player
	await ticks(30)
	var restored = stage.get_node("F1/Transitions/Door_from_garden")
	check(restored.has_node("StaticBody3D/FootClearance") and actor.is_on_floor() and restored.to_local(actor.global_position).z > 2.5, "named Castle arrival stays safely outside door buffer")
	FileAccess.open("user://door-body-pixels.json",FileAccess.WRITE).store_string(JSON.stringify(measurements,"	"))
	print("CASTLE_DOOR_VISIBILITY_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(1 if failures else 0)

func verify_body_pixels(door: Node3D,label: String) -> void:
	var was_paused := paused
	paused = true # Freeze native camera/animations/UI for an exact visibility-only pair.
	await ticks(2)
	await RenderingServer.frame_post_draw
	var shown := root.get_texture().get_image()
	actor.sprite.hide()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var hidden := root.get_texture().get_image()
	door.get_node("AnimatedSprite3D").hide()
	actor.sprite.show()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var reference := root.get_texture().get_image()
	actor.sprite.hide()
	await ticks(2)
	await RenderingServer.frame_post_draw
	var reference_hidden := root.get_texture().get_image()
	actor.sprite.show()
	door.get_node("AnimatedSprite3D").show()
	var camera: Camera3D = root.get_camera_3d()
	var ratio := Vector2(shown.get_size()) / root.get_visible_rect().size
	var center := Vector2i(camera.unproject_position(actor.global_position + Vector3.UP) * ratio)
	var visible := 0
	var total := 0
	for y in range(maxi(0,center.y-140),mini(shown.get_height(),center.y+140)):
		for x in range(maxi(0,center.x-100),mini(shown.get_width(),center.x+100)):
			if absf(shown.get_pixel(x,y).r-hidden.get_pixel(x,y).r)+absf(shown.get_pixel(x,y).g-hidden.get_pixel(x,y).g)+absf(shown.get_pixel(x,y).b-hidden.get_pixel(x,y).b) > 0.1: visible += 1
			if absf(reference.get_pixel(x,y).r-reference_hidden.get_pixel(x,y).r)+absf(reference.get_pixel(x,y).g-reference_hidden.get_pixel(x,y).g)+absf(reference.get_pixel(x,y).b-reference_hidden.get_pixel(x,y).b) > 0.1: total += 1
	paused = was_paused
	print("BODY_PIXELS ",label," visible=",visible," reference=",total)
	measurements.append({"scenario":label,"visible":visible,"reference":total})
	check(total > 500 and visible >= total * 0.95, label + " body remains visible in front of opaque door")