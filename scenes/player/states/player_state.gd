class_name PlayerState
extends FSMState

const PLAYER_HIT_FX := preload("res://scenes/player/battle_vfx.gd")

func _enter() -> void:
	pass

func _exit() -> void:
	pass

func _update(delta: float) -> void:
	pass

func move_by_input(speed_scale: float = 1.0) -> bool:
	var input: Vector3 = obj.get_camera_movement_input()
	if input.length() <= 0.1 or obj.encounter_move_multiplier <= 0.0:
		obj.stop_horizontal()
		return false
	obj.face_movement(input)
	var speed: float = obj.movement_speed * speed_scale * obj.encounter_move_multiplier
	obj.velocity.x = speed * input.x
	obj.velocity.z = speed * input.z
	return true

#Control moving and changing state to run
#Return true if moving
func control_moving() -> bool:
	var is_moving := move_by_input()
	if is_moving and obj.is_on_floor():
		change_state(fsm.states.run)
	return is_moving

#Control jumping
#Return true if jumping
func control_jump() -> bool:
	#If jump is pressed change to jump state and return true
	if Input.is_action_just_pressed("jump") and obj.is_on_floor() and obj.encounter_move_multiplier > 0.0:
		if obj.can_start_ground_jump():
			obj.jump()
			change_state(fsm.states.jump)
			return true
	return false

#Control attack
#Return true if attacking
func control_attack() -> bool:
	var player := obj as Player
	if not Input.is_action_just_pressed("dash") and not Input.is_action_just_pressed("parry") \
			and player != null and player.health > 0 and not player.is_talking and not player.stamina_exhausted \
			and player.wants_normal_attack() and not player._is_gameplay_menu_open() \
			and GameManager.inventory.id_for_slot("main") != "":
		change_state(fsm.states.attack)
		return true
	return false

#Control dash (Shift)
#Return true if dashing
func control_dash() -> bool:
	if Input.is_action_just_pressed("dash") and obj.dash_cooldown_timer <= 0.0 and obj.encounter_move_multiplier > 0.0:
		if not obj.try_spend_stamina(Player.STAMINA_DASH_COST):
			return false
		obj._cancel_skill_aim()
		change_state(fsm.states.dash)
		return true
	return false

func take_damage(damage: float = 1.0) -> void:
	if obj.invincible:
		return
	# Đang trong khung parry -> gạt đòn, không mất máu
	if obj.parrying and fsm.states.has("parry") and fsm.states.parry.try_parry():
		return
	if damage > 0:
		PLAYER_HIT_FX.play_skill_sound(obj, "player_hit")
	var hp_damage: float = obj.absorb_potion_damage(obj.absorb_passive_ward(damage))
	if damage > 0 and hp_damage == 0:
		return
	if hp_damage > 0:
		PLAYER_HIT_FX.camera_impulse(obj, 0.13 if hp_damage >= 1.8 else 0.095, 0.22 if hp_damage >= 1.8 else 0.16)
		PLAYER_HIT_FX.camera_kick(obj, obj.hurt_push_direction, 0.12 if hp_damage >= 1.8 else 0.075, 0.14)
		PLAYER_HIT_FX.hit_flash_and_squash(obj, obj.hurt_push_direction, hp_damage >= 1.8)
	obj.take_damage(hp_damage)
	if hp_damage > 0.0:
		preload("res://scenes/player/combat_screen.gd").play(obj, clampf(hp_damage / 4.0, 0.6, 1.0))
	if obj.health <= 0 :
		change_state(fsm.states.dead)
	else:
		change_state(fsm.states.hurt)

#Control parry
#Return true if parrying
func control_parry(queued: bool = false) -> bool:
	if (queued or Input.is_action_just_pressed("parry")) and obj.parry_cooldown_timer <= 0.0 and obj.is_on_floor():
		if not obj.try_spend_stamina(Player.STAMINA_PARRY_COST):
			return false
		obj._cancel_skill_aim()
		change_state(fsm.states.parry)
		return true
	return false

func finish_defense() -> void:
	# A fully paid dodge or guard completes before the exhaustion penalty.
	if obj.stamina <= 0.0001:
		obj._begin_stamina_exhaustion()
	else:
		change_state(fsm.states.idle if obj.is_on_floor() else fsm.states.fall)

func control_carry() -> bool:
	if Input.is_action_just_pressed("carry"):
		print("mang")
		change_state(fsm.states.carry)
		return true
	return false
