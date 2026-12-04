extends PlayerState

const BattleFX := preload("res://scenes/player/battle_vfx.gd")


enum Phase { WINDOW, RECOVERY, SUCCESS }

const RECOVERY_TIME := 0.2  
const SUCCESS_TIME := 0.35  

var _phase: Phase = Phase.WINDOW
var _set_invincible: bool = false
var _equipped_guard := false

func _enter() -> void:
	_phase = Phase.WINDOW
	_set_invincible = false
	obj.parrying = true
	obj.stop_horizontal()
	var definition: Dictionary = GameManager.inventory.definition_for_slot("main")
	_equipped_guard = not definition.is_empty() and not bool(definition.get("legacy", false))
	# The authored Foxy parry sheet includes the starter sword. Other equipment
	# uses the neutral body and the real held weapon rather than baking that sword in.
	obj.change_animation("idle" if _equipped_guard else "parry")
	if _equipped_guard: obj.get_node("Direction/Blade").set_guarding(true)
	timer = obj.parry_window

func _exit() -> void:
	if _equipped_guard:
		obj.get_node("Direction/Blade").set_guarding(false)
	_equipped_guard = false
	obj.parrying = false
	if _set_invincible:
		obj.invincible = false
	obj.parry_cooldown_timer = obj.parry_cooldown

func _update(delta: float) -> void:
	match _phase:
		Phase.WINDOW:
			if update_timer(delta):
				obj.parrying = false
				_phase = Phase.RECOVERY
				timer = RECOVERY_TIME
		Phase.RECOVERY:
			if update_timer(delta):
				change_state(fsm.states.idle)
		Phase.SUCCESS:
			if control_attack():
				return
			if update_timer(delta):
				change_state(fsm.states.idle)
func try_parry() -> bool:
	if _phase != Phase.WINDOW:
		return false
	_phase = Phase.SUCCESS
	obj.parrying = false
	obj.invincible = true
	_set_invincible = true
	timer = SUCCESS_TIME
	var attacker: Node3D = obj.get_node("Direction/HurtArea3D").attacker
	BattleFX.parry_success(obj, attacker)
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
