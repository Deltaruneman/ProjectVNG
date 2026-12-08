@tool
extends "res://levels/level_1/castle_arena_gate.gd"

## This is the existing exit gate of the Executioner encounter, now at the stair foot.
func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		start_open = GameManager.is_door_unlocked("castle_executioner_defeated")
