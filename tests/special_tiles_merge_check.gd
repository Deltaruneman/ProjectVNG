extends "res://tests/basement_fixture_helpers.gd"
var player: Node
var hp_events: Array = []
var last_hp := 5.0
var metrics: Dictionary = {}
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet)
	root.get_node("SaveSystem").save_path = "user://n231-special-tiles.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b2_arrival","story_b3_arrival","bsm1_room1","bsm1_room2","bsm1_room3"]: manager.flags[flag]=true
	manager.flags["b1_practice_v2"]={"step":9}
	var path := "res://levels/level_1/basement_1.tscn"
	manager.change_stage(path,"f1_start",false)
	stage = await loaded(path)
	player = stage.player
	await ticks(35)
	player.set_physics_process(false)
	player.invincible = false
	last_hp = player.health
	player.health_changed.connect(_hp_changed)
	var room: Node = stage.get_node("B1/Room1")
	check(stage.name=="Stage" and room.exit_gates.size()==1 and is_instance_valid(room.exit_gates[0]),"B1 root and restored Room1 gate references valid")
	check(room.get_node("MagicTileA").paired_tile==room.get_node("MagicTileB") and room.get_node("MagicTileB").paired_tile==room.get_node("MagicTileA"),"authored B1 Magic pair reciprocal and same room")
	await magic(room.get_node("MagicTileA"),room.get_node("MagicTileB"))
	await lava(room.get_node("LavaTile"),room.get_node("LavaTile2"))
	await spike(room.get_node("SpikeTileA"),room.get_node("SpikeTileB"))
	await checkpoint()
	FileAccess.open("user://n231-tile-metrics.json",FileAccess.WRITE).store_string(JSON.stringify(metrics,"  "))
	print("N231_TILE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)
func _hp_changed(current: float,_maximum: float) -> void:
	if current < last_hp: hp_events.append({"frame":Engine.get_physics_frames(),"amount":last_hp-current})
	last_hp=current
func reset_health() -> void:
	player.health=player.max_health
	last_hp=player.health
	hp_events.clear()
func idle_player() -> void:
	player.set_physics_process(true)
	for i in 180:
		if player.is_on_floor() and player.can_interact() and player.fsm.current_state.name.to_lower() in ["idle","run"]: return
		await ticks(1)
func foot(tile: Node3D) -> Vector3:
	return Vector3(tile.global_position.x,1.02,tile.global_position.z)
func step_on(tile: Node3D, label: String) -> void:
	var target := foot(tile)
	await place(target+Vector3(0,0,2.2))
	await idle_player()
	await walk(PackedVector3Array([player.global_position,target]),label)
	player.set_physics_process(true)
func step_off(tile: Node3D,label: String) -> void:
	await idle_player()
	await walk(PackedVector3Array([player.global_position,foot(tile)+Vector3(0,0,2.2)]),label)
	player.set_physics_process(true)
	await ticks(3)
func magic(a: Node3D,b: Node3D) -> void:
	check(a._rune != b._rune,"Magic rune state material is independent per instance")
	await step_on(a,"Magic A native approach")
	await ticks(10)
	check(a._charge_elapsed>0 and a._charge_elapsed<a.charge_seconds and a._charge_layer.visible,"standing on Magic A shows partial timed charge")
	var charge: float=a._charge_elapsed
	paused=true
	await ticks(20)
	check(is_equal_approx(a._charge_elapsed,charge),"pause freezes Magic charge")
	paused=false
	await step_off(a,"Magic A cancel by walking away")
	check(a._charge_elapsed==0 and not a._charge_layer.visible and player.global_position.distance_to(b.global_position)>3,"leaving cancels charge without teleport")
	await step_on(a,"Magic A full charge approach")
	for i in 100:
		if player.global_position.distance_to(b.global_position)<0.8:break
		await ticks(1)
	check(player.global_position.distance_to(b.global_position)<0.8,"actual charge teleports to paired B")
	await ticks(5)
	check(player.is_on_floor() and b._requires_exit and not a._charge_layer.visible,"arrival grounded and receiving tile requires exit")
	var arrived: Vector3=player.global_position
	await ticks(65)
	check(player.global_position.distance_to(arrived)<0.2 and b._charge_elapsed==0,"standing on destination never auto-bounces")
	await capture("n231-magic-arrival")
	await step_off(b,"Magic B exit unlock")
	await step_on(b,"Magic B return approach")
	for i in 100:
		if player.global_position.distance_to(a.global_position)<0.8:break
		await ticks(1)
	check(player.global_position.distance_to(a.global_position)<0.8,"reverse B to A teleport works")
	await step_off(a,"Magic A leave after return")
	b.paired_tile=null
	await step_on(a,"Magic invalid pair approach")
	await ticks(50)
	check(a._charge_elapsed==0 and not a._charge_layer.visible,"nonreciprocal pair cannot charge")
	await step_off(a,"Magic invalid pair leave")
	b.paired_tile=a
	var blocker:=StaticBody3D.new()
	blocker.collision_layer=1
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(1.8,2,1.8)
	shape.shape=box
	blocker.add_child(shape)
	stage.add_child(blocker)
	blocker.global_position=foot(b)+Vector3.UP
	await ticks(3)
	await step_on(a,"Magic blocked destination approach")
	await ticks(60)
	check(player.global_position.distance_to(a.global_position)<0.8 and a._requires_exit,"blocked landing refuses teleport and requires exit")
	blocker.queue_free()
	await ticks(3)
	await step_off(a,"Magic blocked exit resets")
func lava(tile: Node3D,other: Node3D) -> void:
	reset_health()
	check(tile._crust.visible and not tile._active and tile._molten_material!=other._molten_material,"Lava stone crust and instance material isolated")
	await place(foot(tile)+Vector3(0,0,2.2))
	await ticks(5)
	await capture("n231-lava-crusted")
	await place(foot(tile)+Vector3(0,0,1.09))
	await idle_player()
	await ticks(75)
	check(tile._active and tile._sparks.emitting and hp_events.is_empty(), "near Lava starts sparks without damage")
	check(player.get_hud_statuses().any(func(status): return status.kind == "lava_sparks"), "spark zone shows a cosmetic fire status")
	await step_on(tile,"Lava native contact")
	for i in 60:
		if tile._active:break
		await ticks(1)
	var active_frame:=Engine.get_physics_frames()
	check(tile._active and not tile._crust.visible and is_instance_valid(tile._burn_anchor),"Lava contact opens crust and attaches owned burn effect")
	check(not other._active and other._crust.visible,"neighbor Lava remains crusted")
	for i in 280:
		if hp_events.size()>=2:break
		await ticks(1)
	check(hp_events.size()==2 and hp_events.all(func(event): return is_equal_approx(event.amount, 0.5)), "native Lava deals two exact 5 HUD HP ticks")
	if hp_events.size()>=2:
		var first: int=hp_events[0].frame-active_frame
		var interval: int=hp_events[1].frame-hp_events[0].frame
		check(interval>=118 and interval<=122, "Lava ticks remain 2 seconds apart through Hurt hop")
		metrics.lava={"first_frames":first,"interval_frames":interval,"events":hp_events.duplicate(true)}
	await capture("n231-lava-active")
	await step_off(tile,"Lava leave ends burn")
	var health: float=player.health
	check(not is_instance_valid(tile._burn_anchor),"Lava effect removed immediately after leaving")
	await ticks(250)
	check(not tile._active and tile._crust.visible and is_equal_approx(player.health,health),"Lava4s cooldown restores crust and no off-tile damage")
	reset_health()
func spike(a: Node3D,b: Node3D) -> void:
	await place(foot(a)+Vector3(0,0,2.2))
	await ticks(5)
	check(a._phase==0 and a._cover.visible and not a._spikes.visible,"Spike starts cracked stone with spikes hidden")
	await capture("n231-spike-cracked")
	await place(foot(a)+Vector3(0,0,1.25))
	await idle_player()
	check(a._phase==1 and a._spikes.visible and hp_events.is_empty(), "Spike rises from safe approach without damage")
	Input.action_press("up")
	for i in 120:
		if not hp_events.is_empty(): break
		await ticks(1)
	Input.action_release("up")
	check(hp_events.size()==1 and is_equal_approx(hp_events[0].amount,0.5), "Spike deals 5 HUD HP on first walking contact")
	await idle_player()
	check(not a.is_player_in_danger(player), "Hurt response pushes Player outside the spike footprint")
	await capture("n231-spike-exposed")
	await place(foot(a)+Vector3(0,0,2.2))
	var health: float=player.health
	await ticks(245)
	check(a._phase==0 and not a._spikes.visible and is_equal_approx(player.health,health),"Spike exposure/retract cycle ends and leaving stops damage")
	reset_health()
	await place(foot(b)+Vector3(0,0,1.25))
	await idle_player()
	Input.action_press("up")
	Input.action_press("dash")
	for i in 40:
		if not hp_events.is_empty(): break
		await ticks(1)
	Input.action_release("dash")
	Input.action_release("up")
	check(hp_events.size()==1 and is_equal_approx(hp_events[0].amount,0.5), "dash crossing also takes a single immediate 5 HUD HP hit")
	metrics.spike={"dash_events":hp_events.duplicate(true)}
	check(a._spikes!=b._spikes,"Spike state nodes independent between instances")
func checkpoint() -> void:
	reset_health()
	var auto: Node3D
	for node in get_nodes_in_group("spawn_points"):
		if stage.is_ancestor_of(node) and node.get("id")=="f1_start": auto=node; break
	check(auto!=null and auto.get_node("PillarVisual").visible and auto.get_node("PillarVisual").mesh!=null and auto.get_node("PillarVisual/Runes").mesh!=null,"authored f1_start checkpoint has actual stone/rune meshes")
	if auto==null: return
	# Clear only isolated fixture checkpoint identity to exercise real contact activation.
	manager.checkpoint_id=""
	manager.checkpoint_stage=""
	var destination: Vector3=auto.global_position
	destination.y=1.02
	await place(destination+Vector3(0,0,3))
	await idle_player()
	await walk(PackedVector3Array([player.global_position,destination]),"authored pillar native contact")
	await ticks(30)
	check(manager.checkpoint_id==auto.id and manager.checkpoint_stage==stage.scene_file_path,"pillar contact writes original stage/id checkpoint contract")
	check(float(auto._rune_material.get_shader_parameter("active_mix"))>0.99,"activated pillar rune changes to active blue state")
	await capture("n231-checkpoint-pillar")
func _quiet(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
	scene.get_node("BasementStory").set_process(false)
	scene.child_entered_tree.connect(func(child: Node) -> void:
		if child.name=="MentorGuide":child._automatic_dialogue=false)
