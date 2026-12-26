extends PlayerState

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const STEP_INTERVAL := 0.29

var _step_timer := 0.0
var _last_dir := Vector3.ZERO

func _enter() -> void:
	obj.change_animation("run")
	_step_timer = 0.08
	_last_dir = obj.get_camera_movement_input()
	if _last_dir.length_squared() > 0.01:
		BattleFX.footstep(obj, true, _last_dir)

func _update(delta: float):
	if control_attack():
		return
	if control_carry():
		return
	if control_jump():
		return
	if control_dash():
		return
	if control_defend():
		return
	var move_dir: Vector3 = obj.get_camera_movement_input()
	if not control_moving():
		change_state(fsm.states.idle)
		return
	if not obj.is_on_floor():
		change_state(fsm.states.fall)
		return
	var sharp_turn := _last_dir.length_squared() > 0.04 and move_dir.length_squared() > 0.04 and _last_dir.normalized().dot(move_dir.normalized()) < -0.35
	_last_dir = move_dir
	_step_timer -= delta
	if sharp_turn:
		_step_timer = STEP_INTERVAL * 0.75
		BattleFX.footstep(obj, true, move_dir)
	elif _step_timer <= 0.0:
		_step_timer = STEP_INTERVAL
		BattleFX.footstep(obj, false, move_dir)
