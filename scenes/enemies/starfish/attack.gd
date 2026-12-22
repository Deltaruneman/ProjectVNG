extends EnemyState

@export var charge_multiplier: float = 3.0
@export var wind_up: float = 0.24
@export var charge_time: float = 0.9

var _charging: bool = false
var _charge_direction: Vector3 = Vector3.ZERO

func take_damage(damage_dir: Vector3, damage: float) -> void:
	if not _charging:
		super.take_damage(damage_dir, damage)
		return
	obj.take_damage(damage)
	if obj.health <= 0:
		change_state(fsm.states.dead)

func _enter() -> void:
	obj.change_animation("attack")
	obj.stop_horizontal()
	_charge_direction = _aim_at_player()
	_charging = false
	timer = wind_up

func _exit() -> void:
	if is_instance_valid(obj) and obj.sprite:
		obj.sprite.modulate = Color.WHITE
func _aim_at_player() -> Vector3:
	if obj.found_player == null or not is_instance_valid(obj.found_player):
		return obj.forward()
	var aim: Vector3 = obj.found_player.global_position - obj.global_position
	aim.y = 0.0
	if aim.length_squared() < 0.0001:
		return obj.forward()
	return aim.normalized()

func _update(delta: float) -> void:
	if not is_instance_valid(obj.found_player):
		obj.stop_horizontal()
		change_state(fsm.states.run)
		return
	if not _charging:
		var flash_speed = delta * 0.5 
		if sin(flash_speed) > 0:
			obj.sprite.modulate = Color.RED
		else:
			obj.sprite.modulate = Color.WHITE
		if update_timer(delta):
			_charging = true
			timer = charge_time
			obj.sprite.modulate = Color.WHITE
		return
	
	var step: Vector3 = _charge_direction * obj.movement_speed * charge_multiplier
	obj.velocity.x = step.x
	obj.velocity.z = step.z
	
	if obj.is_touch_wall() or (obj.is_on_floor() and obj.is_can_fall()):
		change_state(fsm.states.run)
		return
		
	if update_timer(delta):
		change_state(fsm.states.run)
