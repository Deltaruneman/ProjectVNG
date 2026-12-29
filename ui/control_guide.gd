extends Control
## Compact, non-modal reference card. Only its two buttons consume pointer input.

static var _expanded := true
const GOLD := Color("e2bf70")
const KEY_COLOR := Color("ffda93")
const CARD_WIDTH := 204.0
var _card: PanelContainer
var _reopen: Button
var _close: Button
var _values: Array[Label] = []
var _refresh_left := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("control_guide")
	_build()
	get_viewport().size_changed.connect(_refresh)
	_refresh()

func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.11, 0.16, 0.89)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func _label(text_value: String, color: Color, font_size: int = 7) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	label.add_theme_font_size_override("font_size", font_size + 1)
	return label

func _button(caption: String, hint: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = hint
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(15, 15)
	button.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", GOLD)
	button.add_theme_stylebox_override("normal", _style())
	var hover := _style()
	hover.bg_color = Color("832526")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	return button

func _build() -> void:
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", _style())
	add_child(_card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	_card.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	var title := _label("HƯỚNG DẪN", GOLD, 10)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_close = _button("×", "Thu gọn hướng dẫn")
	_close.pressed.connect(func(): _expanded = false; _refresh())
	header.add_child(_close)
	for caption: String in ["Di chuyển", "Ngắm mục tiêu", "Đánh liên tục", "Chiêu / Lướt / Đỡ", "Tuyệt kỹ / Tương tác", "Túi / Sách / Dừng"]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		column.add_child(row)
		var label := _label(caption, Color("fff0c4"))
		row.add_child(label)
		var value := _label("", KEY_COLOR)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_values.append(value)
	_reopen = _button("?", "Mở hướng dẫn điều khiển")
	_reopen.custom_minimum_size = Vector2(21, 19)
	_reopen.pressed.connect(func(): _expanded = true; _refresh())
	add_child(_reopen)

func _mobile_controls() -> Control:
	var controls := get_tree().get_first_node_in_group("mobile_controls") as Control
	return controls if controls != null and controls.is_visible_in_tree() else null

func _binding(action: String, primary_only: bool = false) -> String:
	if not InputMap.has_action(action):
		return "—"
	var keys: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode else event.keycode
			var key := OS.get_keycode_string(code)
			if not key.is_empty() and not keys.has(key):
				keys.append(key)
		elif event is InputEventMouseButton:
			var caption := "Chuột trái" if event.button_index == MOUSE_BUTTON_LEFT else "Chuột phải"
			if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				keys.append(caption)
	if primary_only and not keys.is_empty():
		return keys[0]
	return " / ".join(keys) if not keys.is_empty() else "—"

func _mobile_label(controls: Control, action: String, fallback: String) -> String:
	var labels: Dictionary = controls.get("_button_labels")
	var label := labels.get(action) as Label
	return label.text if is_instance_valid(label) else fallback

func _refresh() -> void:
	if _card == null:
		return
	var mobile := _mobile_controls()
	var content: Array[String]
	if mobile != null:
		content = ["Joystick trái", "Tự nhắm / kéo ĐÁNH", "Giữ " + _mobile_label(mobile, "attack", "ĐÁNH"),
			" / ".join([_mobile_label(mobile, "skill", "PHÉP"), _mobile_label(mobile, "dash", "LƯỚT"), _mobile_label(mobile, "defend", "THỦ")]),
			" / ".join([_mobile_label(mobile, "ultimate", "ULT"), _mobile_label(mobile, "interact", "DÙNG")]), "Góc phải trên"]
	else:
		content = [" / ".join([_binding("up", true), _binding("left", true), _binding("down", true), _binding("right", true)]), "Bàn phím: tự nhắm quái gần", "Giữ J / chuột trái để chém liên tục",
			" / ".join([_binding("skill", true), _binding("dash"), _binding("defend", true)]),
			" / ".join([_binding("ultimate", true), _binding("interact", true)]),
			" / ".join([_binding("inventory", true), _binding("skill_tree", true), _binding("pause_menu", true)])]
	for i in _values.size():
		_values[i].text = content[i]
	_card.visible = _expanded
	_reopen.visible = not _expanded
	# Container minimum sizes update after text/layout changes.
	_layout.call_deferred()

func _layout() -> void:
	var vp := get_viewport_rect().size
	var ui_scale := minf(vp.x / 480.0, vp.y / 270.0)
	var origin := Vector2(6, 55) * ui_scale
	var bottom := vp.y - 12 * ui_scale
	var right := vp.x - 6 * ui_scale
	var minimum := _card.get_combined_minimum_size()
	_card.size = Vector2(maxf(CARD_WIDTH, minimum.x), minimum.y)
	var mobile := _mobile_controls()
	if mobile != null:
		var joystick := mobile.get("_joystick_zone") as Control
		if joystick != null:
			bottom = minf(bottom, joystick.get_global_rect().position.y - 4 * ui_scale)
		var centers: Dictionary = mobile.get("_button_centers")
		var sizes: Dictionary = mobile.get("_button_sizes")
		for action: String in centers:
			var center: Vector2 = centers[action]
			var radius: float = sizes[action] * 0.5
			if center.y + radius > origin.y and center.y - radius < origin.y + minimum.y * ui_scale:
				right = minf(right, center.x - radius - 4 * ui_scale)
	var fit := maxf(0.01, minf(ui_scale, minf((right - origin.x) / _card.size.x, (bottom - origin.y) / _card.size.y)))
	_card.position = origin
	_card.scale = Vector2.ONE * fit
	_reopen.position = origin
	_reopen.scale = Vector2.ONE * ui_scale

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	visible = player != null and player.health > 0 and not player.is_talking and not player._is_gameplay_menu_open()
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = 0.5
		_refresh()
