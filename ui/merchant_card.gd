extends Button
## Native shop button: presentation only, transaction callbacks stay in FarmController.
const ART := preload("res://ui/arcana_theme.gd")
var _content: MarginContainer
var _height_floor := 212.0

func configure(item_name: String, artwork: Texture2D, category: String, stats: String, price: int, selling: bool, affordable: bool, count: int, cost_caption: String = "", action_caption: String = "", compact := false) -> void:
	# Preserve a native accessible button caption; the authored child labels render it.
	text = item_name
	clip_text = true
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	add_theme_constant_override("outline_size", 0)
	_height_floor = 150.0 if compact else 212.0
	custom_minimum_size = Vector2(0, _height_floor)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("162532") if state == "normal" else Color("243e49")
		frame.border_color = Color("69818b")
		if state in ["hover", "focus"]: frame.border_color = ART.GOLD
		if state == "pressed": frame.bg_color = Color("324b53")
		if state == "disabled":
			frame.bg_color = Color("1c202c")
			frame.border_color = Color("494351")
		frame.set_border_width_all(2)
		frame.shadow_color = Color(0.015, 0.02, 0.04, 0.8)
		frame.shadow_size = 3
		frame.shadow_offset = Vector2(0, 3)
		add_theme_stylebox_override(state, frame)
	var margin := MarginContainer.new()
	_content = margin
	margin.minimum_size_changed.connect(_fit_content.call_deferred)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 6 if compact else 10)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2 if compact else 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	line(column, category.to_upper(), 12, Color("8db8bc"))
	var image := TextureRect.new()
	image.name = "ItemArtwork"
	image.texture = artwork
	image.custom_minimum_size = Vector2(0, 30 if compact else 44)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(image)
	var caption := line(column, item_name, 16 if compact else 18, ART.LIGHT)
	caption.name = "ItemName"
	var effect := line(column, stats if not stats.is_empty() else "Xem mô tả vật phẩm", 12 if compact else 14, Color("a9b6c4"))
	effect.max_lines_visible = 2
	effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line(column, cost_caption if not cost_caption.is_empty() else (("+%d Vàng" if selling else "%d Vàng") % price), 16 if compact else 20, Color("f2d28b") if affordable else Color("f49186"))
	var action := "BÁN 1 · Có %d" % count if selling else ("MUA" if affordable else "THIẾU VÀNG")
	line(column, action_caption if not action_caption.is_empty() else action, 11 if compact else 12, Color("a4c5a8") if affordable else Color("d59692"))
	tooltip_text = "" # Details are already shown on the card and shop detail panel.

func line(parent: Node, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _fit_content() -> void:
	if is_instance_valid(_content):
		custom_minimum_size.y = maxf(_height_floor, _content.get_combined_minimum_size().y)
