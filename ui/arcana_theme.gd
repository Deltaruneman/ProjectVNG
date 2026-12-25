extends RefCounted
## Approved bitmap UI art. Cached resources are shared; callers never mutate them.
const ROOT := "res://assets/ui/arcana/"
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const GOLD := Color("f4dfac")
const LIGHT := Color("f4ecff")
const DARK := Color("30203e")
const CONFIRMATION_WIDTH := 600.0
const CONFIRMATION_PADDING := 24.0
const CONFIRMATION_SPACING := 22
const CONFIRMATION_FONT_SIZE := 20
static var _styles: Dictionary = {}
static var _textures: Dictionary = {}
static func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(ROOT + name + ".png")
	return _textures[name] as Texture2D
static func skin(name: String, inset: float = 10.0) -> StyleBoxTexture:
	var key := name + ":" + str(inset)
	if _styles.has(key): return _styles[key]
	var style := StyleBoxTexture.new()
	style.texture = texture(name)
	var edge := 12.0 if name.begins_with("button") else 14.0
	style.texture_margin_left = edge
	style.texture_margin_right = edge
	style.texture_margin_top = 70.0 if name == "panel" else edge
	style.texture_margin_bottom = edge
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.content_margin_left = inset
	style.content_margin_right = inset
	style.content_margin_top = inset
	style.content_margin_bottom = inset
	_styles[key] = style
	return style
static func legacy_skin(asset: String, inset: float) -> StyleBoxTexture:
	if asset == "panel_stone": return skin("panel", inset)
	if asset == "panel_parchment": return skin("panel-body", inset)
	if asset.begins_with("slot_"):
		return skin("button-hover" if asset.contains("selected") or asset.contains("hover") else "panel-body", inset)
	if asset.begins_with("button_a_wood_"):
		return skin("button-" + asset.trim_prefix("button_a_wood_"), inset)
	if asset.begins_with("tab_wood_"):
		return skin("tab-" + asset.trim_prefix("tab_wood_"), inset)
	return null
static func style_button(button: Button, inset: float = 8.0) -> void:
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var image: String = "pressed" if state == "hover_pressed" else state
		button.add_theme_stylebox_override(state, skin("button-"+image,inset))
	var focus := skin("button-hover",inset).duplicate() as StyleBoxTexture
	focus.draw_center = false
	button.add_theme_stylebox_override("focus",focus)
	button.add_theme_color_override("font_color",GOLD)
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_focus_color",LIGHT)
	button.add_theme_color_override("font_pressed_color",LIGHT)
	button.add_theme_color_override("font_hover_pressed_color",LIGHT)
	button.add_theme_color_override("font_disabled_color",Color("a49aa9"))
	button.add_theme_color_override("font_outline_color",Color("190e23"))
	button.add_theme_constant_override("outline_size",1)
	button.add_theme_constant_override("h_separation",8)
	FEEDBACK.attach_button(button)
static func style_tab(button: Button, active: bool, inset: float = 8.0) -> void:
	for state in ["normal","pressed","hover_pressed","disabled"]:
		button.add_theme_stylebox_override(state,skin("tab-active" if active else "tab-inactive",inset))
	button.add_theme_stylebox_override("hover",skin("tab-active" if active else "tab-hover",inset))
	var focus := skin("tab-hover",inset).duplicate() as StyleBoxTexture
	focus.draw_center = false
	button.add_theme_stylebox_override("focus",focus)
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color","font_disabled_color"]:
		button.add_theme_color_override(state,DARK if active else LIGHT)
	button.add_theme_constant_override("outline_size",0)
	FEEDBACK.attach_button(button, {"click_sound": "tab", "hover_scale": 1.02})

static func close_button(action: Callable, description: String) -> Button:
	var button := Button.new()
	button.name = "CloseButton"
	button.tooltip_text = description
	button.custom_minimum_size = Vector2(52, 44)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	style_button(button, 10)
	FEEDBACK.attach_button(button, {"click_sound": "cancel", "hover_scale": 1.06})
	button.pressed.connect(action)
	var glyph := TextureRect.new()
	glyph.texture = preload("res://assets/ui/inventory_tabs_v1/close_red.png")
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 11.0
	glyph.offset_right = -11.0
	glyph.offset_top = 8.0
	glyph.offset_bottom = -8.0
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(glyph)
	return button

static func icon(name: String) -> Texture2D:
	return texture("icon-"+name)
static func button_icon(button: Button, name: String) -> void:
	button.icon = icon(name)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",20)
static func infer_icon(button: Button, label: String) -> void:
	for entry in [["Cài đặt","settings"],["Thoát","exit"],["Rời đi","exit"],["Đóng","exit"],["Quay lại","exit"],["Tiếp tục","map"],["Chơi mới","combat"],["Túi","inventory"],["Chế","craft"]]:
		if label.contains(entry[0]):
			button_icon(button,entry[1])
			return
static func add_background(parent: Control, opacity: float = 1.0) -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "ArcanaMenuBackdrop"
	backdrop.color = Color.WHITE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.modulate.a = opacity
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://ui/balatro_background.gdshader")
	backdrop.material = paint
	parent.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func heading(label: Label, minimum_height: float = 40.0) -> PanelContainer:
	# Sample only the authored title frame. It is now a real layout row rather
	# than a decorative region baked into an unrelated panel's background.
	var style := StyleBoxTexture.new()
	style.texture = texture("panel")
	style.region_rect = Rect2(30,8,420,46)
	style.texture_margin_left = 12
	style.texture_margin_right = 12
	style.texture_margin_top = 8
	style.texture_margin_bottom = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	var frame := PanelContainer.new()
	frame.name = "HeadingFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size.y = minimum_height
	frame.add_theme_stylebox_override("panel",style)
	label.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(label)
	return frame
## Both confirmations use the same design width and PC scale as the pause dialog.
static func fit_confirmation(panel: PanelContainer, viewport: Vector2) -> void:
	var target_height := panel.get_combined_minimum_size().y
	if not is_equal_approx(panel.size.x, CONFIRMATION_WIDTH) or not is_equal_approx(panel.size.y, target_height):
		panel.size = Vector2(CONFIRMATION_WIDTH, 0)
	var fit := minf(viewport.x * 0.94 / 960.0, viewport.y * 0.94 / 650.0)
	fit = minf(fit, viewport.y * 0.94 / maxf(panel.size.y, 1.0))
	panel.scale = Vector2.ONE * fit
	panel.position = (viewport - panel.size * fit) * 0.5
	FEEDBACK.sync_panel_target_scale(panel)
