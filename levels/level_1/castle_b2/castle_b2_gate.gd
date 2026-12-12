@tool
extends RoomGate

const BasementIronwork := preload("res://levels/level_1/kaykit_gate_visual.gd")
const TRAVEL := 2.8
const TRAVEL_TIME := 0.5

var _bars: BasementIronwork
var _motion: Tween


func _rebuild() -> void:
	if is_instance_valid(_motion):
		_motion.kill()
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "_Built"
	add_child(_built, false, Node.INTERNAL_MODE_BACK)
	_bars = BasementIronwork.new()
	_built.add_child(_bars)
	_bars.build(width)
	_bars.set_barred(true, false)
	_build_collision()
	_place_bars(start_open if Engine.is_editor_hint() else is_open, false)


func _apply(want_open: bool, animated: bool) -> void:
	if _bars == null or (animated and want_open == is_open):
		return
	_place_bars(want_open, animated)


func _place_bars(want_open: bool, animated: bool) -> void:
	if is_instance_valid(_motion):
		_motion.kill()
	is_open = want_open
	var target := TRAVEL if want_open else 0.0
	if not animated:
		_bars.position.y = target
		_bars.visible = not want_open
		_set_open_state(want_open)
		return
	# Block as soon as the encounter starts. Release only when the bars are raised.
	_set_open_state(false)
	is_open = want_open
	_bars.show()
	_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion.tween_property(_bars, "position:y", target, TRAVEL_TIME).set_trans(Tween.TRANS_SINE)
	if want_open:
		_motion.tween_callback(_finish_opening)


func _finish_opening() -> void:
	_bars.hide()
	_set_open_state(true)
