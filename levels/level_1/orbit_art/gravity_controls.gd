extends CanvasLayer
## Paused close-up. Both views read the same core positions during a slide.

signal shifted(direction: Vector2i)
signal reset_requested
signal exit_requested

const ART := preload("res://levels/level_1/orbit_art/gravity_art.gd")
const KEYS := {KEY_W: Vector2i.UP, KEY_A: Vector2i.LEFT, KEY_S: Vector2i.DOWN, KEY_D: Vector2i.RIGHT}
const GOLD := Color("ffda83")
const CYAN := Color("84f6ff")
const STEP := 40.0
const CENTER := Vector2(114, 114)

var board: Node3D
var _panel := Control.new()
var _progress := Label.new()
var _angle := 0.0


func _ready() -> void:
	board = get_parent()
	_angle = deg_to_rad(board.yaw_degrees)
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	layer = 60
	hide()
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.012, 0.09, 0.84)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.theme = preload("res://ui/pixel_theme.gd").hud_theme()
	_panel.custom_minimum_size = Vector2(402, 228)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	center.add_child(_panel)
	_panel.draw.connect(_draw_board)
	_label(Label.new(), ["LÕI ĐƠN", "SONG LÕI", "TAM TINH HỢP NHẤT"][board.puzzle_index], 16, 12, GOLD)
	_label(_progress, "", 37, 10, CYAN)
	_label(Label.new(), "Đưa lõi vào vòng vàng", 54, 10, Color("f5eafe"))
	for key: int in KEYS:
		var direction: Vector2i = KEYS[key]
		var pos := Vector2(290 + direction.x * 42, 78 if key == KEY_W else 109)
		var button := _button(OS.get_keycode_string(key), pos, 38, CYAN)
		button.name = button.text
		button.pressed.connect(_tilt.bind(direction))
	var reset := _button("Đặt lại   [R]", Vector2(246, 151), 126, GOLD)
	reset.name = "Reset"
	reset.pressed.connect(reset_requested.emit)
	var leave := _button("Thoát   [Esc]", Vector2(246, 183), 126, GOLD)
	leave.name = "Exit"
	leave.pressed.connect(exit_requested.emit)


func _label(label: Label, caption: String, y: int, size: int, tint: Color) -> void:
	label.text = caption
	label.position = Vector2(226, y)
	label.size.x = 166
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	_panel.add_child(label)


func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	return style


func _button(caption: String, pos: Vector2, width: int, tint: Color) -> Button:
	var button := Button.new()
	button.position = pos
	button.size = Vector2(width, 26)
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_stylebox_override("normal", _style(Color("663039"), tint.darkened(0.35)))
	button.add_theme_stylebox_override("hover", _style(Color("884038"), tint))
	button.add_theme_stylebox_override("pressed", _style(Color("832526"), tint))
	_panel.add_child(button)
	return button


func _tilt(direction: Vector2i) -> void:
	shifted.emit(Vector2i(Vector2(direction).rotated(-_angle).round()))


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_ESCAPE:
		exit_requested.emit()
	elif key == KEY_R:
		reset_requested.emit()
	elif KEYS.has(key):
		_tilt(KEYS[key])
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and board._sliding:
		_panel.queue_redraw()


func refresh(matched: int, count: int, moves: int) -> void:
	_progress.text = "Khớp %d/%d    ·    %d lượt" % [matched, count, moves]
	_panel.queue_redraw()


func _draw_board() -> void:
	_panel.draw_style_box(_style(Color("321d28"), Color("d29c52")), Rect2(Vector2.ZERO, _panel.size))
	_panel.draw_line(Vector2(227, 15), Vector2(227, 213), Color("d49850"))
	for x in board.GRID_W:
		for y in board.GRID_H:
			var cell := Vector2i(x, y)
			var at := CENTER + (Vector2(cell) - Vector2(2, 2)).rotated(_angle).round() * STEP
			var goal: bool = board._goals.has(cell)
			var occupied: bool = goal and not board._sliding and board._cores.has(cell)
			var tile := ART.Piece.SOCKET if goal else ART.Piece.TILE
			_icon(tile, at, 40, Color.WHITE if goal else Color("b7aed1"))
			if occupied:
				_panel.draw_rect(Rect2(at - Vector2.ONE * 18, Vector2.ONE * 36), GOLD, false, 2)
			if board._pillars.has(cell):
				_icon(ART.Piece.PILLAR, at, 37)
	for core: Sprite3D in board._core_nodes:
		var offset: Vector2 = Vector2(core.position.x, core.position.z) / board.CELL
		_icon(ART.Piece.CORE, CENTER + offset.rotated(_angle) * STEP, 27)


func _icon(piece: ART.Piece, center: Vector2, span: float, tint := Color.WHITE) -> void:
	var tex := ART.texture(piece)
	var size := tex.get_size()
	size = (size * span / maxf(size.x, size.y)).round()
	_panel.draw_texture_rect(tex, Rect2((center - size * 0.5).round(), size), false, tint)
