extends Node
## Rendered integration fixture. Never write the normal campaign save.
var stage: Stage
var passed := 0
var failed := 0
const BASE := "res://levels/level_1/"
const PATHS := ["space_castle","space_archive","space_bastion","space_throne"]

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		push_error("Run this fixture only in a disposable ArcanaVisualTrial project.")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func check(ok: bool, text: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ",text)

func travel(path: String) -> void:
	for i in 900:
		await get_tree().physics_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path==BASE+path+".tscn":
			stage=GameManager.current_stage
			await frames(15)
			return
	check(false,"travel timeout "+path)

func place(at: Vector3) -> void:
	stage.player.global_position=at
	stage.player.velocity=Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await frames(6)

func shot(key: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://expansion_"+key+".png")

func use_door(node: Node3D, expect: String) -> void:
	var at := node.global_position + Vector3.BACK*1.6
	if node.name=="Return": at=node.global_position+Vector3.FORWARD*1.6
	await place(at)
	var area := node.get_node("InteractiveArea3D")
	check(area._someone_can_interact(),"door in reach "+expect)
	area.interacted.emit()
	await frames(20)
	await travel(expect)
	check(stage.scene_file_path==BASE+expect+".tscn","native transition "+expect)

func open_rooms() -> void:
	for room: Rect2 in stage.data.rooms:
		var center := room.get_center()
		await place(Vector3(center.x, 1.04, center.y))
		await frames(40)
	await place(Vector3(0,1.04,33))

func run() -> void:
	get_window().size=Vector2i(1152,648)
	SaveSystem.save_path="user://space-regions-check.json"
	GameManager.reset()
	GameManager._booted=true
	GameManager.flags["castle_summit_chronos_defeated"]=true
	for key in ["possession","basement_practice","b1_clear","b2_arrival","b2_clear","b3_arrival","garden_first_arrival_seen","garden_before_castle","castle_first_arrival_seen"]:
		GameManager.flags["story_"+key]=true
	var old=get_tree().current_scene
	get_tree().current_scene=null
	if old and old != self: old.queue_free()
	var boss_only := OS.get_cmdline_user_args().has("boss-only")
	if boss_only:
		for r in 3:
			for room in (3 if r==0 else 4):
				GameManager.flags["space_zone_%d_%d" % [r,room]]=true
	GameManager.change_stage(BASE+(PATHS[3] if boss_only else PATHS[0])+".tscn","space_throne_entry" if boss_only else "space_entry")
	await travel(PATHS[3] if boss_only else PATHS[0])
	for region in ([] if boss_only else range(3)):
		check(stage.region==region,"region "+str(region))
		check(not stage.has_node("Astral Regent"),"boss absent from exploration")
		check(stage.groups.values().all(func(n):return n==0),"no mobs before room entry")
		await open_rooms()
		var enemies: Array = []
		for child in stage.get_children():
			if child is EnemyCharacter: enemies.append(child)
		check(enemies.size()==[3,6,6][region],"enemy count "+str(enemies.size()))
		for e in enemies:
			check(e.max_health>45 and e.attack_damage>2,"stronger than Castle baseline")
		var p=stage.player
		var start=p.position
		Input.action_press("right")
		await frames(12)
		Input.action_release("right")
		check(p.position.x>start.x+0.5,"native movement across arrival")
		# Use physical sweeps through the first bridge and against the outer rim.
		await place(Vector3(0,1.04,28))
		check(not p.test_move(p.global_transform,Vector3.FORWARD*3),"open bridge seam")
		await place(Vector3(7,1.04,37))
		check(p.test_move(p.global_transform,Vector3.RIGHT*3),"chasm boundary solid")
		var cp=stage.get_node("WestCheckpoint")
		await place(cp.position+Vector3.BACK*1.05)
		cp.interacted.emit()
		check(GameManager.checkpoint_id==cp.id,"native save crystal")
		check(stage.place_player_at(cp.id),"checkpoint spawn resolves")
		check(p.position.distance_to(cp.get_node("Spawn").global_position)<0.1,"checkpoint position")
		await shot(str(region)+"_arrival")
		var e=enemies[0]
		for other in enemies:
			if other!=e: other.process_mode=Node.PROCESS_MODE_DISABLED
		await place(e.position+Vector3.BACK*0.8)
		p.invincible=true
		await frames(45)
		var mark=e._ring
		check(is_instance_valid(mark),"warning displayed")
		await shot(str(region)+"_warning")
		var clock=e._cast
		check(p.time_core.activate(),"Core activation")
		await frames(35)
		check(is_equal_approx(clock,e._cast),"Core holds cast")
		var hp=e.health
		e.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1,p)
		check(is_equal_approx(e.health,hp),"Core defers hit")
		await shot(str(region)+"_combat")
		await frames(290)
		check(not p.time_core.active and e.health<hp,"Core releases damage")
		e._clear_mark()
		e._rest=0.3
		await place(e.position+Vector3.BACK*0.8)
		p.health=p.max_health
		p.invincible=false
		var hp_before=p.health
		for i in 90:
			await frames(1)
			if is_instance_valid(e._ring):
				await place(e._target+Vector3.UP*0.04)
				break
		await frames(int(e.cast_seconds*60)+4)
		print("DAMAGE ",region," ",hp_before," -> ",p.health)
		check(p.health<hp_before and p.health>0,"single Manta strike damages Player")
		p.invincible=true
		for monster in enemies:
			monster.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1000,p)
		await frames(65)
		for wave in [1,2]:
			for i in stage.data.rooms.size():
				var key := "space_zone_%d_%d" % [region,i]
				check(not GameManager.is_door_unlocked(key) and stage.groups[key]==0,"room pending "+key)
				var center: Vector2 = stage.data.rooms[i].get_center()
				await place(Vector3(center.x,1.04,center.y))
				await frames(90)
				var alive := []
				for mob in stage.get_children():
					if mob is EnemyCharacter and mob.health>0 and mob.territory==stage.data.rooms[i]:
						alive.append(mob)
						check(mob.position.distance_to(p.position)>=4.95,"safe spawn "+key)
				check(alive.size()==stage.WAVE_COUNTS[region][wave],"wave size "+key)
				for mob in alive:
					mob.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1000,p)
		await frames(55)
		check(stage.groups.values().all(func(n):return n==0),"all local encounters cleared")
		for key in stage.groups:
			check(GameManager.is_door_unlocked(key),"persistent clear "+key)
		await place(Vector3(0,1.04,33))
		await shot(str(region)+"_clear")
		await use_door(stage.get_node("Forward"),PATHS[region+1])
	check(stage.arena_only,"separate throne scene")
	check(stage.has_node("Astral Regent"),"boss present only at throne")
	var boss=stage.get_node("Astral Regent")
	stage.player.invincible=true
	await place(Vector3(0,1.04,6))
	check(boss.active,"arena starts at entrance")
	await frames(80)
	await shot("throne")


	# Camera effects use actual damage and natural five-second Core expiry.
	boss._recover(10)
	var fxhero=stage.player
	fxhero.invincible=false
	fxhero.fsm.change_state(fxhero.fsm.states.idle)
	await frames(35)
	fxhero.health=fxhero.max_health
	fxhero.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,2.5,boss)
	check(stage.has_node("CombatImpactScreen"),"heavy hit creates camera effect")
	check(stage.camera_rig._shake_remaining>0,"heavy hit shakes camera")
	await shot("heavy")
	await frames(40)
	fxhero.health=fxhero.max_health
	fxhero.invincible=true
	fxhero.stamina=100
	fxhero.time_core.cooldown=0
	check(fxhero.time_core.activate(),"Core for glass release")
	var boss_hp=boss.health
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1,fxhero)
	await frames(306)
	check(not fxhero.time_core.active and stage.has_node("TimeGlass"),"natural expiry creates glass shatter")
	check(boss.health<boss_hp,"glass coincides with deferred damage release")
	await shot("glass")
	await frames(45)
	check(not stage.has_node("TimeGlass"),"glass layer cleans itself")
	# Deliberate opener tests retain native protection and HurtArea delivery.
	boss._recover(10)
	await place(Vector3(0,1.04,3))
	var hero=stage.player
	var move_before=hero.movement_enabled
	boss._combo_pending=true
	boss._struck=false
	hero.invincible=true
	boss._try_capture(Vector3(0,1,0))
	check(not boss._captured,"invincible opener never captures")
	hero.invincible=false
	hero.ice_shield=1
	boss._struck=false
	boss._try_capture(Vector3(0,1,0))
	check(not boss._captured and hero.ice_shield==0,"shield consumes opener without capture")
	hero.health=hero.max_health
	hero.fsm.change_state(hero.fsm.states.idle)
	await frames(4)
	boss._turn=2
	boss._next_move()
	check(boss._combo_pending and boss.move==boss.Move.AIM,"combo scheduled with lane warning")
	var axis=(boss._to-boss._from).normalized()
	var offset=(boss._to+boss._from)*0.5+axis.cross(Vector3.UP)*4
	offset.y=1.04
	await place(offset)
	hero.invincible=false
	var dodge_hp=hero.health
	await frames(65)
	check(not boss._captured and is_equal_approx(hero.health,dodge_hp),"dodged lane leaves player unharmed and free")
	boss._recover(10)
	await place(Vector3(0,1.04,3))
	hero.invincible=false
	hero.health=hero.max_health
	boss._struck=false
	var impacts: Array = []
	var record := func(hp,maximum): impacts.append(hp)
	hero.health_changed.connect(record)
	boss._try_capture(Vector3(0,1,0))
	check(boss._captured and not hero.movement_enabled,"confirmed opener captures")
	await frames(20)
	check(hero.position.y>3.0,"portal combo launches player into air")
	check(stage.has_node("CombatImpactScreen"),"combo camera pulses")
	await shot("combo")
	await frames(90)
	hero.health_changed.disconnect(record)
	check(impacts.size()>=4,"combo applies opener and three separate health impacts")
	check(not boss._captured and hero.movement_enabled==move_before,"finite combo releases movement")
	await frames(35)
	check(hero.position.y<1.2 and boss.position.y<1.2,"combo slam settles both actors on ground")
	check(hero.health>0,"full combo survivable from base full health")
	hero.invincible=true
	await frames(35)
	hero.invincible=false
	boss._recover(10)
	boss._struck=false
	boss._try_capture(Vector3(0,1,0))
	boss.cancel_portal_combo()
	check(not boss._captured and hero.movement_enabled==move_before,"cancel restores player movement")
	hero.invincible=true
	await frames(35)

	hero.invincible=true
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,90,hero)
	check(boss.phase==2,"phase two at half health")
	boss._turn=4
	boss._next_move()
	check(boss.move==boss.Move.OPEN,"phase two schedules rift warning")
	await frames(60)
	check(stage._pocket and boss.move==boss.Move.RIFT,"rift travels to pocket island")
	await shot("rift")
	await frames(280)
	check(not stage._pocket and hero.position.x<20,"rift timeout returns to arena")
	boss._pocket()
	await frames(4)
	await place(boss._to+Vector3.UP*0.04)
	await frames(4)
	check(not stage._pocket and boss.move==boss.Move.REST,"rift exit gives counterattack window")
	hero.invincible=false
	hero.health=hero.max_health
	boss._struck=false
	boss._try_capture(Vector3(0,1,0))
	check(boss._captured,"capture before boss death")
	boss.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1000,stage.player)
	check(hero.movement_enabled==move_before,"boss death releases captured player")
	await frames(90)
	check(GameManager.is_door_unlocked("space_regent_defeated"),"boss clear persists")
	hero.invincible=false
	hero.health=hero.max_health
	var probe=load("res://levels/level_1/space_castle/regent.tscn").instantiate()
	stage.add_child(probe)
	probe.begin(hero)
	probe._try_capture(Vector3(0,1,0))
	check(probe._captured,"capture before node exit")
	probe.queue_free()
	await frames(2)
	check(hero.movement_enabled==move_before,"node exit releases captured player")
	hero.invincible=true
	await use_door(stage.get_node("Return"),PATHS[2])
	for region in [2,1,0]:
		await open_rooms()
		var count=0
		for child in stage.get_children():
			if child is EnemyCharacter: count+=1
		check(count==0,"cleared mobs stay absent "+str(region))
		check(not stage.has_node("Astral Regent"),"return has no boss")
		await use_door(stage.get_node("Return"),"garden" if region==0 else PATHS[region-1])
	check(stage.scene_file_path.ends_with("garden.tscn"),"full return Garden")
	GameManager.save_game()
	GameManager.flags.erase("space_zone_2_0")
	GameManager.load_game()
	check(GameManager.is_door_unlocked("space_zone_2_0"),"clear survives save/load")
	print("REGIONS RESULT ",passed,"/",passed+failed)
	await frames(40)
	get_tree().quit(1 if failed else 0)
