extends EnemyCharacter
signal defeated
signal phase_changed(phase: int)

const ANIMATIONS := preload("res://scenes/enemies/demon_slime/animations.gd")
const WARNING := preload("res://scenes/enemies/castle/boss_telegraph.gd")
@export var attack_range := 4.8
@export var attack_cooldown := 1.1
var phase := 1
var state: StringName = &"idle"
var cooldown := 0.8
var attack_direction := Vector3.LEFT
var attack_count := 0
var _windup := 0.0
var _warning: MeshInstance3D
var _combo_left := 0
var _impacted := false
var _frozen_animation := false
var _death_started := false
var _death_emitted := false
var _safety: RefCounted

func _ready() -> void:
	damage_stagger_enabled = false
	anim_player.add_animation_library("", ANIMATIONS.build())
	add_to_group("bosses")
	super._ready()
	# This boss has a dedicated centered HP bar; keep the generic mob bar off its art.
	$EnemyHealthBar.queue_free()
	_safety = preload("res://scenes/enemies/enemy_tactics.gd").new(self)
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("idle")
	var hud := preload("res://scenes/enemies/demon_slime/hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)

func _has_target() -> bool:
	return is_instance_valid(found_player) and found_player.health > 0 and absf(found_player.global_position.y - global_position.y) < 1.5 and is_player_in_combat_room(found_player)

func _physics_process(delta: float) -> void:
	if state == &"death": return
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation = true
		return
	if _frozen_animation:
		_frozen_animation = false
		if state != &"windup": anim_player.play()
	cooldown = maxf(0, cooldown - delta)
	stop_horizontal()
	if state == &"windup":
		if is_instance_valid(_warning): _warning.advance(delta)
		if not _has_target():
			_cancel_attack()
			_play(&"idle")
		else:
			_windup -= delta
			if _windup <= 0:
				_clear_warning()
				_play(&"attack")
	elif state in [&"idle", &"walk"]:
		if _has_target():
			var offset: Vector3 = found_player.global_position - global_position
			offset.y = 0
			_face(offset)
			if offset.length() <= attack_range and combat_line_clear(found_player.global_position):
				if cooldown <= 0: begin_attack()
				else: _play(&"idle")
			else:
				var speed := movement_speed * (1.2 if phase == 2 else 1.0)
				var desired := combat_approach_direction(found_player.global_position, delta)
				var safe: Vector3 = _safety.safe_direction(desired, speed * delta + 0.4)
				velocity.x = safe.x * speed
				velocity.z = safe.z * speed
				_play(&"walk")
		else: _play(&"idle")
	_update_movement(delta)

func _face(offset: Vector3) -> void:
	# Supplied blade/face point left; keep the same foot pivot in every row.
	sprite.flip_h = offset.x > 0

func begin_attack() -> void:
	if state not in [&"idle", &"walk"] or not _has_target() or is_skill_frozen(): return
	_start_cleave(1 if phase == 2 else 0)

func _start_cleave(remaining: int) -> void:
	_combo_left = remaining
	attack_count += 1
	_impacted = false
	attack_direction = found_player.global_position - global_position
	attack_direction.y = 0
	attack_direction = attack_direction.normalized()
	if attack_direction.is_zero_approx(): attack_direction = Vector3.LEFT
	_face(attack_direction)
	state = &"windup"
	_windup = 0.36 if phase == 2 else 0.44
	stop_horizontal()
	anim_player.pause()
	_clear_warning()
	_warning = WARNING.new()
	_warning.name = "CleaveWarning"
	_warning.set_duration(_windup)
	_warning.setup_sector(attack_range, acos(0.45), Color(1, 0.5, 0.12))
	add_child(_warning)
	_warning.top_level = true
	_warning.global_transform = Transform3D(Basis(Vector3.UP, atan2(attack_direction.x, attack_direction.z)), global_position + Vector3.UP * 0.06)

func cleave_impact() -> void:
	if state != &"attack" or _impacted or health <= 0 or is_skill_frozen(): return
	_impacted = true
	BattleFX.skill_hit(self,global_position + Vector3.UP + attack_direction*1.25,"fire",attack_direction)
	if not _has_target(): return
	var offset: Vector3 = found_player.global_position - global_position
	offset.y = 0
	if offset.length() > attack_range or (offset.length() > 0.1 and attack_direction.dot(offset.normalized()) < 0.45): return
	if not combat_line_clear(found_player.global_position): return
	found_player.get_node("Direction/HurtArea3D").take_damage(offset.normalized(), attack_damage, self)

func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	if health <= 0 or invincible or damage <= 0: return
	take_damage(damage)
	if health <= 0:
		_die()
	elif phase == 1 and health <= max_health * 0.5:
		phase = 2
		sprite.modulate = Color(1, 0.76, 0.55, 1)
		phase_changed.emit(phase)

func _enter_parry_hurt(_direction: Vector3) -> void:
	if health <= 0: return
	_cancel_attack()
	cooldown = 1.1
	_play(&"hurt")

func _cancel_attack() -> void:
	_clear_warning()
	_combo_left = 0
	_impacted = true
	_windup = 0
	stop_horizontal()

func _clear_warning() -> void:
	if is_instance_valid(_warning): _warning.queue_free()
	_warning = null

func _die() -> void:
	if _death_started: return
	_death_started = true
	_cancel_attack()
	stop_move()
	movement_enabled = false
	$Direction/HurtArea3D.set_deferred("collision_layer", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	# A stun may have paused AnimationPlayer; death always owns its final22frames.
	anim_player.speed_scale = 1.0
	_play(&"death")

func _play(next: StringName) -> void:
	if state == next: return
	state = next
	anim_player.play(next)

func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		if not _death_emitted:
			_death_emitted = true
			_drop_exp_points(10, "mini_boss:demon_slime_b1")
			defeated.emit()
		queue_free()
	elif state != &"death":
		if animation == &"attack" and _combo_left > 0 and _has_target():
			_start_cleave(_combo_left - 1)
		else:
			cooldown = maxf(cooldown, attack_cooldown * (0.7 if phase == 2 else 1.0))
			_play(&"idle")

func _exit_tree() -> void:
	_clear_warning()
