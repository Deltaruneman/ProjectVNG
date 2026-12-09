extends "res://tests/basement_fixture_helpers.gd"

func run() -> void:
	if not "ArcanaMentorN210" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://mentor-traversal.json"
	manager.reset()
	manager.flags["castle_executioner_defeated"] = true
	manager.flags["story_castle_first_arrival_seen"] = true
	manager.flags["story_castle_executioner_intro_seen"] = true
	manager.flags["story_castle_necromancer_intro_seen"] = true
	manager.change_stage("res://levels/level_1/castle.tscn","",false)
	stage = await loaded("res://levels/level_1/castle.tscn")
	var player: Node = stage.player
	player.invincible = true
	player.set_physics_process(true)
	await place(Vector3(7,1.1,47))
	await ticks(20)
	var stairs: Node = stage.get_node("F1/Stairs/AutoClimb")
	check(stairs.overlaps_body(player) and player.is_on_floor(), "actual Castle stair entrance overlaps grounded Player")
	if not stairs.overlaps_body(player) or not player.is_on_floor():
		print("STAIR_SETUP ",player.global_position," floor=",player.is_on_floor())
		quit(1)
		return
	await press_f()
	check(player.is_climbing_stairs(), "native F begins Castle stair traversal without jump")
	if not player.is_climbing_stairs(): quit(1); return
	for i in 650:
		if player.global_position.y > 8.7 and not player.is_climbing_stairs(): break
		await ticks(1)
	check(player.global_position.y > 8.7 and not player.is_climbing_stairs(), "native collision-aware stairs reach F2 with jump retired")
	await capture("mentor-castle-stairs")
	await ticks(30)
	var landing: Vector3 = player.global_position
	player.global_position += Vector3.UP * 2.5
	player.velocity = Vector3.ZERO
	Input.action_press("jump")
	var peak: float = player.global_position.y
	var jump_state_seen := false
	for i in 120:
		peak = maxf(peak,player.global_position.y)
		jump_state_seen = jump_state_seen or player.fsm.current_state.name.to_lower() == "jump"
		await ticks(1)
		if i > 10 and player.is_on_floor(): break
	Input.action_release("jump")
	check(player.is_on_floor() and player.global_position.y < landing.y + 0.5 and peak <= landing.y + 2.6 and not jump_state_seen, "falling lands normally and injected jump cannot start an aerial/coyote jump")
	player.global_position = landing + Vector3.UP * 2.5
	player.velocity = Vector3.ZERO
	player.dash_cooldown_timer = 0
	await ticks(2)
	Input.action_press("right")
	Input.action_press("dash")
	await ticks(2)
	Input.action_release("dash")
	check(player.fsm.current_state.name.to_lower() == "dash", "native aerial dash remains available while falling")
	var completed_jump := false
	for i in 130:
		completed_jump = completed_jump or player.fsm.current_state.name.to_lower() == "jump"
		await ticks(1)
		if i > 20 and player.is_on_floor(): break
	Input.action_release("right")
	check(player.is_on_floor() and not completed_jump, "aerial dash exits to Fall and lands without entering retired Jump state")
	await capture("mentor-castle-fall")
	print("MENTOR_TRAVERSAL_RESULT ", checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
