extends Node3D

var count := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaWaveN87"):
		get_tree().quit(2)
		return
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(4, 5, 7)
	cam.look_at(Vector3(0, 1, 0))
	cam.current = true
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.set_physics_process(false)
	await get_tree().process_frame
	player.fsm.set_physics_process(false)
	# Player creates its own current camera during ready; restore the fixture camera.
	cam.make_current()
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-45, -20, 0)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.8
	add_child(environment)
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await get_tree().create_timer(2.6).timeout
	var blade := player.blade
	var sprite := blade.get_node("Sprite3D") as Sprite3D
	var body := player.get_node("Sprite3D") as Sprite3D
	var definition: Dictionary = GameManager.inventory.definition_for_slot("main")
	var is_legacy: bool = bool(definition.get("legacy", false))
	var expected_scale := Vector3.ONE * (0.82 if is_legacy else 1.0)
	for kind in ["starter_blade", "sword", "axe", "spear", "dagger"]:
		GameManager.equip_item(GameManager.grant_item(kind))
		await get_tree().process_frame
		definition = GameManager.inventory.definition_for_slot("main")
		is_legacy = bool(definition.get("legacy", false))
		expected_scale = Vector3.ONE * (0.82 if is_legacy else 1.0)
		for yaw in [0.0, PI / 2.0, PI, -PI / 2.0]:
			cam.position = Vector3(0, 5, 7).rotated(Vector3.UP, yaw)
			cam.look_at(Vector3(0, 1, 0))
			cam.force_update_transform()
			await get_tree().process_frame
			for facing in ["up", "down", "left", "right"]:
				player.change_direction(facing)
				player._check_changed_direction()
				player._check_changed_animation()
				player._apply_direction()
				blade._process(0.0)
				var hand_x := 7.0 if facing in ["down", "right"] else -7.0
				var hand_y := body.texture.get_height() / float(body.vframes) * 0.5 + body.offset.y - 48.0
				var expected_position := body.global_position + (cam.global_basis.x * hand_x + cam.global_basis.y * hand_y) * body.pixel_size
				check(cam.unproject_position(sprite.global_position).distance_to(cam.unproject_position(expected_position)) < 0.5, "visible weapon grip stays at the hand for " + facing)
				check(sprite.scale.is_equal_approx(expected_scale), "legacy blade uses the smaller size")
				var expected_flip_h: bool = facing in ["down", "right"]
				check(sprite.flip_h == expected_flip_h, "Left weapon is mirrored relative to Right; other facing flips retained")
				var source_tip: float = PI / 2.0 if is_legacy else 3.0 * PI / 4.0
				if expected_flip_h:
					source_tip = PI - source_tip
				var expected_tip_angle := deg_to_rad(-signf(hand_x) * 30.0)
				if facing == "left":
					expected_tip_angle = deg_to_rad(30.0)
				elif facing == "right":
					expected_tip_angle = deg_to_rad(300.0)
				var expected_basis := cam.global_basis * Basis(Vector3.BACK, Vector2.DOWN.rotated(expected_tip_angle).angle() - source_tip)
				check(blade.global_basis.is_equal_approx(expected_basis), "blade tip stays upright for " + facing)
				var rest := blade.global_transform
				var parry := player.get_node("States/Parry")
				parry._enter()
				parry._update(0.035)
				check(blade._guard_amount > 0.0 and blade._guard_amount < 1.0, "guard rises over time instead of snapping" )
				parry._update(0.045)
				blade._process(0.0)
				check(not blade.global_transform.is_equal_approx(rest) and blade._guarding and blade._guard_amount > 0.9, "parry raises the equipped weapon at " + facing)
				var held := blade.global_transform
				parry._update(0.0)
				blade._process(0.0)
				check(blade.global_transform.is_equal_approx(held), "zero physics delta holds guard pose")
				if is_zero_approx(yaw):
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("user://n204-guard-"+kind+"-"+facing+".png")
				parry._phase = 2
				parry.timer = parry.SUCCESS_TIME
				parry._update(0.1)
				blade._process(0.0)
				check(not blade.global_transform.is_equal_approx(held), "confirmed success sweeps the blade outward")
				parry._exit()
				blade._process(0.0)
				check(blade.global_transform.is_equal_approx(rest) and not blade._guarding, "parry exit restores the original equipment pose" )
	print("PARRY_POSE_CHECKS=", count, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
