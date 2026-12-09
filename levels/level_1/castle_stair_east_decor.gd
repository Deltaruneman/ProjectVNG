@tool
extends "res://levels/level_1/castle_arena_gate.gd"

## Keep the authored East cage side in its closed decorative pose.
## It reuses the existing KayKit bars and collider; boss progress never animates it.
func _ready() -> void:
	start_open = false
	super._ready()


func open(_animated := true) -> void:
	pass


func close(_animated := true) -> void:
	pass
