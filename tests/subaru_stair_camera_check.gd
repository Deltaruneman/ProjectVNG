extends Node
var checks := 0
var failures := 0
var manager: Node
var stage: Node
var actor: Player
var rig: CameraRig
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await get_tree().create_timer(150, true, false, true).timeout
	get_tree().quit(2)
func ticks(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func capture(label: String) -> void:
	get_tree().root.get_texture().get_image().save_png("user://" + label + ".png")
func run() -> void:
	# Keep the harness alive while GameManager replaces the current scene.
	get_tree().current_scene = null
	print("ISOLATED_USER_DATA ", OS.get_user_data_dir())
	if not "ArcanaSubaruStairs-20261208" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	manager = get_tree().root.get_node("GameManager")
	get_tree().root.get_node("SaveSystem").save_path = "user://subaru-fixture.json"
	manager.reset()
	for id in ["hall", "armory", "archives", "observatory", "sanctum"]:
		manager.flags["castle_b2_" + id] = true
	manager.flags["castle_b2_cleared"] = true
	manager.change_stage("res://levels/level_1/castle_b2.tscn", "", false)
	for i in 2400:
		if is_instance_valid(manager.current_stage) and not manager.is_changing(): break
		await get_tree().process_frame
	stage = manager.current_stage
	actor = stage.player
	rig = stage.camera_rig
	actor.invincible = true
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await ticks(40)
	var tower: Node = stage.get_node("TowerAscent")
	actor.global_position = tower.route[0] + Vector3.UP * 0.2
	actor.velocity = Vector3.ZERO
	actor.fsm.change_state(actor.fsm.states.idle)
	rig.snap_to_target()
	await ticks(40)
	var normal_basis := rig.camera.global_basis
	check(actor.is_on_floor(), "actual tower entrance grounded")
	check(rig._stair_shot_blend == 0.0, "normal gameplay fixed camera before ascent")
	capture("before")
	tower._climb()
	check(actor.is_climbing_stairs(), "real tower interaction starts timed physical ascent")
	await ticks(100)
	check(rig._stair_shot_blend > 0.98, "low tracking shot blends in")
	check(rig._stair_cinematic._world.visible and rig._stair_cinematic._layer.visible, "aura and cinematic overlay visible during ascent")
	check(rig._stair_cinematic._motes.multimesh.instance_count == 42, "bounded luminous motes pool")
	check(not rig.camera.global_basis.is_equal_approx(normal_basis), "ascent camera angle differs from gameplay")
	var direction := actor.stair_camera_direction()
	check(rig.camera.global_basis.x.dot(direction) > 0.8, "ascent moves toward screen right")
	check(actor.is_on_floor(), "tracking shot preserves physical stairs grounding")
	capture("ascent-flight1")
	rig.set_process(false)
	await ticks(2)
	check(not rig._stair_cinematic._layer.visible and not rig._stair_cinematic._world.visible, "story camera takeover hides cinematic presentation")
	rig.set_process(true)
	await ticks(30)
	var fx_age: float = rig._stair_cinematic._age
	var fx_frame: int = rig._stair_cinematic._wind.frame
	var blend := rig._stair_shot_blend
	var position := actor.global_position
	var camera_at := rig.camera.global_transform
	get_tree().paused = true
	await get_tree().create_timer(0.25, true, false, true).timeout
	check(actor.global_position == position and rig._stair_shot_blend == blend and rig.camera.global_transform.is_equal_approx(camera_at), "pause freezes traversal and framing")
	get_tree().paused = false
	check(rig._stair_cinematic._age == fx_age and rig._stair_cinematic._wind.frame == fx_frame, "pause freezes cinematic clock and sprite frames")
	# Real movement input cancels assist and returns to the ordinary view.
	Input.action_press("left")
	await ticks(2)
	Input.action_release("left")
	check(not actor.is_climbing_stairs(), "movement cancels ascent")
	await ticks(100)
	check(rig._stair_shot_blend == 0.0 and rig.camera.global_basis.is_equal_approx(normal_basis), "cancel restores normal camera")
	check(not rig._stair_cinematic._world.visible and not rig._stair_cinematic._layer.visible, "cancel hides FX and overlay")
	capture("cancel-restored")
	actor.global_position = tower.route[0] + Vector3.UP * 0.2
	actor.velocity = Vector3.ZERO
	await ticks(30)
	tower._climb()
	check(actor.is_climbing_stairs(), "resume ascent at physical stair position")
	var captured := false
	var viewed_flights := {}
	for i in 2600:
		await ticks()
		var direction_now := actor.stair_camera_direction()
		var flight := int(floorf((actor.global_position.y - 1.0) / 8.0))
		var height_in_flight := fposmod(actor.global_position.y - 1.0, 8.0)
		if absf(direction_now.x) > 0.9 and height_in_flight > 2.0 and height_in_flight < 6.0 and rig.camera.global_basis.x.dot(direction_now) > 0.9 and not viewed_flights.has(flight):
			viewed_flights[flight] = true
			check(actor._view_direction() == "right", "flight %d sprite faces uphill in cinematic view" % (flight+1))
			check(String(actor.anim_player.current_animation).ends_with("_right"), "flight %d plays actual right-facing walk animation" % (flight+1))
			capture("facing-flight%d" % (flight+1))
		if not captured and actor.global_position.y > 20.0:
			capture("ascent-flight3")
			captured = true
		if not actor.is_climbing_stairs(): break
	check(viewed_flights.size() == 6, "all six alternating stair flights sampled")
	print("ROUTE_STOP position=", actor.global_position, " destination=", tower.route[-1], " remaining=", actor._stair_route)
	check(actor.global_position.distance_to(tower.route[-1]) < 0.9, "full physical ascent reaches authored summit landing")
	await ticks(100)
	check(rig._stair_shot_blend == 0.0 and rig.camera.global_basis.is_equal_approx(normal_basis), "completion restores gameplay framing")
	capture("summit-restored")
	tower._climb()
	check(actor.is_climbing_stairs(), "descending route starts")
	await ticks(100)
	check(actor.stair_camera_direction().is_zero_approx() and rig._stair_shot_blend == 0.0, "descending retains ordinary gameplay camera")
	actor.stop_automatic_stairs()
	# Check the public presentation query without traversing a synthetic ladder.
	actor._stair_route = PackedVector3Array([actor.global_position + Vector3(0, 8, -2)])
	actor._stair_speed_override = 3.0
	actor._ladder_climb = true
	check(actor.stair_camera_direction().is_zero_approx(), "ladder excluded from stair shot")
	actor._ladder_climb = false
	actor._stair_speed_override = -1.0
	check(actor.stair_camera_direction().is_zero_approx(), "ordinary untimed route excluded")
	actor.stop_automatic_stairs()
	print("SUBARU_STAIRS_RESULT=", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(1 if failures else 0)