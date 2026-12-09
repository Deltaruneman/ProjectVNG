extends BasementRoom
## Small, authored Sokoban-style board. Board state and legacy reward IDs are separate.
@export var puzzle_tier := 1
@export var boxes_root: Node3D
@export var goals_root: Node3D
var boxes: Array[Vector2i] = []
var goals: Array[Vector2i] = []
var walls: Array[Vector2i] = []
var history: Array = []
var moving := false
var hint_level := 0

func initial_boxes() -> Array[Vector2i]:
	var result: Array[Vector2i] = [Vector2i(1, 2)]
	if puzzle_tier == 2: result.assign([Vector2i(1, 1), Vector2i(1, 3)])
	return result

func _ready() -> void:
	walls = [Vector2i(2, 1), Vector2i(2, 2)]
	if puzzle_tier == 2: walls.append(Vector2i(2, 3))
	goals.assign([Vector2i(3, 2)] if puzzle_tier == 1 else [Vector2i(3, 0), Vector2i(4, 0)])
	boxes = initial_boxes()
	var saved: Variant = GameManager.flags.get(clear_flag + ":box_board", [])
	if saved is Array and saved.size() == boxes.size():
		var candidate: Array[Vector2i] = []
		for cell in saved:
			if cell is Array and cell.size() == 2: candidate.append(Vector2i(int(cell[0]), int(cell[1])))
		if _valid(candidate): boxes = candidate
	for i in boxes_root.get_child_count():
		var crate = boxes_root.get_child(i)
		crate.visible = i < boxes.size()
		if i >= boxes.size():
			crate.process_mode = Node.PROCESS_MODE_DISABLED
			crate.get_node("Body/Shape").set_deferred("disabled", true)
	for i in goals_root.get_child_count(): goals_root.get_child(i).visible = i < goals.size()
	$Obstacles/Stone3.visible = puzzle_tier == 2
	$Obstacles/Stone3/Body/Shape.set_deferred("disabled", puzzle_tier == 1)
	if GameManager.is_door_unlocked(clear_flag):
		boxes = goals.duplicate()
		_complete(false)
	_refresh()

func _valid(candidate: Array[Vector2i]) -> bool:
	if candidate.size() != initial_boxes().size(): return false
	var unique := {}
	for cell in candidate:
		if not on_board(cell) or walls.has(cell) or unique.has(cell): return false
		unique[cell] = true
	return true

func on_board(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < 5 and cell.y >= 0 and cell.y < 5

func cell_position(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - 2) * 2, 1, (cell.y - 2) * 2)

func player_cell(actor: Node3D) -> Vector2i:
	var local := to_local(actor.global_position)
	return Vector2i(roundi(local.x / 2) + 2, roundi(local.z / 2) + 2)

func push(index: int, direction: Vector2i, actor: Player) -> bool:
	if is_cleared or moving or index < 0 or index >= boxes.size() or abs(direction.x) + abs(direction.y) != 1: return false
	if not is_instance_valid(actor) or actor.health <= 0 or not actor.can_interact() or GameManager.is_changing() or Dialogic.current_timeline != null: return false
	var behind := boxes[index] - direction
	if player_cell(actor) != behind or not on_board(behind) or walls.has(behind) or boxes.has(behind): return false
	if absf(to_local(actor.global_position).y - 1.0) > 0.65: return false
	var target := boxes[index] + direction
	if not on_board(target) or walls.has(target) or boxes.has(target): return false
	history.append(boxes.duplicate())
	boxes[index] = target
	_save_board()
	moving = true
	var crate = boxes_root.get_child(index)
	var tween := create_tween()
	tween.tween_property(crate, "position", cell_position(target), 0.18)
	await tween.finished
	if not is_inside_tree(): return true
	moving = false
	_refresh()
	if _solved(): _complete(true)
	return true

func _solved() -> bool:
	for goal in goals:
		if not boxes.has(goal): return false
	return true

func undo() -> bool:
	if is_cleared or moving or history.is_empty(): return false
	boxes.assign(history.pop_back())
	_save_board()
	_refresh()
	return true

func reset_board() -> bool:
	if is_cleared or moving: return false
	boxes = initial_boxes()
	history.clear()
	_save_board()
	_refresh()
	return true

func show_hint() -> void:
	hint_level = mini(2, hint_level + 1)
	$Hint.text = ("Vách chặn đường thẳng. Hãy thử lối phía dưới." if hint_level == 1 else "Đưa thùng qua khe dưới, rồi đẩy trở lên ấn.") if puzzle_tier == 1 else ("Hai thùng dùng chung lối trên. Đừng chặn thùng còn lại." if hint_level == 1 else "Lấp ấn xa bên phải trước, rồi đưa thùng sau tới ấn gần.")

func _save_board() -> void:
	var state: Array = []
	for cell in boxes: state.append([cell.x, cell.y])
	GameManager.flags[clear_flag + ":box_board"] = state
	GameManager.save_game()

func _refresh() -> void:
	for i in boxes.size(): boxes_root.get_child(i).position = cell_position(boxes[i])
	for i in goals.size():
		var marker = goals_root.get_child(i)
		marker.position = cell_position(goals[i]) - Vector3.UP * 0.92
		marker.get_node("Light").light_color = Color(0.3, 1, 0.5) if boxes.has(goals[i]) else Color(1, 0.7, 0.2)
	$Instruction.text = "ẤN ĐÃ MỞ • Kiểm tra vách sáng" if is_cleared else "ĐƯA THÙNG LÊN TẤT CẢ Ô ẤN"

func _complete(_animated: bool) -> void:
	if is_cleared: return
	is_cleared = true
	if not GameManager.is_door_unlocked(clear_flag):
		GameManager.flags[clear_flag] = true
		_save_board()
	var chest := CHEST.instantiate()
	chest.chest_id = clear_reward_chest_id
	clear_reward.add_child.call_deferred(chest)
	_refresh()
	cleared.emit()
