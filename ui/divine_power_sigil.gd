extends Control
## The marks belong to the book. Only the usable powers get input controls.
signal power_selected(id: String)
signal power_hovered(id: String)

const POWERS := preload("res://scripts/divine_powers.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const FONT := preload("res://ui/ui_fonts.gd").TITLE
const CENTER := Vector2(202, 201)
const SOCKETS := {
	"cronos": Vector2(202, 57), "astral": Vector2(58, 201),
	"orbit": Vector2(346, 201), "void": Vector2(202, 345)
}
const TITLES := {"cronos": "Thời Gian", "astral": "Không Gian", "orbit": "Trọng Lực", "void": "Hư Không"}
const INK := Color("5b2e1b")
const FAINT := Color("6c391e80")
const RED := Color("8d291d")
const GOLD := Color("ffd579")

var selected := ""
var equipped := ""
var owned: Array[String] = []
var gravity := false
var fourth := false
var revealed := false
var show_print := false
var _hovered_id := ""
var _elapsed := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(404, 408)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id in owned:
		var button := TextureButton.new()
		button.name = "Power_" + id
		button.texture_normal = POWERS.DATA[id].icon
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = SOCKETS[id] - Vector2.ONE * 30
		button.size = Vector2.ONE * 60
		button.pivot_offset = button.size / 2
		button.mouse_entered.connect(_on_socket_hover.bind(id, button, true))
		button.mouse_exited.connect(_on_socket_hover.bind(id, button, false))
		button.focus_entered.connect(_on_socket_hover.bind(id, button, true))
		button.focus_exited.connect(_on_socket_hover.bind(id, button, false))
		button.pressed.connect(func() -> void:
			FEEDBACK.play(self, "confirm", 1.05, -7.0)
			power_selected.emit(id))
		add_child(button)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_elapsed += delta
	queue_redraw()
	if _elapsed >= 1.65:
		set_process(false)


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
	# A compass rose inscribed with the four stations. The centre stays unlabelled.
	for radius in [82, 116, 122, 144, 165, 170]:
		draw_arc(CENTER, radius, 0, TAU, 144, INK if radius == 165 else FAINT, 1.25, true)
	for i in 120:
		var dir := Vector2.from_angle(i * TAU / 120)
		var tick := 11 if i % 5 == 0 else 5
		draw_line(CENTER + dir * 164, CENTER + dir * (164 - tick), FAINT, 1.35, true)
	for i in 8:
		var axis := Vector2.from_angle(i * PI / 4)
		var cross_axis := axis.orthogonal()
		draw_line(CENTER + axis * 144, CENTER + cross_axis * 144, FAINT, 1.2, true)
		if i % 2 == 1:
			var point := CENTER + axis * 144
			draw_line(CENTER + axis * 49, point, FAINT, 1.3, true)
			draw_circle(point, 13, Color("e9c785"), true, -1, true)
			draw_circle(point, 13, INK, false, 1.5, true)
			_star(point, 10, RED)
			_star(CENTER + axis * 181, 6, INK)
			for j in [-1, 1]:
				draw_line(CENTER + axis * 49, CENTER + axis * 94 + cross_axis * 15 * j, FAINT, 1.25, true)
	for i in 4:
		draw_arc(CENTER, 49, i * PI / 2 + 0.08, (i + 1) * PI / 2 - 0.08, 32, INK, 1.4, true)
	draw_circle(CENTER, 44, FAINT, false, 1.0, true)
	for id: String in SOCKETS:
		var pos: Vector2 = SOCKETS[id]
		var marked := id in owned or (id == "void" and fourth)
		if marked:
			_trace(pos, 0.2 * SOCKETS.keys().find(id))
		_seal(id, pos, marked)
	if revealed:
		draw_circle(CENTER + Vector2(0, 5), 18, RED)
		for i in 4:
			var base := CENTER + Vector2(-12 + 8 * i, -3)
			draw_line(base, base + Vector2(2 * i - 3, -30 + 4 * absi(i - 1)), RED, 6, true)
		draw_line(CENTER + Vector2(-9, 11), CENTER + Vector2(-29, -8), RED, 7, true)
		draw_rect(Rect2(CENTER + Vector2(-86, 45), Vector2(172, 24)), Color("efd295"))
		draw_string(FONT, CENTER + Vector2(-86, 63), "Linh hồn con người", HORIZONTAL_ALIGNMENT_CENTER, 172, 16, RED)
	elif show_print:
		_ink_stain()


func _trace(pos: Vector2, delay: float) -> void:
	var dir := (pos - CENTER).normalized()
	var progress := smoothstep(delay, delay + 0.88, _elapsed)
	var start := CENTER + dir * 105
	var end := CENTER + dir * 48
	var tip := start.lerp(end, progress)
	draw_line(start, tip, RED, 2.25, true)
	draw_circle(tip, 3.4, RED, true, -1, true)
	_star(tip, 3.0, GOLD)


func _seal(id: String, pos: Vector2, marked: bool) -> void:
	var rim := RED if marked else INK
	draw_circle(pos, 38, Color("efce90"), true, -1, true)
	draw_circle(pos, 38, rim, false, 2, true)
	draw_circle(pos, 33, Color("482018") if id in owned else Color("cc9d6055"), true, -1, true)
	draw_circle(pos, 33, rim, false, 1.4, true)
	if id == selected or id == _hovered_id:
		for i in 4:
			var angle := i * PI / 2
			draw_arc(pos, 42, angle + 0.13, angle + PI / 2 - 0.13, 24, RED, 2.2, true)
			_star(pos + Vector2.from_angle(angle) * 41, 6, RED)
	if id == equipped:
		draw_circle(pos, 31, GOLD, false, 2, true)
	if id not in owned:
		_engraving(id, pos, RED if marked else FAINT)
	var caption := str(TITLES[id])
	var label_pos := pos + Vector2(0, 56)
	var width := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	if id != "void":
		draw_rect(Rect2(label_pos - Vector2(width / 2 + 4, 11), Vector2(width + 8, 21)), Color("efd295ed"))
	draw_string(FONT, label_pos + Vector2(-57, 6), caption, HORIZONTAL_ALIGNMENT_CENTER, 114, 18, rim)


func _engraving(id: String, pos: Vector2, ink: Color) -> void:
	match id:
		"orbit":
			draw_circle(pos, 8, ink, true, -1, true)
			for tilt in [-0.6, 0.6]:
				var orbit := PackedVector2Array()
				for i in 49:
					var offset := Vector2.from_angle(i * TAU / 48) * Vector2(25, 12)
					orbit.append(pos + offset.rotated(tilt))
				draw_polyline(orbit, ink, 1.6, true)
			draw_circle(pos + Vector2(20, -15), 3.5, ink)
		"void":
			draw_circle(pos, 16, ink, false, 2, true)
			draw_arc(pos + Vector2(6, -4), 15, 1.38, 3.74, 32, ink, 2.8, true)
			_star(pos + Vector2(10, -9), 7, ink)
		"astral":
			draw_circle(pos, 18, ink, false, 1.6, true)
			_star(pos, 14, ink)
		"cronos":
			for sign_y in [-1, 1]:
				draw_polyline(PackedVector2Array([pos, pos + Vector2(-14, sign_y * 18),
					pos + Vector2(14, sign_y * 18), pos]), ink, 2, true)


func _ink_stain() -> void:
	# Only fragments of the B1 print. The complete palm belongs to the later reveal.
	var opacity := smoothstep(0.86, 1.62, _elapsed)
	var ink := Color(0.44, 0.15, 0.09, 0.45 * opacity)
	for i in 4:
		draw_arc(CENTER + Vector2(4, 7), 15 + i * 2.4, 0.58, 2.73 - i * 0.2, 24, ink, 1.2, true)
		draw_arc(CENTER + Vector2(-16, 16), 9 + i * 2.1, -1.45, -0.2, 16, ink, 1.1, true)
	# Broken impressions of the fingertips and the thumb.
	for offset: Vector2 in [Vector2(-15,-25), Vector2(-3,-32), Vector2(10,-29), Vector2(21,-17), Vector2(-28,1)]:
		var tilt := Vector2.UP.angle_to(offset) * 0.6
		for j in 3:
			draw_arc(CENTER + offset, 1.6 + j * 1.2, tilt - PI, tilt + 0.3, 14, ink, 1.2, true)
		draw_line(CENTER + offset, CENTER + offset + Vector2.DOWN.rotated(tilt) * 9, ink, 4, true)


func _star(pos: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(pos + Vector2.from_angle(i * TAU / 8) * radius * (1.0 if i % 2 == 0 else 0.32))
	draw_colored_polygon(points, color)
