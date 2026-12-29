extends CanvasLayer

const ART := preload("res://ui/pixel_theme.gd")

var _was_paused := false
var _closing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	_was_paused = get_tree().paused
	get_tree().paused = true
	_build_overlay()


func _build_overlay() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.035, 0.065, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.theme = ART.menu_theme()
	ART.add_background(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 210)
	var fit := func() -> void:
		panel.custom_minimum_size.x = minf(360.0, get_viewport().get_visible_rect().size.x - 20.0)
	get_viewport().size_changed.connect(fit)
	fit.call()
	panel.add_theme_stylebox_override("panel", ART.skin("panel", 18))
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	var heading := Label.new()
	heading.text = "COMING SOON"
	heading.add_theme_font_override("font", ART.font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", ART.RED)
	content.add_child(heading)

	var description := Label.new()
	description.text = "Nội dung này sẽ sớm được tiếp tục.\nNhấn Esc hoặc chọn Đóng."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 18)
	description.add_theme_color_override("font_color", ART.INK)
	content.add_child(description)

	var close_button := Button.new()
	close_button.text = "Đóng"
	close_button.custom_minimum_size = Vector2(170, 48)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.add_theme_font_size_override("font_size", 20)
	close_button.pressed.connect(_close)
	content.add_child(close_button)
	close_button.grab_focus()


func _input(event: InputEvent) -> void:
	if not _closing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = _was_paused
	queue_free()
