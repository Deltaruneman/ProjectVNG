@tool
extends RoomGate

const GateVisual := preload("res://levels/level_1/basement_gate_visual.gd")

## Visible span between lips, separate from the full wall-to-wall lock width.
@export_range(4, 7) var paving_courses := 7:
	set(value):
		paving_courses = value
		if is_inside_tree():
			_rebuild()

var _gate_visual: GateVisual


func _rebuild() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "_Built"
	add_child(_built, false, Node.INTERNAL_MODE_BACK)
	_gate_visual = GateVisual.new()
	_built.add_child(_gate_visual)
	_gate_visual.build(absf(global_basis.z.x) > 0.5, paving_courses)
	_build_collision()
	# The annex boss rooms inherit a disabled, hidden west doorway.
	# Only active frames have permanent pier feet beside the moving barrier.
	if visible:
		for side in [-1, 1]:
			var foot := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(GateVisual.POST, 3.7, GateVisual.POST)
			foot.shape = box
			foot.position = Vector3(side * (_gate_visual.opening + GateVisual.POST) / 2, 1.85, 0)
			_body.add_child(foot)
	_apply(start_open if Engine.is_editor_hint() else is_open, false)


func _apply(want_open: bool, animated: bool) -> void:
	_set_open_state(want_open)
	if is_instance_valid(_gate_visual):
		_gate_visual.set_barred(not is_open, animated)
