extends "res://tests/arcane_weapons_z_check.gd"
## Render at fixed 60 FPS in a disposable copy with custom user dir ArcanaFeel1231.
var rig: CameraRig

func _ready() -> void:
	if not "ArcanaFeel1231" in OS.get_user_data_dir():
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _equip(id: String) -> void:
	GameManager.inventory.equip(GameManager.inventory.grant(id, 1))
	_player._refresh_equipment_art()
	_player.stamina = Player.MAX_STAMINA
	_player.stamina_exhausted = false
	_player.attack_input_cooldown = 0.0


func _run() -> void:
	GameSettings.values.window_mode = 0
	GameSettings.values.resolution = 0
	GameSettings.apply()
	GameSettings.settings_path = "user://feel.cfg"
	GameSettings.values.screen_shake = 1.0
	GameSettings.values.auto_aim_basic = true
	SaveSystem.save_path = "user://feel.json"
	GameManager.reset()
	await _setup_arena()
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_dummy.process_mode = Node.PROCESS_MODE_PAUSABLE
	_equip("starter_blade")
	rig = preload("res://scenes/camera/camera_rig.tscn").instantiate()
	rig.target = _player
	add_child(rig)
	rig.camera.make_current()
	await _frames(20)
	rig.snap_to_target()
	var chronos: AudioStreamOggVorbis = BackgroundMusic.CHRONOS_MUSIC
	print("CHRONOS loop=", chronos.loop, " offset=", chronos.loop_offset)
	_assert(chronos.loop and is_equal_approx(chronos.loop_offset, 13.665), "combat audio loads and retains loop offset")
	var controls := _player.get_node("Hud/MobileLayer/MobileControls") as Control
	if controls.visible:
		await _touch(controls)
	else:
		await _aim_and_settings()
		await _attacks()
		await _skills()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _aim_and_settings() -> void:
	GameSettings.values.auto_aim_basic = false
	var pointer := InputEventMouseMotion.new()
	pointer.position = get_viewport().get_visible_rect().size * Vector2(0.72, 0.44)
	await _frames(2)
	# Injected motion updates the skill pointer, but never moves the OS cursor.
	# Keep a reference to the unshaken camera and project the live cursor against
	# it on the same frame as the player's mouse query.
	get_viewport().push_input(pointer, true)
	var aim := rig.top_down_aim_point()
	var pos := rig.camera.global_position
	var basis := rig.camera.global_basis
	rig.add_directional_kick(Vector3.RIGHT, 0.15)
	rig.add_screen_shake(0.17, 0.25)
	await _frames(3)
	_assert(rig.camera.global_position.distance_to(pos) > 0.01, "rendered camera moves")
	_assert(basis.is_equal_approx(rig.camera.global_basis), "shake preserves camera orientation")
	var cursor := get_viewport().get_mouse_position()
	var ground := Plane(Vector3.UP, _player.global_position.y)
	var point: Vector3 = ground.intersects_ray(pos, rig.camera.project_ray_normal(cursor))
	var mouse_error := point.distance_to(_player._get_mouse_ground_point())
	get_viewport().push_input(pointer, true)
	var skill_error := aim.distance_to(rig.top_down_aim_point())
	print("AIM cursor=", cursor, " mouse error=", mouse_error, " skill error=", skill_error)
	_assert(mouse_error < 0.005 and skill_error < 0.005, "manual attack and skill aim stable")
	var remaining := rig._shake_remaining
	rig.add_screen_shake(0.04, 0.25)
	_assert(rig._shake_remaining == remaining, "weak hit cannot restart strong shake")
	get_tree().paused = true
	await _frames(2)
	_assert(rig._shake_offset == Vector3.ZERO and rig._kick_offset == Vector3.ZERO, "pause clears both effects")
	get_tree().paused = false
	GameSettings.values.screen_shake = 0.0
	_assert(GameSettings.save_settings() == OK, "save shake preference")
	GameSettings.values.screen_shake = 1.0
	GameSettings.load_settings()
	rig.add_screen_shake(0.14, 0.2)
	rig.add_directional_kick(Vector3.LEFT, 0.18)
	_assert(GameSettings.values.screen_shake == 0.0 and rig._kick_remaining == 0 and rig._shake_remaining == 0, "saved zero disables both effects")
	PauseMenu.open_title_settings()
	PauseMenu._show_tab(2)
	await _frames(16)
	var sliders := PauseMenu._content.find_children("*", "HSlider", true, false)
	var found := false
	for slider: HSlider in sliders:
		if slider.min_value == 0 and slider.value == 0:
			slider.value = 0.45
			found = is_equal_approx(GameSettings.values.screen_shake, 0.45)
	_assert(found, "graphics slider changes shake gain")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shake-setting.png")
	PauseMenu._apply_settings()
	await _frames(12)
	GameSettings.load_settings()
	_assert(is_equal_approx(GameSettings.values.screen_shake, 0.45), "Apply persists partial shake")
	if get_tree().paused:
		PauseMenu.close_menu()
	await _frames(12)
	GameSettings.values.screen_shake = 1.0
	GameSettings.values.auto_aim_basic = true


func _attacks() -> void:
	_dummy.global_position = Vector3(16, 0, 0)
	Input.action_press("attack")
	await _frames(4)
	Input.action_release("attack")
	_assert(rig._kick_remaining > 0.0, "miss still recoils")
	var missed := true
	for i in 48:
		await _frames(1)
		missed = missed and rig._shake_remaining == 0
	_assert(missed, "miss never gives contact shake")
	_dummy.global_position = Vector3(4.5, 0, 0)
	var kicks: Array[float] = []
	var hits: Array[float] = []
	var last := 0.0
	var hp := _dummy.health
	Input.action_press("attack")
	for i in 69:
		await _frames(1)
		if rig._kick_remaining > last:
			kicks.append(rig._kick_peak.length())
		last = rig._kick_remaining
		if _dummy.health < hp:
			hp = _dummy.health
			hits.append(rig._shake_strength)
	Input.action_release("attack")
	print("COMBO recoil=", kicks, " impacts=", hits)
	_assert(kicks.size() == 3 and kicks[0] < kicks[1] and kicks[1] < kicks[2], "held attack grows through three beats")
	_assert(hits.size() >= 3 and hits[0] > 0 and hits[1] >= 0.055 and hits[2] >= 0.09, "projectiles confirm impact including finisher")
	await _frames(24)
	_assert(rig._shake_offset == Vector3.ZERO and rig._kick_offset == Vector3.ZERO, "no camera drift after recovery")
	var volley := ARCANE.CORE.Volley.new(2)
	_assert(ARCANE.CORE.deliver_basic_hit(_player, _dummy, 1, Vector3.RIGHT, "", -1, true, 0, volley), "confirmed heavy contact")
	var squash := _dummy.sprite.get_meta(&"vfx_squash_tween") as Tween
	_assert(squash != null and not squash.is_running() and Engine.time_scale == 1.0 and not get_tree().paused, "only local visual pose held")
	await _frames(5)
	_assert(squash != null and squash.is_running(), "pose resumes")
	rig.clear_screen_shake()
	var second := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	add_child(second)
	second.global_position = Vector3(4, 0, 1)
	_assert(ARCANE.CORE.deliver_basic_hit(_player, second, 1, Vector3.RIGHT, "", -1, false, 0, volley) and rig._shake_remaining == 0, "second target takes damage without another impulse")
	var crit := ARCANE.CORE.Volley.new(0)
	crit.confirm(_player, second, true)
	_assert(rig._shake_strength > 0.1, "critical feedback exceeds a light hit")
	second.add_to_group("bosses")
	second.take_damage(second.health)
	_assert(rig._shake_strength >= 0.18, "boss death signal uses the strongest impulse")
	second.queue_free()
	await _frames(22)
	_equip("ice_prism")
	Input.action_press("attack")
	await _frames(8)
	var laser: ARCANE.CORE.Volley = _player.fsm.states.attack._laser_volley
	_assert(laser != null and laser.confirmed, "laser first hit")
	rig.clear_screen_shake()
	hp = _dummy.health
	var quiet := true
	for i in 36:
		await _frames(1)
		quiet = quiet and rig._shake_remaining == 0 and rig._kick_remaining == 0
	Input.action_release("attack")
	_assert(_dummy.health < hp and quiet, "laser keeps damaging without continuous rumble")
	await _frames(28)
	ARCANE.fire_charged_orb(_player, Vector3.RIGHT, 1, "fire", 3, 0, 8)
	await _frames(17)
	_assert(rig._shake_strength >= 0.13, "full charge impact")
	await _frames(20)


func _tap_skill(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		get_viewport().push_input(event, true)


func _skills() -> void:
	_player.stamina = Player.MAX_STAMINA
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.append("active_fire_1")
	GameManager.unlocked_skills.append("active_fire_2")
	var sound_count := _player.find_children("*", "AudioStreamPlayer", false, false).size()
	_tap_skill("active_skill_1")
	await _frames(2)
	_assert(_player.get_active_skill_cooldown_for_id("active_fire_1") > 0, "Z input spends cooldown")
	_assert(_player.find_children("*", "AudioStreamPlayer", false, false).size() == sound_count + 1, "Z release plays one cast sound")
	_assert(rig._kick_remaining > 0 and rig._shake_remaining == 0, "sigil placement just kicks")
	await _frames(24)
	_assert(rig._shake_strength >= 0.11, "sigil erupts later")
	await _frames(24)
	_tap_skill("active_skill_2")
	await _frames(3)
	_assert(rig._kick_remaining > 0 and rig._shake_remaining == 0, "X input kicks before delayed fire blast")
	await _frames(72)
	_assert(rig._shake_strength >= 0.12, "X fire blast shakes once at eruption")
	await _frames(15)
	ARCANE_Z.cast_z_skill(_player, "active_ice_1", Vector3.RIGHT)
	_assert(rig._shake_strength > 0.07, "ice pillar rises")
	await _frames(10)
	var pillar := get_tree().get_first_node_in_group("arcane_ice_pillars") as Node3D
	if pillar != null:
		ARCANE.check_ice_pillar_hit(_player, pillar.global_position, 0.5, Vector3.RIGHT, 1.0)
	_assert(rig._shake_strength > 0.11, "ice pillar shatters more sharply")
	await _frames(26)
	ARCANE_Z.cast_z_skill(_player, "active_wind_1", Vector3.RIGHT)
	_assert(rig._shake_strength > 0 and rig._shake_strength < 0.05, "wind starts with light feedback")
	await _frames(34)
	_assert(rig._shake_remaining == 0, "wind damage does not repeat the impulse")
	ARCANE_Z.cast_z_skill(_player, "active_lightning_1", Vector3.RIGHT)
	await _frames(7)
	_assert(rig._shake_remaining > 0, "first rod strike")
	await _frames(61)
	_assert(rig._shake_remaining == 0, "rod does not shake every tick")
	GameManager.unlocked_skills.append("ultimate_fire_2")
	_assert(_player.cast_ultimate("ultimate_fire_2") and rig._shake_strength > 0.15, "ultimate release")
	rig.clear_screen_shake()
	_assert(not _player.cast_ultimate("ultimate_fire_2") and rig._shake_remaining == 0, "rejected ultimate stays quiet")


func _touch(controls: Control) -> void:
	_equip("fire_staff")
	var at: Vector2 = controls._button_centers.attack
	var button: TouchScreenButton = controls._button_nodes.attack
	var size_before := button.scale
	var event := InputEventScreenTouch.new()
	event.index = 2
	event.position = at
	event.pressed = true
	get_viewport().push_input(event, true)
	await _frames(16)
	_assert(controls._button_icons.attack.scale.x < 0.95 and button.scale == size_before, "pressed art shrinks without altering touch region")
	_assert(controls._charge_progress > 0 and controls._charge_progress < 1, "charge ring tracks attack state")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://touch-feel.png")
	event.pressed = false
	get_viewport().push_input(event, true)
	await _frames(18)
	_assert(controls._charge_progress == 0 and controls._button_icons.attack.scale == Vector2.ONE and not Input.is_action_pressed("attack"), "release restores art and clears ring")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.append("active_fire_1")
	GameManager.equip_active_skill("active_fire_1", 0)
	_player.start_active_skill_cooldown("active_fire_1")
	await _frames(8)
	_assert(controls._button_cooldowns.active_skill_1.visible, "skill cooldown stays visible")
	_player._active_skill_cooldowns.erase("active_fire_1")
	var pulse := false
	for i in 14:
		await _frames(1)
		pulse = pulse or controls._button_icons.active_skill_1.scale.x > 1.0
	_assert(pulse, "ready skill pulses")
	await _frames(12)
	_assert(controls._button_icons.active_skill_1.scale == Vector2.ONE, "ready pulse settles")
	_player.stamina = 0.0
	var data: Dictionary = _player.get_node("Hud").get_mobile_action_presentation("active_skill_1")
	_assert(data.low_mana, "skill shows insufficient mana")
