@tool
extends CollisionShape3D
## Extend one face of a box along its local Z axis. A positive offset stops
## actors approaching from +Z earlier without moving the opposite face.

@export var stop_offset := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		extend_face(self, stop_offset)


static func extend_face(collider: CollisionShape3D, offset: float) -> void:
	if is_zero_approx(offset) or not collider.shape is BoxShape3D:
		return
	var box := collider.shape.duplicate() as BoxShape3D
	box.size.z += absf(offset)
	collider.shape = box
	collider.translate_object_local(Vector3(0, 0, offset * 0.5))
