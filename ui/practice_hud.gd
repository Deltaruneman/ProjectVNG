extends CanvasLayer
## Scene-local practice objective; never consumes gameplay input or owns pause.
const ART := preload("res://ui/pixel_theme.gd")
const KEYCAP := preload("res://ui/tutorial_keycap.gd")
const ARROW := preload("res://assets/ui/hud_symbols/back-v1.png")
const CARD_WIDTH := 148.0
const HEADER_EDGE := 18.0
signal skip_requested
signal skip_trial_requested
signal continue_requested
var _skip: Button
var _root: Control
var _card: PanelContainer
var _task: Label
var _hint: Label
var _feedback: Label
var _cue: Control
var _target_arrow: TextureRect
var _hint_row: HBoxContainer
var _mobile := false
var _brief_visible := true
var _collapsed := false
var _lesson_visible := false
var _practice_active := true
var _skip_allowed := true
var _collapse: Button
var _reopen: Button
var _counter: Label
var _skip_trial: Button
var _trial_available := false
var minimap: Control
var _spotlight: ColorRect
var _action_arrow: TextureRect
var _continue: Button

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_spotlight = ColorRect.new()
	_spotlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spotlight.hide()
	var shade := Shader.new()
	shade.code = """
shader_type canvas_item;
uniform vec2 viewport_size;
uniform vec2 action_center;
uniform vec2 target_center;
uniform float radius;
uniform vec4 readable_rect;
void fragment() {
	vec2 pixel = SCREEN_UV * viewport_size;
	float action_edge = smoothstep(radius, radius + 6.0, distance(pixel, action_center));
	float target_edge = smoothstep(47.0, 54.0, distance(pixel, target_center));
	vec2 outside_receipt = max(readable_rect.xy - pixel, pixel - readable_rect.zw);
	float receipt_edge = smoothstep(0.0, 5.0, max(outside_receipt.x, outside_receipt.y));
	COLOR = vec4(0.025, 0.019, 0.04, action_edge * target_edge * receipt_edge * 0.8);
}
"""
	var shade_material := ShaderMaterial.new()
	shade_material.shader = shade
	_spotlight.material = shade_material
	_root.add_child(_spotlight)
	_target_arrow = TextureRect.new()
	_target_arrow.name = "TargetArrow"
	_target_arrow.texture = ARROW
	_target_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_target_arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_target_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_arrow.modulate = Color("ffd56b")
	_target_arrow.size = Vector2(38, 31)
	_target_arrow.pivot_offset = _target_arrow.size * 0.5
	_target_arrow.hide()
	_root.add_child(_target_arrow)
	_action_arrow = _target_arrow.duplicate()
	_action_arrow.name = "ActionArrow"
	_action_arrow.rotation = -PI / 2.0
	_root.add_child(_action_arrow)
	_card = PanelContainer.new()
	_card.name = "PracticeObjective"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", ART.skin("dark", 13))
	var theme := Theme.new()
	theme.default_font = ART.font()
	theme.default_font_size = 15
	_card.theme = theme
	_root.theme = theme
	_root.add_child(_card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	_card.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	header.add_theme_constant_override("separation", 0)
	var leading_space := Control.new()
	leading_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leading_space.custom_minimum_size.x = HEADER_EDGE
	header.add_child(leading_space)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 3)
	header.add_child(title_row)
	_task = _label(title_row, 10, Color.WHITE)
	_one_line(_task)
	_task.custom_minimum_size.x = 0
	_task.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_counter = _label(title_row, 9, ART.GOLD)
	_counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_counter.autowrap_mode = TextServer.AUTOWRAP_OFF
	_collapse = _icon_button(preload("res://assets/ui/inventory_tabs_v1/close_red.png"), "Thu gọn hướng dẫn", "CollapseTutorial")
	_collapse.custom_minimum_size = Vector2(HEADER_EDGE, HEADER_EDGE)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		_collapse.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var trailing_space := CenterContainer.new()
	trailing_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trailing_space.custom_minimum_size.x = HEADER_EDGE
	header.add_child(trailing_space)
	trailing_space.add_child(_collapse)
	_collapse.pressed.connect(_set_collapsed.bind(true))
	_reopen = _icon_button(preload("res://assets/ui/arcana/icon-book.png"), "Mở hướng dẫn", "ReopenTutorial")
	_root.add_child(_reopen)
	_reopen.pressed.connect(_set_collapsed.bind(false))
	_hint = _label(column, 10, ART.LIGHT)
	_hint_row = HBoxContainer.new()
	_hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_hint_row)
	_cue = KEYCAP.new()
	_cue.compact = true
	_cue.name = "ActionCue"
	_hint_row.add_child(_cue)
	_feedback = _label(column, 8, Color("91efce"))
	_one_line(_feedback)
	_skip_trial = _text_button("Bỏ qua bài thử", "SkipTrial")
	_skip_trial.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip_trial.pressed.connect(func() -> void: skip_trial_requested.emit())
	column.add_child(_skip_trial)
	_skip_trial.custom_minimum_size = _skip_trial.get_combined_minimum_size()
	_skip_trial.text = "Bỏ qua bài này"
	_skip = _text_button("Bỏ qua hướng dẫn", "SkipTutorial")
	_skip.pressed.connect(func() -> void: skip_requested.emit())
	_root.add_child(_skip)
	_skip.custom_minimum_size = Vector2(120, 28)
	_skip.add_theme_font_size_override("font_size", 9)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _icon_button(texture: Texture2D, description: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.icon = texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(22, 22)
	button.tooltip_text = description
	ART.style_button(button, 3)
	return button

func _text_button(caption: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 10)
	button.custom_minimum_size.y = 24
	ART.style_button(button, 5)
	return button

func _one_line(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func _set_collapsed(value: bool) -> void:
	_collapsed = value
	_refresh_visibility()
	_layout()

func _refresh_visibility() -> void:
	_card.visible = _lesson_visible and _brief_visible and not _collapsed
	_reopen.visible = _lesson_visible and _brief_visible and _collapsed and _practice_active
	_collapse.visible = _practice_active
	_skip_trial.visible = _trial_available
	_skip.visible = _practice_active and _skip_allowed

func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func present(practice_active: bool, title: String, hint: String, feedback: String, binding := "", pressed := false, mobile := false, lesson_visible := true, counter := "", trial_available := false, skip_allowed := true) -> void:
	_practice_active = practice_active
	_skip_allowed = skip_allowed
	_lesson_visible = lesson_visible
	_trial_available = trial_available
	_mobile = mobile
	if _task.text != title:
		_task.text = title
		_task.custom_minimum_size.x = ceilf(_task.get_theme_font("font").get_string_size(
			title, HORIZONTAL_ALIGNMENT_LEFT, -1, _task.get_theme_font_size("font_size")).x)
	_counter.text = counter
	_counter.visible = not counter.is_empty()
	_hint.text = hint
	_feedback.text = feedback
	_hint_row.visible = _brief_visible and not binding.is_empty()
	if _hint_row.visible:
		_cue.present(binding, pressed)
	_feedback.visible = _brief_visible and not feedback.is_empty()
	_refresh_visibility()
	_layout()

func set_dialogue_mode(active: bool, menu_skip := false) -> void:
	# Above Dialogic (105) and the inventory (115), below Pause (120).
	layer = 116 if menu_skip else (106 if active else 40)
	_brief_visible = not active and not menu_skip
	_refresh_visibility()

func mark_target(camera: Camera3D, target: Vector3, enabled: bool) -> void:
	_target_arrow.visible = enabled and camera != null and not camera.is_position_behind(target)
	if not _target_arrow.visible:
		return
	var screen_point := camera.unproject_position(target) / _root.scale
	var pad := Vector2(22.0, 22.0)
	var edge := screen_point.clamp(pad, _root.size - pad)
	var direction := screen_point - edge
	if direction.length_squared() < 1.0:
		direction = Vector2.DOWN
		edge.y = clampf(edge.y - 22.0, pad.y, _root.size.y - pad.y)
	for reserved in reserved_rects():
		var bounds := reserved.grow(18.0)
		if bounds.has_point(edge):
			edge.x = maxf(pad.x, bounds.position.x)
			direction = screen_point - edge
	_target_arrow.position = edge - _target_arrow.size * 0.5
	_target_arrow.rotation = Vector2.LEFT.angle_to(direction)


func highlight_action(rect: Rect2, target: Vector2, darken: bool, show_arrow := true, readable := Rect2()) -> void:
	var visible_rect := get_viewport().get_visible_rect()
	_action_arrow.visible = show_arrow and rect.has_area()
	_spotlight.visible = darken and rect.has_area()
	if not rect.has_area():
		return
	var center := rect.get_center()
	_action_arrow.position = Vector2(center.x, rect.position.y) / _root.scale - Vector2(_action_arrow.size.x / 2.0, 30.0)
	if _spotlight.visible:
		_spotlight.size = visible_rect.size / _root.scale
		var shade := _spotlight.material as ShaderMaterial
		shade.set_shader_parameter("viewport_size", visible_rect.size)
		shade.set_shader_parameter("action_center", center)
		shade.set_shader_parameter("target_center", target)
		shade.set_shader_parameter("radius", rect.size.length() / 2.0 + 3.0)
		var receipt := readable.grow(2.0) if readable.has_area() else Rect2(-1000, -1000, 0, 0)
		shade.set_shader_parameter("readable_rect", Vector4(receipt.position.x, receipt.position.y, receipt.end.x, receipt.end.y))


func show_continue(enabled: bool) -> void:
	if _continue == null and enabled:
		_continue = _text_button("Tiếp tục", "ContinueLesson")
		_hint_row.get_parent().add_child(_continue)
		_continue.pressed.connect(continue_requested.emit)
	if _continue != null:
		_continue.visible = enabled

func _layout() -> void:
	if _root == null: return
	var view := get_viewport().get_visible_rect().size
	var factor := clampf(minf(view.x / 480.0, view.y / 270.0), 0.45, 1.05)
	if _mobile:
		factor = minf(factor, 0.93 if view.y > view.x else 0.82)
	_root.scale = Vector2.ONE * factor
	_root.size = view / factor
	var margin := 9.0 if _mobile else 6.0
	var right := _root.size.x - margin
	var map_bounds := _map_bounds()
	if map_bounds.has_area():
		right = map_bounds.position.x - margin
	if _mobile:
		var hud := get_tree().get_first_node_in_group("hud")
		var gear := hud.get_node_or_null("SettingsGear") as Control if hud != null else null
		if gear != null and gear.is_visible_in_tree():
			var local := _root.get_global_transform_with_canvas().affine_inverse() * gear.get_global_transform_with_canvas()
			right = minf(right, local.origin.x - margin)
	_card.size = Vector2(CARD_WIDTH, 0)
	_card.position = Vector2(maxf(margin, right - _card.size.x), margin)
	_reopen.position = Vector2(right - _reopen.size.x, margin)
	var center_x := (_root.size.x - _skip.size.x) * 0.5
	_skip.position = Vector2(right - _skip.size.x, margin)
	if layer == 116:
		# Leave the inventory's shortcut legend and status line unobstructed.
		_skip.position = Vector2(center_x, _root.size.y - margin - _skip.size.y)
	elif _brief_visible:
		# Keep the target lane clear when the top row has room beside the vitals.
		var panel: Control = _reopen if _collapsed else _card
		if center_x >= _root.size.x * 0.35 and center_x + _skip.size.x + margin <= panel.position.x:
			_skip.position.x = center_x
		else:
			_skip.position.y = panel.get_rect().end.y + 3

func _map_bounds() -> Rect2:
	if not is_instance_valid(minimap) or not minimap.is_visible_in_tree():
		return Rect2()
	return _root.get_global_transform_with_canvas().affine_inverse() * (minimap.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, minimap.size))

func reserved_rects() -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	if _card.visible:
		bounds.append(_card.get_rect())
	elif _reopen.visible:
		bounds.append(_reopen.get_rect())
	if _skip.visible:
		bounds.append(_skip.get_rect())
	var map_bounds := _map_bounds()
	if map_bounds.has_area():
		bounds.append(map_bounds)
	return bounds
