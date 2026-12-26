extends Node
## Rendered combat fixture. Run in an isolated project copy only.
var failed := 0
var contacts := 0


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("ArcanaVisualTrial-"):
		get_tree().quit(3)
		return
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ",label)


func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://core-" + label + ".png")


func run() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1152,648)
	SaveSystem.save_path = "user://time-core-check.json"
	var settings_path := GameSettings.settings_path
	var config := ConfigFile.new()
	GameSettings.settings_path = "user://core-old-settings.cfg"
	config.set_value("meta", "version", 1)
	config.set_value("bindings", "weapon_throw", [{"key":KEY_E},{}])
	config.set_value("bindings", "parry", [{"key":KEY_N},{}])
	config.save(GameSettings.settings_path)
	GameSettings.load_settings()
	check(GameSettings.bindings.weapon_throw[0].key == KEY_R and GameSettings.bindings.core_of_time[0].key == KEY_E and GameSettings.bindings.parry[0].key == KEY_N, "migrate throw without resetting custom parry")
	GameSettings.settings_path = settings_path
	GameSettings.reset_defaults()
	GameSettings.apply_bindings()
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_space_arrival_seen"] = true
	var stage := preload("res://levels/level_1/space_castle.tscn").instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await tick(45)
	var player: Player = stage.player
	var core := player.time_core
	check(not core.activate() and player.stamina == 100, "locked before Chronos")
	GameManager.flags[core.CLEAR] = true
	player.stamina = 30
	check(not core.activate() and player.stamina == 30, "no overdraft")
	player.stamina = 100
	var lunar := preload("res://scenes/enemies/evolved/castle_lunar.tscn").instantiate() as EnemyCharacter
	stage.add_child(lunar)
	lunar.set_physics_process(false)
	lunar.global_position = Vector3(1.55,1,32)
	player.face_movement(Vector3.LEFT)
	await tick(5)
	check(player.get_melee_attack_direction().dot(Vector3.RIGHT) > 0.99, "normal melee turns toward Lunar")
	check(player.get_skill_aim_direction().dot(Vector3.RIGHT) > 0.99, "normal tap targets Lunar")
	var area := lunar.get_node("Direction/HurtArea3D") as HurtArea3D
	area.hurt.connect(func(_d,_v): contacts += 1)
	var before := lunar.health
	var dormant := preload("res://scenes/enemies/evolved/castle_lunar.tscn").instantiate() as EnemyCharacter
	dormant.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(dormant)
	dormant.global_position = player.global_position + Vector3.LEFT
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.physical_keycode = KEY_E
	key.pressed = true
	player._unhandled_input(key)
	check(core.active and player.stamina == 60 and not core.activate(), "E charges 40 once")
	check(not core.can_target_frozen(dormant), "already disabled enemy stays excluded")
	check(player.get_melee_attack_direction().dot(Vector3.RIGHT) > 0.99, "frozen melee turns toward Lunar")
	check(player.get_skill_aim_direction().dot(Vector3.RIGHT) > 0.99, "frozen tap targets Lunar")
	var pose := lunar.anim_player.current_animation_position
	var shot_node := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn").instantiate() as RigidBody3D
	stage.add_child(shot_node)
	shot_node.global_position = Vector3(-4,2,31)
	shot_node.linear_velocity = Vector3.RIGHT
	lunar.register_projectile(shot_node)
	Input.action_press("attack")
	await tick(2)
	Input.action_release("attack")
	await tick(22)
	check(lunar.health == before and contacts == 0 and core._hits.has(area), "actual sword contact held back")
	await shot("wave")
	var pos := player.global_position
	Input.action_press("down")
	await tick(12)
	Input.action_release("down")
	check(player.global_position.distance_to(pos) > 0.1, "player can still move")
	var shot_pos := shot_node.global_position
	await tick(36)
	check(is_equal_approx(lunar.anim_player.current_animation_position,pose), "target animation stopped")
	await shot("held")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.assign(["active_fire_2"])
	var flame := InputEventAction.new()
	player.face_movement(Vector3.LEFT)
	flame.action = "active_skill_2"
	flame.pressed = true
	player._unhandled_input(flame)
	flame.pressed = false
	player._unhandled_input(flame)
	check(player.get_skill_aim_direction().dot(player.global_position.direction_to(lunar.global_position)) > 0.98, "fire tap aims at frozen Lunar after movement")
	await tick(92)
	check(lunar.health == before and core._hits.has(area) and core._hits[area][0] > 1.0 and contacts == 0, "fire skill and sword accumulate during time stop")
	var expected := 2.0
	if core._hits.has(area):
		expected += core._hits[area][0]
	area.take_damage(Vector3.RIGHT, 2, player)
	while core.remaining > 0.018:
		await tick(1)
	check(core.active and lunar.health == before, "no loss on last frozen frame")
	check(is_instance_valid(shot_node) and shot_node.global_position.is_equal_approx(shot_pos), "hostile shot held through expiry time")
	await tick(2)
	check(not core.active and is_equal_approx(lunar.health,before-expected) and contacts == 1, "sum released after five seconds")
	print("CORE ",before," -> ",lunar.health," pending ",expected," cooldown ",core.cooldown)
	check(not core.activate() and core.cooldown > 24.9, "cooldown enforced")
	await tick(38)
	await shot("released")
	check(is_instance_valid(shot_node) and shot_node.global_position.x > shot_pos.x, "hostile shot resumes with velocity")
	if is_instance_valid(shot_node):
		shot_node.queue_free()
	lunar.found_player = player
	lunar._heavy_attack_remaining = 0
	lunar.update_heavy_attack(true,3.3)
	before = lunar.health
	area.take_damage(Vector3.RIGHT,1,player)
	check(lunar.health == before - 1 and lunar.is_heavy_attack_winding_up(), "Lunar loses HP during heavy attack")
	await tick(4)
	check(is_instance_valid(lunar._heavy_tell), "heavy cue follows animation")
	lunar.cancel_heavy_attack()
	check(not is_instance_valid(lunar._heavy_tell), "cancellation clears heavy cue")
	lunar.queue_free()
	await tick(6)
	GameManager.weapon_form = "wind"
	GameManager.unlocked_skills.assign(["active_wind_2","ultimate_wind_1"])
	player.stamina = 10
	player.selected_active_slot = 2
	check(not player._can_start_active_skill_cast(), "skill rejected below 15")
	player.stamina = 100
	var skill := InputEventAction.new()
	skill.action = "active_skill_2"
	skill.pressed = true
	player._unhandled_input(skill)
	skill.pressed = false
	player._unhandled_input(skill)
	await tick(12)
	check(is_equal_approx(player.stamina,85.0), "X costs 15 once")
	await tick(32)
	player.rage = player.MAX_RAGE
	check(player.cast_ultimate("ultimate_wind_1") and is_equal_approx(player.stamina,60.0), "ultimate costs 25")
	print("CORE failures ",failed)
	get_tree().quit(1 if failed else 0)
