extends Node3D
var player: Player
var checks := 0
var failures := 0
var contact_count := 0
var contact_strikes: Array[int] = []
var contact_target: Node
var rows: Array = []

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",title)

func frames(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func capture(title: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://n198-" + title + ".png")

func _ready() -> void:
	if not "CombatN198" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run.call_deferred()

func run() -> void:
	SaveSystem.save_path = "user://n198-damage-fixture.json"
	GameManager.reset()
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("292538")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.9
	add_child(environment)
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40,0.2,40)
	shape.shape = box
	floor.add_child(shape)
	floor.position.y = -0.1
	add_child(floor)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4,6,8)
	camera.look_at(Vector3(0,0.7,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9
	player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.invincible = true
	await frames(15)
	player.get_node("Direction/HitArea3D").hitted.connect(func(area: Area3D):
		if is_instance_valid(contact_target) and area == contact_target.get_node("Direction/HurtArea3D"):
			contact_count += 1
			contact_strikes.append(player.fsm.states.attack._strike_index))
	for kind in (["starter_blade"] if OS.get_cmdline_user_args().has("--quick") else ["starter_blade","sword","axe","spear","dagger"]):
		GameManager.equip_item(GameManager.grant_item(kind))
		for direction in (2 if OS.get_cmdline_user_args().has("--quick") else 8):
			await settle()
			player.position = Vector3.ZERO
			player.velocity = Vector3.ZERO
			var target := await spawn("res://scenes/enemies/training_dummy.tscn", Vector3.BACK.rotated(Vector3.UP, direction * PI/4.0) * 1.8)
			contact_target = target
			contact_count = 0
			contact_strikes.clear()
			var hp := target.health
			await swing()
			check(contact_count >= 1 and target.health < hp, "%s direction%d first native click damages target HP=%s->%s" % [kind,direction,hp,target.health])
			var unique := {}
			for index in contact_strikes: unique[index] = true
			check(unique.size() == contact_count, "%s direction%d at most1contact per native strike" % [kind,direction])
			rows.append({"weapon":kind,"direction":direction,"contacts":contact_count,"strike_indices":contact_strikes.duplicate(),"damage":hp-target.health})
			target.queue_free()
			await frames(3)
	# Real receiver callbacks separate hurt immunity from an absent melee contact.
	for path in ["res://scenes/enemies/skeleton/skeleton_warrior.tscn","res://scenes/enemies/skeleton/skeleton_mage.tscn","res://scenes/enemies/arcane/evil_wizard_1.tscn","res://scenes/enemies/crab/crab.tscn","res://scenes/enemies/training_dummy.tscn","fallback"]:
		await settle()
		player.position = Vector3.ZERO
		var enemy := await spawn(path,Vector3(1.7,0,0))
		var hurt: HurtArea3D = enemy.get_node("Direction/HurtArea3D")
		var initial := enemy.health
		hurt.take_damage(Vector3.RIGHT,1,player)
		if enemy.fsm != null: enemy.fsm._update(0.0)
		await frames(1)
		check(enemy.health == initial - 1, path + " first attributed hit accepted")
		var before := enemy.health
		var anim_position := enemy.anim_player.current_animation_position if not enemy.anim_player.current_animation.is_empty() else 0.0
		hurt.take_damage(Vector3.RIGHT,1,player)
		check(enemy.health == before - 1,path + " next hit during hurt still deals damage")
		check((enemy.anim_player.current_animation_position if not enemy.anim_player.current_animation.is_empty() else 0.0) >= anim_position - 0.001,path + " second hurt hit does not restart animation")
		enemy.apply_skill_stun(0.7)
		before = enemy.health
		hurt.take_damage(Vector3.RIGHT,2,player)
		check(enemy.health == before - 2,path + " native attributed damage during hurt+stun accepted")
		check(enemy._skill_stun_running,path + " damage does not consume stun status")
		hurt.take_damage(Vector3.RIGHT,999,player)
		if enemy.fsm != null and not enemy.is_queued_for_deletion(): enemy.fsm._update(0.0)
		check(enemy.health == 0,path + " lethal damage during stun reaches native death")
		if not enemy.is_queued_for_deletion(): enemy.queue_free()
		await frames(3)
	for stun_first in [false,true]:
		var fallback := await spawn("fallback",Vector3(6,0,0))
		fallback.set_physics_process(true)
		if stun_first: fallback.apply_skill_stun(0.6)
		fallback.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,1,player)
		if not stun_first: fallback.apply_skill_stun(0.6)
		await frames(18)
		check(fallback._skill_stun_running and not fallback.is_physics_processing(), "fallback completion cannot end longer stun ordering=" + str(stun_first))
		await frames(30)
		check(not fallback._skill_stun_running and fallback.is_physics_processing(), "stun restores original physics after fallback ordering=" + str(stun_first))
		fallback.queue_free()
		await frames(3)
	# Native melee while target is in paused hurt: a contact must reduce HP.
	await settle()
	GameManager.equip_item(GameManager.grant_item("sword"))
	player.position = Vector3.ZERO
	var stunned := await spawn("res://scenes/enemies/skeleton/skeleton_warrior.tscn",Vector3(1.7,0,0))
	stunned.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,1,player)
	stunned.apply_skill_stun(1.2)
	contact_target = stunned
	contact_count = 0
	var hp := stunned.health
	await swing(22)
	check(contact_count == 1,"native first melee into stunned hurt enemy reaches hitbox")
	check(stunned.health < hp,"native first melee into stunned hurt enemy reduces HP")
	await capture("stunned-melee")
	stunned.queue_free()
	await frames(4)
	# Explicit invulnerability, appear and dead guards must stay intact.
	var guard := await spawn("res://scenes/enemies/arcane/evil_wizard_1.tscn",Vector3(5,0,0))
	var guard_hurt: HurtArea3D = guard.get_node("Direction/HurtArea3D")
	var guard_hp := guard.health
	guard.invincible = true
	guard_hurt.take_damage(Vector3.ZERO,1,player)
	check(guard.health == guard_hp,"explicit invincible flag still blocks damage")
	guard.invincible = false
	guard.state = &"appear"
	guard_hurt.take_damage(Vector3.ZERO,1,player)
	check(guard.health == guard_hp,"authored appear immunity preserved")
	guard.state = &"death"
	guard_hurt.take_damage(Vector3.ZERO,1,player)
	check(guard.health == guard_hp,"dead-state callback ignored")
	guard.queue_free()
	await frames(3)
	await settle()
	var cancelled := await spawn("res://scenes/enemies/training_dummy.tscn",Vector3(1.7,0,0))
	var cancel_hp := cancelled.health
	Input.action_press("attack")
	for i in 10:
		await frames(1)
		if player.fsm.current_state == player.fsm.states.attack: break
	Input.action_release("attack")
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	await frames(30)
	check(cancelled.health == cancel_hp,"cancel before hit window cannot deliver a stale melee contact")
	cancelled.queue_free()
	await frames(3)
	# A stunned FSM enemy must actually enter and finish death, not remain queued forever.
	var lethal := await spawn("res://scenes/enemies/crab/crab.tscn",Vector3(6,0,0))
	lethal.movement_enabled = false
	lethal.set_physics_process(true)
	lethal.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,1,player)
	await frames(2)
	lethal.apply_skill_stun(1.0)
	lethal.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,999,player)
	await frames(4)
	check(lethal.health == 0 and lethal.fsm.current_state == lethal.fsm.states.dead,"lethal hit during stun starts native FSM death immediately")
	var ref: WeakRef = weakref(lethal)
	await frames(100)
	check(ref.get_ref() == null,"native FSM dead cleanup completes after lethal stunned hit")
	if is_instance_valid(lethal): lethal.queue_free()
	await frames(3)
	var dot := await spawn("res://scenes/enemies/skeleton/skeleton_warrior.tscn",Vector3(6,0,0))
	dot.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,1,player)
	dot.apply_skill_stun(1.4)
	dot.apply_skill_burn(player)
	var burn_hp := dot.health
	await frames(65)
	check(is_equal_approx(dot.health,burn_hp - 0.5),"native burn tick still damages during hurt and stun")
	check(dot._skill_stun_running,"burn tick preserves remaining stun")
	dot.queue_free()
	await frames(3)
	FileAccess.open("user://n198-first-hit-metrics.json",FileAccess.WRITE).store_string(JSON.stringify(rows,"\t"))
	print("ENEMY_HIT_RECEPTION_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)

func spawn(path: String,at: Vector3) -> EnemyCharacter:
	var actor := load("res://scenes/enemies/training_dummy.tscn" if path == "fallback" else path).instantiate() as EnemyCharacter
	actor.max_health = 100
	actor.exp_point_drop = 0
	actor.position = at
	add_child(actor)
	if actor.fsm != null: actor.fsm._update(0.0)
	actor._check_changed_animation()
	if path == "fallback":
		var library: AnimationLibrary = actor.anim_player.get_animation_library("").duplicate(true)
		for animation in library.get_animation_list():
			if "hurt" in str(animation).to_lower(): library.remove_animation(animation)
		actor.anim_player.remove_animation_library("")
		actor.anim_player.add_animation_library("",library)
		actor.anim_player.play("idle_down")
	actor.set_physics_process(false)
	await frames(3)
	return actor

func settle() -> void:
	Input.action_release("attack")
	for i in 120:
		if player.fsm.current_state.name == "Idle" and player.attack_input_cooldown <= 0.0: break
		await frames(1)
	player.velocity = Vector3.ZERO

func swing(wait_frames := 45) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_J
	key.physical_keycode = KEY_J
	key.pressed = true
	Input.parse_input_event(key)
	await frames(2)
	key = InputEventKey.new()
	key.keycode = KEY_J
	key.physical_keycode = KEY_J
	Input.parse_input_event(key)
	var traced := false
	for i in wait_frames:
		await frames(1)
		if OS.get_cmdline_user_args().has("--quick") and not traced and player.fsm.states.attack._hit_active:
			traced = true
			var shape: CollisionShape3D = player.get_node("Direction/HitArea3D/CollisionShape3D")
			print("HIT_TRACE forward=", player.forward(), " shape_pose=", shape.global_transform, " shape=", shape.shape.size, " target_local=",shape.to_local(contact_target.global_position), " player=",player.global_position," target=",contact_target.global_position)

