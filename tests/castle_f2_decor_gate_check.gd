extends Node
var checks := 0
var failures := 0
var stage: Stage
var actor: Player
var gate: RoomGate
var dash_seen := false
func _physics_process(_delta: float) -> void:
	if is_instance_valid(actor) and actor.fsm != null:
		if actor.fsm.current_state is DashState or actor.fsm._next_state is DashState:
			dash_seen = true
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("CASTLE ", "PASS " if ok else "FAIL ", label)
func frames(count: int = 4) -> void:
	for i in count: await get_tree().process_frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	get_tree().create_timer(140.0, true).timeout.connect(func(): get_tree().quit(2))
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://castle-decor-heaven-lock.json"
	GameManager.reset()
	GameManager._booted = true
	for flag in ["castle_executioner_defeated", "castle_f2_cleared", "story_castle_first_arrival_seen", "story_castle_executioner_intro_seen", "story_castle_necromancer_intro_seen"]:
		GameManager.flags[flag] = true
	GameManager.flags["arcana_rewards:res://levels/level_1/castle.tscn"] = {"castle_executioner_defeated":"skipped", "castle_f2_room_c":"skipped"}
	stage = load("res://levels/level_1/castle.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	actor = stage.player
	actor.global_position = Vector3(52,9.05,9)
	await get_tree().create_timer(0.5,true).timeout
	actor.set_physics_process(false)
	stage.camera_rig.snap_to_target()
	await frames()
	check(not stage.has_node("F2/WallDecor"), "floating F2 hanging decoration subtree removed")
	check(stage.has_node("F1/WallDecor") and stage.has_node("F2/Barracks/Table") and stage.has_node("F2/Storeroom/Crates1") and stage.has_node("F2/Pillars"), "F1 and grounded F2 furniture retained")
	await capture("f2-decor-removed")
	stage.queue_free()
	await frames()
	GameManager.flags["castle_b2_sanctum"] = true
	stage = load("res://levels/level_1/castle_b2.tscn").instantiate()
	for room in stage.get_node("Rooms").get_children():
		room.get_node("Trigger").collision_mask = 0
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	actor = stage.player
	actor.invincible = true
	actor.global_position = Vector3(44,1.05,-6)
	await get_tree().create_timer(0.5,true).timeout
	actor.set_physics_process(false)
	gate = stage.get_node("TowerGate")
	print("HEAVEN_LOCK at=",gate.global_position," width=",gate.width," height=",gate.height)
	check(not gate.is_open, "second lock stays closed until all five rooms clear")
	check(stage.get_node("Rooms/Sanctum/Gate_N").is_open, "first Sanctum exit open while heaven lock stays closed")
	stage.camera_rig.snap_to_target()
	await frames()
	await capture("heaven-lock")
	for side in [-1.0,1.0]:
		for x in [35.0,38.0,40.0,44.0,48.0,52.0,56.0,60.0,64.0,66.0,69.0]:
			for y in [1.05,4.05,7.05]:
				actor.global_position = Vector3(x,y,gate.global_position.z+side*3.0)
				var collision := actor.move_and_collide(Vector3(0,0,-side*6.0))
				check(collision != null and (actor.global_position.z-gate.global_position.z)*side>0, "closed full-width sweep side%s x%s y%s" %[side,x,y])
	for x in [36.0,68.0]:
		actor.global_position = Vector3(x,1.05,-6.5)
		actor.velocity = Vector3.ZERO
		actor.set_physics_process(true)
		await frames(8)
		actor.dash_cooldown_timer = 0.0
		actor.stamina = Player.MAX_STAMINA
		key(KEY_W,true)
		await frames(2)
		dash_seen = false
		key(KEY_K,true)
		await frames(2)
		check(dash_seen, "native flank dash starts x%s" %x)
		await get_tree().create_timer(0.3,true).timeout
		key(KEY_K,false)
		key(KEY_W,false)
		check(actor.global_position.z>gate.global_position.z+0.3, "native dash cannot bypass heaven lock x%s" %x)
		actor.set_physics_process(false)
	for room in stage.get_node("Rooms").get_children(): room._complete(false)
	await frames(30)
	check(gate.is_open and gate._shape.disabled and GameManager.is_door_unlocked("castle_b2_cleared"), "native five-room progress opens second lock")
	for side in [-1.0,1.0]:
		for x in [40.0,44.0,48.0,52.0,56.0,60.0,64.0]:
			actor.global_position = Vector3(x,1.05,gate.global_position.z+side*3.0)
			var collision := actor.move_and_collide(Vector3(0,0,-side*6.0))
			check(collision == null, "all-clear open passage side%s x%s" %[side,x])
	print("CASTLE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures==0 else 1)
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://f2-"+label+".png")
func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
