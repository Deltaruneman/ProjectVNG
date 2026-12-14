extends RefCounted
## Lazy room-local graph from live static collision. Shared by equal body sizes.
## Built only during a wave, so locked gates and decor are part of the graph.
const CELL := 1.25
const STEPS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]
var graph := AStar3D.new()
var points: Dictionary = {}
var space: PhysicsDirectSpaceState3D
var body_shape: Shape3D
var body_basis := Basis.IDENTITY
var body_offset := Vector3.ZERO

static func for_actor(actor: EnemyCharacter) -> RefCounted:
	var collider := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider == null or collider.shape == null: return null
	var room := actor._combat_room
	var key := str(collider.shape.get_class(), collider.shape.get_debug_mesh().get_aabb().size, collider.transform, actor.global_basis.get_scale())
	var cache: Dictionary = room.get_meta(&"wave_pursuit_graphs", {})
	if not cache.has(key):
		var navigation := new()
		navigation.space = actor.get_world_3d().direct_space_state
		navigation.body_shape = collider.shape
		navigation.body_basis = collider.global_basis
		navigation.body_offset = collider.global_position - actor.global_position
		navigation.build(actor)
		cache[key] = navigation
		room.set_meta(&"wave_pursuit_graphs", cache)
	return cache[key]

func query(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var parameters := PhysicsShapeQueryParameters3D.new()
	parameters.shape = body_shape
	parameters.transform = Transform3D(body_basis, at + body_offset)
	parameters.collision_mask = 1
	parameters.margin = 0.001
	return parameters

func segment_clear(from: Vector3, to: Vector3) -> bool:
	# Settled CharacterBody feet can be only 0.01m above the floor. A horizontal
	# capsule sweep at that exact contact must not mistake the floor for a wall.
	var parameters := query(from + Vector3.UP * 0.02)
	parameters.motion = to - from
	var fractions := space.cast_motion(parameters)
	return fractions[0] >= 0.999

func build(actor: EnemyCharacter) -> void:
	var trigger := actor._room_trigger
	# Retain a small body margin at the edge; target validity remains room-bound.
	var half := (trigger.shape as BoxShape3D).size * 0.5 + Vector3(0.8, 0, 0.8)
	for x in range(1, ceili(half.x * 2.0 / CELL)):
		for z in range(1, ceili(half.z * 2.0 / CELL)):
			var point := trigger.to_global(Vector3(-half.x + x * CELL, 0, -half.z + z * CELL))
			point.y = actor.global_position.y
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.7, point - Vector3.UP * 0.7, 1)
			var floor_hit := space.intersect_ray(ray)
			if floor_hit.is_empty() or floor_hit.normal.y < 0.7 or absf(floor_hit.position.y - point.y) > 0.45: continue
			point.y = floor_hit.position.y + 0.04
			if not space.intersect_shape(query(point), 1).is_empty(): continue
			var id := graph.get_available_point_id()
			graph.add_point(id, point)
			points[Vector2i(x, z)] = id
	for cell: Vector2i in points:
		for step: Vector2i in STEPS:
			if not points.has(cell + step): continue
			var a: int = points[cell]
			var b: int = points[cell + step]
			var from := graph.get_point_position(a)
			var to := graph.get_point_position(b)
			if absf(from.y - to.y) <= 0.45 and segment_clear(from, to): graph.connect_points(a, b)

func path(from: Vector3, to: Vector3, actor: EnemyCharacter = null) -> PackedVector3Array:
	# Temporary endpoints connect to nearby body-reachable grid cells, including
	# player positions between cells. Queries are synchronous; no shared endpoint leaks.
	var start := graph.get_available_point_id()
	graph.add_point(start, from)
	var finish := graph.get_available_point_id()
	graph.add_point(finish, to)
	for id: int in points.values():
		var point := graph.get_point_position(id)
		if point.distance_squared_to(from) <= CELL * CELL * 6.25 and segment_clear(from, point): graph.connect_points(start, id)
		if point.distance_squared_to(to) <= CELL * CELL * 6.25 and segment_clear(point, to): graph.connect_points(finish, id)
	var result := graph.get_point_path(start, finish)
	if result.is_empty() and is_instance_valid(actor):
		# A player can stand closer to cover than a larger enemy's body can fit.
		# Approach a reachable attack position instead of requiring body overlap.
		var reach := float(actor.get("attack_range")) if "attack_range" in actor else 1.5
		var camera := actor.get_viewport().get_camera_3d()
		for id: int in points.values():
			var point := graph.get_point_position(id)
			if absf(point.y - to.y) >= 1.5 or Vector2(point.x - to.x, point.z - to.z).length() > reach * 0.9: continue
			if actor.is_in_group("castle_elites") and camera != null and not camera.is_position_in_frustum(point + Vector3.UP): continue
			var sight := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.7, to + Vector3.UP * 0.7, 1)
			if space.intersect_ray(sight).is_empty(): graph.connect_points(finish, id)
		result = graph.get_point_path(start, finish)
		if not result.is_empty(): result.resize(result.size() - 1)
	graph.remove_point(start)
	graph.remove_point(finish)
	return result
