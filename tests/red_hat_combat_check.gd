extends "res://tests/weapon_combo_check.gd"

const KINDS := ["starter_blade", "sword", "axe", "spear", "dagger"]

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaRedHat"):
		get_tree().quit(2)
		return
	_run.call_deferred()

func _run() -> void:
	SaveSystem.save_path = "user://red-hat-fixture.json"
	GameManager.reset()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.2, 30)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.12
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 4, 7)
	camera.look_at(Vector3(0, 1.35, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	get_viewport().transparent_bg = true
	if DisplayServer.get_name() != "headless":
		get_window().content_scale_size = Vector2i(256, 256)
		get_window().size = Vector2i(256, 256)
	for kind: String in KINDS:
		await fresh(kind)
		camera.make_current()
		var body := player.get_node("Sprite3D") as Sprite3D
		check(body.texture.resource_path == "res://assets/player/red_hat/red_hat_original.png" and body.hframes == 4 and body.vframes == 38, kind + " uses original sheet and grid")
		var identity := "starter" if kind == "starter_blade" else kind
		for facing: String in ["down", "right", "up", "left"]:
			for action: String in ["idle", "run", "jump", "fall", "hurt", "dead", "carry", "carry_idle", "throw", "parry", "attack_" + identity]:
				var clip := action + "_" + facing
				check(player.anim_player.has_animation(clip), kind + " has " + clip)
				player.anim_player.play(clip)
				player.anim_player.seek(player.anim_player.current_animation_length * 0.5, true)
				check(body.frame % 4 < 3 and body.frame < 152 and body.flip_h == (facing == "left"), clip + " original nonblank view/mirroring")
		player.anim_player.speed_scale = 1.0
		player.change_animation("idle")
		player._check_changed_animation()
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		check(player.fsm.current_state == state and player.current_animation == "attack_" + identity, kind + " input starts its own body attack immediately")
		check(player.blade.visible, kind + " equipped weapon remains visible without baked duplicate")
		await frames(110)
		check(player.fsm.current_state != state and player.current_animation == "idle" and body.offset == state.get("_body_offset") and player.anim_player.speed_scale == 1.0, kind + " tap restores body, speed and idle")
		player.attack_input_cooldown = 0.0
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		Input.action_press("dash")
		await frames(2)
		Input.action_release("dash")
		check(player.fsm.current_state != state and player.get_node("Direction/HitArea3D/CollisionShape3D").disabled and player.blade.is_processing() and player.anim_player.speed_scale == 1.0, kind + " dash cancels and restores equipment/hitbox")
		await frames(35)
		player.position = Vector3.ZERO
		player.velocity = Vector3.ZERO
		player.attack_input_cooldown = 0.0
		if DisplayServer.get_name() != "headless":
			await _export_sheet(kind)
	print("RED_HAT_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func _export_sheet(kind: String) -> void:
	player.fsm.change_state(state)
	await frames(1)
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	player.anim_player.set_active(false)
	camera.make_current()
	for hud in get_tree().get_nodes_in_group("control_guide"):
		hud.hide()
	for child in player.get_children():
		if child is CanvasLayer:
			child.hide()
	for node in get_tree().root.get_children():
		if node is CanvasLayer:
			node.hide()
	if is_instance_valid(state.get("_range_vfx")):
		state.get("_range_vfx").hide()
	var motions := 2 if kind == "dagger" else int(state.get("_combo_count"))
	var sheet := Image.create(384 * motions, 192, false, Image.FORMAT_RGBA8)
	var directions := ["down", "right", "up"]
	for row in 3:
		player.change_direction(directions[row])
		player._check_changed_direction()
		player._apply_direction()
		for motion in motions:
			state.set("_motion_variant", motion)
			for col in 6:
				var progress := float(col) / 6.0
				state.call("_apply_combo_pose", progress, motion)
				state.call("_play_attack_pose", progress)
				await RenderingServer.frame_post_draw
				var frame := get_viewport().get_texture().get_image()
				frame.resize(64, 64, Image.INTERPOLATE_NEAREST)
				sheet.blit_rect(frame, Rect2i(0, 0, 64, 64), Vector2i((motion * 6 + col) * 64, row * 64))
	sheet.save_png("user://" + kind + "-attacks.png")
	player.anim_player.set_active(true)
	state.call("_exit")
	player.fsm.set_physics_process(true)
	player.set_physics_process(true)
