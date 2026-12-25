extends PlayerState

const BattleFX := preload("res://scenes/player/battle_vfx.gd")

enum Phase { WINDOW, RECOVERY, SUCCESS }
const RECOVERY_TIME := 0.2
const SUCCESS_TIME := 0.35
const RAISE_TIME := 0.07

var _phase: Phase = Phase.WINDOW
var _set_invincible := false
var _body_scale := Vector3.ONE
var _parry_hitstop := 0.0

func _enter() -> void:
	_phase = Phase.WINDOW
	_set_invincible = false
	_parry_hitstop = 0.0
	obj.parrying = true
	obj.stop_horizontal()
	# The unarmed body avoids the starter sword baked into the old parry sheet.
	# Equipment owns the guard pose; other owners retain control of its visibility.
	obj.change_animation("idle")
	_body_scale = obj.sprite.scale
	if is_instance_valid(obj.blade):
		obj.blade.set_guarding(true)
	timer = obj.parry_window
	_update_pose()

func _exit() -> void:
	if is_instance_valid(obj.blade):
		obj.blade.set_guarding(false)
	obj.sprite.scale = _body_scale
	obj.parrying = false
	if _set_invincible:
		obj.invincible = false
	obj.parry_cooldown_timer = obj.parry_cooldown

func _update(delta: float) -> void:
	if _parry_hitstop > 0.0:
		_parry_hitstop = maxf(0.0, _parry_hitstop - delta)
		obj.stop_horizontal()
		return
	match _phase:
		Phase.WINDOW:
			if update_timer(delta):
				obj.parrying = false
				_phase = Phase.RECOVERY
				timer = RECOVERY_TIME
		Phase.RECOVERY:
			if update_timer(delta):
				finish_defense()
				return
		Phase.SUCCESS:
			if obj.stamina > 0.0001 and control_attack():
				return
			if update_timer(delta):
				finish_defense()
				return
	_update_pose()

func _update_pose() -> void:
	var raised := 1.0
	var deflection := 0.0
	match _phase:
		Phase.WINDOW:
			raised = smoothstep(0.0, RAISE_TIME, maxf(0.0, obj.parry_window - timer))
		Phase.RECOVERY:
			raised = smoothstep(0.0, RECOVERY_TIME, maxf(0.0, timer))
		Phase.SUCCESS:
			var elapsed := SUCCESS_TIME - timer
			deflection = sin(clampf(elapsed / 0.22, 0.0, 1.0) * PI)
			raised = smoothstep(0.0, 0.12, maxf(0.0, timer))
	obj.sprite.scale = _body_scale * Vector3(1.0 + 0.025 * raised, 1.0 - 0.05 * raised, 1.0)
	if is_instance_valid(obj.blade):
		obj.blade.set_guard_pose(raised, deflection)

func try_parry() -> bool:
	if _phase != Phase.WINDOW:
		return false
	_phase = Phase.SUCCESS
	obj.parrying = false
	obj.invincible = true
	_set_invincible = true
	timer = SUCCESS_TIME
	_update_pose()
	var attacker: Node3D = obj.get_node("Direction/HurtArea3D").attacker
	BattleFX.parry_success(obj, attacker)
	var kick_dir := (attacker.global_position - obj.global_position) if is_instance_valid(attacker) else obj.forward()
	kick_dir.y = 0.0
	if kick_dir.length_squared() < 0.001:
		kick_dir = obj.forward()
	BattleFX.camera_impulse(obj, 0.15, 0.22)
	BattleFX.camera_kick(obj, kick_dir.normalized(), 0.14, 0.14)
	BattleFX.hit_flash_and_squash(obj, Vector3.ZERO, true, false, false)
	preload("res://scenes/player/combat_screen.gd").play(obj, 0.5)
	_parry_hitstop = 0.065
	var rewards := obj.get_parent().get_node_or_null("ArcanaRewards")
	if rewards != null:
		rewards.on_parry(obj)
	if is_instance_valid(attacker) and attacker.has_method("parry_from_player"):
		attacker.parry_from_player(obj)
	elif is_instance_valid(attacker) and attacker is EnemyCharacter:
		var hit_direction: Vector3 = attacker.global_position - obj.global_position
		hit_direction.y = 0.0
		attacker.on_parried(hit_direction.normalized())
	return true
