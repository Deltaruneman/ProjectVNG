extends "res://tests/weapon_combo_check.gd"

func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run_checks.call_deferred()

func guide() -> Control:
	return get_tree().get_first_node_in_group("control_guide") as Control

func check_mobile_bounds(controls: Control, label: String) -> void:
	var rect: Rect2 = guide()._card.get_global_rect()
	check(get_viewport().get_visible_rect().encloses(rect), label + " card fits viewport")
	check(not rect.intersects(controls._joystick_zone.get_global_rect()), label + " card clears joystick")
	var clear := true
	for action: String in controls._button_centers:
		var center: Vector2 = controls._button_centers[action]
		var closest := center.clamp(rect.position, rect.end)
		clear = clear and closest.distance_to(center) > controls._button_sizes[action] * 0.5
	check(clear, label + " card clears every action circle")

func run_checks() -> void:
	SaveSystem.save_path = "user://control-guide-fixture.json"
	GameManager.reset()
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,6,8)
	camera.look_at(Vector3(0,0.7,0))
	await fresh("sword")
	await frames(35)
	var ui := guide()
	check(ui != null and ui.visible and ui._card.visible, "actual Player HUD starts with expanded guide")
	check(ui._card.mouse_filter == Control.MOUSE_FILTER_IGNORE and ui.mouse_filter == Control.MOUSE_FILTER_IGNORE, "guide body passes gameplay input through")
	check(ui._values[0].text == "W / A / S / D", "desktop movement reads live primary bindings")
	check(ui._values[2].text.contains("Giữ") and ui._values[2].text.contains("Chuột trái"), "desktop explains held mouse attack")
	check(ui._values[3].text.contains(ui._binding("skill", true)), "desktop skill keys follow InputMap")
	var previous := InputMap.action_get_events("skill")
	InputMap.action_erase_events("skill")
	var remap := InputEventKey.new()
	remap.physical_keycode = KEY_P
	InputMap.action_add_event("skill", remap)
	await frames(35)
	check(ui._values[3].text.begins_with("P /"), "guide refreshes after remapping a key")
	InputMap.action_erase_events("skill")
	for event in previous:
		InputMap.action_add_event("skill", event)
	ui._refresh()
	await frames(3)
	await capture("guide-desktop")
	ui._close.pressed.emit()
	check(not ui._card.visible and ui._reopen.visible, "close collapses card to question button")
	await fresh("sword")
	ui = guide()
	check(not ui._card.visible and ui._reopen.visible, "collapsed preference survives HUD recreation within session")
	ui._reopen.pressed.emit()
	check(ui._card.visible and not ui._reopen.visible, "question button reopens guide")
	player.is_talking = true
	await frames(2)
	check(not ui.visible, "guide hides in dialogue")
	player.is_talking = false
	get_tree().paused = true
	await get_tree().create_timer(0.05, true).timeout
	check(not ui.visible, "guide hides while paused")
	get_tree().paused = false
	player.health = 0
	await frames(2)
	check(not ui.visible, "guide hides when player is dead")
	player.health = player.max_health
	await frames(2)
	check(ui.visible, "guide returns for active gameplay")
	var controls = get_tree().get_first_node_in_group("mobile_controls")
	controls.visible = true
	controls._base_texture = controls._load_pack_texture(controls.JOYSTICK_BACKGROUND_PATH)
	controls._handle_texture = controls._load_pack_texture(controls.JOYSTICK_HANDLE_PATH)
	controls._create_joystick()
	controls._create_action_buttons()
	controls._layout_controls()
	ui._refresh()
	await frames(5)
	check(ui._values[0].text == "Joystick trái" and ui._values[1].text.contains("kéo ĐÁNH"), "mobile explains movement plus auto and manual aiming")
	check(ui._values[2].text == "Giữ ĐÁNH" and ui._values[3].text == "PHÉP / LƯỚT / ĐỠ", "mobile instructions match shipped action labels")
	check_mobile_bounds(controls, "landscape")
	await capture("guide-mobile-landscape")
	var old_size := get_window().content_scale_size
	var old_window_size := get_window().size
	get_window().content_scale_size = Vector2i(270,480)
	get_window().size = Vector2i(540,960)
	await frames(10)
	controls._layout_controls()
	ui._refresh()
	await frames(5)
	check_mobile_bounds(controls, "portrait")
	await capture("guide-mobile-portrait")
	get_window().content_scale_size = old_size
	get_window().size = old_window_size
	await frames(8)
	print("CONTROL_GUIDE_RESULT ", checks-failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
