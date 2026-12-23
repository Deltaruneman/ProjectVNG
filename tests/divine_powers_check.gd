extends Node
const POWERS := preload("res://scripts/divine_powers.gd")
var stage: Stage
var passed:=0
var failed:=0
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		get_tree().quit(3)
		return
	process_mode=Node.PROCESS_MODE_ALWAYS
	run.call_deferred()
func tick(n: int) -> void:
	for i in n: await get_tree().physics_frame
func check(ok: bool,label: String) -> void:
	if ok: passed+=1
	else: failed+=1
	print("PASS " if ok else "FAIL ",label)
func shot(key: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://divine_"+key+".png")
func run() -> void:
	get_window().size=Vector2i(1152,648)
	SaveSystem.save_path="user://divine-powers-check.json"
	GameManager.reset()
	GameManager._booted=true
	for key in ["possession","basement_practice","b1_clear","b2_arrival","b2_clear","b3_arrival","garden_first_arrival_seen","garden_before_castle","castle_first_arrival_seen"]:
		GameManager.flags["story_"+key]=true
	GameManager.flags["arcana_inscriptions:slots"]=["ember","fury","tempo"]
	get_tree().current_scene=null
	GameManager.change_stage("res://levels/level_1/garden.tscn","garden_start")
	for i in 600:
		await tick(1)
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage): break
	stage=GameManager.current_stage
	await tick(20)
	check(not stage.has_node("ArcanaRewards"),"inscription controller removed even with legacy slots")
	var book=stage.find_child("SkillTree",true,false)
	check(book!=null,"spellbook exists")
	if book==null:
		get_tree().quit(2)
		return
	book._refresh()
	check(not book._tabs.divine.visible,"chapter hidden before divine ownership")
	check(POWERS.owned().is_empty(),"no unearned powers")
	GameManager.flags["castle_summit_chronos_defeated"]=true
	check(POWERS.owned()==["cronos"],"legacy Chronos clear grants Core ownership")
	check(POWERS.equipped()=="cronos","legacy equipped fallback is Core")
	book.set_open(true)
	await tick(80)
	book._tabs.divine.pressed.emit()
	await tick(80)
	check(book._tab=="divine","real chapter button turns to divine")
	check(not book._divine_list.visible and book._description_scroll.visible and book._content.has_node("DivineSigil"),"left description and right sketch sigil")
	check(book._confirm_button.disabled,"current power marked equipped")
	await shot("core")
	GameManager.flags["space_regent_defeated"]=true
	book._refresh()
	book._content.get_node("DivineSigil/Power_astral").pressed.emit()
	check(POWERS.equipped()=="cronos","preview does not equip")
	book._confirm_button.pressed.emit()
	check(POWERS.equipped()=="astral","equip button changes carried power")
	await shot("astral")
	GameManager.flags[POWERS.KEY]="cronos"
	GameManager.load_game()
	check(POWERS.equipped()=="astral","equipped selection survives save/load")
	get_window().size=Vector2i(648,1152)
	await tick(8)
	await shot("portrait")
	get_window().size=Vector2i(1152,648)
	await tick(8)
	book._tabs.weapon.pressed.emit()
	await tick(80)
	check(book._tab=="weapon" and not book._divine_list.visible,"normal chapter restores layout")
	book.set_open(false)
	await tick(80)
	check(not get_tree().paused,"closing book returns gameplay")
	var hero:=stage.player
	hero.global_position=Vector3(24,1.04,12)
	hero.velocity=Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await tick(8)
	hero.stamina=100
	var portal=hero.astral_power
	check(portal.activate(),"missed portal starts")
	check(not portal.active and hero.stamina==65 and portal.cooldown>25,"miss consumes stamina and cooldown")
	portal.cooldown=0
	var enemy=load("res://levels/level_1/space_castle/manta.tscn").instantiate()
	enemy.max_health=100
	enemy.territory=Rect2(10,5,30,20)
	var facing: Vector3=hero.get_node("Direction").global_basis.z
	enemy.position=hero.position+facing*3
	stage.add_child(enemy)
	enemy.set_physics_process(false)
	await tick(3)
	var enemy_start: Vector3=enemy.position
	var player_start:=hero.position
	var impacts: Array=[]
	enemy.health_changed.connect(func(hp,maximum):impacts.append(hp))
	hero.stamina=100
	var press:=InputEventAction.new()
	press.action="core_of_time"
	press.pressed=true
	Input.parse_input_event(press)
	await tick(2)
	check(portal.active and not hero.time_core.active,"E invokes equipped Astral")
	check(not POWERS.equip("cronos"),"cannot swap while power active")
	check(enemy.process_mode==Node.PROCESS_MODE_DISABLED,"ordinary target held")
	await tick(22)
	check(hero.position.y>2 and enemy.position.y>2,"combo launches attacker and victim")
	check(stage.has_node("AstralPowerEffects"),"portal effects exist")
	await shot("combo")
	var min_x:=hero.position.x
	var max_x:=hero.position.x
	for i in 100:
		await tick(1)
		min_x=minf(min_x,hero.position.x)
		max_x=maxf(max_x,hero.position.x)
	check(max_x-min_x>1.5,"combo changes left and right positions")
	check(not portal.active and hero.movement_enabled and not hero.is_talking,"combo releases actor controls")
	check(hero.position.distance_to(player_start)<0.3,"player returns to safe cast origin")
	check(enemy.position.distance_to(enemy_start)<0.3,"victim returns to own ground")
	check(enemy.process_mode==Node.PROCESS_MODE_INHERIT,"target processing restored")
	check(impacts.size()>=4,"opener and repeated combo health impacts")
	check(POWERS.equip("cronos"),"swap after combo")
	check(not hero.time_core.activate(),"swap preserves shared cooldown restriction")
	check(POWERS.equip("astral"),"swap back")
	portal.cooldown=0
	hero.stamina=100
	hero.position=player_start
	enemy.position=player_start+facing*3
	enemy.health=100
	check(portal.activate() and portal.active,"second confirmed capture")
	portal.cancel()
	check(hero.movement_enabled and not hero.is_talking and enemy.process_mode==Node.PROCESS_MODE_INHERIT,"explicit cancel restores actors")
	portal.cooldown=0
	hero.stamina=100
	enemy.status_effects_immune=true
	enemy.position=player_start+facing*3
	var boss_start: Vector3=enemy.position
	check(portal.activate() and portal.active,"boss-style target accepts damaging combo")
	await tick(25)
	check(enemy.position.distance_to(boss_start)<0.1 and enemy.process_mode==Node.PROCESS_MODE_INHERIT,"boss-style target keeps arena position and AI")
	portal.cancel()
	check(hero.position.distance_to(player_start)<0.3,"boss-style cancel restores cast origin")
	portal.cooldown=0
	hero.stamina=100
	enemy.status_effects_immune=false
	check(portal.activate() and portal.active,"capture before target death")
	enemy.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,1000,hero)
	await tick(2)
	check(not portal.active and hero.movement_enabled and not hero.is_talking,"target death releases player")
	check(GameManager.flags.get("arcana_inscriptions:slots")==["ember","fury","tempo"],"legacy inscription data preserved inert")
	
	portal.cooldown=0
	hero.stamina=100
	var exit_enemy=load("res://levels/level_1/space_castle/manta.tscn").instantiate()
	exit_enemy.max_health=100
	exit_enemy.position=hero.position+facing*3
	stage.add_child(exit_enemy)
	exit_enemy.set_physics_process(false)
	check(portal.activate() and portal.active,"capture before scene transition")
	GameManager.change_stage("res://levels/level_1/space_castle.tscn","space_entry")
	for i in 600:
		await tick(1)
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path.ends_with("space_castle.tscn"): break
	stage=GameManager.current_stage
	await tick(10)
	check(stage.player.movement_enabled and not stage.player.astral_power.active,"scene transition clears capture safely")
	var safe:=Vector3(0,1,33)
	var clipped: Vector3=stage.player.astral_power._safe_segment(safe,Vector3(12,1,33))
	check(clipped.distance_to(safe)<0.01,"lateral path rejects chasm crossing")
	check(not stage.has_node("ArcanaRewards"),"Space stage has no inscriptions")
	check(POWERS.equipped()=="astral","carried power survives scene travel")
	print("DIVINE RESULT ",passed,"/",passed+failed)
	await tick(20)
	get_tree().quit(1 if failed else 0)
