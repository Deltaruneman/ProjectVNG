@tool
extends "res://levels/level_1/castle_arena_gate.gd"

## Castle F2 doors block immediately on descent and remain solid until
## their upward animation has cleared the passage.
func open(animated := true) -> void:
	var was_open := is_open
	super.open(animated)
	if not animated or was_open or not is_instance_valid(_shape):
		return
	_shape.set_deferred("disabled", false)
	add_to_group(&"path_blockers")
	var raising := _motion
	if not is_instance_valid(raising):
		return
	await raising.finished
	if is_inside_tree() and is_open and _motion == raising:
		_shape.set_deferred("disabled", true)
		remove_from_group(&"path_blockers")
