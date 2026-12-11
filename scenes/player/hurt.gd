extends PlayerState

const KNOCKBACK_SPEED := 8.0
const DURATION := 0.5
const HOP_SPEED := 5.0 

func queue_short_push(motion: Vector3) -> void:
	# The FSM enters Hurt on its next physics update.
	obj.hurt_push_direction = motion / (DURATION * KNOCKBACK_SPEED)

# Called when the node enters the scene tree for the first time.
func _enter() -> void:
	obj.change_animation("hurt")
	obj.is_invulnerable = true
	var push: Vector3 = obj.hurt_push_direction * KNOCKBACK_SPEED
	obj.hurt_push_direction = Vector3.ZERO
	obj.velocity.x = push.x
	obj.velocity.z = push.z
	obj.velocity.y = HOP_SPEED
	timer = DURATION
	
	pass # Replace with function body.
func _exit() -> void:
	obj.is_invulnerable = false
	pass
func _update(delta: float) -> void:
	if update_timer(delta):
		change_state(fsm.states.idle)
