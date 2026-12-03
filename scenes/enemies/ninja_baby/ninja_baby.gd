extends "res://scenes/enemies/skeleton/skeleton.gd"

const TELEPORT_COOLDOWN := 4.0
const ESCAPE_DISTANCE := 3.0

# Hilt and tip for source frames 04–06 of each sword animation.
const BLADE := {
	&"attack": [Vector4(43, 42, 82, 25), Vector4(43, 38, 75, 15), Vector4(43, 37, 72, 15)],
	&"attack2": [Vector4(42, 30, 63, 53), Vector4(43, 33, 61, 54), Vector4(43, 35, 61, 54)],
	&"attack3": [Vector4(42, 31, 64, 6), Vector4(42, 28, 59, 3), Vector4(42, 28, 59, 3)],
}
const SWINGS := [&"attack", &"attack2", &"attack3"]
var next_swing := 0
var swing_hit := false
var blade_shape := CapsuleShape3D.new()
var escape_used := false
var escaping := false
var separation := Vector3.ZERO

var recent_melee := 0.0
var retreat_blink := false
var melee_source: HitArea3D

var _room_trigger: CollisionShape3D
var attack_direction := Vector3.FORWARD
var paused_by_freeze := false
var illusion := false
var split_used := false
var splitting := false
var ambushing := false
var teleport_timer := TELEPORT_COOLDOWN
var copies: Array[Node3D] = []


func _ready() -> void:
	super._ready()
	var ancestor := get_parent()
	while ancestor != null and not ancestor is BasementRoom:
		ancestor = ancestor.get_parent()
	if ancestor != null:
		var trigger := ancestor.get_node_or_null("Trigger/CollisionShape3D") as CollisionShape3D
		if trigger != null and trigger.shape is BoxShape3D:
			_room_trigger = trigger
	blade_shape.radius = 0.10
	anim_player.animation_started.connect(_select_swing)
	_play(&"teleport_in")


func _physics_process(delta: float) -> void:
	if is_instance_valid(_room_trigger):
		var player := get_tree().get_first_node_in_group("player") as Player
		if is_instance_valid(player):
			var local := _room_trigger.to_local(player.global_position).abs()
			var half_size := (_room_trigger.shape as BoxShape3D).size * 0.5
			found_player = player if local.x <= half_size.x and local.z <= half_size.z and local.y <= half_size.y + 1.5 else null
	if is_skill_frozen():
		if anim_player.is_playing():
			anim_player.pause()
			paused_by_freeze = true
		return
	if paused_by_freeze:
		paused_by_freeze = false
		anim_player.play()
	recent_melee = maxf(0.0, recent_melee - delta)
	if not illusion and _target_alive():
		var weapon := found_player.get_node_or_null("Direction/HitArea3D") as HitArea3D
		if weapon != melee_source:
			if is_instance_valid(melee_source):
				melee_source.hitted.disconnect(_on_weapon_contact)
			melee_source = weapon
			if melee_source != null:
				melee_source.hitted.connect(_on_weapon_contact)
	if state == &"attack":
		if illusion:
			var lunge := _safe_step(attack_direction) * 6.5 if anim_player.current_animation_position < 0.18 else Vector3.ZERO
			velocity.x = lunge.x
			velocity.z = lunge.z
		attack()
	if state == &"teleport_in" and not separation.is_zero_approx():
		var step: Vector3 = _safe_step(separation)
		velocity.x = step.x * movement_speed
		velocity.z = step.z * movement_speed
		sprite.flip_h = separation.x < 0
		_update_movement(delta)
		return
	teleport_timer = maxf(0.0, teleport_timer - delta)
	if state == &"relocate":
		_relocate()
	elif not illusion and state in [&"idle", &"walk"] and _target_alive():
		if not escaping and not split_used and health <= 3 and is_instance_valid(_room_trigger):
			if _corner_positions().size() == 4:
				splitting = true
				_start_teleport()
				return
		var away := global_position - found_player.global_position
		away.y = 0.0
		if (escaping or away.length() <= ESCAPE_DISTANCE + 1.0) and absf(global_position.y - found_player.global_position.y) < 1.5:
			if not escaping and teleport_timer <= 0.0 and combat_line_clear(found_player.global_position) and _behind_position().is_finite():
				_start_teleport()
				return
			if not escaping and away.length() >= ESCAPE_DISTANCE:
				stop_horizontal()
				_play(&"idle")
				_update_movement(delta)
				return
			var escape: Vector3 = _safe_step(away.normalized())
			if escape.is_zero_approx():
				escape = _safe_step(away.normalized().rotated(Vector3.UP, PI * 0.5))
				if escape.is_zero_approx():
					escape = _safe_step(away.normalized().rotated(Vector3.UP, -PI * 0.5))
			if not escape.is_zero_approx():
				velocity.x = escape.x * movement_speed
				velocity.z = escape.z * movement_speed
				if absf(escape.x) > 0.05:
					sprite.flip_h = escape.x < 0
				_play(&"walk")
				_update_movement(delta)
				return
	super._physics_process(delta)


func _safe_step(direction: Vector3) -> Vector3:
	if direction.is_zero_approx() or test_move(global_transform, direction * 0.7):
		return Vector3.ZERO
	var ahead := global_position + direction * 0.7
	var ray := PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.5, ahead - Vector3.UP * 0.8, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or absf(floor_hit.position.y - global_position.y) > 0.45:
		return Vector3.ZERO
	return direction


func combat_line_clear(point: Vector3) -> bool:
	var lift := Vector3.UP * 0.7
	var ray := PhysicsRayQueryParameters3D.create(global_position + lift, point + lift, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _target_alive() -> bool:
	return is_instance_valid(found_player) and found_player.health > 0


func _start_teleport() -> void:
	stop_horizontal()
	teleport_timer = TELEPORT_COOLDOWN
	_play(&"teleport_out")


func _behind_position() -> Vector3:
	var point := _landing(found_player.global_position - found_player.forward() * 1.25)
	if point.is_finite():
		var height := Vector3.UP * 0.6
		var ray := PhysicsRayQueryParameters3D.create(found_player.global_position + height, point + height, 1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return Vector3.INF
	return point


# Check the actual floor and inherited body before moving to any destination.
func _landing(point: Vector3) -> Vector3:
	if is_instance_valid(_room_trigger):
		var local := _room_trigger.to_local(point)
		var half_size := (_room_trigger.shape as BoxShape3D).size * 0.5
		if absf(local.x) > half_size.x or absf(local.z) > half_size.z:
			return Vector3.INF
	point.y = global_position.y
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.75, point - Vector3.UP, 1)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.7:
		return Vector3.INF
	var feet: Vector3 = floor_hit.position + Vector3.UP * 0.04
	var body := $CollisionShape3D as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body.shape
	query.transform = body.global_transform
	query.transform.origin += feet - global_position
	query.collision_mask = collision_mask | 2
	query.exclude = [get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		return Vector3.INF
	return feet


func _corner_positions() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var half_size := (_room_trigger.shape as BoxShape3D).size * 0.5
	for x in [-1, 1]:
		for z in [-1, 1]:
			var corner := Vector3(x * half_size.x, 0, z * half_size.z)
			for inset in [0.8, 1.4, 2.0]:
				if inset >= minf(half_size.x, half_size.z) - 0.4:
					break
				var point := _landing(_room_trigger.to_global(corner - Vector3(x, 0, z) * float(inset)))
				if point.is_finite():
					points.append(point)
					break
	return points


func _relocate() -> void:
	ambushing = false
	if _target_alive():
		if retreat_blink:
			var away := global_position - found_player.global_position
			away.y = 0
			away = away.normalized() if not away.is_zero_approx() else -found_player.forward()
			var distance := global_position.distance_squared_to(found_player.global_position)
			var best := global_position
			for angle in [0, 45, -45, 90, -90]:
				for reach in [3.0, 1.5]:
					var point := _landing(global_position + away.rotated(Vector3.UP, deg_to_rad(angle)) * reach)
					if point.is_finite() and point.distance_squared_to(found_player.global_position) > distance and combat_line_clear(point):
						best = point
						distance = point.distance_squared_to(found_player.global_position)
			global_position = best
		elif splitting:
			var corners := _corner_positions()
			if corners.size() == 4:
				var nearest := corners[0]
				for point in corners:
					if point.distance_squared_to(found_player.global_position) < nearest.distance_squared_to(found_player.global_position):
						nearest = point
				global_position = nearest
				split_used = true
				for point in corners:
					if point != nearest:
						_spawn_copy(point)
		else:
			var behind := _behind_position()
			if behind.is_finite() and global_position.distance_to(found_player.global_position) <= ESCAPE_DISTANCE + 1 and combat_line_clear(found_player.global_position):
				global_position = behind
				ambushing = true
	retreat_blink = false
	splitting = false
	_play(&"teleport_in")


func _spawn_copy(point: Vector3, depart := Vector3.ZERO) -> void:
	var copy = (load(scene_file_path) as PackedScene).instantiate()
	copy.illusion = true
	copy.exp_point_drop = 0
	copy.max_health = 1
	copy.attack_damage = 0
	copy.top_level = true
	copy.position = point
	if not depart.is_zero_approx():
		copy.separation = depart
		copy.add_collision_exception_with(self)
		add_collision_exception_with(copy)
	add_child(copy)
	copy.found_player = found_player
	copies.append(copy)


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"defend":
		_play(&"idle")
	elif animation == &"teleport_out":
		if not invincible:
			state = &"relocate"
	elif animation == &"teleport_in":
		separation = Vector3.ZERO
		stop_horizontal()
		if ambushing and _target_alive():
			var offset := found_player.global_position - global_position
			offset.y = 0
			attack_direction = offset.normalized()
			sprite.flip_h = offset.x < 0
			_play(&"attack")
		else:
			_play(&"idle")
		ambushing = false
	else:
		super._on_animation_finished(&"attack" if animation in SWINGS else animation)


func _enter_parry_hurt(hit_direction: Vector3) -> void:
	if invincible:
		return
	splitting = false
	ambushing = false
	retreat_blink = false
	super._enter_parry_hurt(hit_direction)


# HitArea emits this after a confirmed weapon contact. Skills and misses do not arm the guard.
func _on_weapon_contact(area: Area3D) -> void:
	if area != $Direction/HurtArea3D or not _target_alive() or health <= 0 or invincible or escaping or is_skill_frozen():
		return
	if found_player.fsm.current_state != found_player.get_node("States/Attack"):
		return
	if state == &"defend":
		retreat_blink = true
		_start_teleport()
		var counter_direction := global_position.direction_to(found_player.global_position)
		found_player.get_node("Direction/HurtArea3D").take_damage(counter_direction, 0.5, self)
	elif state in [&"idle", &"walk", &"attack", &"hurt", &"windup"]:
		if recent_melee > 0:
			recent_melee = 0
			stop_horizontal()
			_play(&"defend")
		else:
			recent_melee = 1.5


func _select_swing(animation: StringName) -> void:
	if animation != &"attack":
		return
	swing_hit = false
	if _target_alive():
		var offset := found_player.global_position - global_position
		offset.y = 0
		attack_direction = offset.normalized()
	var move: StringName = SWINGS[next_swing]
	next_swing = (next_swing + 1) % SWINGS.size()
	if move != animation:
		anim_player.play(move)


func _blade_point(x: float, y: float) -> Vector3:
	return sprite.global_position + (attack_direction * (x - 32) + Vector3.UP * (32 - y)) * sprite.pixel_size


func attack() -> void:
	if illusion or swing_hit or not _target_alive():
		return
	var move := anim_player.current_animation
	if not BLADE.has(move) or sprite.frame < 3 or sprite.frame > 5:
		return
	var animation := anim_player.get_animation(move)
	if sprite.texture != animation.track_get_key_value(0, 0) or anim_player.current_animation_position < animation.track_get_key_time(2, 3):
		return
	var blade: Vector4 = BLADE[move][sprite.frame - 3]
	var hilt := _blade_point(blade.x, blade.y)
	var tip := _blade_point(blade.z, blade.w)
	blade_shape.height = hilt.distance_to(tip) + 2 * blade_shape.radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = blade_shape
	query.transform = Transform3D(Basis(Quaternion(Vector3.UP, hilt.direction_to(tip))), (hilt + tip) * 0.5)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hurt := found_player.get_node("Direction/HurtArea3D") as HurtArea3D
	query.collision_mask = hurt.collision_layer
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		if hit.collider == hurt and combat_line_clear(found_player.global_position):
			var offset := found_player.global_position - global_position
			offset.y = 0
			swing_hit = true
			var damage := 2.0 if found_player.forward().dot(offset.normalized()) > 0.5 else 1.0
			hurt.take_damage(offset.normalized(), damage, self)
			return


func _last_escape() -> void:
	escape_used = true
	escaping = true
	invincible = true
	ambushing = false
	splitting = false
	stop_horizontal()
	state = &"teleport_out"
	anim_player.play("teleport_out")
	anim_player.seek(0, true)
	await get_tree().create_timer(1.0, false, true).timeout
	invincible = false
	if health <= 0:
		return
	var target := found_player if _target_alive() else get_tree().get_first_node_in_group("player") as Node3D
	var toward := Vector3.FORWARD
	if is_instance_valid(target):
		toward = target.global_position - global_position
		toward.y = 0
		toward = toward.normalized() if not toward.is_zero_approx() else Vector3.FORWARD
	_spawn_copy(global_position, toward)
	separation = -toward
	teleport_timer = TELEPORT_COOLDOWN
	_play(&"teleport_in")
	await get_tree().create_timer(3.0, false, true).timeout
	escaping = false
	if health > 0:
		health += 2


func _on_hurt_area_3d_hurt(hit_direction: Vector3, damage: float) -> void:
	if invincible or damage <= 0 or state == &"death":
		return
	if state == &"defend" and not _skill_burn_applying and _target_alive() and $Direction/HurtArea3D.attacker == found_player and found_player.fsm.current_state == found_player.get_node("States/Attack"):
		return
	super._on_hurt_area_3d_hurt(hit_direction, max_health if illusion else damage)
	if state in [&"hurt", &"death"]:
		retreat_blink = false
		splitting = false
		ambushing = false
	if not illusion and not escape_used and health > 0 and health <= 1:
		_last_escape()
	if health <= 0:
		if illusion:
			queue_free()
		for copy in copies:
			if is_instance_valid(copy):
				copy.queue_free()
