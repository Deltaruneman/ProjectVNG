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
	await create_timer(360,true,false,true).timeout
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
func lethal(actor: Node) -> void:
	actor.invincible = false
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,999.0)
func place(at: Vector3) -> void:
	stage.player.global_position = at
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await ticks(5)
func probe(gate: Node3D,blocked: bool,label: String) -> void:
	var actor = stage.player
	var previous: Vector3 = actor.global_position
	actor.global_position = gate.to_global(Vector3(0,0.2,-2))
	await ticks(2)
	var hit = actor.move_and_collide(gate.global_basis*Vector3(0,0,4))
	check((hit != null) == blocked,label+" physical barrier")
	actor.global_position = previous
	await ticks(2)
func fight(room: Node) -> void:
	var name: String = room.name
	await place(room.get_node("Trigger").global_position-Vector3.UP*0.8)
	check(room._locked_in and room.wave_spawner._started,name+" real body trigger starts encounter")
	for gate in room.entry_gates:
		check(not gate.is_open,name+" gate locks")
		await probe(gate,true,name)
	var observed := {}
	for i in 2600:
		if room.is_cleared: break
		var wave = room.wave_spawner
		if not wave._spawning_wave and wave._pending_spawns == 0 and not wave._remaining.is_empty():
			if not observed.has(wave._active_wave):
				observed[wave._active_wave] = true
				check(wave._remaining.size() >= 3,name+" wave"+str(wave._active_wave+1)+" actual enemies")
				for enemy in room.enemies.get_children():
					if enemy.health > 0: check(enemy._combat_room == room and GridPathfinder.find(enemy) == stage.get_node("Pathfinder"),name+" native AI room/navigation")
				stage.get_node("ArcanaRewards").scan_rooms()
				check(is_instance_valid(room.wave_spawner._wave_label),name+" native wave announcement")
				await capture(name+"-wave"+str(wave._active_wave+1))
			for enemy in room.enemies.get_children():
				if enemy.health > 0: lethal(enemy)
		await ticks(2)
	check(room.is_cleared and observed.size() == 2,name+" both native waves cleared by damage")
	await ticks(5)
	for gate in room.entry_gates:
		check(gate.is_open,name+" gate reopens")
		await probe(gate,false,name)
	check(room.clear_reward.get_child_count() == 0,name+" ordinary combat room has no chest")
	stage.get_node("ArcanaRewards").scan_rooms()
	check(room.clear_flag in stage.get_node("ArcanaRewards").pending,name+" native Arcana reward")
	if room.clear_reward.get_child_count() > 0:
		room.clear_reward.get_child(0)._open()
		await ticks(45)
	check(not manager.flags.has("chest_loot:"+room.clear_reward_chest_id),name+" ordinary room rolls no chest loot")
func hidden(name: String) -> void:
	var door = stage.get_node("SecretPassages/"+name)
	var root_room = stage.get_node("SecretRooms/"+name)
	var side: float = 1.0 if name in ["Reliquary","Alchemy"] else -1.0
	await place(door.global_position+Vector3(side,0.2,0))
	check(door._someone_can_interact(),name+" wall F eligible after host clear")
	var chest = root_room.get_node("Treasure")
	check(not chest.offscreen_indicator_enabled and chest._indicator == null,name+" no secret chest HUD leak")
	var actor = stage.player
	check(actor.test_move(actor.global_transform,Vector3(-side*3,0,0)),name+" concealed wall physically blocks")
	await press_f()
	await ticks(3)
	check(door.opened and root_room.visible and manager.flags.get(door.flag,false),name+" real F reveals persistent room")
	check(not actor.test_move(actor.global_transform,Vector3(-side*3,0,0)),name+" passage physically opens")
	await place(chest.global_position+Vector3(0,0.2,1.2))
	await capture(name+"-secret")
	chest._open()
	var state = manager.flags.get("chest_loot:"+chest.chest_id,{}).duplicate(true)
	chest._open()
	check(manager.flags.get("chest_loot:"+chest.chest_id,{}) == state,name+" double interaction cannot reroll")
	await ticks(45)
func walk(points: PackedVector3Array,label: String) -> void:
	var destination := points[-1]
	var actor = stage.player
	actor.set_physics_process(true)
	actor.movement_speed = 12
	actor.fsm.change_state(actor.fsm.states.idle)
	await ticks(12)
	check(actor.start_automatic_stairs(points),label+" native grounded movement starts")
	for i in 1800:
		if not actor.is_climbing_stairs(): break
		await ticks(1)
	check(actor.global_position.distance_to(destination) < 0.5,label+" physical connected route arrives at "+str(actor.global_position))
	actor.set_physics_process(false)
func run() -> void:
	if not ("N183" in OS.get_user_data_dir() or "N184" in OS.get_user_data_dir() or "N185" in OS.get_user_data_dir() or "CompactN190" in OS.get_user_data_dir()):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n183-rooms.json"
	manager.reset()
	for key in ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen"]: manager.flags[key] = true
	Engine.time_scale = 3
	manager.change_stage("res://levels/level_1/castle.tscn","castle_f2_start",false)
	stage = await loaded("res://levels/level_1/castle.tscn")
	if stage == null: return
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	var old_door = stage.get_node("F2/Transitions/Door_to_next")
	check(old_door.target_stage == B2 and old_door.is_locked(),"Castle exit points to B2 and preserves clear lock")
	for key in ["castle_f2_cleared","castle_f2_a","castle_f2_b","castle_f2_c","castle_executioner_defeated","castle_necromancer_defeated"]: manager.flags[key] = true
	stage.player.health = 2.5
	old_door._on_interacted()
	stage = await loaded(B2)
	if stage == null: return
	check(stage.player.health == 2.5,"animated Castle door carries fractional HP into B2")
	check(stage.player.global_position.distance_to(Vector3(20,1,83.8)) < 0.8,"Castle door lands at authored B2 entrance")
	check(manager.checkpoint_stage != B2,"B2 arrival preserves contact/F checkpoint policy")
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	manager.gold = 77
	await place(stage.get_node("Transitions/Checkpoint_entry").global_position+Vector3.UP*0.2)
	check(manager.checkpoint_stage == B2 and manager.checkpoint_id == "castle_b2_start","physical checkpoint contact saves B2")
	check(not stage.get_node("TowerGate").is_open,"tower locked before actual room clears")
	for door in stage.get_node("SecretPassages").get_children():
		door._discover()
		check(not door.opened and not door.reveal_root.visible,"hidden wall refuses discovery before host combat clear")
	for room in stage.get_node("Rooms").get_children():
		var path = stage.get_node("Pathfinder").find_path(Vector3(20,1,76),room.get_node("Trigger").global_position)
		check(path.size() > 1,str(room.name)+" connected native floor path")
		await fight(room)
		if room.name != "Sanctum": check(not stage.get_node("TowerGate").is_open,"tower stays locked until all five chambers")
		var secret_name: String = {"Armory":"Reliquary","Archives":"Scribe","Observatory":"Alchemy","Sanctum":"Treasury"}.get(str(room.name),"")
		if not secret_name.is_empty(): await hidden(secret_name)
	check(stage.get_node("TowerGate").is_open and manager.flags.get("castle_b2_cleared",false),"all actual room completions unlock tower")
	await place(Vector3(20,1.2,76))
	await walk(PackedVector3Array([Vector3(20,1,44),Vector3(-12,1,44)]),"entry-hall-armory")
	await walk(PackedVector3Array([Vector3(20,1,44),Vector3(52,1,44),Vector3(52,1,12)]),"hall-archives-sanctum")
	await walk(PackedVector3Array([Vector3(52,1,14),Vector3(20,1,14),Vector3(20,1,44),Vector3(52,1,44),Vector3(52,1,12),Vector3(52,1,-10),Vector3(40,1,-10),Vector3(40,1,-18)]),"branch-loop-and-tower")
	var loot_items := {}
	for key in manager.flags:
		if str(key).begins_with("chest_loot:castle_b2_"): loot_items[key] = manager.flags[key].items.duplicate()
	manager.save_game()
	manager.flags.erase("castle_b2_secret_reliquary_opened")
	manager.load_game()
	check(manager.flags.get("castle_b2_secret_reliquary_opened",false) and manager.flags.get("castle_b2_cleared",false),"native disk save/load preserves new discovery and tower flags")
	manager.gold = 88
	var previous = stage.player
	previous.set_physics_process(true)
	previous.invincible = false
	previous.is_invulnerable = false
	previous._brimstone_grace_remaining = 0.0
	lethal(previous)
	check(previous.health == 0,"actual B2 lethal hit")
	for i in 1800:
		if not is_instance_valid(previous) and not manager.is_changing(): break
		await ticks(1)
	stage = manager.current_stage
	check(stage.player != previous and stage.scene_file_path == B2,"native death reloads B2")
	check(stage.player.global_position.distance_to(stage.get_node("Transitions/Checkpoint_entry/Spawn").global_position) < 0.8,"native death returns to B2 checkpoint")
	check(manager.gold == 77,"native death restores checkpoint inventory/gold snapshot")
	for door in stage.get_node("SecretPassages").get_children(): check(door.opened and door.reveal_root.visible,"secret discovery persists across native death")
	for room in stage.get_node("Rooms").get_children(): check(room.is_cleared and room.wave_spawner._completed,"cleared combat does not respawn on death")
	check(stage.get_node("TowerGate").is_open,"tower clearance persists on death")
	for key in loot_items: check(manager.flags.get(key,{}).get("items",[]) == loot_items[key],"unique B2 chest roll persists across native death")
	stage.get_node("Transitions/Door_from_castle")._on_interacted()
	stage = await loaded("res://levels/level_1/castle.tscn")
	if stage == null: return
	var anchor = stage.get_node("F2/Transitions/Door_to_next/Spawn")
	check(stage.player.global_position.distance_to(anchor.global_position) < 0.8,"B2 animated return door arrives at old Castle door")
	print("N183_ROOM_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
