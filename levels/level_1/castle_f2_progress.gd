extends Node3D

## Castle uses the same finite room lifecycle as Basement. Old all-clear saves stay clear.
@export var clear_flag := "castle_f2_cleared"
@onready var _rooms: Node3D = $Rooms

func _ready() -> void:
	for room: BasementRoom in _rooms.get_children():
		room.cleared.connect(_check_all_rooms_cleared)
	_check_all_rooms_cleared()

func _check_all_rooms_cleared() -> void:
	for room: BasementRoom in _rooms.get_children():
		if not room.is_cleared:
			return
	if not GameManager.is_door_unlocked(clear_flag):
		GameManager.unlock_door(clear_flag)
