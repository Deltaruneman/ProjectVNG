extends RefCounted
## Per-enemy state: colliding movement with floor checks, no teleportation.
const PATROL_OFFSETS := [Vector3.RIGHT * 2.0, Vector3.BACK * 2.0, Vector3.LEFT * 2.0, Vector3.FORWARD * 2.0]

var actor: EnemyCharacter
var warning: MeshInstance3D
var windup := 0.0
var dash := 0.0
var direction := Vector3.ZERO
var dash_speed := 0.0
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
	dash_speed = (8.0 if boss else 6.5) * float(actor.get_meta("phase_dash_scale", 1.0))
	windup = 0.52 if boss else 0.36
	actor.set("state", &"windup")
	actor.stop_horizontal()
	actor.anim_player.pause()
	warning = preload("res://scenes/enemies/castle/boss_telegraph.gd").new()
	var depth := 2.6 if boss else 1.5
	var tint := Color(1.0,0.78,0.28) if boss or float(actor.get("retaliation") if "retaliation" in actor else 0.0) > 0.0 else Color(1.0,0.48,0.16)
	warning.setup_rectangle(1.25 if boss else 0.8,depth,tint)
	warning.set_duration(windup)
	warning.add_charge(depth,boss)
	actor.add_child(warning)
	warning.position = direction*depth*0.5+Vector3.UP*0.05
	warning.rotation.y = atan2(direction.x,direction.z)

func update(delta: float) -> bool:
	if actor.get("state") == &"windup" and (not is_instance_valid(actor.found_player) or actor.found_player.health <= 0):
		cancel()
		actor.set("state", &"idle")
		return false
	if actor.get("state") == &"windup":
		if is_instance_valid(warning): warning.advance(delta)
		windup -= delta
		actor.stop_horizontal()
		if windup <= 0.0:
			if is_instance_valid(warning):
				warning.queue_free()
			actor.set("state", &"attack")
			actor.anim_player.play("attack")
			dash = 0.18
		return true
	if dash > 0.0:
		if actor.get("state") != &"attack":
			cancel()
			return false
		dash = maxf(0.0, dash - delta)
		var safe := safe_direction(direction, dash_speed * delta + 0.4)
		actor.velocity.x = safe.x * dash_speed if dash > 0 else 0.0
		actor.velocity.z = safe.z * dash_speed if dash > 0 else 0.0
		return true
	return false

func cancel() -> void:
	windup = 0.0
	dash = 0.0
	if is_instance_valid(warning):
		warning.queue_free()
