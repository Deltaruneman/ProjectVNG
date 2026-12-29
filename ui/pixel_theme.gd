extends RefCounted
## Local UI resources. The skill book and project font defaults stay independent.
const BOOK := preload("res://ui/main_menu_art.gd")
const ICONS := preload("res://ui/arcana_theme.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const GOLD := BOOK.GOLD
const LIGHT := Color("fff0c4")
const INK := BOOK.INK
const RED := BOOK.RED
const MUTED := Color("76402b")
const GREEN := Color("31562c")
const NIGHT := Color("321d28")
const CONFIRMATION_WIDTH := ICONS.CONFIRMATION_WIDTH
const CONFIRMATION_PADDING := ICONS.CONFIRMATION_PADDING
const CONFIRMATION_SPACING := ICONS.CONFIRMATION_SPACING
const CONFIRMATION_FONT_SIZE := ICONS.CONFIRMATION_FONT_SIZE
static var _font: FontFile
static var _styles := {}
static var _textures := {}
static var _menu: Theme
static var _hud: Theme


static func font() -> FontFile:
	if _font == null:
		_font = BOOK.PIXEL.duplicate()
		# Keep grayscale coverage for small HUD labels and Vietnamese accents.
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.hinting = TextServer.HINTING_NONE
		_font.allow_system_fallback = false
		_font.fallbacks = [preload("res://ui/ui_fonts.gd").BODY]
	return _font


static func hud_theme() -> Theme:
	if _hud == null:
		_hud = Theme.new()
		_hud.default_font = font()
	return _hud


static func menu_theme() -> Theme:
	if _menu != null:
		return _menu
	_menu = Theme.new()
	_menu.default_font = font()
	_menu.default_font_size = 20
	_menu.set_color("font_color", "Label", INK)
	for type in ["Button", "OptionButton", "CheckButton"]:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			_menu.set_stylebox(state, type, _button_box(state, 8))
			var color_key: String = "font_color" if state == "normal" else "font_" + state + "_color"
			_menu.set_color(color_key, type, _button_color(state))
	_menu.set_stylebox("panel", "PopupMenu", skin("dark", 8))
	_menu.set_stylebox("hover", "PopupMenu", skin("button-hover", 4))
	_menu.set_color("font_color", "PopupMenu", LIGHT)
	# Scrollbars are narrower than two frame corners. Use simple pixel rails.
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color("c88c50")
	rail.set_content_margin_all(4)
	_menu.set_stylebox("scroll", "VScrollBar", rail)
	var thumb := rail.duplicate() as StyleBoxFlat
	thumb.bg_color = RED
	thumb.border_color = INK
	thumb.set_border_width_all(1)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_menu.set_stylebox(state, "VScrollBar", thumb)
	_menu.set_stylebox("slider", "HSlider", rail)
	for state in ["grabber_area", "grabber_area_highlight"]:
		_menu.set_stylebox(state, "HSlider", thumb)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_menu.set_icon(state, "HSlider", _knob(state == "grabber_highlight"))
	for state in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		_menu.set_icon(state, "CheckButton", _knob(state.begins_with("checked"), true))
	return _menu


static func _knob(active: bool, toggle := false) -> Texture2D:
	var image := Image.create_empty(32 if toggle else 16, 16, false, Image.FORMAT_RGBA8)
	if toggle:
		image.fill_rect(Rect2i(0, 2, 32, 12), NIGHT)
		image.fill_rect(Rect2i(1, 3, 30, 10), BOOK.BRASS if active else MUTED)
	var cx := 8 + (16 if active and toggle else 0)
	for y in 16:
		for x in 16:
			var d := absi(x - 8) + absi(y - 8)
			if d < 8:
				var color := LIGHT if active else GOLD
				image.set_pixel(cx + x - 8, y, INK if d > 5 else color)
	return ImageTexture.create_from_image(image)


# One tiled texture per surface. The stepped edge and ornaments never stretch.
static func _texture(kind: String) -> Texture2D:
	if _textures.has(kind):
		return _textures[kind]
	var paper := kind == "panel"
	var face := NIGHT
	var line := Color("b16f40")
	match kind:
		"panel": face = BOOK.PAPER
		"heading": face = RED
		"button-normal": face = Color("663039")
		"button-hover", "slot_hover":
			face = Color("884038")
			line = LIGHT
		"button-pressed", "slot_selected":
			face = RED
			line = GOLD
		"button-disabled":
			face = Color("493437")
			line = Color("876754")
		"slot": face = Color("42232c")
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var rings := [Color("391e29"), BOOK.BRASS, line, INK, face]
	if paper:
		rings = [INK, BOOK.BRASS, Color("cf8548"), Color("ffeca9"), face, face, BOOK.BRASS, face, face, line, face]
	for y in 64:
		for x in 64:
			var dx := mini(x, 63 - x)
			var dy := mini(y, 63 - y)
			var edge := mini(mini(dx, dy), dx + dy - (6 if paper else 4))
			if edge < 0:
				continue
			var color: Color = rings[mini(edge, rings.size() - 1)]
			if edge == 2 and y < 4 and kind != "button-disabled":
				color = GOLD
			if paper and edge >= rings.size() and (x * 17 + y * 31 + x * y) % 43 == 0:
				color = face.lerp(BOOK.BRASS, 0.12)
			var center := 14 if paper else 5
			var distance := Vector2i(absi(dx - center), absi(dy - center))
			if paper and (distance.x + distance.y <= 2 or (distance.x * distance.y == 0 and distance.x + distance.y <= 4)):
				color = BOOK.BRASS
			elif not paper and distance.x + distance.y <= 1:
				color = line
			image.set_pixel(x, y, color)
	_textures[kind] = ImageTexture.create_from_image(image)
	return _textures[kind]


static func skin(kind: String, inset: float = 10.0) -> StyleBoxTexture:
	var key := kind + str(inset)
	if _styles.has(key):
		return _styles[key]
	var box := StyleBoxTexture.new()
	box.texture = _texture(kind)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, 19 if kind == "panel" else 7)
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.set_content_margin_all(inset)
	_styles[key] = box
	return box


static func _button_box(state: String, inset: float) -> StyleBoxTexture:
	if state == "focus":
		var ring := skin("button-hover", inset).duplicate() as StyleBoxTexture
		ring.draw_center = false
		return ring
	return skin("button-" + ("pressed" if state == "hover_pressed" else state), inset)


static func _button_color(state: String) -> Color:
	match state:
		"normal": return GOLD
		"disabled": return Color("d0ac8a")
		_: return LIGHT


static func style_button(button: Button, inset: float = 8.0) -> void:
	button.add_theme_font_override("font", font())
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, _button_box(state, inset))
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override(key, _button_color(state))
	button.add_theme_constant_override("h_separation", 8)
	FEEDBACK.attach_button(button)


static func style_tab(button: Button, active: bool, inset: float = 8.0) -> void:
	for state in ["normal", "pressed", "hover_pressed", "hover", "disabled"]:
		var surface := "button-hover" if state == "hover" else "slot"
		button.add_theme_stylebox_override(state, skin("button-pressed" if active else surface, inset))
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override(key, GOLD if active else LIGHT)
	FEEDBACK.attach_button(button, {"click_sound": "tab", "hover_scale": 1.02})


static func page_action(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, empty)
	button.add_theme_font_size_override("font_size", 25)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_focus_color", GOLD)
	button.focus_entered.connect(button.add_theme_color_override.bind("font_hover_color", GOLD))
	button.focus_exited.connect(button.add_theme_color_override.bind("font_hover_color", INK))
	button.add_child(BOOK.Cursor.new())
	button.mouse_entered.connect(button.grab_focus)


static func add_seal(title: Label) -> void:
	var seal := BOOK.Seal.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(seal)
	seal.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	seal.position.x -= 21
	seal.scale = Vector2.ONE * 0.64
	seal.visibility_changed.connect(func(): seal.set_process(seal.is_visible_in_tree()))
	seal.set_process(seal.is_visible_in_tree())


static func heading(label: Label, minimum_height: float = 40.0) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = "HeadingFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size.y = minimum_height
	frame.add_theme_stylebox_override("panel", skin("heading", 5))
	label.add_theme_font_override("font", font())
	label.add_theme_color_override("font_color", GOLD)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(label)
	return frame


static func add_background(parent: Control, opacity: float = 1.0) -> void:
	var sky := Backdrop.new()
	sky.name = "ArcanaMenuBackdrop"
	sky.texture = preload("res://assets/ui/main_menu/day-night-tower.png")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.modulate = Color(0.49, 0.39, 0.42, opacity)
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.offset_left = -8
	sky.offset_right = 8
	sky.offset_top = -8
	sky.offset_bottom = 8


class Backdrop extends TextureRect:
	func _process(delta: float) -> void:
		if is_visible_in_tree():
			var area := get_viewport_rect()
			var pointer := (get_global_mouse_position() - area.get_center()) / area.size
			position = position.lerp(-Vector2.ONE * 8 - pointer.limit_length(0.7) * 9, 1 - exp(-delta * 5))


static func close_button(action: Callable, description: String) -> Button:
	var button := ICONS.close_button(action, description)
	style_button(button, 10)
	return button


static func icon(name: String) -> Texture2D:
	return ICONS.icon(name)


static func infer_icon(button: Button, label: String) -> void:
	ICONS.infer_icon(button, label)


static func fit_confirmation(panel: PanelContainer, viewport: Vector2) -> void:
	ICONS.fit_confirmation(panel, viewport)
