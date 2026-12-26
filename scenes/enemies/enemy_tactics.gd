extends RefCounted
## Per-enemy state: colliding movement with floor checks, no teleportation.
const PATROL_OFFSETS := [Vector3.RIGHT * 2.0, Vector3.BACK * 2.0, Vector3.LEFT * 2.0, Vector3.FORWARD * 2.0]

var actor: EnemyCharacter
var warning: MeshInstance3D
var slash_warning: MeshInstance3D
var windup := 0.0
var dash := 0.0
var dash_duration := 0.28
var direction := Vector3.ZERO
var dash_speed := 0.0
var _dash_end_pos := Vector3.ZERO
var _patrol_origin := Vector3.INF
var _patrol_point := 0

func _init(host: EnemyCharacter) -> void:
	actor = host

func safe_direction(desired: Vector3, distance: float = 0.7) -> Vector3:
	if desired.is_zero_approx():
		return Vector3.ZERO
	var travel := desired.normalized() * distance
	if actor.test_move(actor.global_transform, travel):
		return Vector3.ZERO
	var point := actor.global_position + travel
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point - Vector3.UP * 0.8, 1)
	var floor_hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or absf(floor_hit.position.y - actor.global_position.y) > 0.45:
		return Vector3.ZERO
	return desired.normalized()

func predict_dash_end(desired: Vector3, speed: float, duration: float) -> Vector3:
	var origin := actor.global_position
	if desired.is_zero_approx() or speed <= 0.0 or duration <= 0.0 or not actor.is_inside_tree():
		return origin
	var dir := Vector3(desired.x, 0.0, desired.z).normalized()
	if dir.is_zero_approx():
		return origin
	var total_dist := speed * duration
	var step_len := 0.35
	var pos := origin
	var traveled := 0.0
	var space := actor.get_world_3d().direct_space_state
	while traveled < total_dist - 0.01:
		var seg := minf(step_len, total_dist - traveled)
		var xform := actor.global_transform
		xform.origin = pos
		if actor.test_move(xform, dir * (seg + 0.2)):
			break
		var next_pos := pos + dir * seg
		var ray := PhysicsRayQueryParameters3D.create(next_pos + Vector3.UP * 0.5, next_pos - Vector3.UP * 0.8, 1)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty() or absf(floor_hit.position.y - origin.y) > 0.45:
			break
		pos = next_pos
		traveled += seg
	return pos

func _slash_reach_for_actor() -> float:
	if not ("attack_range" in actor):
		return 0.0
	var base_range := float(actor.get("attack_range"))
	if "kind" in actor and str(actor.get("kind")) == "wizard_2":
		return base_range * 1.15
	if "ranged" in actor and not bool(actor.get("ranged")):
		return base_range * 1.18
	return base_range

func _attack_impact_time(speed_scale: float) -> float:
	if actor.anim_player == null or not actor.anim_player.has_animation(&"attack"):
		return dash_duration
	var clip := actor.anim_player.get_animation(&"attack")
	var impact := clip.length
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key in clip.track_get_key_count(track):
			var event: Variant = clip.track_get_key_value(track, key)
			if event is Dictionary and event.get("method") == &"attack":
				impact = minf(impact, clip.track_get_key_time(track, key))
	return impact / maxf(speed_scale, 0.01)

func has_active_warning() -> bool:
	return is_instance_valid(warning) or is_instance_valid(slash_warning)

func patrol() -> bool:
	if is_instance_valid(actor.found_player) or actor.has_boss_pursuit() or actor.uses_ranged_detection():
		return false
	if not actor.is_on_floor() or not actor.is_visible_in_tree() or not actor.movement_enabled:
		return false
	if not _patrol_origin.is_finite():
		_patrol_origin = actor.global_position
	var room_trigger := actor._room_trigger
	for attempt in PATROL_OFFSETS.size():
		var point: Vector3 = _patrol_origin + PATROL_OFFSETS[_patrol_point]
		var inside_room := true
		if is_instance_valid(room_trigger):
			var room_point := room_trigger.to_local(point)
			var half_size := (room_trigger.shape as BoxShape3D).size * 0.5
			inside_room = absf(room_point.x) <= half_size.x and absf(room_point.z) <= half_size.z
		var offset := point - actor.global_position
		offset.y = 0.0
		if inside_room and offset.length_squared() > 0.04:
			var step := safe_direction(offset, minf(0.7, offset.length()))
			if not step.is_zero_approx():
				var speed := actor.movement_speed * 0.5
				actor.velocity.x = step.x * speed
				actor.velocity.z = step.z * speed
				if absf(step.x) > 0.01:
					actor.sprite.flip_h = step.x < 0.0
				return true
		_patrol_point = (_patrol_point + 1) % PATROL_OFFSETS.size()
	return false

func spacing(offset: Vector3, preferred: float) -> Vector3:
	var radial := offset.normalized()
	var desired := -radial if offset.length() < preferred else Vector3(-radial.z, 0, radial.x) * (1.0 if actor.get_instance_id() % 2 == 0 else -1.0)
	var safe := safe_direction(desired)
	if safe.is_zero_approx():
		safe = safe_direction(-desired if offset.length() >= preferred else Vector3(-radial.z, 0, radial.x))
	return safe

func begin(offset: Vector3, boss: bool = false) -> void:
	cancel()
	direction = offset.normalized()
	if direction.is_zero_approx():
		direction = Vector3.FORWARD
	dash_speed = (13.2 if boss else 10.8) * float(actor.get_meta("phase_dash_scale", 1.0))
	dash_duration = 0.34 if boss else 0.28
	windup = 0.40 if boss else 0.26
	actor.set("state", &"windup")
	actor.stop_horizontal()
	actor.anim_player.pause()
	_dash_end_pos = predict_dash_end(direction, dash_speed, dash_duration)
	var predicted_dist := Vector2(_dash_end_pos.x - actor.global_position.x, _dash_end_pos.z - actor.global_position.z).length()
	var depth := maxf(predicted_dist, 1.2) if predicted_dist > 0.3 else (4.4 if boss else 3.1)
	var tint := Color(1.0,0.78,0.28) if boss or float(actor.get("retaliation") if "retaliation" in actor else 0.0) > 0.0 else Color(1.0,0.36,0.14)
	var telegraph_script := preload("res://scenes/enemies/castle/boss_telegraph.gd")
	warning = telegraph_script.new()
	warning.setup_rectangle(1.65 if boss else 1.25, depth, tint)
	warning.set_duration(windup)
	warning.add_charge(depth,boss)
	actor.add_child(warning)
	warning.top_level = true
	var yaw := atan2(direction.x, direction.z)
	warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), actor.global_position + direction * depth * 0.5 + Vector3.UP * 0.05)
	var slash_reach := _slash_reach_for_actor()
	if slash_reach > 0.1:
		slash_warning = telegraph_script.new()
		slash_warning.name = "DashSlashWarning"
		var slash_tint := Color(1.0, 0.22, 0.12) if not boss else Color(1.0, 0.56, 0.18)
		slash_warning.setup_sector(slash_reach, acos(0.05), slash_tint)
		slash_warning.set_duration(windup + _attack_impact_time(1.25))
		actor.add_child(slash_warning)
		slash_warning.top_level = true
		slash_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), _dash_end_pos + Vector3.UP * 0.055)

func update(delta: float) -> bool:
	if actor.get("state") == &"windup" and (not is_instance_valid(actor.found_player) or actor.found_player.health <= 0):
		cancel()
		actor.set("state", &"idle")
		return false
	if actor.get("state") == &"windup":
		if is_instance_valid(warning): warning.advance(delta)
		if is_instance_valid(slash_warning): slash_warning.advance(delta)
		windup -= delta
		actor.stop_horizontal()
		if windup <= 0.0:
			if is_instance_valid(warning):
				warning.queue_free()
				warning = null
			actor.set("state", &"attack")
			actor.anim_player.speed_scale = 1.25
			actor.anim_player.play("attack")
			dash = dash_duration
		return true
	if is_instance_valid(slash_warning):
		if actor.get("state") != &"attack":
			clear_slash_warning()
		else:
			slash_warning.advance(delta)
			if dash <= 0.0:
				slash_warning.global_position = actor.global_position + Vector3.UP * 0.055
	if dash > 0.0:
		if actor.get("state") != &"attack":
			cancel()
			return false
		dash = maxf(0.0, dash - delta)
		var safe := safe_direction(direction, dash_speed * delta + 0.4)
		actor.velocity.x = safe.x * dash_speed if dash > 0 else 0.0
		actor.velocity.z = safe.z * dash_speed if dash > 0 else 0.0
		if dash <= 0.0 and is_instance_valid(slash_warning):
			slash_warning.global_position = actor.global_position + Vector3.UP * 0.055
		return true
	return false

func clear_slash_warning() -> void:
	if is_instance_valid(slash_warning):
		slash_warning.queue_free()
	slash_warning = null

func cancel() -> void:
	windup = 0.0
	dash = 0.0
	if is_instance_valid(actor) and actor.anim_player != null:
		actor.anim_player.speed_scale = 1.0
	if is_instance_valid(warning):
		warning.queue_free()
	warning = null
	clear_slash_warning()
