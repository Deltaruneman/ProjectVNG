extends Control
## World callouts, single-line toasts and the health feedback anchored to the real bar.
const ARROW := preload("res://assets/ui/hud_symbols/back-v1.png")
const CRACK := preload("res://assets/ui/arcana/icon-crack.png")

var _arrow := TextureRect.new()
var _callout := PanelContainer.new()
var _caption := Label.new()
var _icon := TextureRect.new()
var _notice := PanelContainer.new()
var _notice_text := Label.new()
var _damage_style: StyleBoxFlat
var _loot_style: StyleBoxFlat
var _health_outline := Panel.new()
var _health_bar: Control
var _gain_label := Label.new()
var _pulse_left := 0.0
var _gain_left := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arrow.texture = ARROW
	_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.size = Vector2(28, 23)
	_arrow.pivot_offset = _arrow.size * 0.5
	add_child(_arrow)
	_make_panel(_callout)
	_callout.add_theme_stylebox_override("panel", _style(Color("321d28"), Color("ffcf78")))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	_callout.add_child(row)
	_icon.custom_minimum_size = Vector2(13, 13)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon)
	_make_label(_caption, row, 10)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_make_panel(_notice)
	_make_label(_notice_text, _notice, 11)
	_damage_style = _style(Color("372027"), Color("cf8e74"))
	_loot_style = _style(Color("183c38"), Color("75c6b2"))

	var outline := StyleBoxFlat.new()
	outline.bg_color = Color.TRANSPARENT
	outline.border_color = Color("ff785d")
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(4)
	_health_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_outline.add_theme_stylebox_override("panel", outline)
	add_child(_health_outline)
	_make_label(_gain_label, self, 11)
	_gain_label.clip_text = false
	_gain_label.add_theme_color_override("font_color", Color("91efce"))
	_gain_label.add_theme_color_override("font_outline_color", Color("142322"))
	_gain_label.add_theme_constant_override("outline_size", 3)
	_arrow.hide()
	_health_outline.hide()
	_gain_label.hide()

func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style

func _make_panel(panel: PanelContainer) -> void:
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.hide()

func _make_label(label: Label, parent: Control, font_size: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)

func mark(camera: Camera3D, target: Vector3, message: String, icon: Texture2D, color: Color, blocked: Array[Rect2]) -> void:
	var active := not message.is_empty() and camera != null and not camera.is_position_behind(target)
	_arrow.visible = active
	_callout.visible = active
	if not active:
		return
	var projected := get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(target)
	var edge := projected.clamp(Vector2(19, 37), size - Vector2(19, 40))
	edge.y -= 13.0
	for reserved in blocked:
		var area := reserved.grow(17.0)
		if area.has_point(edge):
			edge.x = maxf(19.0, area.position.x)
	_arrow.position = edge - _arrow.size * 0.5
	_arrow.rotation = Vector2.LEFT.angle_to(projected - edge)
	_arrow.modulate = color
	_caption.text = message
	var caption_size := 8 if icon == CRACK else 10
	if _caption.get_theme_font_size("font_size") != caption_size:
		_caption.add_theme_font_size_override("font_size", caption_size)
	_icon.texture = icon
	_callout.size = Vector2(113, 20)
	_callout.position = _clear_position(edge - Vector2(_callout.size.x * 0.5, _callout.size.y + 9.0), _callout.size, blocked)

func _clear_position(preferred: Vector2, dimensions: Vector2, blocked: Array[Rect2]) -> Vector2:
	var margin := Vector2(5, 5)
	var result := preferred.clamp(margin, (size - dimensions - margin).max(margin))
	for reserved in blocked:
		if reserved.grow(3).intersects(Rect2(result, dimensions)):
			var left := reserved.position.x - dimensions.x - 4.0
			if left >= margin.x:
				result.x = left
			else:
				result.y = minf(reserved.end.y + 4.0, size.y - dimensions.y - margin.y)
	return result

func notice(message: String, loot: bool) -> void:
	_notice.visible = not message.is_empty()
	if _notice.visible:
		_notice.add_theme_stylebox_override("panel", _loot_style if loot else _damage_style)
		_notice_text.text = message
		_notice.size = Vector2(148 if loot else 121, 21)
		_notice.position = Vector2(8, 59)

func pulse(bar: Control) -> void:
	_health_bar = bar
	_pulse_left = 1.2

func show_gain(bar: Control, amount: float) -> void:
	_health_bar = bar
	_gain_label.text = "+%s HP" % str(snappedf(amount, 0.01))
	_gain_left = 0.9

func gain_active() -> bool:
	return _gain_left > 0.0

func _process(delta: float) -> void:
	_pulse_left = maxf(0.0, _pulse_left - delta)
	_gain_left = maxf(0.0, _gain_left - delta)
	var bar_visible := is_instance_valid(_health_bar) and _health_bar.is_visible_in_tree()
	_health_outline.visible = _pulse_left > 0.0 and bar_visible
	_gain_label.visible = _gain_left > 0.0 and bar_visible
	if not _health_outline.visible and not _gain_label.visible:
		return
	var bounds := get_global_transform_with_canvas().affine_inverse() * (_health_bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _health_bar.size))
	if _health_outline.visible:
		_health_outline.position = bounds.position - Vector2(3, 3)
		_health_outline.size = bounds.size + Vector2(6, 6)
		_health_outline.modulate.a = minf(1.0, _pulse_left * 2.0)
	if _gain_label.visible:
		_gain_label.position = Vector2(bounds.end.x + 6, maxf(2.0, bounds.position.y + _gain_left * 7.0 - 8.0))
		_gain_label.modulate.a = minf(1.0, _gain_left * 3.0)
