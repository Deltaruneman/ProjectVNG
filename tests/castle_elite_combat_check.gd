extends "res://tests/basement_fixture_helpers.gd"

func label_at(at: Vector3, text: String) -> void:
	var label := Label3D.new()
	stage.add_child(label)
	label.position = at
	label.text = text
	label.font_size = 32
	label.pixel_size = 0.009
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true

var player
var actors:Array=[]
var hurt_contacts:=0
func run() -> void:
	if not "N208" in OS.get_user_data_dir() and not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n208-combat.json"
	manager.reset()
	stage = Node3D.new()
	stage.name = "N208EliteCombat"
	root.add_child(stage)
	current_scene = stage
	var floor := StaticBody3D.new()
	stage.add_child(floor)
	floor.position.y = -0.25
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3(40, 0.5, 30)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("363c49")
	mesh.material_override = material
	floor.add_child(mesh)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(40, 0.5, 30)
	floor.add_child(collision)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("171d2a")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.8
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-55, -35, 0)
	player = load("res://scenes/player/player.tscn").instantiate()
	stage.add_child(player)
	player.fsm._update(0.0)
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	player.position = Vector3(0, 0, 6)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.position = Vector3(0, 10, 16)
	cam.look_at(Vector3(0, 1, 0))
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 17
	cam.make_current()
	player.get_node("Direction/HurtArea3D").hurt.connect(func(_d,_n):hurt_contacts+=1)
	var kinds:=["grandwarrior","grandmage","solar","lunar"]
	var originals:=["skeleton/skeleton_warrior","skeleton/skeleton_mage","arcane/evil_wizard_1","arcane/evil_wizard_2"]
	for i in 4:
		var actor=load("res://scenes/enemies/evolved/castle_"+kinds[i]+".tscn").instantiate()
		stage.add_child(actor)
		actor.position=Vector3(-6+i*4,0,0)
		actor.set_physics_process(false)
		actor.found_player=null
		actors.append(actor)
		label_at(actor.position+Vector3(0,-0.1,1.0),kinds[i])
		var original=load("res://scenes/enemies/"+originals[i]+".tscn").instantiate()
		var hp_ok: bool = (actor.max_health == 2 and original.max_health == 2) if actor.uses_ranged_detection() else actor.max_health > original.max_health
		check(hp_ok and actor.attack_damage>original.attack_damage and actor.attack_range>original.attack_range,kinds[i]+" expected HP and stronger damage/reach")
		original.free()
	await ticks(160)
	await capture("n208-castle-roster")
	for actor in actors:
		actor.position=Vector3(40+actors.find(actor)*4,0,0)
		actor.hide()
	# Each authored visible attack callback, with real native damage/projectiles/hazards.
	for entry in [[0,"cleave",2.0],[0,"charge",5.0],[1,"bone_fan",5.0],[1,"bone_trap",4.0],[2,"sun_lance",5.0],[2,"solar_marks",4.0],[2,"nova",2.0],[3,"lunar_lunge",4.0],[3,"lunar_sweep",2.5],[3,"crescent_wave",5.0]]:
		var actor=actors[entry[0]]
		await reset(actor,float(entry[2]))
		actor.begin_action(entry[1])
		check(actor.state==&"windup" and actor.windup_remaining>=0.30 and actor.windup_remaining<=0.60 and is_instance_valid(actor._warning),entry[1]+" shorter explicit warning before attack")
		var locked:Vector3=actor.locked_direction
		player.position.x+=0.2
		check(actor.locked_direction==locked,entry[1]+" committed direction does not home")
		player.position.x-=0.2
		await capture("n208-warning-"+entry[1])
		var before:=hurt_contacts
		var before_impacts:int=actor.impacts
		actor._start_strike()
		await ticks(120 if entry[1] in ["bone_fan","bone_trap","solar_marks"] else 80)
		check(actor.impacts==before_impacts+1,entry[1]+" native animation callback fires exactly once")
		if entry[1] not in ["charge","lunar_lunge"]:
			check(hurt_contacts==before+1 and is_equal_approx(player.health,player.max_health-2),entry[1]+" actual impact applies2damage exactly once")
		var after:=hurt_contacts
		actor.attack()
		check(hurt_contacts==after,entry[1]+" duplicate callback cannot damage again")
		actor._cancel_action()
		actor._clear_owned()
		actor.position=Vector3(40,0,0)
		actor.hide()
	# Automatic choices are contextual, not merely manually callable moves.
	for entry in [[0,2.0,0,"cleave"],[0,5.0,0,"charge"],[1,5.0,0,"bone_fan"],[1,5.0,2,"bone_trap"],[2,5.0,0,"sun_lance"],[2,5.0,1,"solar_marks"],[2,2.0,0,"nova"],[3,2.0,0,"lunar_sweep"],[3,5.0,0,"lunar_lunge"],[3,5.0,1,"crescent_wave"]]:
		var actor=actors[entry[0]]
		await reset(actor,entry[1])
		actor.cooldown=0
		actor.action_count=entry[2]
		actor._decide(0.016)
		check(actor.state==&"windup" and actor.action==entry[3],"native AI selects "+entry[3]+" from range/cycle")
		actor._cancel_action()
		actor.position=Vector3(40,0,0)
		actor.hide()
	for index in [1,3]:
		var actor=actors[index]
		await reset(actor,2.0 if index==1 else 5.0)
		actor.cooldown=10
		actor._escape_cooldown=0
		actor._decide(0.016)
		check(actor.state == (&"idle" if index == 1 else &"reposition"), "mage holds position and Lunar still sidesteps in recovery")
		var at:Vector3=actor.position
		actor.set_physics_process(true)
		await ticks(8)
		actor.set_physics_process(false)
		var shift := Vector2(actor.position.x - at.x, actor.position.z - at.z).length()
		check(shift < 0.05 if index == 1 else shift > 0.2, "native movement matches the selected combat behavior")
		actor._cancel_action()
		actor.position=Vector3(40,0,0)
		actor.hide()
	# At close range, several bullets from one fan cannot shotgun the same player.
	await reset(actors[1],2.0)
	actors[1].begin_action("bone_fan")
	actors[1]._start_strike()
	var fan_hits:=hurt_contacts
	await ticks(120)
	check(hurt_contacts==fan_hits+1 and player.health==player.max_health-2,"one projectile fan cannot shotgun player multiple times")
	actors[1]._clear_owned()
	actors[1].position=Vector3(40,0,0)
	actors[1].hide()
	# Real physics movement in charges, wall and floor safety.
	for index in [0,3]:
		var actor=actors[index]
		await reset(actor,5.0)
		actor.begin_action("charge" if index==0 else "lunar_lunge")
		actor._start_strike()
		actor.cooldown=10
		actor.set_physics_process(true)
		var at:Vector3=actor.position
		await ticks(55)
		actor.set_physics_process(false)
		check(actor.position.distance_to(at)>1 and actor.position.y>=-0.05,"native charge moves through physics on floor")
		actor._cancel_action()
		actor.position=Vector3(40,0,0)
		actor.hide()
	var warrior=actors[0]
	await reset(warrior,2.0)
	warrior._combo_remaining=2
	warrior.begin_action("cleave")
	warrior.cooldown=10
	warrior.set_physics_process(true)
	player.invincible=true
	var count:int=warrior.impacts
	await ticks(230)
	warrior.set_physics_process(false)
	check(warrior.impacts==count+2,"Warrior actual separately warned two-cleave combo")
	await reset(warrior,2.0)
	warrior.begin_action("cleave")
	var remaining:float=warrior.windup_remaining
	warrior.set_physics_process(true)
	paused=true
	await create_timer(0.15,true,false,true).timeout
	check(is_equal_approx(warrior.windup_remaining,remaining),"pause holds warning/attack timeline")
	paused=false
	warrior.set_physics_process(false)
	warrior.on_parried(Vector3.BACK)
	check(warrior.state==&"hurt" and not is_instance_valid(warrior._warning) and warrior._combo_remaining==0,"parry cancels warning and combo")
	for kind in ["freeze","stun","hurt","target_loss"]:
		await reset(warrior,2.0)
		warrior.begin_action("cleave")
		if kind=="freeze":warrior.apply_skill_freeze(0.1)
		elif kind=="stun":warrior.apply_skill_stun(0.1)
		elif kind=="hurt":warrior._on_hurt_area_3d_hurt(Vector3.BACK,1)
		else:warrior.found_player=null;warrior._physics_process(0.02)
		check(not is_instance_valid(warrior._warning) or warrior._warning.is_queued_for_deletion(),kind+" cancels queued warning")
		await ticks(15)
		check(warrior._combo_remaining==0,kind+" leaves no queued combo")
	# Actual Player parry interrupts re-entrantly during a visible strike.
	await reset(warrior,2.0)
	warrior.begin_action("cleave")
	warrior._start_strike()
	player.fsm.change_state(player.fsm.states.parry)
	player.fsm._update(0)
	var hp:float=player.health
	warrior.attack()
	check(player.health==hp and warrior.state==&"hurt" and player.fsm.states.parry._phase==2,"native Player equipped parry protects HP and interrupts elite")
	await reset(warrior,2.0)
	var wall:=StaticBody3D.new()
	stage.add_child(wall)
	wall.position=Vector3(0,1,1)
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(5,3,0.3)
	wall.add_child(shape)
	await ticks(3)
	check(warrior._motion.safe_direction(Vector3.BACK,1.5).is_zero_approx(),"safe motion refuses physical wall")
	var hits:=hurt_contacts
	warrior.begin_action("cleave")
	warrior._start_strike()
	warrior.attack()
	check(hurt_contacts==hits,"melee cannot damage through actual wall")
	wall.queue_free()
	await ticks(3)
	warrior.position=Vector3(0,0,14.6)
	check(warrior._motion.safe_direction(Vector3.BACK,1.0).is_zero_approx(),"safe motion refuses floor edge")
	await reset(warrior,2.0)
	warrior.begin_action("cleave")
	warrior._start_strike()
	player.position.y=3
	var contacts:=hurt_contacts
	warrior.attack()
	check(hurt_contacts==contacts,"strike cannot hit another floor")
	# Day/night explicit-role adapter and original fallback classification.
	for i in 4:
		var actor=actors[i]
		actor.found_player=null
		var phase=load("res://scripts/day_night_enemy.gd")
		phase.apply(actor,true)
		check(actor.get_meta("phase_profile")==actor.evolved_phase_role+"_night","evolved Castle role gets native night profile")
		var health_before:float=actor.health
		phase.apply(actor,false)
		check(actor.health<=health_before,"phase return never heals")
	# Death clears owned warned hazards and non-reflected projectiles.
	var mage=actors[1]
	await reset(mage,5.0)
	mage.begin_action("bone_trap")
	mage._start_strike()
	mage.attack()
	check(get_nodes_in_group("castle_elite_hazards").size()==1,"caster owns bounded pending trap")
	mage._on_hurt_area_3d_hurt(Vector3.BACK,999)
	await ticks(160)
	check(not is_instance_valid(mage) and get_nodes_in_group("castle_elite_hazards").is_empty(),"lethal caster death cancels and frees owned hazard")
	print("N208_COMBAT_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)

func reset(actor: Node,distance: float) -> void:
	actor.set_physics_process(false)
	actor._cancel_action()
	actor._clear_owned()
	actor.state=&"idle"
	actor.retaliation=0
	actor.anim_player.speed_scale=1
	actor.anim_player.play("idle")
	actor.position=Vector3.ZERO
	actor.velocity=Vector3.ZERO
	actor.show()
	actor.found_player=player
	player.position=Vector3(0,0,distance)
	player.velocity=Vector3.ZERO
	player.fsm._update(1)
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0)
	player.health=player.max_health
	player.invincible=false
	player.is_invulnerable=false
	player._brimstone_grace_remaining=0
	await ticks(2)
