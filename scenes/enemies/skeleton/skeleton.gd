extends EnemyCharacter

const BULLET_SCENE := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")

@export var ranged: bool = false
@export var attack_range: float = 1.5
@export var attack_cooldown: float = 0.8

var state: StringName = &"idle"
var cooldown: float = 0.0
var attack_target: Vector3
var attack_direction := Vector3.FORWARD
var tactics: RefCounted
var _frozen_animation := false
## One brief retaliation opportunity after recovering; damage, parry and skill stun still work.
var retaliation := 0.0


func _ready() -> void:
	super._ready()
	tactics = preload("res://scenes/enemies/enemy_tactics.gd").new(self)
	setup_heavy_attack()
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("idle")


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	retaliation = maxf(0.0, retaliation - delta)
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation = true
		return
	if _frozen_animation:
		_frozen_animation = false
		if state != &"windup":
			anim_player.play()
	if tactics.update(delta):
		_update_movement(delta)
		return
	if update_heavy_attack(state in [&"idle", &"walk"], attack_range):
		_update_movement(delta)
		return
	if state == &"idle" or state == &"walk":
		stop_horizontal()
		if is_instance_valid(found_player) and found_player.health > 0:
			var offset := found_player.global_position - global_position
			offset.y = 0.0
			if absf(offset.x) > 0.01:
				sprite.flip_h = offset.x < 0.0
			if offset.length() <= attack_range and absf(found_player.global_position.y - global_position.y) < 1.5 and combat_line_clear(found_player.global_position):
				if cooldown <= 0.0:
					attack_target = found_player.global_position + Vector3.UP * 0.7
					attack_direction = offset.normalized()
					if ranged:
						_play(&"attack")
					else:
						tactics.begin(offset)
				else:
					_play(&"idle")
			elif not ranged or has_wave_pursuit():
				if not ranged and absf(found_player.global_position.y - global_position.y) < 1.5 and cooldown <= 0.0 and offset.length() <= attack_range + 2.6 and combat_line_clear(found_player.global_position):
					attack_direction = offset.normalized()
					attack_target = found_player.global_position
					tactics.begin(offset)
					return
				var approach := combat_approach_direction(found_player.global_position, delta)
				velocity.x = approach.x * movement_speed
				velocity.z = approach.z * movement_speed
				_play(&"idle" if approach.is_zero_approx() else &"walk")
			else:
				_play(&"idle")
		else:
			_play(&"walk" if tactics.patrol() else &"idle")
	_update_movement(delta)


func _play(next: StringName) -> void:
	if state == next:
		return
	state = next
	anim_player.play(state)


# Called once by the attack animation, at the impact/cast frame.
func attack() -> void:
	if state != &"attack" or health <= 0 or is_skill_frozen():
		return
	if not is_instance_valid(found_player) or found_player.health <= 0:
		return
	if ranged:
		if not can_cast_at(found_player, attack_range):
			return
		var bullet := BULLET_SCENE.instantiate() as RigidBody3D
		get_tree().current_scene.add_child(bullet)
		bullet.global_position = global_position + Vector3.UP * 0.7
		bullet.linear_velocity = bullet.global_position.direction_to(attack_target) * 7.0 * projectile_speed_scale
		bullet.get_node("HitArea3D").damage = basic_attack_damage()
		register_projectile(bullet)
	else:
		if tactics != null:
			tactics.clear_slash_warning()
		var slash_reach := attack_range * 1.18
		BattleFX.enemy_cleave(self, global_position + Vector3.UP * 0.85, attack_direction, slash_reach * 1.45)
		var offset := found_player.global_position - global_position
		if (Vector2(offset.x, offset.z).length() < 0.25 or attack_direction.dot(Vector3(offset.x, 0, offset.z).normalized()) > 0.05) and Vector2(offset.x, offset.z).length() <= slash_reach and absf(offset.y) < 1.5 and combat_line_clear(found_player.global_position):
			var hurt_area := found_player.get_node_or_null("Direction/HurtArea3D")
			if hurt_area != null:
				offset.y = 0.0
				hurt_area.take_damage(offset.normalized(), basic_attack_damage(), self)


func _can_stagger_from_damage() -> bool:
	if state in [&"hurt", &"attack"] or (state == &"windup" and retaliation > 0.0):
		return false
	return super._can_stagger_from_damage()


func _on_hurt_area_3d_hurt(hit_direction: Vector3, damage: float) -> void:
	if state == &"death" or is_heavy_attack_winding_up():
		return
	var stagger := _can_stagger_from_damage()
	take_damage(damage)
	if not stagger and health > 0:
		return
	tactics.cancel()
	stop_horizontal()
	if health <= 0:
		$Direction/HurtArea3D.set_deferred("collision_layer", 0)
		$CollisionShape3D.set_deferred("disabled", true)
		movement_enabled = false
		_play(&"death")
	else:
		velocity.x = hit_direction.x * 2.0
		velocity.z = hit_direction.z * 2.0
		state = &"hurt"
		_play_damage_flinch()


func _enter_parry_hurt(hit_direction: Vector3) -> void:
	tactics.cancel()
	velocity.x = hit_direction.x * 2.0
	velocity.z = hit_direction.z * 2.0
	_play(&"hurt")


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		queue_free()
	elif animation in [&"attack", HEAVY_ATTACK_ANIMATION, &"hurt"]:
		if tactics != null:
			tactics.clear_slash_warning()
		anim_player.speed_scale = 1.0
		stop_horizontal()
		if animation != &"hurt":
			cooldown = attack_cooldown
			retaliation = 0.0
		else:
			retaliation = 1.8
		_play(&"idle")
