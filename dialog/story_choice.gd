extends CanvasLayer
## A film can be skipped. A decision must be made explicitly.
signal decided(value: String)
const THEME := preload("res://ui/pixel_theme.gd")
const BOLD := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-SemiBold.ttf")
const BODY := preload("res://ui/ui_fonts.gd").BODY
var _closed := false
var _owns_pause := false
var _actor: Player
var _cancel := ""


func ask(host: Node, title: String, prompt: String, choices: Dictionary, cancel := "") -> String:
	name = "StoryChoice"
	layer = 112
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cancel = cancel
	if host is Stage and not host.player.is_talking:
		_actor = host.player
		_actor.start_talk()
	_owns_pause = not host.get_tree().paused
	host.get_tree().paused = true
	host.add_child(self)
	var shade := ColorRect.new()
	shade.color = Color("0d0819de")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", THEME.skin("panel", 14))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 388
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	_label(box, title, 16, BOLD)
	_label(box, prompt, 12, BODY)
	var buttons: Array[Button] = []
	for key: String in choices:
		var button := Button.new()
		button.name = key
		button.text = choices[key]
		THEME.style_button(button, 5)
		button.add_theme_font_override("font", BOLD)
		button.add_theme_font_size_override("font_size", 12)
		button.custom_minimum_size.y = 32
		button.pressed.connect(_select.bind(key))
		box.add_child(button)
		buttons.append(button)
	for i in buttons.size():
		var button := buttons[i]
		button.focus_neighbor_top = button.get_path_to(buttons[i - 1])
		button.focus_neighbor_bottom = button.get_path_to(buttons[(i + 1) % buttons.size()])
		button.focus_previous = button.focus_neighbor_top
		button.focus_next = button.focus_neighbor_bottom
	buttons[0].grab_focus()
	return await decided


func _label(box: Control, text: String, points: int, font: Font) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", THEME.INK)
	box.add_child(label)


func _input(event: InputEvent) -> void:
	if _closed:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not _cancel.is_empty():
			_select(_cancel)
	elif event is InputEventScreenTouch and event.index == 0 and event.pressed and not event.canceled:
		for button: Button in find_children("*", "Button", true, false):
			if button.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				_select(button.name)
				break


func _select(value: String) -> void:
	if _closed:
		return
	_closed = true
	_complete.call_deferred(value)


func _complete(value: String) -> void:
	if not is_inside_tree():
		return
	hide()
	_release()
	# A confirmation can open synchronously from the decision callback.
	name = "ClosedChoice"
	decided.emit(value)
	queue_free()


func _release() -> void:
	if is_instance_valid(_actor):
		_actor.finish_talk()
		_actor = null
	if _owns_pause:
		get_tree().paused = false
		_owns_pause = false


func _exit_tree() -> void:
	_release()
