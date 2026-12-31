extends CanvasLayer
## A single pause owner. Existing Skill Tree / cinematics keep their own pause.
const ART := preload("res://ui/pixel_theme.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const GOLD := ART.GOLD
const INK := ART.INK
var is_open := false
var _page := "home"
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _baseline: Dictionary = {}
var _binding_action := ""
var _binding_slot := 0
var _binding_button: Button
var _binding_buttons: Dictionary = {}
var _confirmation := ""
var _display_seconds := 0.0
var _root: Control
var _panel: PanelContainer
var _body: VBoxContainer
var _tabs: HBoxContainer
var _content: VBoxContainer
var _scroll_frame: Control
var _scroll: ScrollContainer
var _scroll_fade: ColorRect
var _footer: HBoxContainer
var _status: Label
var _title: Label
var _dialog: PanelContainer
var _modal_shade: ColorRect
var _dialog_title: Label
var _dialog_heading: PanelContainer
var _dialog_text: Label
var _dialog_accept: Button
var _dialog_cancel: Button
var _fps: Label
var _tab_index := 0
var _apply_button: Button
var _binding_tween: Tween
var _panel_tween: Tween
var _resume_guard := 0
var _closing := false
var _from_title := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	call_deferred("_finish_ready")

func _finish_ready() -> void:
	_build_shell()
	get_viewport().size_changed.connect(_layout)
	get_tree().scene_changed.connect(_scene_changed)
	_layout()
	_root.hide()

func _build_shell() -> void:
	_root = Control.new()
	_root.name = "PauseOverlay"
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color("101421")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	ART.add_background(_root)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", ART.skin("panel", 24))
	_root.add_child(_panel)
	var theme: Theme = InventoryMenu._panel.theme
	_panel.theme = theme
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 16)
	_panel.add_child(_body)
	var eyebrow := _label("TOWER OF ARCANA", 26)
	eyebrow.add_theme_color_override("font_color", GOLD)
	eyebrow.name = "PauseBrand"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var brand_frame := ART.heading(eyebrow, 42)
	brand_frame.name = "PauseBrandFrame"
	_body.add_child(brand_frame)
	_title = _label("Tạm dừng", 34)
	_title.add_theme_font_override("font", ART.font())
	_title.add_theme_color_override("font_color", ART.RED)
	_body.add_child(_title)
	ART.add_seal(_title)
	_body.add_child(HSeparator.new())
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_body.add_child(_tabs)
	_scroll_frame = Control.new()
	_scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(_scroll_frame)
	_scroll = ScrollContainer.new()
	_scroll.name = "ContentScroll"
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll_frame.add_child(_scroll)
	_scroll.get_v_scroll_bar().custom_minimum_size.x = 18
	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_right", 22)
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(content_margin)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	content_margin.add_child(_content)
	_scroll_fade = ColorRect.new()
	_scroll_fade.name = "ScrollFade"
	_scroll_fade.anchor_left = 0.0
	_scroll_fade.anchor_right = 1.0
	_scroll_fade.anchor_top = 0.84
	_scroll_fade.anchor_bottom = 1.0
	_scroll_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade_shader := Shader.new()
	fade_shader.code = "shader_type canvas_item; void fragment() { float a = smoothstep(0.0, 1.0, UV.y) * 0.9; COLOR = vec4(0.976, 0.851, 0.580, a); }"
	var fade_material := ShaderMaterial.new()
	fade_material.shader = fade_shader
	_scroll_fade.material = fade_material
	_scroll_frame.add_child(_scroll_fade)
	_status = _label("", 18)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 44
	_status.add_theme_color_override("font_color", ART.INK)
	_body.add_child(_status)
	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 10)
	_body.add_child(_footer)
	_modal_shade = ColorRect.new()
	_modal_shade.color = Color(0, 0, 0, 0.35)
	_modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_modal_shade)
	_modal_shade.hide()
	_dialog = PanelContainer.new()
	_dialog.add_theme_stylebox_override("panel", ART.skin("panel", ART.CONFIRMATION_PADDING))
	_dialog.theme = theme
	_root.add_child(_dialog)
	var dialog_body := VBoxContainer.new()
	dialog_body.add_theme_constant_override("separation", ART.CONFIRMATION_SPACING)
	_dialog.add_child(dialog_body)
	_dialog_title = _label("Về Menu Chính?", ART.CONFIRMATION_FONT_SIZE)
	_dialog_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_heading = ART.heading(_dialog_title)
	_dialog_title.add_theme_font_override("font", theme.default_font)
	dialog_body.add_child(_dialog_heading)
	_dialog_heading.hide()
	_dialog_text = _label("", ART.CONFIRMATION_FONT_SIZE)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.custom_minimum_size.x = 480
	dialog_body.add_child(_dialog_text)
	var actions := HBoxContainer.new()
	dialog_body.add_child(actions)
	_dialog_cancel = _button("Quay lại", _cancel_confirmation)
	actions.add_child(_dialog_cancel)
	_dialog_accept = _button("Xác nhận", _accept_confirmation)
	actions.add_child(_dialog_accept)
	_dialog_cancel.focus_next = _dialog_accept.get_path()
	_dialog_cancel.focus_previous = _dialog_accept.get_path()
	_dialog_accept.focus_next = _dialog_cancel.get_path()
	_dialog_accept.focus_previous = _dialog_cancel.get_path()
	_dialog.minimum_size_changed.connect(_fit_main_menu_confirmation.call_deferred)
	_dialog.hide()
	_fps = _label("", 9)
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.position = Vector2(6, 6)
	add_child(_fps)

func _style(fill: Color, border: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style

func _label(text: String, font_size: int = 17) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	ART.infer_icon(button,text)
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var click_sound := ""
	if callback.get_method() != "_preview_sound":
		click_sound = "cancel" if text.begins_with("Quay lại") or text.begins_with("Hủy") else "confirm"
	FEEDBACK.attach_button(button, {"click_sound": click_sound, "hover_scale": 1.025})
	button.pressed.connect(callback)
	return button

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	_root.size = viewport_size
	var home := _page == "home"
	_body.get_node("PauseBrandFrame").visible = not home
	_tabs.visible = not home
	_footer.visible = not home
	_body.add_theme_constant_override("separation", 8 if home else 16)
	_content.add_theme_constant_override("separation", 6 if home else 12)
	_content.get_parent().add_theme_constant_override("margin_right", 0 if home else 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if home else HORIZONTAL_ALIGNMENT_LEFT
	_status.horizontal_alignment = _title.horizontal_alignment
	_status.add_theme_font_size_override("font_size", 15 if home else 18)
	var design := Vector2(510, 424 if _content.get_child_count() > 4 else 374) if home else Vector2(960, 650)
	var fit := minf(viewport_size.x * 0.94 / 960.0, viewport_size.y * 0.94 / 650.0)
	if home and viewport_size.x < viewport_size.y:
		fit = viewport_size.x * 0.9 / design.x
	_panel.size = design
	_panel.scale = Vector2.ONE * fit
	_panel.position = (viewport_size - design * fit) / 2.0
	if _confirmation == "main_menu":
		_fit_main_menu_confirmation()
	else:
		_dialog.size = Vector2(ART.CONFIRMATION_WIDTH, 240)
		_dialog.scale = Vector2.ONE * fit
		_dialog.position = (viewport_size - _dialog.size * fit) / 2.0


func _fit_main_menu_confirmation() -> void:
	if _confirmation == "main_menu":
		ART.fit_confirmation(_dialog, get_viewport().get_visible_rect().size)

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _input(event: InputEvent) -> void:
	if GameManager.is_dialogue_active():
		return
	if _closing:
		get_viewport().set_input_as_handled()
		return
	if event.is_echo():
		if is_open:
			get_viewport().set_input_as_handled()
		return
	if not is_open:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
			if open_gameplay_pause():
				get_viewport().set_input_as_handled()
			return
		# Tab and the mobile pause action keep access to the pause home.
		if event.is_action_pressed("pause_menu") or ((event is InputEventAction or event is InputEventJoypadButton) and event.is_action_pressed("ui_cancel")):
			if open_menu():
				get_viewport().set_input_as_handled()
		return
	if not _binding_action.is_empty():
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
			_cancel_binding()
		elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
			var error := GameSettings.bind_event(_binding_action, _binding_slot, event)
			_status.text = error if not error.is_empty() else "Đã đổi phím. Chọn Áp dụng để lưu."
			_status.add_theme_color_override("font_color", ART.RED if not error.is_empty() else ART.GREEN)
			FEEDBACK.play(self, "error" if not error.is_empty() else "equip")
			if error.is_empty():
				_cancel_binding()
				_refresh_apply_button()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
		if not _confirmation.is_empty():
			_cancel_confirmation()
		elif _page == "settings":
			_cancel_settings()
		elif _page == "help":
			_show_home()
		else:
			close_menu()
		get_viewport().set_input_as_handled()
	# GUI still receives navigation/clicks. Gameplay nodes are paused and Skill Tree is gated.

func open_menu() -> bool:
	if is_open or get_tree().paused or GameManager.is_changing():
		return false
	# Dialogue/cutscenes own their input and should complete before pausing here.
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.get("current_timeline") != null:
		return false
	is_open = true
	_from_title = false
	_previous_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.show()
	FEEDBACK.play(self, "tab", 1.05, -7.0)
	_animate_root(true)
	_show_home()
	return true

func close_menu() -> void:
	if not is_open or _closing:
		return
	if _page == "settings" and not _baseline.is_empty():
		GameSettings.restore(_baseline)
	_cancel_binding()
	_hide_confirmation()
	_closing = true
	FEEDBACK.play(self, "cancel", 1.0, -7.0)
	_animate_root(false)
	if is_instance_valid(_panel_tween):
		await _panel_tween.finished
	_root.hide()
	# Let the closing input leave Input's just-pressed state before gameplay resumes.
	_resume_guard += 1
	var guard := _resume_guard
	await get_tree().process_frame
	await get_tree().process_frame
	if guard == _resume_guard:
		await GameManager.set_pause_safely(false)
		is_open = false
		_closing = false
		Input.mouse_mode = _previous_mouse

func _scene_changed() -> void:
	if is_open:
		close_menu()

func _process(delta: float) -> void:
	_fps.visible = GameSettings.values.get("show_fps", false)
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if is_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_scroll_fade.visible = _page != "home" and _scroll.get_v_scroll_bar().visible
	if _confirmation == "display":
		_display_seconds -= delta
		_update_display_countdown()
		if _display_seconds <= 0.0:
			_cancel_confirmation()

func _show_home() -> void:
	if _from_title:
		close_menu()
		return
	_page = "home"
	_title.text = "Tạm dừng"
	_clear(_tabs)
	_clear(_content)
	_clear(_footer)
	for item in [["Tiếp tục hành trình", close_menu], ["Cài đặt", open_settings], ["Hướng dẫn điều khiển", _show_help], ["Về menu chính", _ask_main_menu]]:
		var button := _button(item[0], item[1])
		button.icon = null
		ART.page_action(button)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(button)
	var stage := GameManager.current_stage
	var practice := stage.get_node_or_null("B1/Onboarding") if is_instance_valid(stage) else null
	if practice != null and practice.is_practice_active():
		var skip := _button("Bỏ qua toàn bộ Tutorial", func() -> void:
			practice.skip_tutorial()
			close_menu()
		)
		skip.name = "SkipPractice"
		ART.page_action(skip)
		_content.add_child(skip)
	if preload("res://ui/mobile_controls.gd").is_mobile_device():
		_status.text = "Bia hồi sinh tự lưu và hồi máu lần đầu. Khi quay lại, chạm DÙNG để hồi máu."
	else:
		_status.text = "Lần đầu tự lưu và hồi máu. Khi quay lại, nhấn %s tại tinh thể để hồi máu.\nEsc để tiếp tục · Camera chéo cố định." % GameSettings.primary_binding_text("interact")
	_scroll.scroll_vertical = 0
	(_content.get_child(0) as Button).grab_focus()
	_layout.call_deferred()

func _ask_main_menu() -> void:
	_show_confirmation("main_menu", "Bạn có thể tiếp tục từ điểm lưu gần nhất. Tiến trình sau đó có thể mất.", "Về menu chính")

func _show_help() -> void:
	_page = "help"
	_title.text = "Hướng dẫn điều khiển"
	_clear(_content)
	_clear(_footer)
	if preload("res://ui/mobile_controls.gd").is_mobile_device():
		for entry in [
			["Di chuyển", "Giữ và kéo ở góc dưới bên trái"],
			["Đánh liên tục", "Giữ ĐÁNH, kéo để đổi hướng"],
			["Né và đỡ đòn", "Chạm LƯỚT hoặc giữ THỦ"],
			["Kỹ năng", "Giữ Z hoặc X để ngắm, thả để dùng"],
			["Tuyệt kỹ", "Chạm C khi đủ điều kiện"],
			["Thần lực", "Chạm THẦN LỰC phía trên ĐÁNH"],
			["Tương tác", "Chạm DÙNG khi đến gần"],
			["Mang vật", "Giữ MANG cạnh vật có thể nhấc"],
			["Túi đồ và Cổ Thư", "Chạm biểu tượng túi hoặc sách"],
			["Vật tiêu hao", "Chạm biểu tượng bình thuốc"],
			["Bản đồ và tạm dừng", "Chạm bản đồ hoặc bánh răng góc trên"],
			["Dừng leo tháp", "Chạm vào màn hình"],
		]:
			_row(entry[0]).add_child(_label(entry[1]))
		_status.text = "Đánh thường tầm xa tiêu hao Mana."
		_footer.add_child(_button("Quay lại", _show_home))
		_scroll.scroll_vertical = 0
		_layout.call_deferred()
		return
	for action: String in GameSettings.ACTIONS:
		var row := _row(GameSettings.ACTIONS[action])
		var slots: Array = GameSettings.bindings[action]
		row.add_child(_label("%s    /    %s" % [GameSettings.binding_text(slots[0]), GameSettings.binding_text(slots[1])]))
	_status.text = "Di chuyển để quay nhân vật · Đánh thường tầm xa tiêu hao Mana\nZ / X dùng kỹ năng · C dùng tuyệt kỹ · E kích hoạt Thần lực."
	var back := _button("Quay lại  ·  Esc", _show_home)
	_footer.add_child(back)
	back.grab_focus()
	_layout.call_deferred()

func open_title_settings() -> void:
	if open_menu():
		_from_title = true
		open_settings()

func open_gameplay_pause() -> bool:
	var scene := GameManager.current_stage
	if not is_instance_valid(scene) or not is_instance_valid(scene.player):
		return false
	var player: Player = scene.player
	if player.health <= 0.0 or player.is_talking or player._is_gameplay_menu_open():
		return false
	return open_menu()

func open_settings() -> void:
	_baseline = GameSettings.snapshot()
	_page = "settings"
	_title.text = "Cài đặt"
	_clear(_tabs)
	_clear(_footer)
	for index in 4:
		var button := _button(["Điều khiển", "Âm thanh", "Hình ảnh", "Ngôn ngữ"][index], _show_tab.bind(index))
		button.toggle_mode = true
		_tabs.add_child(button)
	_footer.add_child(_button("Mặc định · tất cả", func(): _show_confirmation("reset", "Khôi phục toàn bộ cài đặt và phím về mặc định? Bạn có thể Hủy để giữ cấu hình cũ.", "Khôi phục tất cả")))
	_footer.add_child(_button("Quay lại  ·  Esc" if not _from_title else "Hủy  ·  Esc", _cancel_settings))
	_apply_button = _button("Áp dụng  ·  Enter", _apply_settings)
	_footer.add_child(_apply_button)
	_show_tab(0)
	(_tabs.get_child(0) as Button).grab_focus()
	_refresh_apply_button()
	if not GameSettings.load_notice.is_empty():
		_status.text = GameSettings.load_notice

func _show_tab(index: int) -> void:
	_layout.call_deferred()
	_cancel_binding()
	_tab_index = index
	_clear(_content)
	_binding_buttons.clear()
	_scroll.scroll_vertical = 0
	for i in 4:
		var tab := _tabs.get_child(i) as Button
		tab.set_pressed_no_signal(i == index)
		_style_tab(tab, i == index)
	match index:
		0:
			_group_heading("Tùy chọn chiến đấu")
			_toggle("Tự ngắm khi đánh thường (Tắt = ngắm theo chuột)", "auto_aim_basic")
			if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
				_toggle("Rung thiết bị khi đánh mạnh", "combat_vibration")
			var note := _label("Chọn ô phím rồi nhấn phím hoặc nút chuột. Esc hủy gán.", 17)
			note.add_theme_color_override("font_color", ART.MUTED)
			_content.add_child(note)
			_add_binding_header()
			for group in _binding_groups():
				_group_heading(group[0])
				for action: String in group[1]:
					var row := _row(GameSettings.ACTIONS[action])
					row.add_child(_binding_cell(action, 0))
					row.add_child(_binding_cell(action, 1))
		1:
			for pair in [["Âm lượng tổng", "master", ""], ["Nhạc nền", "music", "music_muted"], ["Hiệu ứng", "sfx", "sfx_muted"], ["Giao diện", "ui", "ui_muted"]]:
				_slider(pair[0], pair[1], 0, 1, 0.01, pair[2])
			_toggle("Tắt toàn bộ âm thanh", "mute")
			_toggle("Tắt tiếng khi chuyển sang ứng dụng khác", "background_mute")
			_content.add_child(_button("Nghe thử hiệu ứng", _preview_sound.bind("SFX")))
			_content.add_child(_button("Nghe thử giao diện", _preview_sound.bind("UI")))
			_content.add_child(_label("Giọng nói / Ambient: chưa có kênh riêng trong bản hiện tại.", 14))
		2:
			_slider("Độ rung màn hình", "screen_shake", 0.0, 1.0, 0.05)
			_option("Chế độ màn hình", "window_mode", ["Cửa sổ", "Cửa sổ không viền", "Toàn màn hình"], [0, 1, 2])
			_option("Kích thước cửa sổ", "resolution", ["960 × 540", "1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440"], [0, 1, 2, 3, 4])
			_toggle("Đồng bộ dọc (VSync)", "vsync")
			_option("Giới hạn FPS", "fps_limit", ["Không giới hạn", "30", "60", "90", "120", "144", "165", "240"], GameSettings.LIMITS)
			_slider("Tỷ lệ kết xuất 3D", "render_scale", 0.5, 1.0, 0.05)
			_option("Khử răng cưa MSAA", "msaa", ["Tắt", "2×", "4×", "8×"], [0, 1, 2, 3])
			_toggle("Hiện bộ đếm FPS", "show_fps")
		3:
			var language_note := _label("Ngôn ngữ hiện tại: Tiếng Việt", 19)
			language_note.add_theme_color_override("font_color", ART.MUTED)
			_content.add_child(language_note)
			_content.add_child(_label("Bản dịch English chưa có trong bản hiện tại.", 16))
			_content.add_child(_label("Khi có gói ngôn ngữ, lựa chọn sẽ xuất hiện tại đây.", 14))
	_set_tab_hint(index)
	_refresh_apply_button()
	FEEDBACK.animate_content_fade(_content, 0.14)

func _row(text: String) -> HBoxContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size.y = 46
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	var frame_skin := StyleBoxFlat.new()
	frame_skin.bg_color = Color(0.1, 0.13, 0.16, 0.18)
	frame_skin.border_color = Color(0.48, 0.38, 0.24, 0.3)
	frame_skin.set_border_width_all(1)
	frame_skin.set_corner_radius_all(0)
	frame.add_theme_stylebox_override("panel", frame_skin)
	frame.mouse_entered.connect(func(): frame.modulate = Color("fff0d0"))
	frame.mouse_exited.connect(func(): frame.modulate = Color.WHITE)
	_content.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(row)
	var label := _label(text)
	label.custom_minimum_size.x = 280
	row.add_child(label)
	return row

func _group_heading(text: String) -> void:
	var heading := _label(text.to_upper(), 16)
	heading.add_theme_color_override("font_color", ART.RED)
	_content.add_child(heading)

func _binding_groups() -> Array:
	return [
		["Di chuyển", ["up", "down", "left", "right", "dash"]],
		["Chiến đấu", ["attack", "defend", "carry", "core_of_time", "skill", "quick_item", "ultimate", "active_skill_1", "active_skill_2"]],
		["Giao diện", ["interact", "inventory", "cheat_menu", "skill_tree"]],
	]

func _add_binding_header() -> void:
	var header := HBoxContainer.new()
	var action := _label("HÀNH ĐỘNG", 14)
	action.custom_minimum_size.x = 280
	header.add_child(action)
	for heading in ["Phím chính", "Phím phụ"]:
		var label := _label(heading, 14)
		label.custom_minimum_size.x = 205
		label.add_theme_color_override("font_color", ART.INK)
		header.add_child(label)
	_content.add_child(header)

func _binding_cell(action: String, slot: int) -> Control:
	var cell := HBoxContainer.new()
	cell.custom_minimum_size.x = 205
	cell.add_theme_constant_override("separation", 4)
	var button := _button(_binding_display(GameSettings.bindings[action][slot]), _start_binding.bind(action, slot))
	button.custom_minimum_size = Vector2(158, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 15)
	cell.add_child(button)
	_binding_buttons[action + str(slot)] = button
	var clear := _button("×", _clear_binding.bind(action, slot))
	clear.custom_minimum_size = Vector2(32, 42)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_END
	clear.tooltip_text = "Xóa phím phụ" if slot == 1 else "Xóa phím chính"
	clear.hide()
	cell.add_child(clear)
	button.mouse_entered.connect(func(): clear.show())
	button.focus_entered.connect(func(): clear.show())
	button.focus_exited.connect(func():
		if not button.is_hovered() and not clear.has_focus(): clear.hide())
	clear.focus_exited.connect(func():
		if not button.has_focus() and not button.is_hovered() and not clear.is_hovered(): clear.hide())
	clear.mouse_exited.connect(func():
		if not button.has_focus() and not button.is_hovered() and not clear.has_focus(): clear.hide())
	return cell

func _binding_display(binding: Dictionary) -> String:
	var value := GameSettings.binding_text(binding)
	return "Chưa gán" if value == "—" else value

func _style_tab(button: Button, active: bool) -> void:
	ART.style_tab(button,active)

func _set_tab_hint(index: int) -> void:
	var hints := [
		"Điều khiển: chọn ô để gán; phím trùng sẽ được báo. Hủy bỏ thay đổi bằng Hủy.",
		"Âm thanh được nghe thử ngay. Tắt tiếng từng kênh rồi Áp dụng để lưu.",
		"Hình ảnh áp dụng khi bấm Áp dụng. Chế độ/kích thước cửa sổ cần xác nhận.",
		"Ngôn ngữ hiện tại là Tiếng Việt; chưa có bảng dịch khác.",
	]
	_status.text = hints[index]
	_status.add_theme_color_override("font_color", ART.INK)

func _is_dirty() -> bool:
	return not _baseline.is_empty() and (GameSettings.values != _baseline.values or GameSettings.bindings != _baseline.bindings)

func _refresh_apply_button() -> void:
	if not is_instance_valid(_apply_button): return
	var dirty := _is_dirty()
	_apply_button.disabled = not dirty
	var skin := "button-hover" if dirty else "button-disabled"
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		_apply_button.add_theme_stylebox_override(state, ART.skin(skin, 8))
	_apply_button.add_theme_color_override("font_color", Color("fff0c9") if dirty else Color("b98e5a"))

func _animate_root(showing: bool) -> void:
	if is_instance_valid(_panel_tween):
		_panel_tween.kill()
	_root.pivot_offset = _root.size * 0.5
	if showing:
		_root.scale = Vector2(0.985, 0.985)
		_root.modulate.a = 0.0
		_panel_tween = create_tween().set_parallel(true)
		_panel_tween.tween_property(_root, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_panel_tween.tween_property(_root, "modulate:a", 1.0, 0.18)
	else:
		_panel_tween = create_tween().set_parallel(true)
		_panel_tween.tween_property(_root, "scale", Vector2(0.985, 0.985), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_panel_tween.tween_property(_root, "modulate:a", 0.0, 0.16)

func _edit(key: String, value: Variant) -> void:
	GameSettings.values[key] = value
	GameSettings.apply_audio()
	GameSettings.changed.emit()
	_refresh_apply_button()

func _slider(text: String, key: String, low: float, high: float, step: float, mute_key: String = "") -> void:
	var row := _row(text)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(270, 35)
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = GameSettings.values[key]
	row.add_child(slider)
	var value_label := _label("")
	value_label.custom_minimum_size.x = 75
	row.add_child(value_label)
	var update := func(value: float):
		value_label.text = "%d%%" % roundi(value * 100) if high <= 1.0 else "%.2f" % value
	update.call(slider.value)
	slider.value_changed.connect(func(value: float):
		_edit(key, value)
		update.call(value))
	if not mute_key.is_empty():
		var mute := CheckButton.new()
		_style_switch(mute, Vector2(112, 40))
		mute.text = "Tắt"
		mute.tooltip_text = "Tắt riêng kênh %s" % text
		mute.button_pressed = GameSettings.values[mute_key]
		row.add_child(mute)
		mute.toggled.connect(func(value: bool): _edit(mute_key, value))

func _style_switch(button: CheckButton, min_size: Vector2) -> void:
	# Wider cell sized to its label + switch, text centred inside the frame.
	button.custom_minimum_size = min_size
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _toggle(text: String, key: String) -> void:
	var row := _row(text)
	var toggle := CheckButton.new()
	_style_switch(toggle, Vector2(132, 40))
	toggle.text = "Bật"
	toggle.button_pressed = GameSettings.values[key]
	row.add_child(toggle)
	toggle.toggled.connect(func(value: bool): _edit(key, value))

func _option(text: String, key: String, labels: Array, data: Array) -> void:
	var row := _row(text)
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(280, 40)
	option.alignment = HORIZONTAL_ALIGNMENT_CENTER
	option.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for label: String in labels:
		option.add_item(label)
	option.select(maxi(0, data.find(GameSettings.values[key])))
	row.add_child(option)
	option.item_selected.connect(func(index: int): _edit(key, data[index]))

func _start_binding(action: String, slot: int) -> void:
	_cancel_binding()
	_binding_action = action
	_binding_slot = slot
	_binding_button = _binding_buttons[action + str(slot)]
	_binding_button.text = "Nhấn phím…"
	_binding_button.add_theme_color_override("font_color", Color("fff0c9"))
	for state in ["normal", "hover", "pressed", "focus"]:
		_binding_button.add_theme_stylebox_override(state, ART.skin("button-hover", 8))
	if is_instance_valid(_binding_tween): _binding_tween.kill()
	_binding_tween = create_tween().set_loops()
	_binding_tween.tween_property(_binding_button, "modulate", Color(1.25, 1.12, 0.82), 0.38)
	_binding_tween.tween_property(_binding_button, "modulate", Color.WHITE, 0.38)
	_status.text = "Đang gán «%s» — Esc để hủy. Nếu phím trùng, sẽ hiện cảnh báo." % GameSettings.ACTIONS[action]

func _cancel_binding() -> void:
	if is_instance_valid(_binding_button) and not _binding_action.is_empty():
		_binding_button.text = _binding_display(GameSettings.bindings[_binding_action][_binding_slot])
		_binding_button.modulate = Color.WHITE
		_binding_button.remove_theme_stylebox_override("normal")
		_binding_button.remove_theme_stylebox_override("hover")
		_binding_button.remove_theme_stylebox_override("pressed")
		_binding_button.remove_theme_stylebox_override("focus")
	if is_instance_valid(_binding_tween): _binding_tween.kill()
	_binding_action = ""
	_binding_button = null

func _clear_binding(action: String, slot: int) -> void:
	var message := GameSettings.clear_binding(action, slot)
	_status.text = message if not message.is_empty() else "Đã xóa phím gán."
	_status.add_theme_color_override("font_color", ART.RED if not message.is_empty() else ART.INK)
	(_binding_buttons[action + str(slot)] as Button).text = _binding_display(GameSettings.bindings[action][slot])
	_refresh_apply_button()

func _cancel_settings() -> void:
	_cancel_binding()
	if _is_dirty():
		_show_confirmation("discard", "Có thay đổi chưa lưu. Bỏ toàn bộ thay đổi và quay lại?", "Bỏ thay đổi")
	else:
		GameSettings.restore(_baseline)
		_leave_settings()

func _leave_settings() -> void:
	_show_home()

func _apply_settings() -> void:
	if not _is_dirty(): return
	_cancel_binding()
	GameSettings.apply()
	if GameSettings.values.window_mode != _baseline.values.window_mode or GameSettings.values.resolution != _baseline.values.resolution:
		_display_seconds = 15.0
		_show_confirmation("display", "Giữ chế độ màn hình này?", "Giữ thay đổi")
	else:
		_save_settings()

func _save_settings() -> void:
	var error := GameSettings.save_settings()
	if error != OK:
		_status.text = "Chưa lưu được cài đặt: %s. Kiểm tra quyền ghi rồi thử lại, hoặc Hủy." % error_string(error)
		return
	_baseline = GameSettings.snapshot()
	_status.text = "Đã áp dụng và lưu cài đặt."
	_status.add_theme_color_override("font_color", ART.GREEN)
	_refresh_apply_button()

func _show_confirmation(kind: String, text: String, accept_text: String) -> void:
	_confirmation = kind
	var display := kind == "display"
	_dialog_heading.visible = kind == "main_menu" or display
	_dialog_title.text = text if display else "Về Menu Chính?"
	_dialog_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if display else HORIZONTAL_ALIGNMENT_LEFT
	if display:
		_update_display_countdown()
	else:
		_dialog_text.text = text
	_dialog_accept.text = accept_text
	_panel.modulate = Color(0.45, 0.45, 0.45)
	_panel.process_mode = Node.PROCESS_MODE_DISABLED
	_dialog.show()
	_layout()
	FEEDBACK.animate_modal_in(_modal_shade, _dialog, 0.2)
	_dialog_cancel.grab_focus()
	_modal_shade.show()

func _update_display_countdown() -> void:
	_dialog_text.text = "Tự khôi phục sau %d giây." % maxi(0, ceili(_display_seconds))

func _hide_confirmation() -> void:
	_confirmation = ""
	FEEDBACK.reset_modal_animation(_modal_shade, _dialog)
	_dialog.hide()
	_modal_shade.hide()
	_panel.modulate = Color.WHITE
	_panel.process_mode = Node.PROCESS_MODE_INHERIT
	if _footer.get_child_count() > 0 and _footer.get_child(0) is Button:
		(_footer.get_child(0) as Button).grab_focus()
	elif _content.get_child_count() > 1 and _content.get_child(1) is Button:
		(_content.get_child(1) as Button).grab_focus()

func _cancel_confirmation() -> void:
	if _confirmation == "display":
		GameSettings.values.window_mode = _baseline.values.window_mode
		GameSettings.values.resolution = _baseline.values.resolution
		GameSettings.apply_display()
		_show_tab(_tab_index)
		_status.text = "Đã khôi phục chế độ màn hình trước đó. Các thay đổi khác chưa được lưu."
	_hide_confirmation()

func _accept_confirmation() -> void:
	var kind := _confirmation
	_hide_confirmation()
	match kind:
		"main_menu": GameManager.return_to_main_menu()
		"display": _save_settings()
		"discard":
			GameSettings.restore(_baseline)
			_leave_settings()
		"reset":
			GameSettings.values = GameSettings.defaults.duplicate(true)
			GameSettings.bindings = GameSettings.default_bindings.duplicate(true)
			GameSettings.apply_bindings()
			GameSettings.apply_audio()
			GameSettings.changed.emit()
			_show_tab(_tab_index)
			_status.text = "Đã khôi phục mặc định cho toàn bộ cài đặt và phím. Áp dụng để lưu; Hủy để giữ cũ."
			_refresh_apply_button()

func _preview_sound(bus: String) -> void:
	FEEDBACK.play(self, "confirm" if bus == "UI" else "equip", 1.0, -3.5, bus)
