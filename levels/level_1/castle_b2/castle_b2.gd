extends Stage
## Layout and gameplay anchors are authored in castle_b2.tscn; never rebuilt on play.
@onready var _rooms: Node3D = $Rooms
@onready var _tower_gate: RoomGate = $TowerGate

func _ready() -> void:
	super._ready()
	player.set_collision_mask_value(9,true)
	for room: BasementRoom in _rooms.get_children(): room.cleared.connect(_check_progress.bind(true))
	var ascent = $TowerAscent
	if not ascent.route.is_empty():
		$Transitions/FromSummit/Spawn.global_position = ascent.route[-1]+Vector3.UP*0.2
	_check_progress(false)

func _check_progress(animated: bool) -> void:
	for room: BasementRoom in _rooms.get_children():
		if not room.is_cleared:
			_tower_gate.close(false)
			return
	if not GameManager.is_door_unlocked("castle_b2_cleared"):
		GameManager.unlock_door("castle_b2_cleared")
	if not _tower_gate.is_open:
		_tower_gate.open(animated)


func tower_passage_open() -> bool:
	return _tower_gate.is_open and _tower_gate._shape.disabled
