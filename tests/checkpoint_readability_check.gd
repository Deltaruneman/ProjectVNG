extends Node
var checks := 0
var failures := 0
var stage: Stage
var actor: Player
var point: Area3D
var helper: Node
var neighbor: Area3D
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("CHECKPOINT ","PASS " if ok else "FAIL ",label)
func frames(count: int = 4) -> void:
	for i in count: await get_tree().process_frame
func settle(seconds: float = 0.5) -> void:
	await get_tree().create_timer(seconds,true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	get_tree().create_timer(180.0,true).timeout.connect(func(): get_tree().quit(2))
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://checkpoint-readability.json"
	GameManager.reset()
	GameManager._booted = true
	if OS.get_cmdline_user_args().has("--castle-only"):
		await castle_case()
		finish()
		return
	GameManager.flags["story_garden_first_arrival_seen"] = true
	stage = load("res://levels/level_1/garden.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	actor = stage.player
	actor.fsm.debug = false
	actor.invincible = true
	point = stage.get_node("Transitions/Checkpoint_garden")
	helper = point.get_node_or_null("CheckpointReadability")
	check(helper != null,"stock checkpoint mounts local readability helper")
	if helper == null: finish(); return
	neighbor = load("res://levels/objects/checkpoint/checkpoint.tscn").instantiate()
	neighbor.id = "readability-neighbor"
	neighbor.position = point.global_position+Vector3(7,0,0)
	stage.add_child(neighbor)
	await frames(5)
	var stone: MeshInstance3D = point.get_node("PillarVisual")
	var rune: ShaderMaterial = point.get_node("PillarVisual/Runes").material_override
	var original: Material = helper._original
	check(point.get_node("SolidBody/CollisionShape3D").shape.size == Vector3(1.6,2.33,1.18),"original full-height solid retained")
	check(point.get_node("CollisionShape3D").shape.size == Vector3(3.2,2,3.2),"contact/F trigger extends outside foot clearance")
	check(point.get_node("CollisionShape3D").shape != neighbor.get_node("CollisionShape3D").shape,"trigger shape is instance-local")
	check(rune != neighbor.get_node("PillarVisual/Runes").material_override,"rune material is instance-local")
	var f_count := [0]
	point.interacted.connect(func(): f_count[0]+=1)
	for outward in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		actor.set_physics_process(false)
		actor.global_position = point.global_position+outward*3.0+Vector3.UP*0.05
		actor.velocity = Vector3.ZERO
		stage.camera_rig.snap_to_target()
		await frames()
		actor.set_physics_process(true)
		var action := "right" if outward.x<0 else ("left" if outward.x>0 else ("down" if outward.z<0 else "up"))
		Input.action_press(action)
		await settle(0.55)
		Input.action_release(action)
		await settle(0.3)
		var offset := actor.global_position-point.global_position
		var distance := offset.dot(outward)
		print("CONTACT ",outward," offset=",offset," distance=",distance," alpha=",helper._alpha," floor=",actor.is_on_floor())
		var capsule: CollisionShape3D = actor.get_node("CollisionShape3D")
		var size: Vector3 = helper.FOOT_SIZE
		var extent: float = (size.x if outward.x != 0 else size.z)*0.5+capsule.shape.radius-capsule.position.dot(outward)
		check(distance>extent-0.08 and distance<extent+0.15,"actual movement stops at foot buffer "+str(outward))
		check(point.overlaps_body(actor),"activation reachable outside buffer "+str(outward))
		check(GameManager.checkpoint_id==point.id,"contact saves checkpoint "+str(outward))
		f_count[0]=0
		key(KEY_F,true)
		await frames(2)
		key(KEY_F,false)
		await frames()
		check(f_count[0]==1 and GameManager.checkpoint_id==point.id,"real F saves from safe stance "+str(outward))
		if outward == Vector3.FORWARD:
			await settle()
			check(is_equal_approx(helper._alpha,0.28) and is_equal_approx((stone.material_override as BaseMaterial3D).albedo_color.a,0.28),"stone fades28percent when occluding Player")
			check(is_equal_approx(float(rune.get_shader_parameter("visibility_alpha")),0.28) and float(rune.get_shader_parameter("active_mix"))>0.99,"active rune fades without losing activation")
			check(is_equal_approx(neighbor.get_node("CheckpointReadability")._alpha,1.0),"nearby unrelated checkpoint remains opaque")
			var camera := stage.camera_rig.camera
			check(camera.unproject_position(point._prompt.global_position).y < camera.unproject_position(actor.global_position+Vector3.UP*1.8).y-20.0,"checkpoint text stays above Player head")
			await capture("faded-active")
			get_tree().paused=true
			await settle(0.15)
			check(is_equal_approx(helper._alpha,0.28),"pause keeps fade state stable")
			get_tree().paused=false
			point.hide()
			await settle()
			check(helper._alpha==1.0 and stone.material_override==original,"hidden checkpoint restores original material")
			point.show()
			await settle()
			stage.camera_rig.target=neighbor
			await settle()
			check(helper._alpha==1.0,"camera targeting another subject restores opacity")
			stage.camera_rig.target=actor
			stage.camera_rig.snap_to_target()
			await settle()
			point.set_process(false)
			GameManager.set_checkpoint(stage.scene_file_path,neighbor.id)
			point._refresh_marker(false)
			await settle()
			check(helper._alpha<0.3 and float(rune.get_shader_parameter("active_mix"))==0.0,"inactive rune also fades")
			point.set_process(true)
			await settle()
		if outward == Vector3.BACK:
			check(helper._alpha==1.0 and stone.material_override==original,"checkpoint behind Player restores native opaque stone")
			await capture("restored")
	var disk := SaveSystem.load_data()
	check(disk.checkpoint==point.id and disk.stage==stage.scene_file_path,"native checkpoint save persists on disk")
	GameManager.load_game()
	check(GameManager.checkpoint_id==point.id,"checkpoint ID survives save reload")
	actor.global_position=point.get_node("Spawn").global_position
	actor.velocity=Vector3.ZERO
	await settle()
	check(actor.is_on_floor() and actor.global_position.distance_to(point.global_position)>1.5,"authored respawn marker safe outside buffer")
	var legacy: Node3D = load("res://levels/objects/checkpoint/basement_checkpoint.tscn").instantiate()
	legacy.position=Vector3(30,1,12)
	stage.add_child(legacy)
	await frames()
	check(not legacy.has_node("CheckpointReadability") and legacy.get_node("SolidBody/CollisionShape3D").disabled,"legacy hidden-pillar sprite gains no invisible buffer")
	check(legacy.get_node("CollisionShape3D").shape.size==Vector3(1.8,2,1.8),"legacy sprite trigger stays unchanged")
	actor.global_position=point.global_position+Vector3(3,0.05,0)
	actor.velocity=Vector3.ZERO
	await settle(0.2)
	actor.dash_cooldown_timer=0.0
	actor.stamina=Player.MAX_STAMINA
	Input.action_press("left")
	Input.action_press("dash")
	await settle(0.3)
	Input.action_release("dash")
	Input.action_release("left")
	await settle(0.15)
	check(actor.global_position.x-point.global_position.x>1.48,"actual dash stops outside foot buffer")
	finish()

func castle_case() -> void:
	for flag in ["castle_executioner_defeated","castle_f2_cleared","story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen"]: GameManager.flags[flag]=true
	GameManager.flags["arcana_rewards:res://levels/level_1/castle.tscn"]={"castle_executioner_defeated":"skipped","castle_f2_room_c":"skipped"}
	stage=load("res://levels/level_1/castle.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene=stage
	actor=stage.player
	actor.fsm.debug=false
	point=stage.get_node("F2/Transitions/Checkpoint_f2")
	actor.global_position=point.global_position+Vector3(0,0.05,-3)
	stage.camera_rig.snap_to_target()
	await settle(0.3)
	Input.action_press("down")
	await settle(0.6)
	Input.action_release("down")
	await settle()
	check(actor.is_on_floor() and point.overlaps_body(actor),"stacked Castle F2 checkpoint approachable on correct floor")
	check(point.get_node("SolidBody/FootClearance").global_position.y>9,"F2 buffer anchored to its own floor")
	await capture("castle-f2")
func key(code: Key, pressed: bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://checkpoint-"+label+".png")
func finish() -> void:
	print("CHECKPOINT_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures==0 else 1)
