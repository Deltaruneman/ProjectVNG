extends InteractiveArea3D
@export var room: Node3D
@export_enum("push", "undo", "reset", "hint") var action := "push"
@export var box_index := 0

func _ready() -> void:
	super._ready()
	_prompt.font_size = 24
	_prompt.text = {"push":"F: Đẩy thùng", "undo":"F: Lùi một bước", "reset":"F: Đặt lại", "hint":"F: Xem gợi ý"}[action]
	interacted.connect(_act)

func _actor() -> Player:
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact(): return actor
	return null

func _direction(actor: Node3D) -> Vector2i:
	var cell: Vector2i = room.player_cell(actor)
	var difference: Vector2i = room.boxes[box_index] - cell
	return difference if abs(difference.x) + abs(difference.y) == 1 else Vector2i.ZERO

func _someone_can_interact() -> bool:
	if room == null or room.is_cleared or room.moving or GameManager.is_changing() or Dialogic.current_timeline != null: return false
	var actor := _actor()
	if actor == null: return false
	if action != "push": return true
	if box_index >= room.boxes.size() or _direction(actor) == Vector2i.ZERO or not room.on_board(room.player_cell(actor)): return false
	# Between two crates, F chooses the crate being faced, never scene input order.
	var own_direction: Vector2i = _direction(actor)
	var own_score: float = actor.forward().dot(room.global_basis * Vector3(own_direction.x, 0, own_direction.y))
	for i in room.boxes.size():
		if i == box_index: continue
		var other: Vector2i = room.boxes[i] - room.player_cell(actor)
		if abs(other.x) + abs(other.y) != 1: continue
		var score: float = actor.forward().dot(room.global_basis * Vector3(other.x, 0, other.y))
		if score > own_score + 0.01 or (is_equal_approx(score, own_score) and i < box_index): return false
	return true

func _act() -> void:
	if not _someone_can_interact(): return
	match action:
		"push": room.push(box_index, _direction(_actor()), _actor())
		"undo": room.undo()
		"reset": room.reset_board()
		"hint": room.show_hint()

func _process(_delta: float) -> void:
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo(): super._unhandled_input(event)
