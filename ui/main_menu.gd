extends Control

const BOOK := preload("res://ui/main_menu_art.gd")
const SKY := preload("res://assets/ui/main_menu/day-night-tower.png")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
const FORM_SECONDS := 3.6
const ENDINGS := preload("res://dialog/ending_rules.gd")
const STORY_CHOICE := preload("res://dialog/story_choice.gd")

var continue_button: Button
var new_button: Button
var settings_button: Button
var status: Label
var save_details: Label
var confirmation_shade: ColorRect
var confirmation_panel: PanelContainer
var confirmation_back: Button
var confirmation_start: Button
var _confirmation_title: Label
var _confirmation_message: Label
var _starting := false
var _form_caption: Label
var _form_flash: ColorRect
var _showcase_index := -1
var _portrait: TextureRect
var _content_root: Control
var _title_panel: Control
var _title_shadow: Panel
var _sky: TextureRect
var _sky_origin: Vector2
var _font: FontFile
var _elapsed := 0.0
var _pointer_parallax := Vector2.ZERO
var _parallax_smooth := Vector2.ZERO
var _showcase_base_pos := Vector2.ZERO
var _motes: ArcaneMotes
var _transition: ColorRect
var _showcase: Control
var _controls_hint: Label
var _version: Label
var _language_vi: Button
var _language_en: Button
var _return_focus: Control


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = InventoryMenu._panel.theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = BOOK.PIXEL.duplicate()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_font.hinting = TextServer.HINTING_NONE
	_ensure_menu_navigation()

	_sky = TextureRect.new()
	_sky.name = "TowerBackdrop"
	_sky.texture = SKY
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	_content_root = Control.new()
	_content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content_root)
	_build_showcase()
	_motes = ArcaneMotes.new()
	_motes.name = "ArcaneMotes"
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_motes)
	_build_page()
	_build_footer()
	_build_confirmation()
	_transition = ColorRect.new()
	_transition.name = "SceneTransition"
	_transition.color = Color(0.035, 0.04, 0.08, 0.0)
	_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition.hide()
	add_child(_transition)
	GameManager.scene_change_failed.connect(_start_failed)
	_refresh_continue()
	(continue_button if not continue_button.disabled else new_button).grab_focus()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_animate_panel_in()



func _build_page() -> void:
	_title_shadow = Panel.new()
	_title_shadow.name = "TitlePanelShadow"
	_title_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color.TRANSPARENT
	shadow.shadow_color = Color("180d2599")
	shadow.shadow_size = 12
	shadow.shadow_offset = Vector2(0, 4)
	_title_shadow.add_theme_stylebox_override("panel", shadow)
	_title_shadow.size = BOOK.PAGE_SIZE
	_content_root.add_child(_title_shadow)
	_title_panel = BOOK.new()
	_title_panel.name = "TitlePanel"
	_content_root.add_child(_title_panel)
	var title := _label("T O W E R   O F", 20, BOOK.RED)
	_place(_title_panel, title, Rect2(28, 70, 226, 25))
	var subtitle := _label("D A Y   &   N I G H T", 16, BOOK.RED)
	_place(_title_panel, subtitle, Rect2(28, 139, 226, 21))

	continue_button = _button("Tiếp tục", _continue_game)
	continue_button.name = "Continue"
	new_button = _button("Chơi mới", _ask_new_game)
	new_button.name = "NewGame"
	settings_button = _button("Cài đặt", _settings)
	settings_button.name = "Settings"
	var quit := _button("Thoát", _ask_quit)
	quit.name = "Quit"
	var buttons := [continue_button, new_button, settings_button, quit]
	for i in buttons.size():
		_place(_title_panel, buttons[i], Rect2(32, 161 + 35 * i, 218, 35))
	save_details = _label("", 18, BOOK.INK)
	save_details.name = "SaveDetails"
	status = _label("", 16, BOOK.RED)
	status.name = "MenuStatus"
	save_details.size.x = 226
	save_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_details.add_theme_constant_override("line_spacing", -2)
	for label in [save_details, status]:
		_title_panel.add_child(label)


func _place(parent: Control, control: Control, rect: Rect2) -> void:
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size


func _build_footer() -> void:
	_language_vi = _language_button("VI")
	_language_en = _language_button("EN")
	_language_vi.toggle_mode = true
	_language_vi.button_pressed = true
	_language_vi.tooltip_text = "Tiếng Việt đang được chọn"
	_language_vi.pressed.connect(_language_vi.set_pressed_no_signal.bind(true))
	_language_en.disabled = true
	_language_en.tooltip_text = "English · bản dịch chưa có"
	_version = _label("v0.1.0", 16, Color("fff7e7"))
	_controls_hint = _label("W S  Di chuyển    ·    Enter  Chọn    ·    Esc  Quay lại", 16, Color("fff7e7"))
	_content_root.add_child(_version)
	_content_root.add_child(_controls_hint)


func _language_button(code: String) -> Button:
	var button := Button.new()
	button.text = code
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", _font)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_disabled_color", Color("aba4bc"))
	button.add_theme_color_override("font_pressed_color", BOOK.GOLD)
	button.size = Vector2(36, 29)
	_content_root.add_child(button)
	return button


func _build_showcase() -> void:
	_showcase = Control.new()
	_showcase.size = Vector2(124, 96)
	_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_showcase)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(14, -17)
	_portrait.size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var atlas := AtlasTexture.new()
	atlas.atlas = VISUALS.DEFAULT
	atlas.region = VISUALS.idle_region(0.0)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.texture = atlas
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase.add_child(_portrait)
	_form_flash = ColorRect.new()
	_form_flash.name = "ElementalTransition"
	_form_flash.position = _portrait.position
	_form_flash.size = _portrait.size
	_form_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flash_shader := Shader.new()
	flash_shader.code = "shader_type canvas_item; uniform vec4 tint:source_color = vec4(1.0); uniform float pulse = 0.0; void fragment() { float r = length(UV - vec2(0.5)); float ring = 1.0 - smoothstep(0.018, 0.045, abs(r - (0.12 + (1.0 - pulse) * 0.35))); float glow = 1.0 - smoothstep(0.0, 0.48, r); COLOR = vec4(tint.rgb, (ring * 0.5 + glow * 0.24) * pulse); }"
	var flash_material := ShaderMaterial.new()
	flash_material.shader = flash_shader
	_form_flash.material = flash_material
	_showcase.add_child(_form_flash)
	_form_caption = _label("", 16, Color.WHITE)
	_form_caption.add_theme_color_override("font_shadow_color", Color("180c2c"))
	_form_caption.add_theme_color_override("font_outline_color", Color("180c2c"))
	_form_caption.add_theme_constant_override("outline_size", 4)
	_place(_showcase, _form_caption, Rect2(0, 64, 124, 22))
	_update_showcase()


func _build_confirmation() -> void:
	confirmation_shade = ColorRect.new()
	confirmation_shade.name = "ConfirmationShade"
	confirmation_shade.color = Color(0.015, 0.01, 0.025, 0.78)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	confirmation_shade.z_index = 100
	confirmation_shade.hide()
	add_child(confirmation_shade)

	confirmation_panel = PanelContainer.new()
	confirmation_panel.name = "NewGameConfirmation"
	confirmation_panel.z_index = 101
	var paper := StyleBoxFlat.new()
	paper.bg_color = BOOK.PAPER
	paper.border_color = BOOK.BRASS
	paper.set_border_width_all(3)
	paper.set_content_margin_all(16)
	paper.shadow_color = Color("361929")
	paper.shadow_size = 4
	paper.shadow_offset = Vector2(0, 3)
	confirmation_panel.add_theme_stylebox_override("panel", paper)
	confirmation_panel.hide()
	add_child(confirmation_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	confirmation_panel.add_child(body)
	_confirmation_title = _label("", 24, BOOK.RED)
	_confirmation_message = _label("", 19, BOOK.INK)
	for label in [_confirmation_title, _confirmation_message]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size.x = 288
		body.add_child(label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	confirmation_back = _button("Quay lại", _close_confirmation)
	confirmation_start = _button("Chơi mới", _confirm_new_game)
	confirmation_start.name = "ConfirmAction"
	for button in [confirmation_back, confirmation_start]:
		button.add_theme_font_size_override("font_size", 21)
		button.custom_minimum_size = Vector2(0, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	confirmation_panel.minimum_size_changed.connect(_fit_confirmation.call_deferred)


func _layout() -> void:
	_layout_for_viewport(get_viewport().get_visible_rect().size)


func _layout_for_viewport(viewport: Vector2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.position = Vector2.ZERO
	var portrait := viewport.y > viewport.x
	var design := Vector2(330, 540) if portrait else Vector2(400, 450)
	var factor := minf(viewport.x / design.x, viewport.y / design.y)
	var area := viewport / factor
	_content_root.size = area
	_content_root.scale = Vector2.ONE * factor
	_motes.size = area
	var page_x := clampf(area.x * 0.055, 12, (area.x - BOOK.PAGE_SIZE.x) * 0.5)
	var page_y := (area.y - 450) * 0.5 + 18
	if portrait:
		page_x = (area.x - BOOK.PAGE_SIZE.x) * 0.5
		page_y = (area.y - 540) * 0.5 + 108
	_title_panel.position = Vector2(page_x, page_y).round()
	_title_shadow.position = _title_panel.position
	_language_vi.position = Vector2(12, area.y - 36)
	_language_en.position = Vector2(49, area.y - 36)
	_version.position = Vector2(area.x - 79, area.y - 32)
	_version.size = Vector2(68, 22)
	_controls_hint.position = Vector2(0, area.y - 32)
	_controls_hint.size = Vector2(area.x, 22)
	_controls_hint.visible = area.x > 595 and not preload("res://ui/mobile_controls.gd").is_mobile_device()

	# Overscan leaves headroom at both extremes of the pointer and idle motion.
	var cover := maxf(viewport.x / SKY.get_width(), viewport.y / SKY.get_height())
	_sky.size = SKY.get_size() * (cover + 24.0 * factor / SKY.get_height())
	_sky_origin = (viewport - _sky.size) * 0.5
	_sky.position = _sky_origin
	# Anchor the character's feet to the path, or above the page on a tall screen.
	var path := (_sky_origin + _sky.size * Vector2(0.794, 0.789)) / factor
	_showcase_base_pos = Vector2(minf(path.x, area.x - 80) - 62, minf(path.y, area.y - 78) - 63)
	if portrait:
		_showcase_base_pos = Vector2(page_x + 79, page_y - 98)
	_showcase.position = _showcase_base_pos
	_fit_confirmation()


func _fit_confirmation() -> void:
	if not confirmation_panel.visible:
		return
	var viewport := get_viewport().get_visible_rect().size
	confirmation_panel.size = Vector2(320, 0)
	var fit := minf(_content_root.scale.x * 1.2, viewport.x * 0.94 / 320.0)
	fit = minf(fit, viewport.y * 0.92 / maxf(confirmation_panel.size.y, 1))
	confirmation_panel.scale = Vector2.ONE * fit
	confirmation_panel.position = (viewport - confirmation_panel.size * fit) * 0.5
	FEEDBACK.sync_panel_target_scale(confirmation_panel)


func _process(delta: float) -> void:
	_elapsed += delta
	_parallax_smooth = _parallax_smooth.lerp(_pointer_parallax.clamp(-Vector2.ONE, Vector2.ONE), 1.0 - exp(-5.0 * delta))
	var drift := Vector2(sin(_elapsed * 0.41) * 3.0, cos(_elapsed * 0.53) * 1.5)
	_sky.position = _sky_origin + (drift - _parallax_smooth * Vector2(10, 6)) * _content_root.scale
	_showcase.position = _showcase_base_pos + drift - _parallax_smooth * Vector2(14, 8)
	_motes.advance(delta, _parallax_smooth)
	_update_showcase()
	(_portrait.texture as AtlasTexture).region = VISUALS.idle_region(_elapsed)
	_portrait.position.y = -17.0 + roundf(sin(_elapsed * 1.6) * 1.5)


func _update_showcase() -> void:
	var index := int(_elapsed / FORM_SECONDS) % 9
	var element := "" if index == 0 else str(VISUALS.ELEMENTS[(index - 1) / 2])
	var tier := 0 if index == 0 else 1 + (index - 1) % 2
	var tint: Color = VISUALS.APPEARANCE.COLORS.get(element, InventoryMenu.GOLD)
	if index != _showcase_index:
		_showcase_index = index
		(_portrait.texture as AtlasTexture).atlas = VISUALS.sheet(element, tier)
		_form_caption.text = str(VISUALS.NAMES[element]) + (" · Bậc %d" % (tier + 1) if tier > 0 else "")
		_form_caption.modulate = tint
	var pulse := maxf(0.0, 1.0 - fmod(_elapsed, FORM_SECONDS) / 0.65)
	(_form_flash.material as ShaderMaterial).set_shader_parameter("tint", tint)
	(_form_flash.material as ShaderMaterial).set_shader_parameter("pulse", pulse)

func _ensure_menu_navigation() -> void:
	var keys := {"ui_up": KEY_W, "ui_left": KEY_A, "ui_down": KEY_S, "ui_right": KEY_D}
	var axes := {"ui_up": [JOY_AXIS_LEFT_Y, -1.0], "ui_left": [JOY_AXIS_LEFT_X, -1.0], "ui_down": [JOY_AXIS_LEFT_Y, 1.0], "ui_right": [JOY_AXIS_LEFT_X, 1.0]}
	var dpad := {"ui_up": JOY_BUTTON_DPAD_UP, "ui_left": JOY_BUTTON_DPAD_LEFT, "ui_down": JOY_BUTTON_DPAD_DOWN, "ui_right": JOY_BUTTON_DPAD_RIGHT}
	for action: String in keys.keys():
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(keys[action])
		if not InputMap.action_has_event(action, key_event): InputMap.action_add_event(action, key_event)
		var axis_event := InputEventJoypadMotion.new()
		axis_event.axis = int(axes[action][0])
		axis_event.axis_value = float(axes[action][1])
		if not InputMap.action_has_event(action, axis_event): InputMap.action_add_event(action, axis_event)
		var dpad_event := InputEventJoypadButton.new()
		dpad_event.button_index = int(dpad[action])
		if not InputMap.action_has_event(action, dpad_event): InputMap.action_add_event(action, dpad_event)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var view_size := get_viewport().get_visible_rect().size
		_pointer_parallax = (event.position / view_size - Vector2(0.5, 0.5)) * Vector2(2.0, 2.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if confirmation_panel.visible:
		_close_confirmation()
		get_viewport().set_input_as_handled()
	elif not _starting:
		_ask_quit()
		get_viewport().set_input_as_handled()

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.set_meta("base_text", value)
	button.add_theme_font_override("font", _font)
	button.add_theme_font_size_override("font_size", 24)
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, empty)
	button.add_theme_color_override("font_color", BOOK.INK)
	button.add_theme_color_override("font_disabled_color", Color("916043"))
	for state in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, BOOK.GOLD)
	button.add_theme_color_override("font_hover_color", BOOK.INK)
	# Godot prefers hover color over focus color when the pointer is on the row.
	button.focus_entered.connect(button.add_theme_color_override.bind("font_hover_color", BOOK.GOLD))
	button.focus_exited.connect(button.add_theme_color_override.bind("font_hover_color", BOOK.INK))
	button.add_child(BOOK.Cursor.new())
	button.mouse_entered.connect(_focus_action.bind(button))
	button.pressed.connect(action)
	FEEDBACK.attach_button(button, {
		"click_sound": "cancel" if value in ["Thoát", "Quay lại"] else "confirm",
		"hover_scale": 1.012, "spark": value in ["Tiếp tục", "Chơi mới"],
	})
	return button


func _focus_action(button: Button) -> void:
	if not button.disabled and not _starting and confirmation_panel.visible == confirmation_panel.is_ancestor_of(button):
		button.grab_focus()


func _refresh_continue() -> void:
	var saved := SaveSystem.has_save()
	var conflict := saved and GameManager.has_checkpoint_conflict()
	continue_button.disabled = not saved or conflict
	continue_button.tooltip_text = "Tiếp tục tại điểm lưu gần nhất." if saved else "Chưa có tiến trình đã lưu."
	save_details.text = _checkpoint_short_name() if saved else "Chưa có dữ liệu lưu"
	if conflict:
		save_details.text = "Hãy chọn Chơi mới"
	status.text = "Chọn Chơi mới để bắt đầu."
	if conflict:
		status.text = "Điểm lưu không tương thích."
	elif saved:
		status.text = "Sẵn sàng tiếp tục."
		var modified := FileAccess.get_modified_time(ProjectSettings.globalize_path(SaveSystem.save_path))
		if modified > 0:
			var date := Time.get_datetime_dict_from_unix_time(modified)
			status.text = "Đã lưu %02d/%02d/%04d" % [date.day, date.month, date.year]
	# Long checkpoint names get a second line above the date, inside the ink rules.
	var wide := _font.get_string_size(save_details.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 226
	save_details.add_theme_font_size_override("font_size", 14 if wide else 18)
	save_details.position = Vector2(28, 305)
	save_details.size = Vector2(226, 28)
	status.position = Vector2(28, 334)
	status.size = Vector2(226, 18)


func _checkpoint_short_name() -> String:
	if GameManager.checkpoint_id in ["b1_start", "f1_start"]: return "B1 · Lối vào tầng hầm"
	if GameManager.checkpoint_id in ["b2_start", "f2_start"]: return "B2 · Tầng hầm sâu"
	if GameManager.checkpoint_id in ["b3_start", "f3_start"]: return "B3 · Phòng kẻ canh giữ"
	return preload("res://scripts/checkpoint_registry.gd").display_name(GameManager.checkpoint_stage, GameManager.checkpoint_id)

func _continue_game() -> void:
	if _starting or continue_button.disabled: return
	_begin_transition(GameManager.continue_game)

func _ask_new_game() -> void:
	if _starting: return
	_return_focus = get_viewport().gui_get_focus_owner()
	if SaveSystem.has_save():
		if ENDINGS.plus_available(GameManager.flags):
			var mode := await STORY_CHOICE.new().ask(self, "Chọn hành trình", "Cả hai chế độ đều bắt đầu lại ở cấp 1 và giữ các kết thúc đã mở. New Game+ mở thêm ký ức.",
				{"plus":"New Game+   ·   Mang theo ký ức", "normal":"Chơi mới từ đầu", "cancel":"Quay lại"}, "cancel")
			if mode == "cancel":
				new_button.grab_focus()
				return
			_set_confirmation_copy("Bắt đầu hành trình mới?", "Lượt chơi hiện tại sẽ bị xóa vĩnh viễn. Chỉ các kết thúc đã mở được giữ lại.", "New Game+" if mode == "plus" else "Chơi mới")
			_show_confirmation(mode)
			return
		if not ENDINGS.history(GameManager.flags).is_empty():
			_set_confirmation_copy("Bắt đầu hành trình mới?", "Lượt chơi hiện tại sẽ bị xóa vĩnh viễn. Chỉ các kết thúc đã mở được giữ lại.", "Chơi mới")
			_show_confirmation("new_game")
			return
		_set_confirmation_copy("Bắt đầu hành trình mới?", "Tiến trình hiện tại của The Unknown sẽ bị xóa vĩnh viễn và không thể khôi phục.", "Chơi mới")
		_show_confirmation("new_game")
	else:
		_begin_transition(_new_game)

func _close_confirmation() -> void:
	FEEDBACK.reset_modal_animation(confirmation_shade, confirmation_panel)
	confirmation_panel.hide()
	confirmation_shade.hide()
	_title_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()
	else:
		new_button.grab_focus()

func _confirm_new_game() -> void:
	var action := str(confirmation_panel.get_meta("action", "new_game"))
	_close_confirmation()
	match action:
		"quit": get_tree().quit()
		"new_game", "normal": _begin_transition(_new_game)
		"plus": _begin_transition(_new_game.bind(true))

func _set_confirmation_copy(title: String, message: String, action_text: String) -> void:
	_confirmation_title.text = title
	_confirmation_message.text = message
	confirmation_back.set_meta("base_text", "Quay lại")
	confirmation_back.text = "Quay lại"
	confirmation_start.set_meta("base_text", action_text)
	confirmation_start.text = action_text


func _show_confirmation(action: String) -> void:
	confirmation_panel.set_meta("action", action)
	confirmation_start.visible = action != "web_exit"
	_title_panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	confirmation_shade.show()
	confirmation_panel.show()
	confirmation_back.grab_focus()
	_fit_confirmation()
	_animate_confirmation_deferred.call_deferred()


func _animate_confirmation_deferred() -> void:
	if is_instance_valid(confirmation_panel) and confirmation_panel.visible:
		_fit_confirmation()
		FEEDBACK.animate_modal_in(confirmation_shade, confirmation_panel, 0.2)


func _ask_quit() -> void:
	if _starting: return
	_return_focus = get_viewport().gui_get_focus_owner()
	if OS.has_feature("web"):
		_set_confirmation_copy("Thoát trò chơi", "Nếu đang ở chế độ toàn màn hình, hãy thoát chế độ đó trước. Sau đó, đóng thẻ trình duyệt để rời trò chơi.", "")
		_show_confirmation("web_exit")
		return
	_set_confirmation_copy("Thoát trò chơi?", "Bạn có thể quay lại hành trình bất cứ lúc nào.", "Thoát")
	_show_confirmation("quit")


func _begin_transition(action: Callable) -> void:
	if _starting: return
	_starting = true
	_transition.show()
	_transition.color.a = 0.0
	var tween := create_tween()
	tween.tween_property(_transition, "color:a", 1.0, 0.42)
	await tween.finished
	action.call()
	if not GameManager.is_changing():
		_starting = false
		_transition.hide()
		_transition.color.a = 0.0

func _animate_panel_in() -> void:
	if not is_instance_valid(_title_panel): return
	_title_panel.pivot_offset = _title_panel.size * 0.5
	_title_panel.scale = Vector2(0.98, 0.98)
	_title_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_title_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title_panel, "modulate:a", 1.0, 0.24)

func _new_game(plus := false) -> void:
	var seen := ENDINGS.history(GameManager.flags) if SaveSystem.has_save() else []
	GameManager.new_game()
	if GameManager.is_changing() and not seen.is_empty():
		GameManager.flags[ENDINGS.HISTORY] = seen
		GameManager.flags[ENDINGS.PLUS] = plus and ENDINGS.plus_available(GameManager.flags)
		GameManager.save_game()

func _settings() -> void:
	if not _starting:
		PauseMenu.open_title_settings()
		# The settings overlay takes keyboard focus while the title is paused.
		while PauseMenu.is_open:
			await get_tree().process_frame
		if not _starting:
			settings_button.grab_focus()

func _start_failed() -> void:
	_starting = false
	_refresh_continue()

class ArcaneMotes extends Control:
	var _clock := 0.0
	var _offset := Vector2.ZERO
	var _particles: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 42025
		for i in 26:
			_particles.append({
				"x": rng.randf(),
				"y": rng.randf(),
				"speed": rng.randf_range(0.018, 0.052),
				"drift": rng.randf_range(6.0, 18.0),
				"phase": rng.randf_range(0.0, TAU),
				"radius": rng.randf_range(0.8, 1.9),
				"warm": i % 3 != 0,
			})

	func advance(delta: float, parallax: Vector2) -> void:
		_clock += delta
		_offset = parallax * Vector2(-14.0, -9.0)
		queue_redraw()

	func _draw() -> void:
		for i in 24:
			draw_rect(Rect2(0, size.y - 72 + i * 3, size.x, 3), Color(0.04, 0.025, 0.095, i * 0.041))
		for mote: Dictionary in _particles:
			var y_norm := fposmod(float(mote.y) - _clock * float(mote.speed), 1.0)
			var x := float(mote.x) * size.x + sin(_clock * 0.9 + float(mote.phase)) * float(mote.drift) + _offset.x
			var y := y_norm * size.y + _offset.y
			var edge_fade := sin(y_norm * PI)
			var twinkle := 0.55 + 0.45 * sin(_clock * 2.4 + float(mote.phase))
			var base: Color = Color("f9df9d") if bool(mote.warm) else Color("b490ff")
			var r := float(mote.radius)
			var tint := Color(base, edge_fade * twinkle * 0.92)
			var point := Vector2(x, y).round()
			if r > 1.6:
				BOOK.spark(self, point, tint)
			else:
				draw_rect(Rect2(point, Vector2(2, 2)), tint)
