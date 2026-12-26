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

func matches_chest(chest: Node, frame: String) -> bool:
	if not is_instance_valid(chest): return false
	var sprite := chest.get_node("Sprite3D") as Sprite3D
	var expected := preload("res://assets/map/arcana_25d/atlas.gd").prop(frame) as AtlasTexture
	var texture := sprite.texture as AtlasTexture
	return sprite.is_visible_in_tree() and not chest.get_node("Visual/Model").visible \
		and texture != null and texture.atlas == expected.atlas and texture.region == expected.region

func shot(key: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://expansion_"+key+".png")

func watch_cinematic(ending: bool) -> void:
	var key := "farewell" if ending else "arrival"
	for i in 240:
		if Dialogic.current_timeline != null: break
		await frames(1)
	var film = stage.get_node_or_null("SpaceCinematic")
	check(film != null and film._ending == ending and stage.player.is_talking and get_tree().paused, key+" Dialogic owns pause")
	if film == null: return
	var seen: Array[int] = []
	for i in 150:
		if Dialogic.current_timeline == null: break
		if not seen.has(film._beat) and Dialogic.current_state in [0,1]:
			seen.append(film._beat)
			var clock: float = film._clock
			await frames([24,98,87,129][film._beat] if ending else [70,66,87,81][film._beat])
			if film._beat == 2:
				check(film._taps == 3, key+" three knocks")
			check(film._clock > clock and film._view.is_visible_in_tree(), key+" animated beat "+str(film._beat))
			await shot(key + "_" + str(film._beat))
		if Dialogic.current_state == 1:
			Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state == 0:
			Dialogic.handle_next_event()
		await frames(3)
	await frames(10)
	check(seen == [0,1,2,3], key+" all cues")
	check(not stage.has_node("SpaceCinematic") and not get_tree().paused and stage.player.can_interact(), key+" restores gameplay")
	if ending:
		check(stage.has_node("DivinePowerReward") and not GameManager.flags.get("story_space_farewell_pending", true), "grant banner follows farewell")
	else:
		check(GameManager.flags.get("story_space_arrival_seen", false), "arrival complete")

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
	if not boss_only:
		await watch_cinematic(false)
	for region in ([] if boss_only else range(3)):
		check(stage.region==region,"region "+str(region))
		check(not stage.has_node("Astral Regent"),"boss absent from exploration")
		check(stage._exit.is_locked(), "portal locked on arrival")
		check(stage.battles.size() == [2,3,4][region] and stage.puzzles.size() == [1,1,0][region], "combat majority")
		check(not stage.get_children().any(func(n):return n is EnemyCharacter),"safe arrival")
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
		check(GameManager.checkpoint_id==cp.id,"native save crystal")
		check(stage.place_player_at(cp.id),"checkpoint spawn resolves")
		check(p.position.distance_to(cp.get_node("Spawn").global_position)<0.1,"checkpoint position")
		await shot(str(region)+"_arrival")
		await place(stage.SECRET_ENTRY)
		check(p.position.x > 54 and p.is_on_floor() and stage._secret_open,"hidden island landing")
		check(stage.get_node("Islands/StarEcho").is_playing(),"noncombat star echo")
		await shot(str(region)+"_secret")
		await place(stage.SECRET_EXIT)
		check(p.position.x < 8 and p.is_on_floor(),"clue room return")
		await place(stage._exit.position + Vector3.BACK*1.6)
		stage._exit.get_node("InteractiveArea3D").interacted.emit()
		await frames(10)
		check(not stage._exit._opening and not GameManager.is_changing(),"locked interaction refused")
		var routes := [[0,3], [3,2,1]]
		for i in stage.data.rooms.size():
			var key := "space_zone_%d_%d" % [region,i]
			if stage.is_combat_room(i):
				var center: Vector2 = stage.data.rooms[i].get_center()
				if region == 1 and i == 3:
					await place(Vector3(-27, 1.04, center.y))
					await frames(40)
					check(stage.battles[i].alive == 0, "archive wing safe from distant sentries")
				await place(Vector3(center.x, 1.04, center.y))
				var waves: Array = stage.PATROLS[region][i]
				for wave in waves.size():
					await frames(42 if wave == 0 else 85)
					var alive := stage.get_children().filter(func(n): return n is EnemyCharacter and n.health > 0)
					check(alive.size() == waves[wave].size(), "spawn count " + key)
					if alive.is_empty():
						get_tree().quit(1)
						return
					await shot("patrol_%d_%d_%d" % [region,i,wave])
					for mob in alive:
						check(mob.global_position.distance_to(p.global_position) >= 3.4 and mob.found_player == p, "safe and engaged " + key)
						check(not GameManager.is_door_unlocked(key), "no early reward " + key)
						mob.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 9999, p)
					await frames(4)
			else:
				var puzzle = stage.puzzles[i]
				await place(puzzle.global_position)
				await shot(str(region)+"_puzzle_"+str(i))
				await place(puzzle.gates[(routes[region][0]+1)%4].global_position)
				check(puzzle.step==0 and not GameManager.is_door_unlocked(key),"wrong bearing resets "+key)
				for corner in routes[region]:
					var gate: Vector3 = puzzle.gates[corner].global_position
					await place(gate)
					check(p.position.distance_to(gate)>1.2 and p.is_on_floor(),"safe warp "+key)
			check(GameManager.is_door_unlocked(key),"persistent clear "+key)
			var rewards := stage.get_children().filter(func(n): return "chest_id" in n and n.chest_id==key)
			check(rewards.size()==1,"single chest "+key)
			check(rewards.size()==1 and matches_chest(rewards[0],"chest"),"shared chest "+key)
			if region == 0 and i == 0 and rewards.size() == 1:
				var chest := rewards[0] as Node3D
				await place(chest.global_position + Vector3.RIGHT * 1.35)
				await shot("chest")
				for pressed in [true,false]:
					var event := InputEventAction.new()
					event.action = "interact"
					event.pressed = pressed
					get_viewport().push_input(event)
				await frames(16)
				check(GameManager.flags.has("chest_loot:"+key) and matches_chest(chest,"open_chest"),"shared open frame and committed loot")
				await shot("chest_open")
				await frames(20)
				check(not is_instance_valid(chest),"opened chest removed")
			check(stage._exit.is_locked() == (i+1 < stage.data.rooms.size()),"region gate "+key)
		await place(Vector3(0,1.04,33))
		await shot(str(region)+"_clear")
		await use_door(stage.get_node("Forward"),PATHS[region+1])
	check(stage.arena_only,"separate throne scene")
	check(stage.has_node("Astral Regent"),"boss present only at throne")
	var boss=stage.get_node("Astral Regent")
	stage.player.invincible=true
	await place(Vector3(0,1.04,12))
	check(stage.player.test_move(stage.player.global_transform,Vector3.FORWARD*3),"throne barrier collision")
	await shot("seal")
	await place(Vector3(0,1.04,6))
	check(not boss.active and stage.player.position.z>10.5,"direct bypass rejected")
	for corner in [3,2,1,2]:
		await place(stage.trial.gates[corner].global_position)
	check(GameManager.is_door_unlocked("space_throne_seal") and not stage._seal.visible,"throne seal solved")
	await place(Vector3(0,1.04,6))
	check(boss.active,"arena starts at entrance")
	check(not stage.has_node("SpaceMemory"),"last page hidden until victory")
	await place(Vector3(2,1.04,3))
	check(boss._corona.is_visible_in_tree() and boss._eclipse.get_shader_parameter("awakening") == 0.0,"first form eclipse")
	await frames(30)
	await shot("sovereign")
	await frames(50)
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
	check(boss.phase==1 and boss.health>0,"phase one survives half health")
	var hud = boss.get_node("AstralHUD")
	check(hud.bar.visible and hud.reserve.visible and hud.reserve.value==boss.phase_two_hp,"separate HP bars")
	boss._recover(10)
	boss._turn = 4
	boss._next_move()
	check(boss._volley.size()==5, "five phase one gates")
	var first_damage = boss.attack_damage
	var small: float = boss.sprite.pixel_size * boss.sprite.texture.get_height()
	await place(boss.global_position + Vector3(2.5, 0.04, 1.6))
	boss.take_damage(1000)
	boss.take_damage(1000)
	await frames(48)
	check(boss.move==boss.Move.ASCEND and boss.invincible and boss.health==0 and boss._volley.is_empty(),"protected transformation clears volley")
	check(not boss._death_feedback_played and not GameManager.is_door_unlocked("space_regent_defeated"),"no early death")
	var eclipse: float = stage._arena_floor.get_shader_parameter("eclipse")
	check(eclipse > 0.0 and eclipse < 1.0,"transformation reaches throne")
	var opening: float = boss.sprite.pixel_size * boss.sprite.texture.get_height()
	check(opening > small and boss.sprite.texture.atlas == boss.ATLAS,"first form unfolds")
	await shot("ascend")
	await frames(55)
	check(boss.phase==2 and boss.health==boss.phase_two_hp and boss.attack_damage>first_damage,"fresh second pool and damage")
	check(boss.sprite.pixel_size * boss.sprite.texture.get_height() > opening and boss.sprite.texture.atlas == boss.ASCENDED,"second form completes growth")
	check(hud.bar.value==0 and hud.reserve.value==boss.phase_two_hp,"only second pool active")
	check(stage._sky.get_shader_parameter("eclipse") == 1.0 and hud.title.text.contains("NUỐT SAO"),"second form sky and title")
	await shot("devourer")
	await place(Vector3(0,1.04,3))
	hero.invincible=false
	hero.health=hero.max_health
	await frames(54)
	check(boss._volley.size()==7,"seven phase two gates")
	await shot("volley")
	await frames(34)
	await shot("blades")
	await frames(16)
	check(hero.health==hero.max_health,"warning does no damage")
	await frames(63)
	check(hero.health<hero.max_health,"blade sweep hits player")
	await frames(35)
	boss._recover(10)
	await place(Vector3(0,1.04,3))
	hero.invincible=false
	hero.health=hero.max_health
	boss._turn=0
	boss._next_move()
	await place(Vector3(1.2,1.04,3))
	await frames(130)
	check(hero.health==hero.max_health,"safe lane avoids volley")
	hero.invincible=true
	boss._turn=4
	boss._next_move()
	check(boss.move==boss.Move.OPEN,"phase two schedules rift warning")
	await frames(60)
	check(stage._pocket and boss.move==boss.Move.RIFT,"rift travels to pocket island")
	check(not boss._corona.visible, "rift keeps escape gate clear")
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
	check(stage._arena_floor.get_shader_parameter("eclipse") == 0.0 and not boss._corona.visible,"eclipse removed on defeat")
	check(stage.has_node("SpaceMemory"),"last page appears at victory")
	await frames(90)
	check(GameManager.is_door_unlocked("space_regent_defeated"),"boss clear persists")
	check(matches_chest(stage.get_node_or_null("space_regent"),"chest"),"shared Astral chest")
	await watch_cinematic(true)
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
		check(not stage.has_node("SpaceCinematic"), "no duplicate story on return "+str(region))
		if region == 0 and not boss_only:
			check(not stage.get_children().any(func(n): return "chest_id" in n and n.chest_id == "space_zone_0_0"), "opened reward stays absent on return")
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
	check(not GameManager.flags.get("story_space_farewell_pending", true), "completed farewell saved")
	if not boss_only:
		check(GameManager.flags.get("story_space_arrival_seen", false), "completed arrival saved")
	print("REGIONS RESULT ",passed,"/",passed+failed)
	await frames(40)
	get_tree().quit(1 if failed else 0)
