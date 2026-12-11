extends Node3D
## Ossuary/NorthGate owns the frame, bars and collision from scene entry.
@export var ossuary: BasementRoom
@export var reveal_root: Node3D
@export var flag := "b1_annex_1"
var opened := false

func _ready() -> void:
	ossuary.cleared.connect(_reveal)
	reveal_root.hide()
	if ossuary.is_cleared or GameManager.is_door_unlocked(flag):
		_reveal()

func _reveal() -> void:
	opened = true
	reveal_root.show()
	# Preserve the old discovery key for saves and consumers of secret history.
	GameManager.flags["b1_annex_secret_1_open"] = true
