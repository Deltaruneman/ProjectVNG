extends Node3D
## Gravity Shift Slide Puzzle: step on the 4 directional gravity tilt runes around the 5x5 board
## to pull/push all floating Gravity Cores simultaneously until every core locks onto a gold socket.

signal solved

const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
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
		"name": "Giải đố Trọng lực I · Lõi Đơn",
		"pillars": [Vector2i(3, 0), Vector2i(2, 4), Vector2i(0, 3), Vector2i(1, 1)],
		"starts": [Vector2i(0, 0)],
		"goals": [Vector2i(1, 2)],
	},
	{
		"name": "Giải đố Trọng lực II · Song Lõi",
		"pillars": [Vector2i(2, 0), Vector2i(0, 3), Vector2i(3, 3), Vector2i(4, 1), Vector2i(1, 2)],
		"starts": [Vector2i(0, 0), Vector2i(4, 4)],
		"goals": [Vector2i(1, 1), Vector2i(3, 2)],
	},
	{
		"name": "Giải đố Trọng lực III · Tam Tinh Hợp Nhất",
		"pillars": [Vector2i(0, 3), Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 4)],
		"starts": [Vector2i(0, 0), Vector2i(4, 0), Vector2i(2, 4)],
		"goals": [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)],
	},
]

const DIRS := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

var puzzle_index := 0
var yaw_degrees := 0.0
var _pillars: Array[Vector2i] = []
var _goals: Array[Vector2i] = []
var _starts: Array[Vector2i] = []
var _cores: Array[Vector2i] = []
var _core_nodes: Array[Sprite3D] = []
var _goal_marks: Array[MeshInstance3D] = []
var _pads: Array[Dictionary] = []
var _reset_pos := Vector3.ZERO
var _sliding := false
var _armed_pad := -1
var _reset_armed := false
var _moves := 0
var _clock := 0.0
var _solved_flag := false


func setup(index: int, room_yaw_deg := 0.0) -> void:
	puzzle_index = clampi(index, 0, PUZZLES.size() - 1)
	yaw_degrees = room_yaw_deg
	var cfg: Dictionary = PUZZLES[puzzle_index]
	_pillars.clear()
	for p: Vector2i in cfg.pillars:
		_pillars.append(p)
	_goals.clear()
	for g: Vector2i in cfg.goals:
		_goals.append(g)
	_starts.clear()
	for s: Vector2i in cfg.starts:
		_starts.append(s)

	_build_board()
	_reset_cores(false)


func _cell_local(grid: Vector2i) -> Vector3:
	var ox := (float(grid.x) - float(GRID_W - 1) * 0.5) * CELL
	var oz := (float(grid.y) - float(GRID_H - 1) * 0.5) * CELL
	return Vector3(ox, 0.0, oz)


func _build_board() -> void:
	var board_span := float(GRID_W) * CELL + 0.6
	# Recessed dark obsidian puzzle platform with glowing violet border
	ARCH.box(self, Vector3(0.0, 0.02, 0.0), Vector3(board_span, 0.06, board_span), Color("1f1436"))
	var rim := GVFX.mark(self, global_position, Vector2(board_span, board_span), false, GVFX.PULL_COLOR)
	rim.reparent(self, true)
	rim.mesh.material.set_shader_parameter("progress", 0.35)

	# Subtle grid tiles
	for gx in GRID_W:
		for gz in GRID_H:
			var tile_col := Color("332354") if (gx + gz) % 2 == 0 else Color("291b45")
			ARCH.box(self, _cell_local(Vector2i(gx, gz)) + Vector3(0.0, 0.05, 0.0), Vector3(CELL - 0.14, 0.04, CELL - 0.14), tile_col)

	# Basalt obstacle pillars on the board
	for p in _pillars:
		var pos := _cell_local(p)
		ARCH.box(self, pos + Vector3(0.0, 0.65, 0.0), Vector3(CELL * 0.72, 1.3, CELL * 0.72), Color("523d73"))
		ARCH.box(self, pos + Vector3(0.0, 1.32, 0.0), Vector3(CELL * 0.78, 0.12, CELL * 0.78), Color("e6b05c"))

	# Goal sockets (glowing gold rings)
	for g in _goals:
		var pos := _cell_local(g)
		var ring := GVFX.mark(self, global_position + pos, Vector2.ONE * (CELL * 0.92), true, GVFX.GOLD_COLOR)
		ring.reparent(self, true)
		ring.mesh.material.set_shader_parameter("progress", 0.85)
		_goal_marks.append(ring)

	# Floating Gravity Core orbs
	for i in _starts.size():
		var orb := GVFX.meteor_sprite(self, 1, global_position + _cell_local(_starts[i]) + Vector3.UP * 0.95, 1.35)
		orb.position = _cell_local(_starts[i]) + Vector3.UP * 0.95
		var glow := OmniLight3D.new()
		glow.light_color = Color("54dbfa")
		glow.light_energy = 1.9
		glow.omni_range = 4.2
		glow.shadow_enabled = false
		glow.set_meta("light_boosted", true)
		orb.add_child(glow)
		_core_nodes.append(orb)

	# Four directional gravity-shift pads placed outside the 5x5 board
	var pad_dist := board_span * 0.5 + 1.45
	for i in 4:
		var d: Vector2i = DIRS[i]
		var local_pos := Vector3(float(d.x) * pad_dist, 0.0, float(d.y) * pad_dist)
		var pad_col := GVFX.PUSH_COLOR if i % 2 == 0 else GVFX.PULL_COLOR
		var mark := GVFX.mark(self, global_position + local_pos, Vector2.ONE * 1.95, true, pad_col)
		mark.reparent(self, true)
		mark.mesh.material.set_shader_parameter("progress", 0.55)
		var arrow := _screen_arrow_for(d)
		var lbl := _pad_label(local_pos + Vector3.UP * 0.65, arrow, pad_col)
		_pads.append({"dir": d, "pos": local_pos, "mark": mark, "label": lbl})

	# Reset pad in a corner clear of the 4 directional pads
	_reset_pos = Vector3(pad_dist * 0.86, 0.0, pad_dist * 0.86)
	var reset_mark := GVFX.mark(self, global_position + _reset_pos, Vector2.ONE * 1.6, true, GVFX.DANGER_COLOR)
	reset_mark.reparent(self, true)
	reset_mark.mesh.material.set_shader_parameter("progress", 0.5)
	_pad_label(_reset_pos + Vector3.UP * 0.6, "↺ Đặt lại", Color("ff9fb8"))


func _screen_arrow_for(world_dir: Vector2i) -> String:
	# Label each pad with the arrow direction as seen on the rotated screen!
	var v := Vector2(float(world_dir.x), float(world_dir.y)).rotated(-deg_to_rad(yaw_degrees))
	if absf(v.x) > absf(v.y):
		return "→ Đẩy phải" if v.x > 0.0 else "← Đẩy trái"
	return "↓ Đẩy xuống" if v.y > 0.0 else "↑ Đẩy lên"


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
	_cores.clear()
	_moves = 0
	for i in _starts.size():
		_cores.append(_starts[i])
		var dest := _cell_local(_starts[i]) + Vector3.UP * 0.95
		if animated and is_instance_valid(_core_nodes[i]):
			var tw := create_tween()
			tw.tween_property(_core_nodes[i], "position", dest, 0.25).set_trans(Tween.TRANS_QUAD)
		elif is_instance_valid(_core_nodes[i]):
			_core_nodes[i].position = dest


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
	_sliding = true
	UI_FEEDBACK.play(self, "page_open", 1.15, -6.0)
	var tw := create_tween().set_parallel(true)
	for i in _cores.size():
		var dest := _cell_local(_cores[i]) + Vector3.UP * 0.95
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
	if locked == _cores.size():
		_solved_flag = true
		GVFX.slam(get_parent(), global_position, 7.2, GVFX.GOLD_COLOR, 0.65)
		GVFX.burst(get_parent(), global_position, 7.6, GVFX.PULL_COLOR)
		UI_FEEDBACK.play(self, "level_up", 1.05, -4.0)
		solved.emit()
		var fade := create_tween()
		fade.tween_interval(0.55)
		fade.tween_callback(queue_free)


func update_player(world_pos: Vector3, delta: float) -> String:
	_clock += delta
	for i in _core_nodes.size():
		if is_instance_valid(_core_nodes[i]) and not _sliding:
			var base := _cell_local(_cores[i])
			_core_nodes[i].position.y = 0.95 + 0.10 * sin(_clock * 3.8 + float(i) * 1.4)
			_core_nodes[i].position.x = base.x
			_core_nodes[i].position.z = base.z

	if _solved_flag:
		return "Lõi trọng lực đã khớp!"

	var local_p := world_pos - global_position
	var flat_p := Vector2(local_p.x, local_p.z)

	# Check directional tilt pads (re-arm only after stepping off the pad)
	var touching_pad := -1
	for i in _pads.size():
		var pad_pos: Vector3 = _pads[i].pos
		if flat_p.distance_to(Vector2(pad_pos.x, pad_pos.z)) <= 1.05:
			touching_pad = i
			break
	if touching_pad != -1 and touching_pad != _armed_pad and not _sliding:
		_armed_pad = touching_pad
		var pad_dir: Vector2i = _pads[touching_pad].dir
		GVFX.burst(self, global_position + _pads[touching_pad].pos, 2.6, GVFX.PUSH_COLOR)
		_shift(pad_dir)
	elif touching_pad == -1:
		_armed_pad = -1

	# Check Reset pad
	var on_reset := flat_p.distance_to(Vector2(_reset_pos.x, _reset_pos.z)) <= 0.95
	if on_reset and not _reset_armed and not _sliding:
		_reset_armed = true
		_reset_cores(true)
	elif not on_reset:
		_reset_armed = false

	var matched := 0
	for c in _cores:
		if _goals.has(c):
			matched += 1
	var cfg: Dictionary = PUZZLES[puzzle_index]
	return "%s · Đã khớp %d/%d lõi · Bước lên ấn mũi tên để nghiêng trọng lực" % [str(cfg.name), matched, _cores.size()]
