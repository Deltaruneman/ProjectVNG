extends Control
## Generated decoration preserves the supplied sketch. Sockets remain real buttons.
signal power_selected(id: String)
signal power_hovered(id: String)

const POWERS := preload("res://scripts/divine_powers.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const SIGIL_SIZE := Vector2(404.0, 412.0)
const SOCKETS := [Vector2(90.0, 261.0), Vector2(304.0, 261.0), Vector2(197.0, 328.0)]

var selected := ""
var equipped := ""
var owned: Array[String] = []
var _art: Texture2D
var _hovered_id := ""
var _pulse_clock := 0.0


func _ready() -> void:
	_art = load("res://assets/ui/divine_powers/divine_sigil.png")
	custom_minimum_size = SIGIL_SIZE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in SOCKETS.size():
		if i >= owned.size():
			continue
		var id: String = owned[i]
		var button := TextureButton.new()
		button.name = "Power_" + id
		button.texture_normal = POWERS.DATA[id].icon
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = SOCKETS[i] - Vector2.ONE * 26.0
		button.size = Vector2.ONE * 52.0
		button.pivot_offset = Vector2.ONE * 26.0
		# Use in-page badge instead of Godot's unscaled native tooltip.
		button.tooltip_text = ""
		button.mouse_entered.connect(_on_socket_hover.bind(id, button, true))
		button.mouse_exited.connect(_on_socket_hover.bind(id, button, false))
		button.focus_entered.connect(_on_socket_hover.bind(id, button, true))
		button.focus_exited.connect(_on_socket_hover.bind(id, button, false))
		button.pressed.connect(func() -> void:
			FEEDBACK.play(self, "confirm", 1.05, -7.0)
			power_selected.emit(id))
		add_child(button)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_clock += delta
	queue_redraw()


func _on_socket_hover(id: String, button: TextureButton, entered: bool) -> void:
	if entered:
		_hovered_id = id
		FEEDBACK.play(self, "hover", 1.08, -9.5)
		power_hovered.emit(id)
	elif _hovered_id == id:
		_hovered_id = ""
		power_hovered.emit("")
	if is_instance_valid(button) and button.is_inside_tree():
		var tween := button.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(button, "scale", Vector2.ONE * (1.1 if entered else 1.0), 0.11).set_trans(Tween.TRANS_BACK if entered else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _draw() -> void:
	if _art:
		draw_texture_rect(_art, Rect2(Vector2.ZERO, SIGIL_SIZE), false)
	var pulse := 0.5 + 0.5 * sin(_pulse_clock * 3.4)
	for i in owned.size():
		if i >= SOCKETS.size():
			break
		var id: String = owned[i]
		var center: Vector2 = SOCKETS[i]
		if id == equipped:
			draw_circle(center, 31.0 + pulse * 2.5, Color(0.38, 0.85, 0.96, 0.14 + 0.10 * pulse))
			draw_arc(center, 30.0, 0.0, TAU, 48, Color("3ea7c8"), 2.0, true)
		if id == selected:
			draw_arc(center, 34.5 + pulse * 1.2, 0.0, TAU, 48, Color("c48a34"), 2.4, true)
			for k in 4:
				var dir := Vector2.from_angle(float(k) * PI * 0.5)
				draw_line(center + dir * 32.0, center + dir * 38.0, Color("8d581b"), 2.0, true)
		elif id == _hovered_id:
			draw_arc(center, 33.5, 0.0, TAU, 48, Color(0.84, 0.66, 0.34, 0.72), 1.8, true)
