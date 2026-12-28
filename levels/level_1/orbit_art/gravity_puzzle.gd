extends Node3D
## A single pad transfers movement input to a close-up of the gravity board.

signal solved

const ART := preload("res://levels/level_1/orbit_art/gravity_art.gd")
const CONTROLS := preload("res://levels/level_1/orbit_art/gravity_controls.gd")
const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const TABLET := preload("res://levels/level_1/orbit_art/gravity_tablet.gd")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")

const GRID_W := 5
const GRID_H := 5
const CELL := 1.45

# Verified optimal solutions via BFS:
# 0 (1 Core, 4 moves): RIGHT -> DOWN -> LEFT -> UP
# 1 (2 Cores, 5 moves): UP -> LEFT -> UP -> RIGHT -> DOWN
# 2 (3 Cores, 5 moves): DOWN -> RIGHT -> DOWN -> LEFT -> UP
const PUZZLES := [
	{
		"name": "Lõi đơn",
		"pillars": [Vector2i(3, 0), Vector2i(2, 4), Vector2i(0, 3), Vector2i(1, 1)],
		"starts": [Vector2i(0, 0)],
		"goals": [Vector2i(1, 2)],
	},
	{
		"name": "Song lõi",
		"pillars": [Vector2i(2, 0), Vector2i(0, 3), Vector2i(3, 3), Vector2i(4, 1), Vector2i(1, 2)],
		"starts": [Vector2i(0, 0), Vector2i(4, 4)],
		"goals": [Vector2i(1, 1), Vector2i(3, 2)],
	},
	{
		"name": "Tam tinh hợp nhất",
		"pillars": [Vector2i(0, 3), Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 4)],
		"starts": [Vector2i(0, 0), Vector2i(4, 0), Vector2i(2, 4)],
		"goals": [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)],
	},
]

const CORE_HEIGHT := 0.56
const PAD_SIZE := 2.35

var puzzle_index := 0
var yaw_degrees := 0.0
var _pillars: Array[Vector2i] = []
var _goals: Array[Vector2i] = []
var _starts: Array[Vector2i] = []
var _cores: Array[Vector2i] = []
var _core_nodes: Array[Sprite3D] = []
var _controls: CONTROLS
var _player: Player
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _pad_pos := Vector3.ZERO
var _on_pad := false
var _sliding := false
var _moves := 0
var _clock := 0.0
var _solved_flag := false


func setup(index: int, room_yaw_deg := 0.0) -> void:
	puzzle_index = clampi(index, 0, PUZZLES.size() - 1)
	yaw_degrees = room_yaw_deg
	var cfg: Dictionary = PUZZLES[puzzle_index]
	_pillars.assign(cfg.pillars)
	_goals.assign(cfg.goals)
	_starts.assign(cfg.starts)
	_build_board()
	_reset_cores(false)


func _cell_local(grid: Vector2i) -> Vector3:
	var ox := (float(grid.x) - float(GRID_W - 1) * 0.5) * CELL
	var oz := (float(grid.y) - float(GRID_H - 1) * 0.5) * CELL
	return Vector3(ox, 0.0, oz)


func _build_board() -> void:
	var span := GRID_W * CELL + 0.2
	ARCH.box(self, Vector3.UP * 0.03, Vector3(span, 0.06, span), Color("1c1233"))
	for x in GRID_W:
		for y in GRID_H:
			var cell := Vector2i(x, y)
			var pos := _cell_local(cell)
			var goal := _goals.has(cell)
			var piece := ART.Piece.SOCKET if goal else ART.Piece.TILE
			var tile := ART.place(self, piece, pos + Vector3.UP * 0.08, CELL)
			if not goal:
				tile.modulate = Color("b7aed1")
			if _pillars.has(cell):
				ART.place(self, ART.Piece.PILLAR, pos + Vector3.UP * 0.59, CELL * 0.94)
	for start in _starts:
		var pos := _cell_local(start) + Vector3.UP * CORE_HEIGHT
		_core_nodes.append(ART.place(self, ART.Piece.CORE, pos, CELL * 0.68))

	# The second chamber is approached from the north, the others from the east.
	_pad_pos = Vector3(0, 0, -5.35) if puzzle_index == 1 else Vector3(5.35, 0, -1 if puzzle_index == 0 else 0)
	var pad := ART.place(self, ART.Piece.PAD, _pad_pos + Vector3.UP * 0.06, PAD_SIZE)
	pad.name = "ControlPad"
	_pad_label(_pad_pos + Vector3.UP * 1.95, "Điều khiển", GVFX.PUSH_COLOR)
	var tablet := TABLET.new()
	tablet.name = "GravityTablet"
	tablet.setup(puzzle_index)
	tablet.position = Vector3(-4.8, 0, -5.0) if puzzle_index == 1 else Vector3(5.0, 0, -5.0)
	tablet.rotation.y = deg_to_rad(yaw_degrees)
	add_child(tablet)

	_controls = CONTROLS.new()
	add_child(_controls)
	_controls.shifted.connect(_shift)
	_controls.reset_requested.connect(_reset_cores)
	_controls.exit_requested.connect(_leave)


func _pad_label(local_pos: Vector3, caption: String, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = caption
	lbl.position = local_pos
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28
	lbl.pixel_size = 0.011
	lbl.outline_size = 9
	lbl.modulate = color
	add_child(lbl)
	return lbl


func _reset_cores(animated := true) -> void:
	if _sliding or _solved_flag:
		return
	_cores.assign(_starts)
	_moves = 0
	if animated:
		_animate_cores()
	else:
		_controls.refresh(0, _cores.size(), 0)


func _is_blocked(cell: Vector2i, skip_idx: int) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= GRID_W or cell.y >= GRID_H:
		return true
	if _pillars.has(cell):
		return true
	for j in _cores.size():
		if j != skip_idx and _cores[j] == cell:
			return true
	return false


func _shift(dir: Vector2i) -> void:
	if _sliding or _solved_flag:
		return
	var indices: Array[int] = []
	for i in _cores.size():
		indices.append(i)
	# Slide frontmost cores along the shift direction first so cores collide cleanly with each other.
	indices.sort_custom(func(a: int, b: int) -> bool:
		var pa: Vector2i = _cores[a]
		var pb: Vector2i = _cores[b]
		return (pa.x * dir.x + pa.y * dir.y) > (pb.x * dir.x + pb.y * dir.y)
	)
	var moved := false
	for idx in indices:
		var cur: Vector2i = _cores[idx]
		while not _is_blocked(cur + dir, idx):
			cur += dir
			moved = true
		_cores[idx] = cur

	if not moved:
		return
	_moves += 1
	_animate_cores()


func _animate_cores() -> void:
	_sliding = true
	UI_FEEDBACK.play(self, "page_open", 1.15, -6.0)
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	for i in _cores.size():
		var dest := _cell_local(_cores[i]) + Vector3.UP * CORE_HEIGHT
		tw.tween_property(_core_nodes[i], "position", dest, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_on_slide_finished)


func _on_slide_finished() -> void:
	_sliding = false
	var locked := 0
	for i in _cores.size():
		var on_goal := _goals.has(_cores[i])
		if on_goal:
			locked += 1
		if is_instance_valid(_core_nodes[i]):
			_core_nodes[i].modulate = Color("ffe885") if on_goal else Color.WHITE
	_controls.refresh(locked, _cores.size(), _moves)
	if locked == _cores.size():
		_solved_flag = true
		_leave()
		GVFX.slam(get_parent(), global_position, 7.2, GVFX.GOLD_COLOR, 0.65)
		GVFX.burst(get_parent(), global_position, 7.6, GVFX.PULL_COLOR)
		UI_FEEDBACK.play(self, "level_up", 1.05, -4.0)
		solved.emit()
		var fade := create_tween()
		fade.tween_interval(0.55)
		fade.tween_callback(queue_free)


func _enter(actor: Player) -> void:
	_player = actor
	_player.start_talk()
	_previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_controls.show()
	UI_FEEDBACK.play(self, "page_open", 1.02, -6.0)


func _leave() -> void:
	if not _controls.visible:
		return
	_controls.hide()
	if is_instance_valid(_player):
		_player.finish_talk()
	_player = null
	Input.mouse_mode = _previous_mouse
	get_tree().paused = false


func _exit_tree() -> void:
	if is_instance_valid(_controls):
		_leave()


func update_player(actor: Player, delta: float) -> String:
	_clock += delta
	if not _sliding:
		for i in _core_nodes.size():
			_core_nodes[i].position.y = CORE_HEIGHT + 0.06 * sin(_clock * 3.8 + float(i) * 1.4)

	var offset := to_local(actor.global_position) - _pad_pos
	var inside := maxf(absf(offset.x), absf(offset.z)) <= PAD_SIZE * 0.5
	if not inside:
		_on_pad = false
	elif not _on_pad and not _solved_flag and actor.is_on_floor() and actor.can_interact():
		_on_pad = true
		_enter(actor)

	var matched := 0
	for c in _cores:
		if _goals.has(c):
			matched += 1
	var cfg: Dictionary = PUZZLES[puzzle_index]
	return "%s · Khớp %d/%d" % [str(cfg.name), matched, _cores.size()]
