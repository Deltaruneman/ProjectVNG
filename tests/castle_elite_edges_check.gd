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
	if not "N208" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n208-edges.json"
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
	var warrior=actors[0]
	await reset(warrior,2.0)
	warrior._on_hurt_area_3d_hurt(Vector3.BACK,1)
	await ticks(35)
	check(warrior.retaliation>=1.5,"post-hurt poise covers the next warned melee impact")
	warrior.begin_action("cleave")
	var before:float=warrior.health
	warrior._on_hurt_area_3d_hurt(Vector3.BACK,2)
	check(warrior.health==before-2 and warrior.state==&"windup","retaliation accepts damage without repeated normal-hit stun lock")
	warrior.on_parried(Vector3.BACK)
	check(warrior.state==&"hurt" and warrior.retaliation==0,"parry always breaks retaliation poise")
	await reset(warrior,2.0)
	warrior.cooldown=0
	warrior._decide(0.016)
	var mage=actors[1]
	await reset(mage,5.0)
	mage.cooldown=0
	mage._decide(0.016)
	var solar=actors[2]
	await reset(solar,5.0)
	solar.cooldown=0
	solar._decide(0.016)
	check(warrior.state==&"windup" and mage.state==&"windup" and solar.state!=&"windup","local attack slots cap simultaneous attackers at two")
	for actor in actors:
		actor._cancel_action()
		actor.state=&"idle"
		actor.position=Vector3(40+actors.find(actor)*4,0,0)
		actor.hide()
	await reset(mage,4.0)
	mage.begin_action("bone_trap")
	mage._start_strike()
	mage.attack()
	mage._on_animation_finished(&"attack")
	mage.found_player=null
	mage._physics_process(0.02)
	await ticks(2)
	check(get_nodes_in_group("castle_elite_hazards").is_empty(),"target loss after cast cancels pending hazard during recovery")
	await reset(mage,4.0)
	mage.begin_action("bone_trap")
	mage._start_strike()
	mage.attack()
	var trap=get_nodes_in_group("castle_elite_hazards")[0]
	var hits:=hurt_contacts
	trap._physics_process(0.76)
	trap._physics_process(0.76)
	check(hurt_contacts==hits+1 and player.health==player.max_health-2,"warned hazard latches damage once even on repeated update")
	await reset(solar,5.0)
	mage._clear_owned()
	mage.position=Vector3(40,0,0)
	mage.hide()
	solar.begin_action("sun_lance")
	solar._start_strike()
	player.position.x=0.8
	hits=hurt_contacts
	solar.attack()
	check(hurt_contacts==hits,"sun lance misses outside its visible1.1metre line")
	await reset(warrior,2.0)
	solar._cancel_action()
	solar.position=Vector3(40,0,0)
	solar.hide()
	warrior.begin_action("cleave")
	warrior._start_strike()
	player.position.z=-2
	hits=hurt_contacts
	warrior.attack()
	check(hurt_contacts==hits,"committed cleave misses player who dodged behind")
	await reset(mage,5.0)
	warrior._cancel_action()
	warrior.position=Vector3(40,0,0)
	warrior.hide()
	var wall:=StaticBody3D.new()
	stage.add_child(wall)
	wall.position=Vector3(0,1,2)
	var collider:=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3(8,3,0.35)
	wall.add_child(collider)
	await ticks(3)
	mage.begin_action("bone_fan")
	mage._start_strike()
	hits=hurt_contacts
	mage.attack()
	await ticks(50)
	check(hurt_contacts==hits,"native projectile fan is physically blocked by wall")
	mage._cancel_action()
	mage._clear_owned()
	mage.begin_action("bone_trap")
	mage._start_strike()
	mage.attack()
	check(get_nodes_in_group("castle_elite_hazards").is_empty(),"caster cannot place a trap through a wall")
	wall.queue_free()
	await ticks(3)
	await reset(warrior,6.5)
	mage._clear_owned()
	mage.position=Vector3(40,0,0)
	mage.hide()
	warrior.cooldown=0
	warrior._decide(0.016)
	check(warrior.state!=&"windup","melee approaches instead of charging beyond warned six-metre reach")
	warrior._cancel_action()
	warrior.position=Vector3(40,0,0)
	warrior.hide()
	await reset(mage,5.0)
	mage.begin_action("bone_fan")
	mage._start_strike()
	mage.attack()
	var paused_shot=mage._owned[0]
	var age_before:float=paused_shot._age
	paused=true
	await create_timer(0.15,true,false,true).timeout
	check(is_instance_valid(paused_shot) and is_equal_approx(paused_shot._age,age_before),"pause holds projectile travel lifetime")
	paused=false
	mage._clear_owned()
	await ticks(2)
	mage._cancel_action()
	mage.begin_action("bone_fan")
	mage._start_strike()
	mage.attack()
	var reflected=mage._owned[0]
	reflected._age=reflected.lifetime*0.9
	reflected.parry_from_player(player)
	check(is_zero_approx(reflected._age),"parry at maximum forward travel grants a fresh bounded return trip")
	reflected._age=0.1
	reflected.parry_from_player(player)
	check(is_equal_approx(reflected._age,0.1),"already reflected shot cannot reset return lifetime twice")
	var other=mage._owned[1]
	mage._on_hurt_area_3d_hurt(Vector3.BACK,999)
	check(is_instance_valid(reflected) and not reflected.is_queued_for_deletion() and reflected.get_node("HitArea3D").attacker==player,"Player-reflected bullet survives former caster death with Player attribution")
	check(other.is_queued_for_deletion(),"caster death removes unreflected owned bullets")
	reflected.queue_free()
	await ticks(150)
	for path in ["skeleton/skeleton_warrior","skeleton/skeleton_mage","arcane/evil_wizard_1","arcane/evil_wizard_2"]:
		var actor=load("res://scenes/enemies/"+path+".tscn").instantiate()
		var role:String=load("res://scripts/day_night_enemy.gd").role(actor)
		check(role==("knight" if path.ends_with("warrior") else ("heavy" if path.ends_with("2") else "mage")),"original native phase fallback preserved "+path)
		actor.free()
	print("N208_EDGE_CHECKS=",checks," FAILURES=",failures)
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
