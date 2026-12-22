extends "res://tests/enemy_tactics_check.gd"
## Run at --fixed-fps 60 with a private VNGHurt user directory.

const WARRIOR := "skeleton/skeleton_warrior"

func _ready() -> void:
	if not "VNGHurt" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run_flinch.call_deferred()

func mob(path: String):
	return spawn_actor("res://scenes/enemies/" + path + ".tscn", Vector3(2, 0, 0))

func hit(actor, damage := 0.25) -> void:
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, damage, player)

func run_flinch() -> void:
	SaveSystem.save_path = "user://enemy-flinch.json"
	GameManager.reset()
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(24, 0.2, 24)
	ground.add_child(shape)
	ground.position.y = -0.1
	add_child(ground)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4, 6, 8)
	camera.look_at(Vector3(1, 0.7, 0))
	await fresh("sword")
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	player.get_node("Direction/HurtArea3D").hurt.connect(func(_dir, _damage): contacts += 1)
	for phase_name in ["warning", "strike"]:
		await measure_contact(phase_name)
	await check_combo_parry()
	await check_charge()
	await check_heavy()
	for path in [WARRIOR, "skeleton/skeleton_mage", "arcane/evil_wizard_1", "arcane/evil_wizard_2",
			"arcane/executioner_summon", "evolved/castle_grandwarrior", "evolved/castle_lunar",
			"evolved/castle_grandmage", "evolved/castle_solar"]:
		await check_reaction(path)
	await frames(90)
	print("Enemy flinch checks=", checks, " failures=", failures)
	get_tree().quit(1 if failures else 0)

func measure_contact(phase_name: String) -> void:
	var actor = mob(WARRIOR)
	await frames(5 if phase_name == "warning" else 32)
	var warning := phase_name == "warning"
	check(actor.state == (&"windup" if warning else &"attack"), "natural " + phase_name)
	contacts = 0
	hit(actor)
	check(actor.state == (&"hurt" if warning else &"attack"), "ordinary hit during " + phase_name)
	var ticks := 0
	while contacts == 0 and ticks < 125:
		await frames()
		ticks += 1
	print(phase_name, " hit to first contact ticks=", ticks)
	check(contacts == 1 and (abs(ticks - 76) <= 3 if warning else ticks < 40), "first contact after " + phase_name)
	actor.queue_free()
	await frames(3)

func check_combo_parry() -> void:
	var actor = mob(WARRIOR)
	var hp: float = actor.health
	var player_hp := player.health
	contacts = 0
	await frames(32)
	for i in 3:
		hit(actor)
		await frames(8)
	check(actor.state == &"attack" and actor.health == hp - 0.75, "three hits during one swing still remove HP")
	player.invincible = false
	player.is_invulnerable = false
	player.fsm.change_state(player.fsm.states.parry)
	player.fsm._update(0)
	await frames(15)
	check(contacts == 1 and player.health == player_hp and actor.state == &"hurt" and player.fsm.states.parry._phase == 2, "native player parry interrupts the surviving swing")
	player.fsm.change_state(player.fsm.states.idle)
	player.fsm._update(0)
	player.invincible = true
	actor.queue_free()
	await frames(3)

func check_charge() -> void:
	for phase_name in ["warning", "charge", "lethal"]:
		var actor = mob("starfish/starfish")
		await frames(4 if phase_name == "warning" else 18)
		var hp: float = actor.health
		var attack = actor.fsm.states.attack
		check(actor.fsm.current_state == attack and attack._charging == (phase_name != "warning"), "starfish reaches " + phase_name)
		hit(actor, hp if phase_name == "lethal" else 0.25)
		await frames(1)
		match phase_name:
			"warning":
				check(actor.fsm.current_state == actor.fsm.states.hurt, "starfish warning can be interrupted")
			"charge":
				check(actor.fsm.current_state == attack and actor.health == hp - 0.25, "charge continues through damage")
				actor.on_parried(Vector3.RIGHT)
				await frames(1)
				check(actor.fsm.current_state == actor.fsm.states.hurt, "parry breaks charge")
			"lethal":
				check(actor.fsm.current_state == actor.fsm.states.dead, "lethal damage ends charge")
		actor.queue_free()
		await frames(3)

func check_heavy() -> void:
	var actor = mob(WARRIOR)
	actor._heavy_attack_remaining = 0.0
	await frames(4)
	var hp: float = actor.health
	hit(actor, hp)
	actor.apply_skill_stun(0.2)
	check(actor.is_heavy_attack_winding_up() and actor.health == hp and not actor._skill_stun_running, "heavy protection preserved")
	actor.on_parried(Vector3.RIGHT)
	check(actor.state == &"hurt", "heavy still yields to parry")
	actor.queue_free()
	await frames(3)

func check_reaction(path: String) -> void:
	var actor = mob(path)
	actor.cooldown = 3.0
	if actor.state == &"appear":
		await frames(90)
	var hp: float = actor.health
	hit(actor)
	await frames(6)
	hit(actor)
	check(actor.state == &"hurt" and actor.health == hp - 0.5, path + " repeat hit deals damage")
	await frames(8)
	check(actor.state != &"hurt", path + " flinch ends without restart")
	var strike := &"attack2" if path in ["arcane/evil_wizard_2", "evolved/castle_lunar"] else &"attack"
	if "retaliation" in actor:
		actor.retaliation = 0.0
	actor.state = strike
	actor.anim_player.play(strike)
	await frames(3)
	var position_before: float = actor.anim_player.current_animation_position
	hit(actor)
	await frames(2)
	check(actor.health == hp - 0.75 and actor.state == strike and actor.anim_player.current_animation_position > position_before, path + " strike advances despite damage")
	actor.apply_skill_stun(0.25)
	position_before = actor.anim_player.current_animation_position
	await frames(6)
	check(actor._skill_stun_running and not actor.is_physics_processing() and is_equal_approx(actor.anim_player.current_animation_position, position_before), path + " stun stops action")
	await frames(12)
	check(not actor._skill_stun_running and actor.is_physics_processing(), path + " stun releases")
	actor.state = strike
	actor.anim_player.play(strike)
	actor.on_parried(Vector3.RIGHT)
	check(actor.state == &"hurt", path + " parry interrupts")
	if path == WARRIOR:
		await frames(16)
		check(actor.state == &"hurt", "parry keeps original longer flinch")
	actor.state = strike
	actor.anim_player.play(strike)
	hit(actor, 9999.0)
	check(actor.health <= 0 and actor.state == &"death", path + " lethal strike interruption")
	actor.queue_free()
	await frames(3)
