extends PanelContainer
## Main route disclosure. The anchor is the displayed outer health frame.

const FONT := preload("res://assets/fonts/Noto/NotoSans.ttf")
const GOLD := Color("ffe8c0")
const BORDER := Color("9e885f")
const HEALTH_GAP := 72.0 # HUD design units below the outer HP frame.
const HEADER_HEIGHT := 27.0

var _header: Button
var _body: VBoxContainer
var _count: Label
var _message: Label
var _message_frame: Control
var _frame_width := 194.0
var _chevron: Line2D
var _expanded := false


func _ready() -> void:
	name = "MainObjective"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("211b2df8")
	panel.border_color = BORDER
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(1.0)
	add_theme_stylebox_override("panel", panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	add_child(column)

	_header = Button.new()
	_header.name = "ObjectiveHeader"
	_header.custom_minimum_size.y = HEADER_HEIGHT
	_header.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_header.toggle_mode = true
	_header.tooltip_text = "Mục tiêu"
	for state in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ffffff0c") if state in ["hover", "hover_pressed", "focus"] else Color.TRANSPARENT
		style.set_corner_radius_all(3)
		_header.add_theme_stylebox_override(state, style)
	column.add_child(_header)
	var title := _label("Mục tiêu", 13, GOLD, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_left = 24.0
	title.offset_right = -9.0
	_chevron = Line2D.new()
	_chevron.position = Vector2(11, HEADER_HEIGHT * 0.5)
	_chevron.width = 1.6
	_chevron.default_color = GOLD
	_chevron.antialiased = true
	_header.add_child(_chevron)
	_header.toggled.connect(_set_expanded)

	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 0)
	column.add_child(_body)
	var divider := ColorRect.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color("9e885f75")
	divider.custom_minimum_size.y = 1
	_body.add_child(divider)
	var inset := MarginContainer.new()
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + edge, 9 if edge in ["left", "right"] else 5)
	_body.add_child(inset)
	var detail := VBoxContainer.new()
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_theme_constant_override("separation", 3)
	inset.add_child(detail)
	var progress := HBoxContainer.new()
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(progress)
	var route := _label("Tuyến chính", 11, GOLD)
	route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route.clip_text = true
	progress.add_child(route)
	_count = _label("", 11, GOLD, true)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress.add_child(_count)
	_message = _label("", 11, Color("e1d9eb"))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A wrapping Label reports a height for its current laid-out width.
	# Keep that provisional minimum from resizing the parent before layout.
	_message_frame = Control.new()
	_message_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_message_frame)
	_message_frame.add_child(_message)
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_set_expanded(false)
	hide()


func _label(caption: String, font_size: int, color: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bold:
		var strong := FontVariation.new()
		strong.base_font = FONT
		strong.variation_embolden = 0.55
		label.add_theme_font_override("font", strong)
	else:
		label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _set_expanded(expanded: bool) -> void:
	_expanded = expanded
	_body.visible = expanded
	_chevron.points = PackedVector2Array([Vector2(-4, -2), Vector2(0, 2), Vector2(4, -2)]) if expanded \
		else PackedVector2Array([Vector2(-2, -4), Vector2(2, 0), Vector2(-2, 4)])
	_fit_height()


func present(completed: int, total: int, message: String) -> void:
	var progress := "%d/%d phòng" % [completed, total]
	if _count.text == progress and _message.text == message:
		return
	_count.text = progress
	_message.text = message
	_fit_height()


func anchor_to(health_frame: Rect2, hud_scale: float, effects_bottom := 0.0) -> void:
	var bounds := get_canvas_transform().affine_inverse() * health_frame
	scale = Vector2.ONE * hud_scale
	position = bounds.position + Vector2(0, bounds.size.y + HEALTH_GAP * hud_scale)
	# Leave the bottom-left thumb zone clear with the larger mobile HUD.
	var view := get_viewport_rect().size
	if view.x > view.y:
		position.y = minf(position.y, view.y * 0.235)
	if effects_bottom > 0.0:
		var bottom := get_canvas_transform().affine_inverse() * Vector2(0.0, effects_bottom)
		position.y = maxf(position.y, bottom.y + 6.0 * hud_scale)
	var width := bounds.size.x / hud_scale
	if not is_equal_approx(_frame_width, width):
		_frame_width = width
		_fit_height()


func _fit_height() -> void:
	if _expanded:
		# Panel insets (1 + 9 px on either side) are the same ones used by
		# the MarginContainer above.
		var font := _message.get_theme_font("font")
		var font_size := _message.get_theme_font_size("font_size")
		var text_width := maxf(1.0, _frame_width - 20.0)
		var wrapped := font.get_multiline_string_size(_message.text, HORIZONTAL_ALIGNMENT_LEFT,
				text_width, font_size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		_message_frame.custom_minimum_size.y = ceilf(wrapped.y) + maxi(0, ceili(wrapped.y / font.get_height(font_size)) - 1) * _message.get_theme_constant("line_spacing")
	# Compute from the content minimum after the message frame has its width-derived height.
	set_size(Vector2(_frame_width, 0.0))
	_fit_after_sort.call_deferred()


func _fit_after_sort() -> void:
	set_size(Vector2(_frame_width, get_combined_minimum_size().y))
