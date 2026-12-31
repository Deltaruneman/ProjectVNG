extends EnemyCharacter
signal defeated
signal phase_changed(phase: int)

const ANIMATIONS := preload("res://scenes/enemies/demon_slime/animations.gd")
const WARNING := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const BULLET := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")
const PROJECTILE_SCRIPT := preload("res://scenes/enemies/evolved/elite_projectile.gd")
const BOSS_HAZARD := preload("res://scenes/enemies/arcane/boss_hazard.gd")
const SPELL := preload("res://scenes/enemies/spell_fx.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")

@export var attack_range := 5.2
@export var attack_cooldown := 0.95

var phase := 1
var state: StringName = &"idle"
var action: StringName = &"attack"
var cooldown := 0.8
var attack_direction := Vector3.LEFT
var attack_target := Vector3.ZERO
var attack_count := 0
var _windup := 0.0
var _warning: MeshInstance3D
var _extra_warnings: Array[MeshInstance3D] = []
var _combo_left := 0
var _impacted := false
var _frozen_animation := false
var _death_started := false
var _death_emitted := false
var _safety: RefCounted
var _owned: Array[Node3D] = []
var _leap_elapsed := 0.0
var _leap_duration := 0.72
var _leap_start := Vector3.ZERO
var _leap_end := Vector3.ZERO
var _sprite_base_y := 0.03


func _ready() -> void:
	damage_stagger_enabled = false
	anim_player.add_animation_library("", ANIMATIONS.build())
	add_to_group("bosses")
	super._ready()
	if sprite != null:
		_sprite_base_y = sprite.position.y
	# This boss has a dedicated centered HP bar; keep the generic mob bar off its art.
	$EnemyHealthBar.queue_free()
	_safety = preload("res://scenes/enemies/enemy_tactics.gd").new(self)
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("idle")
	var hud := preload("res://scenes/enemies/demon_slime/hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)


func _has_target() -> bool:
	return is_instance_valid(found_player) and found_player.health > 0 and absf(found_player.global_position.y - global_position.y) < 1.5 and (_combat_room == null or is_player_in_combat_room(found_player))


func _physics_process(delta: float) -> void:
	if state == &"death":
		return
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation = true
		return
	if _frozen_animation:
		_frozen_animation = false
		if state != &"windup":
			anim_player.play()
	cooldown = maxf(0.0, cooldown - delta)
	stop_horizontal()
	if state == &"windup":
		if is_instance_valid(_warning):
			_warning.advance(delta)
		for extra in _extra_warnings:
			if is_instance_valid(extra):
				extra.advance(delta)
		if not _has_target():
			_cancel_attack()
			_play(&"idle")
		else:
			_windup -= delta
			if _windup <= 0.0:
				_clear_extra_warnings()
				if action == &"flame_leap":
					_leap_elapsed = 0.0
				_play(action)
	elif state == &"flame_leap":
		if is_instance_valid(_warning):
			_warning.advance(delta)
		if _leap_elapsed < _leap_duration:
			_leap_elapsed = minf(_leap_duration, _leap_elapsed + delta)
			var t := _leap_elapsed / maxf(_leap_duration, 0.01)
			var next_pos := _leap_start.lerp(_leap_end, t)
			var step := Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
			if not test_move(global_transform, step):
				global_position.x = next_pos.x
				global_position.z = next_pos.z
			elif is_instance_valid(_warning):
				_warning.global_position = Vector3(global_position.x, global_position.y + 0.06, global_position.z)
			if sprite != null:
				sprite.position.y = _sprite_base_y + sin(t * PI) * 2.4
			if _leap_elapsed >= _leap_duration and is_instance_valid(_warning):
				_warning.global_position = Vector3(global_position.x, global_position.y + 0.06, global_position.z)
		elif sprite != null:
			sprite.position.y = _sprite_base_y
	elif state in [&"attack", &"magma_breath", &"inferno_slam"]:
		if is_instance_valid(_warning):
			_warning.advance(delta)
	elif state in [&"idle", &"walk"]:
		if sprite != null:
			sprite.position.y = _sprite_base_y
		if _has_target():
			var offset: Vector3 = found_player.global_position - global_position
			offset.y = 0.0
			_face(offset)
			var dist := offset.length()
			var ranged_engage := 10.5 if cooldown <= 0.0 else attack_range
			if dist <= ranged_engage and combat_line_clear(found_player.global_position):
				if cooldown <= 0.0:
					begin_attack()
				else:
					_play(&"idle")
			else:
				var speed := movement_speed * (1.28 if phase == 2 else 1.08)
				var desired := combat_approach_direction(found_player.global_position, delta)
				var safe: Vector3 = _safety.safe_direction(desired, speed * delta + 0.4)
				velocity.x = safe.x * speed
				velocity.z = safe.z * speed
				_play(&"walk")
		else:
			_play(&"idle")
	_update_movement(delta)


func _face(offset: Vector3) -> void:
	# Supplied blade/face point left; keep the same foot pivot in every row.
	sprite.flip_h = offset.x > 0.0


func begin_attack(forced_action: StringName = &"") -> void:
	if state not in [&"idle", &"walk"] or not _has_target() or is_skill_frozen():
		return
	var offset: Vector3 = found_player.global_position - global_position
	offset.y = 0.0
	var dist := offset.length()
	var chosen := forced_action
	if chosen == &"":
		if dist > attack_range:
			chosen = &"flame_leap" if attack_count % 2 == 0 else &"magma_breath"
		else:
			match attack_count % 4:
				1: chosen = &"inferno_slam"
				2: chosen = &"magma_breath"
				3: chosen = &"flame_leap"
				_: chosen = &"attack"
	if chosen == &"attack":
		_start_cleave(1 if phase == 2 else 0)
	else:
		_start_skill(chosen)


func _impact_delay(clip_name: StringName) -> float:
	var speed := 1.15 if phase == 2 else 1.0
	match clip_name:
		&"flame_leap":
			return 0.72 / speed
		&"magma_breath":
			return 0.56 / speed
		&"inferno_slam":
			return 0.82 / speed
		_:
			return 1.0 / speed


func _start_cleave(remaining: int) -> void:
	_combo_left = remaining
	action = &"attack"
	attack_count += 1
	_impacted = false
	attack_target = found_player.global_position
	attack_direction = attack_target - global_position
	attack_direction.y = 0.0
	attack_direction = attack_direction.normalized()
	if attack_direction.is_zero_approx():
		attack_direction = Vector3.LEFT
	_face(attack_direction)
	state = &"windup"
	_windup = 0.30 if phase == 2 else 0.38
	stop_horizontal()
	anim_player.pause()
	_clear_warning()
	_warning = WARNING.new()
	_warning.name = "CleaveWarning"
	_warning.set_duration(_windup + _impact_delay(&"attack"))
	_warning.setup_sector(attack_range, acos(0.15), Color(1.0, 0.45, 0.12))
	add_child(_warning)
	_warning.top_level = true
	_warning.global_transform = Transform3D(Basis(Vector3.UP, atan2(attack_direction.x, attack_direction.z)), global_position + Vector3.UP * 0.06)


func _start_skill(next_action: StringName) -> void:
	_combo_left = 0
	action = next_action
	attack_count += 1
	_impacted = false
	attack_target = found_player.global_position
	attack_direction = attack_target - global_position
	attack_direction.y = 0.0
	attack_direction = attack_direction.normalized()
	if attack_direction.is_zero_approx():
		attack_direction = Vector3.LEFT
	_face(attack_direction)
	state = &"windup"
	_windup = 0.44 if phase == 2 else 0.54
	stop_horizontal()
	anim_player.pause()
	_clear_warning()
	var total_dur := _windup + _impact_delay(action)
	_warning = WARNING.new()
	_warning.name = "SkillWarning_" + str(action)
	_warning.set_duration(total_dur)
	match action:
		&"flame_leap":
			_leap_start = global_position
			_leap_end = _safe_leap_destination(attack_target)
			_warning.setup_ring(3.5, Color(1.0, 0.32, 0.08))
		&"magma_breath":
			_warning.setup_sector(12.0, deg_to_rad(37.0 if phase == 2 else 25.0), Color(1.0, 0.56, 0.14))
		&"inferno_slam":
			_warning.setup_ring(4.2, Color(1.0, 0.24, 0.08))
	add_child(_warning)
	_warning.top_level = true
	if action == &"flame_leap":
		_warning.global_transform = Transform3D(Basis.IDENTITY, _leap_end + Vector3.UP * 0.06)
		var leap_vec := Vector3(_leap_end.x - _leap_start.x, 0.0, _leap_end.z - _leap_start.z)
		var leap_dist := leap_vec.length()
		if leap_dist > 0.6:
			var lane := WARNING.new()
			lane.name = "LeapPathWarning"
			lane.setup_rectangle(1.5, leap_dist, Color(1.0, 0.52, 0.14))
			lane.set_duration(_windup)
			add_child(lane)
			lane.top_level = true
			var leap_dir := leap_vec / leap_dist
			lane.global_transform = Transform3D(Basis(Vector3.UP, atan2(leap_dir.x, leap_dir.z)), _leap_start + leap_dir * leap_dist * 0.5 + Vector3.UP * 0.055)
			_extra_warnings.append(lane)
	else:
		_warning.global_transform = Transform3D(Basis(Vector3.UP, atan2(attack_direction.x, attack_direction.z)), global_position + Vector3.UP * 0.06)
	SPELL.play(self, SPELL.CHARGE, global_position + Vector3.UP * 1.4, 3.4, Color("ff8038"), _windup)


func _safe_leap_destination(desired: Vector3) -> Vector3:
	var offset := desired - global_position
	offset.y = 0.0
	if offset.length() > 8.0:
		offset = offset.normalized() * 8.0
	var candidate := global_position + offset
	var ray := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 1.2, candidate - Vector3.UP * 1.6, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty() and absf(floor_hit.position.y - global_position.y) <= 0.65:
		return Vector3(floor_hit.position.x, global_position.y, floor_hit.position.z)
	return global_position


func cleave_impact() -> void:
	if state != &"attack" or _impacted or health <= 0 or is_skill_frozen():
		return
	_impacted = true
	_clear_warning()
	BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.25, attack_direction, attack_range * 1.6, Color("ff8840"))
	BattleFX.skill_hit(self, global_position + Vector3.UP + attack_direction * 1.6, "fire", attack_direction)
	BattleFX.camera_impulse(self, 0.055, 0.14)
	if not _has_target():
		return
	var offset: Vector3 = found_player.global_position - global_position
	offset.y = 0.0
	if offset.length() > attack_range or (offset.length() > 0.25 and attack_direction.dot(offset.normalized()) < 0.15):
		return
	if not combat_line_clear(found_player.global_position):
		return
	found_player.get_node("Direction/HurtArea3D").take_damage(offset.normalized(), attack_damage, self)


func leap_impact() -> void:
	if state != &"flame_leap" or _impacted or health <= 0 or is_skill_frozen():
		return
	_impacted = true
	_clear_warning()
	if sprite != null:
		sprite.position.y = _sprite_base_y
	BattleFX.play_skill_sound(self, "heavy_contact")
	Impact.floor_burst(self, Impact.FRACTURE, global_position, 3.5, Color("ff8236"))
	BattleFX.boss_fx(self, "bosses/slime-magma-wave", global_position + Vector3.UP * 0.08, 6.4, Color.WHITE, false, 1.1)
	BattleFX.camera_impulse(self, 0.09, 0.22)
	if _has_target():
		var offset: Vector3 = found_player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= 3.5 and combat_line_clear(found_player.global_position):
			var push := offset.normalized() if offset.length() > 0.05 else attack_direction
			found_player.get_node("Direction/HurtArea3D").take_damage(push, attack_damage * 1.25, self)


func breath_impact() -> void:
	if state != &"magma_breath" or _impacted or health <= 0 or is_skill_frozen():
		return
	_impacted = true
	_clear_warning()
	_owned = _owned.filter(func(n): return is_instance_valid(n))
	var count := 5 if phase == 2 else 3
	var spread_deg := 16.0 if phase == 2 else 19.0
	var speed := 9.0
	var volley_contacts: Dictionary = {}
	for i in count:
		var angle := deg_to_rad((float(i) - float(count - 1) * 0.5) * spread_deg)
		var ray_dir := attack_direction.rotated(Vector3.UP, angle)
		var bullet := BULLET.instantiate() as RigidBody3D
		bullet.set_script(PROJECTILE_SCRIPT)
		bullet.set("lifetime", 12.0 / maxf(speed * projectile_speed_scale, 1.0))
		get_parent().add_child(bullet)
		bullet.global_position = global_position + Vector3.UP * 1.25 + ray_dir * 0.8
		bullet.linear_velocity = ray_dir * speed * projectile_speed_scale
		var hit := bullet.get_node("HitArea3D") as HitArea3D
		hit.damage = attack_damage
		hit.contact_filter = func(area: Area3D) -> bool:
			var id := area.get_instance_id()
			if volley_contacts.has(id):
				bullet.call_deferred("_consume")
				return false
			volley_contacts[id] = true
			return true
		var old_spr := bullet.get_node_or_null("Sprite3D")
		if old_spr != null:
			old_spr.hide()
		var fire_spr := BattleFX.attach_pixelfx_sprite(bullet, "fire/fireball", 2.1, 0.0, Color.WHITE, true)
		if fire_spr != null:
			fire_spr.flip_h = ray_dir.x < 0.0
		register_projectile(bullet)
		_owned.append(bullet)
	BattleFX.camera_impulse(self, 0.045, 0.12)


func eruption_impact() -> void:
	if state != &"inferno_slam" or _impacted or health <= 0 or is_skill_frozen():
		return
	_impacted = true
	_clear_warning()
	BattleFX.play_skill_sound(self, "fire_impact", -0.18)
	Impact.floor_burst(self, Impact.FRACTURE, global_position, 4.2, Color("ff5726"), 1.25)
	Impact.lance(self, global_position, 4.0, Color("ffbb47"))
	BattleFX.boss_fx(self, "bosses/slime-magma-wave", global_position + Vector3.UP * 0.08, 6.8, Color.WHITE, false, 1.1)
	BattleFX.camera_impulse(self, 0.085, 0.22)
	# Immediate close-range slam damage
	if _has_target():
		var offset: Vector3 = found_player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= 4.2 and combat_line_clear(found_player.global_position):
			found_player.get_node("Direction/HurtArea3D").take_damage(offset.normalized() if offset.length() > 0.05 else attack_direction, attack_damage, self)
	# Spawn radial magma pillar hazards + one aimed under player
	var count := 6 if phase == 2 else 4
	for i in count:
		var a := TAU * float(i) / float(count) + float(attack_count) * 0.35
		var pt := global_position + Vector3(cos(a) * 4.4, 0.0, sin(a) * 4.4)
		_spawn_magma_hazard(pt, 1.75, 0.56, float(i) * 0.08)
	if _has_target():
		_spawn_magma_hazard(found_player.global_position, 1.8, 0.62, 0.22)


func _spawn_magma_hazard(point: Vector3, radius: float, warn_time: float, delay: float) -> void:
	_owned = _owned.filter(func(n): return is_instance_valid(n))
	if _owned.size() >= 12:
		return
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.9, point - Vector3.UP * 1.4, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or absf(floor_hit.position.y - global_position.y) > 0.65:
		return
	var hazard := Node3D.new()
	hazard.set_script(BOSS_HAZARD)
	hazard.source = self
	hazard.radius = radius
	hazard.damage = attack_damage * 1.1
	hazard.warning_time = warn_time
	hazard.delay = delay
	hazard.tint = Color("ff6a24")
	hazard.fx_id = "bosses/slime-magma-wave"
	hazard.fx_width = 4.2
	get_parent().add_child(hazard)
	hazard.global_position = floor_hit.position + Vector3.UP * 0.05
	_owned.append(hazard)


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	if health <= 0 or invincible or damage <= 0:
		return
	take_damage(damage)
	if health <= 0:
		_die()
	elif phase == 1 and health <= max_health * 0.5:
		phase = 2
		sprite.modulate = Color(1.0, 0.76, 0.55, 1.0)
		sprite.set_meta(&"vfx_base_modulate", sprite.modulate)
		BattleFX.boss_fx(self, "bosses/slime-magma-wave", global_position + Vector3.UP * 0.08, 6.2, Color.WHITE, false, 1.2)
		phase_changed.emit(phase)


func _enter_parry_hurt(_direction: Vector3) -> void:
	if health <= 0:
		return
	_cancel_attack()
	cooldown = 1.0
	_play(&"hurt")


func _cancel_attack() -> void:
	_clear_warning()
	_combo_left = 0
	_impacted = true
	_windup = 0.0
	_leap_elapsed = _leap_duration
	if sprite != null:
		sprite.position.y = _sprite_base_y
	stop_horizontal()


func _clear_extra_warnings() -> void:
	for extra in _extra_warnings:
		if is_instance_valid(extra):
			extra.queue_free()
	_extra_warnings.clear()


func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
	_warning = null
	_clear_extra_warnings()


func _clear_owned() -> void:
	for child in _owned:
		if not is_instance_valid(child):
			continue
		if "_reflected" in child and child.get("_reflected"):
			continue
		child.queue_free()
	_owned.clear()


func _die() -> void:
	if _death_started:
		return
	_death_started = true
	_cancel_attack()
	_clear_owned()
	stop_move()
	movement_enabled = false
	$Direction/HurtArea3D.set_deferred("collision_layer", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	# A stun may have paused AnimationPlayer; death always owns its final 22 frames.
	anim_player.speed_scale = 1.0
	_play(&"death")


func _play(next: StringName) -> void:
	if state == next:
		return
	state = next
	anim_player.speed_scale = 1.15 if phase == 2 and next not in [&"idle", &"walk", &"death", &"hurt"] else 1.0
	anim_player.play(next)


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		if not _death_emitted:
			_death_emitted = true
			_drop_exp_points(10, "mini_boss:demon_slime_b1")
			gold_drop = 55
			exp_point_drop = 10
			_drop_gold_coins()
			exp_point_drop = 0
			defeated.emit()
		queue_free()
	elif state != &"death":
		_clear_warning()
		if sprite != null:
			sprite.position.y = _sprite_base_y
		if animation == &"attack" and _combo_left > 0 and _has_target():
			_start_cleave(_combo_left - 1)
		else:
			cooldown = maxf(cooldown, attack_cooldown * (0.68 if phase == 2 else 1.0))
			_play(&"idle")


func _exit_tree() -> void:
	_clear_warning()
	_clear_owned()
