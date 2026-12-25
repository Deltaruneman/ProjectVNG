extends Area3D
class_name HurtArea3D

## Receives damage and exposes its live source only during synchronous hurt delivery.
signal hurt(direction: Vector3, damage: float)

var _attacker: Variant = null
var time_capture: Callable
var time_guard := false
var is_critical := false
var element := ""
var attacker: Node3D:
	get:
		return _live_source(_attacker)
	set(value):
		_attacker = _live_source(value)


func _live_source(source: Variant) -> Node3D:
	if typeof(source) != TYPE_OBJECT or not is_instance_valid(source):
		return null
	if not source is Node3D or source.is_queued_for_deletion():
		return null
	return source


func take_damage(direction: Vector3, damage: float, source: Variant = null, critical := false, hit_element := "") -> void:
	if time_guard:
		return
	if time_capture.is_valid():
		time_capture.call(self, direction, damage, critical)
		return
	# A Node3D parameter would reject freed sources before a validity guard can run.
	var previous_attacker: Variant = _attacker
	var previous_critical := is_critical
	var previous_element := element
	_attacker = _live_source(source)
	is_critical = critical
	element = hit_element
	hurt.emit(direction, damage)
	# Listeners may destroy either source or the receiver, including in nested hits.
	if is_instance_valid(self):
		_attacker = _live_source(previous_attacker)
		is_critical = previous_critical
		element = previous_element
