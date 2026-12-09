extends Node3D

enum State { LOCKED, OPENING, OPENED }
var state := State.LOCKED

@onready var hinge: Node3D = $DoorHinge
@onready var gate_shape: CollisionShape3D = $DoorBarrier/Shape


func restore_open() -> void:
	state = State.OPENED
	hinge.rotation.y = deg_to_rad(-105)
	gate_shape.set_deferred("disabled", true)


func open() -> void:
	if state != State.LOCKED:
		return
	state = State.OPENING
	var motion := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(hinge, "rotation:y", deg_to_rad(-105), 0.65)
	await motion.finished
	restore_open()
