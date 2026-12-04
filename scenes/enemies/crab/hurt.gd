extends EnemyState


# Called when the node enters the scene tree for the first time.
func _enter() -> void:
	if obj.has_hurt_animation():
		obj.change_animation("hurt")
	else:
		obj.stop_move()
	timer = 0.2
func _exit() -> void:
	obj.stop_horizontal()
func _update(delta: float) -> void:
	if update_timer(delta):
		if obj.health <= 0:
			change_state(fsm.states.dead)
		else:
			change_state(fsm.default_state)
func take_damage (_damage_dir: Vector3, damage: float)-> void:
	# Keep the current flinch timer; independent hits still remove HP.
	if obj.health <= 0:
		return
	obj.take_damage(damage)
	if obj.health <= 0:
		change_state(fsm.states.dead)
