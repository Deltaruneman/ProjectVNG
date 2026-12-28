extends Node3D
var checks := 0
var failures := 0
func check(ok: bool, label: String):
	checks+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func frames(n: int):
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func process_frames(n: int):
	for i in n:
		await get_tree().process_frame

func check_control_fits(viewport_size: Vector2i, control: Control, label: String) -> void:
	var viewport_rect := Rect2(Vector2.ZERO, Vector2(viewport_size))
	var control_rect := control.get_global_rect()
	var fits := viewport_rect.encloses(control_rect)
	if not fits:
		print("BOUNDS ", label, " viewport=", viewport_size, " rect=", control_rect)
	check(fits, label + " fits " + str(viewport_size))

func check_title_layout(menu: Control, context: String) -> void:
	var panel: Control = menu._title_panel
	var shadow := panel.get_node("../TitlePanelShadow") as Control
	var viewport := get_viewport().get_visible_rect()
	check(viewport.encloses(panel.get_global_rect()), context + " panel fits without a manual relayout")
	check(panel.size.is_equal_approx(shadow.size) and panel.position.is_equal_approx(shadow.position), context + " shadow matches panel")
	for label: Label in [menu.save_details, menu.status]:
		check(not label.text.is_empty() and panel.get_global_rect().encloses(label.get_global_rect()) and viewport.encloses(label.get_global_rect()), context + " visible " + label.name)
	check(menu.save_details.get_global_rect().end.y <= menu.status.get_global_rect().position.y, context + " footer rows do not overlap")

func run_layout_only() -> void:
	get_viewport().size = Vector2i(480, 270)
	SaveSystem.save_path = "user://menu-layout-fixture.json"
	SaveSystem.delete_save()
	var first: Control = load("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(first)
	await process_frames(8)
	check_title_layout(first, "fresh launch")
	check(first.continue_button.disabled, "fresh launch disables Continue")
	first.queue_free()
	await process_frames(2)
	GameManager.checkpoint_stage = "res://levels/level_1/castle_summit.tscn"
	GameManager.checkpoint_id = "castle_summit_start"
	GameManager.save_game()
	var menu: Control = load("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await process_frames(8)
	check_title_layout(menu, "return with save")
	check(not menu.continue_button.disabled and menu.save_details.text.contains("Đỉnh Chronos"), "saved checkpoint enables Continue and displays its location")
	await process_frames(18)
	var page_position: Vector2 = menu._title_panel.position
	var center: Vector2 = menu.new_button.get_global_rect().get_center()
	var sky_origin: Vector2 = menu._sky.position
	for direction in [Vector2.ONE, Vector2(-1, 1), -Vector2.ONE, Vector2(1, -1)]:
		menu._pointer_parallax = direction
		await process_frames(20)
		check(menu._sky.position.distance_to(sky_origin) > 0.5, "tower moves with pointer")
		check(menu._sky.get_global_rect().encloses(get_viewport().get_visible_rect()), "parallax covers all edges")
		check(menu._title_panel.position == page_position and menu.new_button.get_global_rect().get_center().is_equal_approx(center), "page and action center stay put")
	menu.settings_button.mouse_entered.emit()
	check(menu.settings_button.has_focus() and menu.settings_button.get_theme_color("font_hover_color") == menu.BOOK.GOLD, "hover shows gold text on active row")
	menu.new_button.grab_focus()
	check(menu.settings_button.get_theme_color("font_hover_color") == menu.BOOK.INK, "keyboard change restores ink on the previous row")
	GameManager.checkpoint_stage = "res://levels/level_1/orbit.tscn"
	GameManager.checkpoint_id = "orbit_crystal"
	menu._refresh_continue()
	await process_frames(3)
	check_title_layout(menu, "long Gravity checkpoint")
	check(menu.save_details.text.contains("Vành Đai Đón Khách"), "full Vietnamese checkpoint name retained")
	GameManager.checkpoint_stage = ""
	menu._refresh_continue()
	await process_frames(3)
	check_title_layout(menu, "incompatible save")
	check(menu.continue_button.disabled and menu.status.text.contains("không tương thích"), "incompatible save explains disabled Continue")
	GameManager.checkpoint_stage = "res://levels/level_1/castle_summit.tscn"
	GameManager.checkpoint_id = "castle_summit_start"
	menu._refresh_continue()
	var quit_button := menu._title_panel.find_child("Quit", true, false) as Button
	check(quit_button != null and quit_button.is_visible_in_tree(), "Quit is available on every platform")
	if quit_button != null:
		quit_button.grab_focus()
		quit_button.pressed.emit()
		await process_frames(3)
		var expected := "web_exit" if OS.has_feature("web") else "quit"
		check(menu.confirmation_panel.visible and menu.confirmation_panel.get_meta("action") == expected, "Quit opens the platform dialog")
		check(menu.confirmation_start.visible == (expected == "quit"), "only native builds offer a quit action")
		menu.confirmation_back.pressed.emit()
		check(not menu.confirmation_panel.visible and quit_button.has_focus(), "Back restores focus to Quit")
	menu._ask_new_game()
	await process_frames(1)
	check(menu.confirmation_start.is_visible_in_tree(), "New Game restores its confirm button after Quit")
	check(menu.confirmation_panel.visible, "New Game opens confirmation")
	check(menu.confirmation_back.has_focus() and menu.new_button.get_focus_mode_with_override() == Control.FOCUS_NONE, "keyboard stays in the dialog")
	check(menu.confirmation_back.is_visible_in_tree() and menu.confirmation_start.is_visible_in_tree(), "New Game confirmation actions are visible")
	var confirm_view := Vector2i(get_viewport().size)
	var shade_rect: Rect2 = menu.confirmation_shade.get_global_rect()
	check(shade_rect.position.is_equal_approx(Vector2.ZERO) and shade_rect.size.is_equal_approx(Vector2(confirm_view)), "confirmation shade covers the game viewport")
	check(menu.confirmation_panel.get_global_rect().encloses(menu.confirmation_back.get_global_rect()) and menu.confirmation_panel.get_global_rect().encloses(menu.confirmation_start.get_global_rect()), "confirmation actions stay inside the dialog")
	check_control_fits(confirm_view, menu.confirmation_panel, "initial New Game confirmation panel")
	check_control_fits(confirm_view, menu.confirmation_back, "initial confirmation Back button")
	check_control_fits(confirm_view, menu.confirmation_start, "initial confirmation New Game button")
	if "--capture-layout" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://n84-confirmation.png")
	var original_viewport_size := Vector2i(get_viewport().size)
	for size: Vector2i in [Vector2i(480, 270), Vector2i(360, 360), Vector2i(360, 270), Vector2i(800, 270), Vector2i(270, 480)]:
		get_viewport().size = size
		await process_frames(5)
		var visible_size := Vector2i(get_viewport().get_visible_rect().size)
		check_title_layout(menu, "resize " + str(size))
		check_control_fits(visible_size, menu, "menu root")
		check_control_fits(visible_size, menu.new_button, "main New Game button")
		check_control_fits(visible_size, menu._title_panel, "title panel")
		var resized_shade: Rect2 = menu.confirmation_shade.get_global_rect()
		check(resized_shade.position.is_equal_approx(Vector2.ZERO) and resized_shade.size.is_equal_approx(Vector2(visible_size)), "confirmation shade covers viewport %s (logical %s)" % [size, visible_size])
		check_control_fits(visible_size, menu.confirmation_panel, "New Game confirmation panel")
		check_control_fits(visible_size, menu.confirmation_back, "confirmation Back button")
		check_control_fits(visible_size, menu.confirmation_start, "confirmation New Game button")
	get_viewport().size = original_viewport_size
	print("MENU_LAYOUT_RESULT ", checks-failures, "/", checks)
	get_tree().quit(0 if failures == 0 else 1)

func _ready():
	if not "ArcanaN83" in OS.get_user_data_dir():
		get_tree().quit(2)
		return
	run.call_deferred()
func wait_for_stage(path: String) -> void:
	for i in 1200:
		var stage := GameManager.current_stage
		if is_instance_valid(stage) and stage.scene_file_path == path and not GameManager.is_changing():
			await frames(5)
			return
		await process_frames(1)
	check(false, "timed out loading " + path)


func run():
	if "--layout-only" in OS.get_cmdline_user_args():
		await run_layout_only()
		return
	SaveSystem.save_path="user://menu-fixture.json"
	GameManager.reset()
	SaveSystem.delete_save()
	var menu=load("res://ui/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(5)
	check(menu.continue_button.disabled,"no-save Continue disabled")
	check(menu.new_button.has_focus(),"New Game gets initial keyboard focus")
	get_viewport().get_texture().get_image().save_png("user://main-menu.png")
	menu._settings()
	await frames(4)
	check(PauseMenu.is_open and get_tree().paused and PauseMenu._page=="settings","title opens existing settings")
	for tab in 4:
		PauseMenu._show_tab(tab)
		await frames(2)
		check(PauseMenu._content.get_child_count()>0,"title settings builds tab "+str(tab))
	PauseMenu._cancel_settings()
	for i in 90:
		if not PauseMenu.is_open: break
		await process_frames(1)
	await frames(2)
	check(not PauseMenu.is_open and not get_tree().paused and menu.is_visible_in_tree(),"cancel settings returns to title without starting game")
	check(menu.settings_button.has_focus(), "title restores focus after settings")
	GameManager.flags["story_possession"]=true
	const B2 := "res://levels/level_1/basement_2.tscn"
	GameManager.flags["story_b2_arrival"] = true
	GameManager.checkpoint_stage = B2
	GameManager.checkpoint_id = "f2_start"
	preload("res://scripts/checkpoint_registry.gd").record_stage_visit(GameManager.flags, B2, "f2_start")
	GameManager.save_game()
	var saved=FileAccess.get_file_as_string(SaveSystem.save_path)
	menu._refresh_continue()
	check(not menu.continue_button.disabled,"compatible save enables Continue")
	menu._ask_new_game()
	await frames(3)
	check(menu.confirmation_panel.visible and FileAccess.get_file_as_string(SaveSystem.save_path)==saved,"New Game confirms before replacing saved progress")
	var original_viewport_size := Vector2i(get_viewport().size)
	for size: Vector2i in [Vector2i(480, 270), Vector2i(360, 360), Vector2i(360, 270), Vector2i(800, 270), Vector2i(270, 480)]:
		get_viewport().size = size
		await frames(5)
		var logical := Vector2i(get_viewport().get_visible_rect().size)
		check_control_fits(logical, menu.new_button, "main New Game button")
		check_control_fits(logical, menu._title_panel, "title panel")
		check_control_fits(logical, menu.confirmation_panel, "New Game confirmation panel")
		check_control_fits(logical, menu.confirmation_back, "confirmation Back button")
		check_control_fits(logical, menu.confirmation_start, "confirmation New Game button")
	get_viewport().size = original_viewport_size
	await frames(4)
	menu.confirmation_panel.hide()
	menu.queue_free()
	await frames(3)
	# Real main scene has to be root-owned for GameManager scene changes.
	menu=load("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene=menu
	await frames(3)
	menu.continue_button.pressed.emit()
	await wait_for_stage(B2)
	var stage=GameManager.current_stage
	check(is_instance_valid(stage) and stage.scene_file_path==B2,"Continue enters current B2 stage")
	if is_instance_valid(stage):
		var spawn: Vector3 = stage.get_node("B2/Checkpoint_start/Spawn").global_position
		# The marker is above the floor. Stage registration precedes the landing.
		for i in 90:
			if stage.player.is_on_floor(): break
			await frames(1)
		print("B2 spawn=", spawn, " landed=", stage.player.global_position, " floor=", stage.player.is_on_floor())
		check(stage.player.global_position.distance_to(spawn)<0.6 and stage.player.is_on_floor(),"Continue restores B2 checkpoint spawn")
	check(FileAccess.get_file_as_string(SaveSystem.save_path)==saved,"Continue preserves checkpoint save file")
	if is_instance_valid(stage):
		stage.queue_free()
		await frames(3)
	menu=load("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene=menu
	await frames(3)
	menu.new_button.pressed.emit()
	await frames(4)
	menu.confirmation_start.pressed.emit()
	await wait_for_stage(GameManager.NEW_GAME_STAGE)
	stage=GameManager.current_stage
	check(is_instance_valid(stage) and stage.scene_file_path==GameManager.NEW_GAME_STAGE and GameManager.checkpoint_id=="","confirmed New Game starts Basement1")
	print("MAIN_MENU_RESULT ",checks-failures,"/",checks)
	get_tree().quit(0 if failures==0 else 1)
