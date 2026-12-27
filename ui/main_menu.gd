extends Control

const ART := preload("res://ui/arcana_theme.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
const FORM_SECONDS := 3.6
const SYMBOLS := preload("res://ui/bitmap_symbols.gd")
const TITLE_PANEL_SIZE := Vector2(360, 410)
const TITLE_PADDING := 24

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
var _title_panel: PanelContainer
var _title_shadow: Panel
var _elapsed := 0.0
var _element_icons: Array[TextureRect] = []
var _element_positions: Array[Vector2] = []
var _element_phases: Array[float] = []
var _pointer_parallax := Vector2.ZERO
var _parallax_smooth := Vector2.ZERO
var _showcase_base_pos := Vector2.ZERO
var _title_panel_base_pos := Vector2.ZERO
var _motes: Control
var _transition: ColorRect
var _showcase: Control
var _controls_hint: Label
var _version: Label
var _language_vi: Button
var _language_en: Button
var _return_focus: Control
var _logo_title: Label



const ELEMENT_PATHS := [
	"res://assets/ui/main_menu/orbit_fire.png",
	"res://assets/ui/main_menu/orbit_ice.png",
	"res://assets/ui/main_menu/orbit_lightning.png",
	"res://assets/ui/main_menu/orbit_wind.png",
]
const ELEMENT_BASES := [Vector2(120, 320), Vector2(350, 320), Vector2(165, 420), Vector2(305, 420)]
const ELEMENT_PHASES := [0.0, PI * 0.5, PI, PI * 1.5]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = InventoryMenu._panel.theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ART.add_background(self)
	_ensure_menu_navigation()
	_content_root = Control.new()
	_content_root.size = Vector2(960, 540)
	add_child(_content_root)
	_motes = ArcaneMotes.new()
	_motes.name = "ArcaneMotes"
	_motes.size = _content_root.size
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_motes)
	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.size = _content_root.size
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_shader := Shader.new()
	vignette_shader.code = "shader_type canvas_item; void fragment() { float r = length((UV - vec2(0.5)) * vec2(1.0, 0.72)); float shade = smoothstep(0.32, 0.82, r); COLOR = vec4(0.025, 0.02, 0.06, shade * 0.48); }"
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = vignette_shader
	vignette.material = vignette_material
	add_child(vignette)
	move_child(vignette, 0)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_language_vi = _button("VI", func(): _select_language("VI"))
	_language_en = _button("EN", func(): _select_language("EN"))
	_language_vi.position = Vector2(18, 10)
	_language_en.position = Vector2(66, 10)
	for language in [_language_vi, _language_en]:
		language.toggle_mode = true
		language.size = Vector2(44, 32)
		language.custom_minimum_size = Vector2(44, 32)
		language.add_theme_font_size_override("font_size", 12)
		_content_root.add_child(language)
	_select_language("VI")
	_language_en.disabled = true
	_language_en.focus_mode = Control.FOCUS_NONE
	_language_en.text = "EN · Chưa có"
	_language_en.size.x = 104

	_showcase = Control.new()
	_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_root.add_child(_showcase)
	var eyebrow := _label("T O W E R   O F", 28, InventoryMenu.GOLD)
	eyebrow.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	eyebrow.position = Vector2(0, 58)
	eyebrow.size.x = 470
	_showcase.add_child(eyebrow)
	_logo_title = _label("ARCANA", 66, Color("fff0c9"))
	_logo_title.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	_logo_title.position = Vector2(0, 92)
	_logo_title.size.x = 470
	var logo_shader := Shader.new()
	logo_shader.code = "shader_type canvas_item; void fragment() { vec4 c = texture(TEXTURE, UV); float band = 1.0 - smoothstep(0.0, 0.09, abs(UV.x - fract(TIME * 0.14) * 1.25)); c.rgb += vec3(0.95, 0.58, 0.20) * band * c.a * 0.42; COLOR = c; }"
	var logo_material := ShaderMaterial.new()
	logo_material.shader = logo_shader
	_logo_title.material = logo_material
	_showcase.add_child(_logo_title)
	var subtitle := _label("D A Y   &   N I G H T", 16, Color("bfabd9"))
	subtitle.position = Vector2(0, 178)
	subtitle.size.x = 470
	_showcase.add_child(subtitle)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(125, 222)
	_portrait.size = Vector2(240, 240)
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
	var character_name := _label(VISUALS.DISPLAY_NAME, 22, Color("fff0c9"))
	character_name.position = Vector2(70, 448)
	character_name.size = Vector2(350, 30)
	_showcase.add_child(character_name)
	_form_caption = _label("", 13, InventoryMenu.GOLD)
	_form_caption.position = Vector2(70, 480)
	_form_caption.size = Vector2(350, 24)
	_showcase.add_child(_form_caption)
	_update_showcase()

	for i in ELEMENT_PATHS.size():
		var icon := TextureRect.new()
		icon.texture = load(str(ELEMENT_PATHS[i]))
		icon.size = Vector2(52, 52)
		icon.pivot_offset = icon.size * 0.5
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = ELEMENT_BASES[i]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_showcase.add_child(icon)
		_element_icons.append(icon)
		_element_positions.append(ELEMENT_BASES[i])
		_element_phases.append(float(ELEMENT_PHASES[i]))

	var panel := PanelContainer.new()
	panel.name = "TitlePanel"
	_title_panel = panel
	panel.position = Vector2(555, 64)
	panel.size = TITLE_PANEL_SIZE
	var panel_shadow := Panel.new()
	_title_shadow = panel_shadow
	panel_shadow.name = "TitlePanelShadow"
	panel_shadow.position = panel.position
	panel_shadow.size = panel.size
	panel_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow_skin := StyleBoxFlat.new()
	shadow_skin.bg_color = Color(0.01, 0.02, 0.04, 0.0)
	shadow_skin.shadow_color = Color(0.01, 0.02, 0.04, 0.7)
	shadow_skin.shadow_size = 10
	shadow_skin.shadow_offset = Vector2(0, 6)
	shadow_skin.set_corner_radius_all(0)
	panel_shadow.add_theme_stylebox_override("panel", shadow_skin)
	_content_root.add_child(panel_shadow)
	panel.add_theme_stylebox_override("panel", ART.skin("panel-body", TITLE_PADDING))
	_content_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ART.heading(_label("HÀNH TRÌNH CỦA THE UNKNOWN", 18, InventoryMenu.GOLD)))
	continue_button = _button("Tiếp tục", _continue_game)
	continue_button.name = "Continue"
	continue_button.custom_minimum_size.y = 48
	ART.style_button(continue_button)
	FEEDBACK.attach_button(continue_button, {"spark": true, "hover_scale": 1.035})
	box.add_child(continue_button)
	new_button = _button("Chơi mới", _ask_new_game)
	new_button.name = "NewGame"
	new_button.custom_minimum_size.y = 44
	FEEDBACK.attach_button(new_button, {"spark": true, "hover_scale": 1.035})
	box.add_child(new_button)
	settings_button = _button("Cài đặt", _settings)
	settings_button.name = "Settings"
	settings_button.custom_minimum_size.y = 44
	box.add_child(settings_button)
	var divider := DashedDivider.new()
	divider.custom_minimum_size.y = 10
	box.add_child(divider)
	var quit := _button("Thoát", _ask_quit)
	quit.name = "Quit"
	quit.custom_minimum_size.y = 38
	FEEDBACK.attach_button(quit, {"click_sound": "cancel"})
	box.add_child(quit)

	var footer_space := Control.new()
	footer_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	footer_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer_space)
	save_details = _label("", 11, Color("c5c6d1"))
	save_details.name = "SaveDetails"
	status = _label("", 11, Color("e3d8c2"))
	status.name = "MenuStatus"
	# Measure wrapped save text at the available width even before the first VBox sort.
	for label: Label in [save_details, status]:
		label.size.x = TITLE_PANEL_SIZE.x - 2 * TITLE_PADDING
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	panel.minimum_size_changed.connect(_fit_title_panel)
	var version := _label("v0.1.0", 11, Color("9d9ab0"))
	version.position = Vector2(20, 508)
	version.size = Vector2(90, 20)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_version = version
	_content_root.add_child(version)
	var controls_hint := _label("LÊN / XUỐNG / WASD / D-pad  ·  Enter chọn  ·  Esc quay lại", 11, Color("c5c6d1"))
	controls_hint.position = Vector2(180, 514)
	controls_hint.size = Vector2(620, 18)
	_controls_hint = controls_hint
	_content_root.add_child(controls_hint)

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
	confirmation_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", ART.CONFIRMATION_PADDING))
	confirmation_panel.hide()
	add_child(confirmation_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", ART.CONFIRMATION_SPACING)
	confirmation_panel.add_child(body)
	_confirmation_title = _label("", ART.CONFIRMATION_FONT_SIZE, ART.GOLD)
	_confirmation_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var heading := ART.heading(_confirmation_title)
	_confirmation_title.add_theme_font_override("font", theme.default_font)
	_confirmation_title.remove_theme_color_override("font_shadow_color")
	heading.remove_child(_confirmation_title)
	var heading_row := SYMBOLS.heading(_confirmation_title, "warning")
	var balance := Control.new()
	balance.custom_minimum_size.x = heading_row.get_child(0).custom_minimum_size.x
	balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading_row.add_child(balance)
	heading.add_child(heading_row)
	body.add_child(heading)
	_confirmation_message = _label("", ART.CONFIRMATION_FONT_SIZE, ART.LIGHT)
	_confirmation_message.remove_theme_color_override("font_shadow_color")
	_confirmation_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_confirmation_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_confirmation_message)
	confirmation_panel.minimum_size_changed.connect(_fit_confirmation.call_deferred)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	confirmation_back = _button("Quay lại", _close_confirmation)
	confirmation_back.custom_minimum_size = Vector2(0, 44)
	confirmation_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirmation_start = _button("Chơi mới", _confirm_new_game)
	confirmation_start.name = "ConfirmAction"
	confirmation_start.custom_minimum_size = Vector2(0, 44)
	confirmation_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ART.style_button(confirmation_back)
	ART.style_button(confirmation_start)
	FEEDBACK.attach_button(confirmation_back, {"click_sound": "cancel"})
	FEEDBACK.attach_button(confirmation_start, {"spark": true})
	_center_confirmation_caption(confirmation_back)
	_center_confirmation_caption(confirmation_start)
	actions.add_child(confirmation_back)
	actions.add_child(confirmation_start)

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	_layout_for_viewport(viewport_size)
	# PanelContainer/ScrollContainer relayout can change the modal's minimum size
	# after it is shown. Reapply the viewport clamp after those container passes.
	if is_instance_valid(confirmation_panel) and confirmation_panel.visible:
		call_deferred("_layout_for_viewport", viewport_size)

func _layout_for_viewport(viewport: Vector2) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.position = Vector2.ZERO
	var portrait := viewport.y > viewport.x * 1.2
	var design := Vector2(480, 960) if portrait else Vector2(960, 540)
	var factor := minf(viewport.x / (design.x + 40), viewport.y / (design.y + 40))
	_content_root.scale = Vector2.ONE * factor
	_content_root.position = (viewport - design * factor) * 0.5
	_showcase.scale = Vector2.ONE * (0.9 if portrait else 1.0)
	_showcase_base_pos = Vector2(22, 0) if portrait else Vector2.ZERO
	_showcase.position = _showcase_base_pos
	_fit_title_panel()
	_title_panel_base_pos = Vector2(60, 466) if portrait else Vector2(555, 64)
	_title_panel.position = _title_panel_base_pos
	_title_shadow.position = _title_panel_base_pos
	if is_instance_valid(_motes):
		_motes.size = design
	_version.position = Vector2(18, 921) if portrait else Vector2(20, 508)
	_controls_hint.visible = not portrait and not preload("res://ui/mobile_controls.gd").is_mobile_device()
	_fit_confirmation()
	queue_redraw()


func _fit_title_panel() -> void:
	# PanelContainer grows for its children but will not shrink when text reflows.
	_title_panel.size = TITLE_PANEL_SIZE.max(_title_panel.get_combined_minimum_size())
	_title_panel.pivot_offset = _title_panel.size * 0.5
	_title_shadow.size = _title_panel.size
	_title_shadow.pivot_offset = _title_panel.pivot_offset

func _fit_confirmation() -> void:
	ART.fit_confirmation(confirmation_panel, get_viewport().get_visible_rect().size)


func _process(delta: float) -> void:
	_elapsed += delta
	_parallax_smooth = _parallax_smooth.lerp(_pointer_parallax.clamp(-Vector2.ONE, Vector2.ONE), minf(1.0, delta * 5.0))
	if is_instance_valid(_showcase):
		_showcase.position = _showcase_base_pos + _parallax_smooth * Vector2(-7.0, -4.5)
	if is_instance_valid(_title_panel):
		_title_panel.position = _title_panel_base_pos + _parallax_smooth * Vector2(4.0, 2.5)
		_title_shadow.position = _title_panel.position
		_title_shadow.scale = _title_panel.scale
	if is_instance_valid(_motes):
		_motes.call("advance", delta, _parallax_smooth)
	if confirmation_panel.visible:
		_update_confirmation_caption(confirmation_back)
		_update_confirmation_caption(confirmation_start)
	if is_instance_valid(_logo_title):
		_logo_title.modulate = Color(1.0, 0.96 + sin(_elapsed * 0.8) * 0.035, 0.88 + sin(_elapsed * 0.8) * 0.06)
	var atlas := _portrait.texture as AtlasTexture
	_update_showcase()
	atlas.region = VISUALS.idle_region(_elapsed)
	_portrait.position.y = 222.0 + sin(_elapsed * 1.6) * 3.0
	for i in _element_icons.size():
		var phase := float(ELEMENT_PHASES[i])
		var angle := phase + _elapsed * 0.36
		var center := _portrait.position + _portrait.size * 0.5
		var orbit := Vector2(cos(angle) * 122.0, sin(angle) * 82.0)
		_element_icons[i].position = center + orbit - _element_icons[i].size * 0.5
		_element_icons[i].rotation = sin(angle) * 0.12
		var selected := _showcase_index > 0 and i == (_showcase_index - 1) / 2
		_element_icons[i].modulate = Color.WHITE if selected else Color(0.65, 0.65, 0.75, 0.65)
		_element_icons[i].scale = Vector2.ONE * (1.18 if selected else 0.85)
	queue_redraw()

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
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.025, 0.02, 0.06, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	ART.style_button(button)
	ART.infer_icon(button,value)
	button.set_meta("base_text", value)
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	return button


func _center_confirmation_caption(button: Button) -> void:
	var row := HBoxContainer.new()
	row.name = "ConfirmationCaption"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var icon := SYMBOLS.view("exit", Vector2(24, 24))
	icon.texture = button.icon
	row.add_child(icon)
	var caption := Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.icon = null
	for color_name in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, Color.TRANSPARENT)
	button.add_theme_constant_override("outline_size", 0)


func _update_confirmation_caption(button: Button) -> void:
	var caption := button.get_node("ConfirmationCaption").get_child(1) as Label
	var color := ART.GOLD
	match button.get_draw_mode():
		BaseButton.DRAW_HOVER: color = Color.WHITE
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED: color = ART.LIGHT
		_:
			if button.has_focus(): color = ART.LIGHT
	caption.add_theme_color_override("font_color", color)

func _play_ui_tone(frequency: float, _duration: float) -> void:
	FEEDBACK.play(self, "confirm" if frequency >= 750.0 else "hover")

func _refresh_continue() -> void:
	continue_button.disabled = not SaveSystem.has_save() or GameManager.has_checkpoint_conflict()
	status.text = "Chọn Chơi mới để bắt đầu." if not SaveSystem.has_save() else "Sẵn sàng tiếp tục từ điểm lưu."
	continue_button.tooltip_text = "Chưa có tiến trình đã lưu." if not SaveSystem.has_save() else "Tiếp tục tại điểm lưu gần nhất."
	save_details.text = _save_summary() if SaveSystem.has_save() else "Chưa có dữ liệu lưu"
	if SaveSystem.has_save() and GameManager.has_checkpoint_conflict():
		status.text = "Điểm lưu không tương thích. Hãy chọn Chơi mới."

func _save_summary() -> String:
	var floor_name := "Điểm lưu · " + _checkpoint_short_name()
	var absolute_path := ProjectSettings.globalize_path(SaveSystem.save_path)
	var modified := FileAccess.get_modified_time(absolute_path)
	if modified > 0:
		var date := Time.get_datetime_dict_from_unix_time(modified)
		return "%s\nĐã lưu %02d/%02d/%04d" % [floor_name, date.day, date.month, date.year]
	return floor_name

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
		_set_confirmation_copy("Bắt đầu hành trình mới?", "Tiến trình hiện tại của The Unknown sẽ bị xóa vĩnh viễn và không thể khôi phục.", "Chơi mới")
		_show_confirmation("new_game")
	else:
		_begin_transition(_new_game)

func _close_confirmation() -> void:
	FEEDBACK.reset_modal_animation(confirmation_shade, confirmation_panel)
	confirmation_panel.hide()
	confirmation_shade.hide()
	if is_instance_valid(_return_focus):
		_return_focus.grab_focus()
	else:
		new_button.grab_focus()

func _confirm_new_game() -> void:
	var action := str(confirmation_panel.get_meta("action", "new_game"))
	_close_confirmation()
	match action:
		"quit": get_tree().quit()
		"new_game": _begin_transition(_new_game)

func _set_confirmation_copy(title: String, message: String, action_text: String) -> void:
	_confirmation_title.text = title
	_confirmation_message.text = message
	confirmation_back.set_meta("base_text", "Quay lại")
	confirmation_back.text = "Quay lại"
	confirmation_start.set_meta("base_text", action_text)
	confirmation_start.text = action_text
	for button: Button in [confirmation_back, confirmation_start]:
		var caption := button.get_node("ConfirmationCaption").get_child(1) as Label
		caption.text = button.text


func _show_confirmation(action: String) -> void:
	confirmation_panel.set_meta("action", action)
	confirmation_start.visible = action != "web_exit"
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

func _select_language(language: String) -> void:
	if not is_instance_valid(_language_vi): return
	_language_vi.set_pressed_no_signal(language == "VI")
	_language_en.set_pressed_no_signal(language == "EN")
	_language_vi.tooltip_text = "Tiếng Việt đang được chọn" if language == "VI" else "Chọn Tiếng Việt"
	_language_en.tooltip_text = "English · bản dịch chưa có" if language == "EN" else "Chọn English · bản dịch chưa có"
	for pair in [[_language_vi, language == "VI"], [_language_en, language == "EN"]]:
		ART.style_tab(pair[0] as Button, bool(pair[1]), 4)

func _animate_panel_in() -> void:
	if not is_instance_valid(_title_panel): return
	_title_panel.pivot_offset = _title_panel.size * 0.5
	_title_panel.scale = Vector2(0.96, 0.96)
	_title_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_title_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title_panel, "modulate:a", 1.0, 0.24)

func _new_game() -> void:
	GameManager.new_game()

func _settings() -> void:
	if not _starting:
		PauseMenu.open_title_settings()

func _start_failed() -> void:
	_starting = false
	_refresh_continue()

class DashedDivider extends Control:
	func _draw() -> void:
		var y := size.y * 0.5
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, y), Vector2(minf(x + 5.0, size.x), y), Color("a86b5b"), 1.0)
			x += 9.0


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
				"radius": rng.randf_range(1.2, 2.8),
				"warm": i % 3 != 0,
			})

	func advance(delta: float, parallax: Vector2) -> void:
		_clock += delta
		_offset = parallax * Vector2(-14.0, -9.0)
		queue_redraw()

	func _draw() -> void:
		for mote: Dictionary in _particles:
			var y_norm := fposmod(float(mote.y) - _clock * float(mote.speed), 1.0)
			var x := float(mote.x) * size.x + sin(_clock * 0.9 + float(mote.phase)) * float(mote.drift) + _offset.x
			var y := y_norm * size.y + _offset.y
			var edge_fade := sin(y_norm * PI)
			var twinkle := 0.55 + 0.45 * sin(_clock * 2.4 + float(mote.phase))
			var base: Color = Color("f9df9d") if bool(mote.warm) else Color("b490ff")
			var r := float(mote.radius)
			draw_circle(Vector2(x, y), r * 2.1, Color(base.r, base.g, base.b, 0.14 * edge_fade * twinkle))
			draw_circle(Vector2(x, y), r, Color(base.r, base.g, base.b, 0.62 * edge_fade * twinkle))
