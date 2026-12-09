extends SceneTree
var manager: Node
var stage: Node
var checks := 0
var failures := 0
var timer_data: Array = []
const B2 := "res://levels/level_1/castle_b2.tscn"
const SUMMIT := "res://levels/level_1/castle_summit.tscn"
func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(300,true,false,true).timeout
	push_error("N183 fixture timeout")
	quit(2)
func ticks(n := 2) -> void:
	for i in n:
		await physics_frame
		await process_frame
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)
func loaded(path: String) -> Node:
	for i in 2400:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks(4)
			return manager.current_stage
		await process_frame
	check(false,"loaded "+path)
	quit(2)
	return null
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://n183-"+label+".png")
func press_f() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.physical_keycode = KEY_F
	key.pressed = true
	Input.parse_input_event(key)
	await ticks(1)
	key = InputEventKey.new()
	key.keycode = KEY_F
	key.physical_keycode = KEY_F
	key.pressed = false
	Input.parse_input_event(key)
	await ticks(1)
func setup_progress() -> void:
	for id in ["hall","armory","archives","observatory","sanctum"]: 
		manager.flags["castle_b2_"+id] = true
		manager.flags["chest_loot:castle_b2_"+id] = {"items":[],"claimed":[]}
func run() -> void:
	if not ("N183" in OS.get_user_data_dir() or "N184" in OS.get_user_data_dir() or "N185" in OS.get_user_data_dir() or "CompactN190" in OS.get_user_data_dir()):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n183-fixture.json"
	manager.reset()
	setup_progress()
	manager.change_stage(B2,"",false)
	stage = await loaded(B2)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	check(stage.get_node("Rooms").get_child_count() == 5,"five actual Castle B2 chambers")
	check(stage.get_node("SecretRooms").get_child_count() == 4,"four actual concealed vaults")
	check(stage.get_node("Pathfinder").point_count() > 900,"native B2 navigation graph built")
	check(stage.player.get_collision_mask_value(9),"Player uses camera-transparent stair safety layer")
	await capture("entry")
	await climb(8.0,"default")
	if failures > 0:
		quit(1)
		return
	stage.get_node("Door_to_b2")._on_interacted()
	stage = await loaded(B2)
	if stage == null: return
	check(stage.player.global_position.distance_to(stage.get_node("TowerAscent").route[-1]) < 0.8,"summit return door spawns on tower top")
	await climb(8.0,"descent",true)
	await climb(12.0,"upgraded-pause-cancel",false,true)
	print("N183_CHECKS=",checks," FAILURES=",failures)
	var result := FileAccess.open("user://n183-timing.json",FileAccess.WRITE)
	result.store_string(JSON.stringify(timer_data,"  "))
	quit(0 if failures == 0 else 1)
func climb(speed: float,label: String,down := false,interrupt := false) -> void:
	stage = manager.current_stage
	var actor = stage.player
	var controller = stage.get_node("TowerAscent")
	actor.global_position = controller.route[-1 if down else 0]+Vector3.UP*0.15
	var destination: Vector3 = controller.route[0 if down else -1]
	actor.velocity = Vector3.ZERO
	actor._base_movement_speed = speed
	actor.movement_speed = speed
	actor.invincible = true
	actor.fsm.change_state(actor.fsm.states.idle)
	actor.set_physics_process(true)
	stage.camera_rig.snap_to_target()
	await ticks(25)
	check(actor.is_on_floor() and controller._someone_can_interact(),label+" actual stair entrance grounded and F usable")
	await capture(label+"-stair-base")
	var start: int = Time.get_ticks_msec()
	var frame: int = Engine.get_physics_frames()
	await press_f()
	check(actor.is_climbing_stairs(),label+" real F starts native timed route")
	var sampled := false
	var interrupted := false
	var previous_elapsed := 0.0
	var active_elapsed := 0.0
	for i in 4800:
		if not is_instance_valid(actor) or manager.current_stage != stage: break
		active_elapsed = previous_elapsed+controller._active_elapsed
		if interrupt and not interrupted and controller._active_elapsed > 2.0:
			interrupted = true
			var frozen: Vector3 = actor.global_position
			var before_pause: float = controller._active_elapsed
			paused = true
			await create_timer(0.4,true,false,true).timeout
			check(actor.global_position == frozen and controller._active_elapsed == before_pause,"global pause freezes timed climb")
			paused = false
			previous_elapsed = controller._active_elapsed
			await press_f()
			check(not actor.is_climbing_stairs() and actor._stair_speed_override == -1.0,"F cancellation stops assist and clears speed override")
			await ticks(20)
			check(actor.movement_speed == speed,"timed route never mutates upgraded movement stat")
			await press_f()
			check(actor.is_climbing_stairs(),"F resumes remaining physical route")
		if actor.position.y > 22 and not sampled:
			sampled = true
			await capture(label+"-stair-mid")
		if not actor.is_climbing_stairs():
			if actor.position.distance_to(destination) < 0.9: break
			check(false,label+" climb stopped early at "+str(actor.position))
			print("N183_CHECKS=",checks," FAILURES=",failures)
			quit(1)
			return
		await ticks(1)
	var elapsed := float(Time.get_ticks_msec()-start)/1000.0
	var game_seconds := float(Engine.get_physics_frames()-frame)/float(Engine.physics_ticks_per_second)
	print("CLIMB ",label," wall=",elapsed," physics_game=",game_seconds," actor=",actor.global_position if is_instance_valid(actor) else Vector3.INF)
	timer_data.append({"label":label,"wall_seconds":elapsed,"physics_game_seconds":game_seconds,"active_climb_seconds":active_elapsed})
	check(active_elapsed >= 27 and active_elapsed <= 33,label+" complete physical route about30 active game seconds")
	check(actor.movement_speed == speed and actor._stair_speed_override == -1.0,label+" completed assist preserves normal movement stat speed="+str(actor.movement_speed)+" override="+str(actor._stair_speed_override))
	if down:
		await ticks(4)
		check(manager.current_stage == stage and actor.global_position.distance_to(destination) < 0.9,"descent stays safely on B2 ground landing")
		await capture("descent-ground")
		return
	var gate = stage.get_node_or_null("SkyAscent/SummitSunArch/MistGate")
	if gate != null:
		check(manager.current_stage == stage,"ascent alone waits for mist confirmation")
		actor.global_position = gate.global_position+Vector3(0,0.2,1.4)
		actor.velocity = Vector3.ZERO
		var dialogue = root.get_node("Dialogic")
		var chosen := false
		for i in 600:
			var button = dialogue.Choices.get_choice_button(1)
			if button != null and button.is_visible_in_tree() and not button.disabled:
				await ticks(20)
				dialogue.Choices.select_choice(1)
				chosen = true
				break
			if dialogue.current_state == 1: dialogue.Text.skip_text_reveal()
			elif dialogue.current_state == 0 and dialogue.current_timeline != null: dialogue.handle_next_event()
			await ticks(1)
		check(chosen,"native Có choice confirms summit transfer")
	stage = await loaded(SUMMIT)
	if stage == null: return
	check(stage.scene_file_path == SUMMIT,label+" arrival uses separate summit scene")
	await capture(label+"-summit")
