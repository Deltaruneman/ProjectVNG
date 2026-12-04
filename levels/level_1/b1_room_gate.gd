@tool
extends RoomGate

const GateVisual := preload("res://levels/level_1/kaykit_gate_visual.gd")

var _gate_visual: GateVisual


func _rebuild() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "_Built"
	add_child(_built, false, Node.INTERNAL_MODE_BACK)
	_gate_visual = GateVisual.new()
	_built.add_child(_gate_visual)
	_gate_visual.build(width)
	_build_collision()
	_apply(start_open if Engine.is_editor_hint() else is_open, false)


func _apply(want_open: bool, animated: bool) -> void:
	_set_open_state(want_open)
	if is_instance_valid(_gate_visual):
		_gate_visual.set_barred(not is_open, animated)
