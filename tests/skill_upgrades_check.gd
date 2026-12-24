extends Node3D
## Controlled rendered fixture; private trial save only.
var checks := 0
var failures := 0
var player: Player
var menu: SkillTreeUI
var arena: Node3D

func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		get_tree().quit(3)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240.0, true).timeout.connect(func() -> void: get_tree().quit(4))
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(n: int = 3) -> void:
	for i in n: await get_tree().physics_frame

func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://upgrade-check-" + label + ".png")

func learn(form: String, upgraded: bool = true) -> void:
	GameManager.reset_skill_tree()
	GameManager.skill_points = GameManager.PROGRESSION.tree_point_budget()
	GameManager.spend_skill_point("form_" + form)
	for id in ["active_%s_1" % form, "active_%s_2" % form, "ultimate_%s_2" % form]:
		GameManager.spend_skill_point(id)
	if upgraded:
		for key in ["z", "x", "c"]: GameManager.spend_skill_point("upgrade_%s_%s" % [form, key])

func ready_ultimate() -> void:
	player.stamina = 100.0
	player.rage = 100.0
	player._ultimate_cooldown_remaining = 0.0

func dummy(at: Vector3) -> EnemyCharacter:
	var target := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	target.position = at
	arena.add_child(target)
	target.max_health = 1000.0
	target.health = 1000.0
	return target

func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://skill-upgrade-check.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.set_process(false)
	check(GameManager.PROGRESSION.tree_point_budget() == 20 and GameManager.PROGRESSION.maximum_level() == 20, "budget and cap include all base/passive/upgrade costs")
	for form in GameManager.PROGRESSION.FORMS:
		GameManager.reset_skill_tree()
		GameManager.skill_points = 20
		GameManager.spend_skill_point("form_" + form)
		for key in ["z", "x", "c"]:
			check(not GameManager.can_purchase_skill("upgrade_%s_%s" % [form,key]), form + key + " requires learned base")
		for id in ["active_%s_1" % form,"active_%s_2" % form,"ultimate_%s_2" % form]: GameManager.spend_skill_point(id)
		for key in ["z", "x", "c"]:
			var id := "upgrade_%s_%s" % [form,key]
			var cost := 3 if key == "c" else 2
			var balance := GameManager.skill_points
			GameManager.skill_points = cost - 1
			check(not GameManager.spend_skill_point(id), id + " insufficient points refused")
			GameManager.skill_points = balance
			check(GameManager.skill_point_cost(id) == cost and GameManager.spend_skill_point(id) and GameManager.skill_points == balance - cost, id + " exact upgrade cost")
			check(not GameManager.spend_skill_point(id), id + " cannot purchase twice")
		for key in GameManager.PROGRESSION.PASSIVES[form]:
			for rank in 3: GameManager.spend_skill_point("passive_%s_%s" % [form,key])
		check(GameManager.skill_points == 0 and GameManager.allocated_skill_points() == 20, form + " complete tree uses exactly 20 SP")
		GameManager.save_game()
		GameManager.load_game()
		check(GameManager.is_skill_upgraded("active_%s_1" % form) and GameManager.is_skill_upgraded("ultimate_%s_2" % form) and GameManager.allocated_skill_points() == 20, form + " upgrades and spending survive save/load")
		GameManager.reset_skill_tree()
		check(GameManager.skill_points == 20 and GameManager.skill_allocations.is_empty(), form + " reset refunds every included SP once")
	GameManager.reset()
	GameManager.skill_points = 1
	GameManager.award_experience(1000000, "upgrade-cap-fixture")
	check(GameManager.player_level == 20 and GameManager.skill_points == 20 and GameManager.experience == 0, "large EXP reaches cap with precisely a complete tree")
	GameManager.award_experience(1000000)
	check(GameManager.player_level == 20 and GameManager.skill_points == 20 and GameManager.experience == 0, "EXP overflow at cap awards no additional levels or points")
	arena = Node3D.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 0.2, 60)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	arena.add_child(floor_body)
	player = preload("res://scenes/player/player.tscn").instantiate()
	player.name = "Player"
	arena.add_child(player)
	player.invincible = true
	var rig := preload("res://scenes/camera/camera_rig.tscn").instantiate()
	rig.target = player
	arena.add_child(rig)
	await frames(15)
	menu = player.get_node("Hud/SkillTreeLayer/SkillTree")
	for guide in get_tree().get_nodes_in_group("control_guide"): guide._close.pressed.emit()
	learn("fire", false)
	player.health = player.max_health
	ready_ultimate()
	check(player.cast_ultimate() and is_equal_approx(player.health, player.max_health) and player._fire_god_remaining == 10.0, "fire C summons without old flat HP fee or explosion")
	check(is_instance_valid(player._fire_god_visual) and player.fire_god_damage_multiplier() == 1.5, "base stand exists and buffs player damage 50 percent")
	var first := dummy(Vector3(0,0,2))
	var second := dummy(Vector3(0.4,0,2))
	await frames()
	player.face_movement(Vector3.BACK)
	var hp := player.health
	var first_hp := first.health
	var second_hp := second.health
	var multiplier := player.begin_fire_god_swing()
	check(is_equal_approx(hp - player.health, player.max_health * 0.05) and multiplier == 1.5, "one swing costs five percent maximum HP")
	check(first.health < first_hp and second.health < second_hp, "same stand punch actually damages both native HurtAreas with one fee")
	first.apply_skill_burn(player, 9.0, 9.0, 0.1)
	check(first._skill_burn_damage == EnemyCharacter.BURN_DAMAGE and first._skill_burn_remaining == EnemyCharacter.BURN_DURATION, "ordinary burn callers retain fixed legacy damage and duration")
	check(player._fire_god_visual.get_node("FireGodSprite").animation == "punch", "stand animation synchronizes with swing")
	await shot("stand-punch")
	player.health = player.max_health * 0.12
	player.begin_fire_god_swing()
	check(is_equal_approx(player.health,player.max_health * 0.1) and player._fire_god_remaining == 0 and player.fire_god_damage_multiplier() == 1.0, "last fee clamps at ten percent and ends buff")
	ready_ultimate()
	check(not player.cast_ultimate() and player.rage == 100 and player.stamina == 100, "low HP refuses C before resource spending")
	first.queue_free()
	second.queue_free()
	await frames()
	learn("fire")
	player.health = player.max_health
	ready_ultimate()
	check(player.cast_ultimate() and player.fire_god_damage_multiplier() == 1.75, "upgraded C raises damage buff to 75 percent")
	var melee_target := dummy(Vector3(0,0,2))
	await frames(3)
	hp = player.health
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(22)
	check(is_equal_approx(hp-player.health,player.max_health * 0.05) and melee_target.health < 1000, "native normal attack synchronizes stand and pays exactly once")
	melee_target.queue_free()
	player._fire_god_remaining = 0.05
	await frames(6)
	check(player._fire_god_remaining == 0 and player._fire_god_visual == null, "gameplay timer removes stand and buff")
	ready_ultimate()
	player.cast_ultimate()
	get_tree().paused = true
	var paused_time := player._fire_god_remaining
	await frames(8)
	check(player._fire_god_remaining == paused_time, "book pause does not consume Fire God gameplay duration")
	get_tree().paused = false
	GameManager.reset_skill_tree()
	check(player._fire_god_remaining == 0 and player._fire_god_visual == null, "tree reset immediately cleans active stand")
	for form in GameManager.PROGRESSION.FORMS:
		learn(form, false)
		menu.set_open(true)
		await get_tree().create_timer(2.2,true).timeout
		var nodes := 0
		for node in menu._active_graph._nodes:
			if node.has_meta("upgrade_id"): nodes += 1
		check(nodes == 3 and menu._active_graph._nodes.size() == 7, form + " compact book keeps upgrades inside three existing skill nodes")
		for slot in ["active_%s_1" % form, "active_%s_2" % form, "ultimate_%s_2" % form]:
			for node in menu._active_graph._nodes:
				if node.get_meta("guided_skill_id", "") != slot: continue
				menu._on_skill_node_activated(node)
				check(not menu._confirm_button.disabled and menu._confirm_button.text.begins_with("NÂNG"), slot + " same-node confirm offers upgrade even when equipped")
				check(menu.get_node_or_null("SkillSelectFX") != null, slot + " selection FX plays while paused")
				var balance := GameManager.skill_points
				menu._confirm_selected_node_action()
				check(GameManager.is_skill_upgraded(slot) and GameManager.skill_points == balance - (3 if slot.begins_with("ultimate") else 2), slot + " same-node upgrade actually purchases exact rank")
				check(menu.get_node_or_null("SkillUpgradeFX") != null, slot + " successful upgrade FX survives node refresh")
				await frames(8)
				if form == "fire" and slot.begins_with("ultimate"): await shot("upgrade-fx")
				break
		if form == "fire": await shot("book")
		menu.set_open(false)
		await get_tree().create_timer(0.6,true).timeout
		player.stamina = 100
		player._active_skill_cooldowns.clear()
		player.position = Vector3.ZERO
		player.face_movement(Vector3.BACK)
		var target := dummy(Vector3(0,0,3.5))
		await frames()
		var before := target.health
		player.selected_active_slot = 1
		player.fsm.change_state(player.fsm.states.skill)
		await frames(2)
		var projectile: Node3D = player.fsm.states.skill.active
		check(is_instance_valid(projectile) and projectile.max_distance == 9.0 and projectile.get_node("HitArea3D").damage > 0, form + " native upgraded Z launches with extended range")
		await frames(14)
		check(target.health < before, form + " upgraded Z deals actual projectile contact damage")
		if form == "fire": check(target._skill_burn_remaining > 1.0 and target._skill_burn_damage == 0.75, "fire upgraded Z has stronger two-second burn")
		if form == "ice": check(target._skill_slow_remaining > 2.0, "ice upgraded Z extends slow")
		if form == "lightning": check(target.is_skill_frozen(), "lightning upgraded Z stuns")
		await frames(65)
		target.queue_free()
		await frames()
		player.position = Vector3.ZERO
		player._skill_aim_point = Vector3(0,0.8,10)
		player._cast_aim_point_valid = true
		var x_target := dummy(Vector3(0,0,6.5 if form != "fire" else 5.5))
		await frames()
		before = x_target.health
		var old_attack := player.attack_damage
		var old_speed := player.movement_speed
		check(player.cast_active_skill("active_%s_2" % form), form + " upgraded X accepted")
		await frames(80 if form == "fire" else 2)
		if form == "wind":
			check(is_equal_approx(player.attack_damage-old_attack,1.5) and is_equal_approx(player.movement_speed-old_speed,3.0), "wind upgraded X grants exact enhanced buff")
		else:
			check(x_target.health < before, form + " upgraded X reaches target outside old range")
		if form == "fire": check(x_target._skill_burn_remaining > 1.0, "fire upgraded X applies two-second burn")
		if form == "ice": check(x_target._skill_freeze_until_msec-Time.get_ticks_msec() > 2500, "ice upgraded X freezes for three seconds")
		if form == "lightning": check(player.position.z > x_target.position.z, "upgraded lightning X safely teleports behind distant target")
		player.position = Vector3.ZERO
		player.health = player.max_health
		ready_ultimate()
		before = x_target.health
		check(player.cast_ultimate(), form + " upgraded C accepted")
		if form in ["ice", "lightning"]:
			check(x_target.health < before and x_target._skill_freeze_until_msec-Time.get_ticks_msec() > 1500, form + " upgraded C damages and controls actual target")
		elif form == "wind":
			await frames(230)
			check(not player._wind_ultimate_active and player._active_skill_cooldowns.is_empty(), "wind upgraded C completes movement and cooldown reset")
		else:
			player._finish_fire_god()
		x_target.queue_free()
		await frames()
	# Actual stage, proximity interaction and saved checkpoint health.
	get_tree().current_scene = null
	arena.queue_free()
	await frames()
	GameManager.reset()
	GameManager._booted = true
	for key in ["possession","basement_practice","garden_first_arrival_seen","garden_before_castle","castle_first_arrival_seen"]:
		GameManager.flags["story_" + key] = true
	GameManager.stage_changed.connect(func(s: Stage) -> void:
		s.child_entered_tree.connect(func(child: Node) -> void:
			if child.name == "MentorGuide": child._automatic_dialogue = false))
	print("CHECKPOINT_STAGE_BEGIN")
	var stage := preload("res://levels/level_1/garden.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await frames(20)
	print("CHECKPOINT_STAGE_READY")
	player = stage.player
	player.invincible = true
	var checkpoint := stage.get_node("Transitions/Checkpoint_garden")
	player.global_position = checkpoint.global_position + Vector3.UP * 0.2
	player.health = player.max_health * 0.4
	await frames(8)
	check(player.health < player.max_health, "checkpoint proximity alone does not heal")
	check(checkpoint._someone_can_interact(), "actual Garden checkpoint is eligible")
	checkpoint.interacted.emit()
	await frames()
	check(player.health == player.max_health and GameManager.checkpoint_id == "garden_start", "accepted native checkpoint interaction heals fully")
	check(is_equal_approx(float(SaveSystem.load_data().checkpoint_progress.health),player.max_health), "checkpoint saves restored HP in rewind snapshot")
	player.health = player.max_health * 0.4
	GameManager.set_checkpoint(GameManager.FIRST_STAGE, "bad-id")
	check(player.health < player.max_health, "rejected ranked checkpoint does not heal")
	checkpoint.interacted.emit()
	await frames()
	check(player.health == player.max_health, "ordinary checkpoint can be reactivated to heal")
	stage.camera_rig.snap_to_target()
	await shot("checkpoint")
	learn("fire")
	player.health = player.max_health
	ready_ultimate()
	player.cast_ultimate()
	await frames(12)
	await frames(45)
	await shot("garden-stand")
	menu = player.get_node("Hud/SkillTreeLayer/SkillTree")
	menu.set_open(true)
	await get_tree().create_timer(2.2,true).timeout
	await shot("garden-book")
	get_window().size = Vector2i(648,1152)
	await frames(8)
	await shot("portrait-book")
	menu.set_open(false)
	print("SKILL_UPGRADES_RESULT ",checks-failures,"/",checks)
	get_tree().quit(1 if failures else 0)
