extends Node3D
var checks := 0
var failures := 0
var player: Player
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("CONTROLS ", "PASS " if ok else "FAIL ", label)
func frames(count: int = 4) -> void:
	for i in count: await get_tree().process_frame
func key(code: Key, pressed: bool = true, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
func tap(code: Key) -> void:
	key(code)
	await frames(2)
	key(code, false)
	await get_tree().create_timer(0.45, true).timeout
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	get_tree().create_timer(60.0, true).timeout.connect(func(): get_tree().quit(2))
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://controls-fixture.json"
	GameSettings.settings_path = "user://controls-settings.cfg"
	GameSettings.reset_defaults()
	GameManager.reset()
	GameManager.set_process(false)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40, 0.2, 40)
	collider.shape = shape
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	player = preload("res://scenes/player/player.tscn").instantiate()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	var rig := preload("res://scenes/camera/camera_rig.tscn").instantiate()
	rig.target = player
	add_child(rig)
	await get_tree().create_timer(0.5, true).timeout
	check(GameSettings.bindings.dash == [{"key": KEY_SHIFT}, {"key": KEY_K}], "defaults retain Shift plus K dash")
	check(GameSettings.bindings.carry == [{"key": KEY_G}, {}], "carry moves to G without K collision")
	await tap(KEY_ESCAPE)
	check(not PauseMenu.is_open and not get_tree().paused, "Escape cannot summon pause")
	await tap(KEY_TAB)
	check(PauseMenu.is_open and get_tree().paused, "Tab opens real pause menu")
	var pos := player.global_position
	key(KEY_K)
	await frames(6)
	key(KEY_K, false)
	check(player.global_position.is_equal_approx(pos), "K does not move paused Player")
	key(KEY_TAB, true, true)
	await frames()
	key(KEY_TAB, false)
	check(PauseMenu.is_open, "Tab repeat does not toggle menu")
	check(PauseMenu._status.text.contains("Tab"), "pause hint advertises Tab")
	await tap(KEY_TAB)
	check(not PauseMenu.is_open and not get_tree().paused, "Tab resumes gameplay")
	for code in [KEY_K, KEY_SHIFT]:
		player.dash_cooldown_timer = 0.0
		player.stamina = Player.MAX_STAMINA
		pos = player.global_position
		key(code)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(player.fsm.current_state is DashState, "%s enters actual dash state" % OS.get_keycode_string(code))
		key(code, false)
		await get_tree().create_timer(0.4, true).timeout
		check(player.global_position.distance_to(pos) > 0.3, "%s physically moves Player" % OS.get_keycode_string(code))
	await tap(KEY_TAB)
	PauseMenu.open_settings()
	await frames()
	await tap(KEY_ESCAPE)
	check(PauseMenu.is_open and PauseMenu._page == "home", "Escape cancels settings back to pause")
	await tap(KEY_TAB)
	get_tree().paused = true
	await tap(KEY_TAB)
	check(not PauseMenu.is_open and get_tree().paused, "Tab preserves external pause owner")
	get_tree().paused = false
	var touch_pause := InputEventAction.new()
	touch_pause.action = "ui_cancel"
	touch_pause.pressed = true
	Input.parse_input_event(touch_pause)
	await frames()
	check(PauseMenu.is_open, "existing mobile ui_cancel still opens pause")
	touch_pause.pressed = false
	Input.parse_input_event(touch_pause)
	await tap(KEY_TAB)
	var config := ConfigFile.new()
	config.set_value("meta", "version", 1)
	config.set_value("settings", "music", 0.37)
	config.set_value("bindings", "dash", [{"key": KEY_SHIFT}, {}])
	config.set_value("bindings", "carry", [{"key": KEY_K}, {}])
	config.set_value("bindings", "attack", [{"key": KEY_H}, {"mouse": 1}])
	config.save(GameSettings.settings_path)
	GameSettings.load_settings()
	GameSettings.apply_bindings()
	check(GameSettings.bindings.dash == [{"key": KEY_SHIFT}, {"key": KEY_K}] and GameSettings.bindings.carry == [{"key": KEY_G}, {}], "legacy exact defaults migrate together")
	check(GameSettings.bindings.attack[0] == {"key": KEY_H} and is_equal_approx(GameSettings.values.music, 0.37), "migration retains custom attack and audio")
	check(GameSettings.load_notice.is_empty(), "migration has no conflict reset")
	check(GameSettings.save_settings() == OK, "new bindings save successfully")
	GameSettings.load_settings()
	check(GameSettings.bindings.dash[1] == {"key": KEY_K}, "K survives settings reload")
	config.set_value("bindings", "dash", [{"key": KEY_V}, {}])
	config.set_value("bindings", "carry", [{"key": KEY_Y}, {}])
	config.save(GameSettings.settings_path)
	GameSettings.load_settings()
	check(GameSettings.bindings.dash[0] == {"key": KEY_V} and GameSettings.bindings.carry[0] == {"key": KEY_Y}, "custom dash and carry are preserved")
	GameSettings.reset_defaults()
	var guide := preload("res://ui/control_guide.gd").new()
	add_child(guide)
	await frames()
	check(guide._binding("pause_menu") == "Tab" and guide._binding("dash").contains("K"), "live guide shows Tab and K")
	print("CONTROLS_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
