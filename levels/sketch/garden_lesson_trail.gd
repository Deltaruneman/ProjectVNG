extends Node3D
## Four ground chevrons follow the authored farm aisle and its row crossings.

const GOLD := Color("ffd56e")
const OUTLINE := Color("53351c")
const MARK_COUNT := 4
const PULSE_PERIOD := 1.12
const CLEARANCE := 0.92

var _marks: Array[Label3D] = []
var _route := PackedVector3Array()
var _occupied: Array[Vector3] = []
var _target: Node3D
var _retry := 0.0
var _pulse := 0.0


func _ready() -> void:
	for index in MARK_COUNT:
		var mark := Label3D.new()
		mark.name = "Chevron%d" % (index + 1)
		mark.text = ">"
		mark.font_size = 64
		mark.outline_size = 9
		mark.pixel_size = 0.018
		mark.hide()
		add_child(mark)
		_marks.append(mark)


func clear() -> void:
	_target = null
	_route.clear()
	_occupied.clear()
	_retry = 0.0
	hide()


func update_trail(delta: float, player: CharacterBody3D, target: Node3D, aisle: Node3D, occupied: Array[Vector3]) -> void:
	var origin := _ground_point(player.global_position)
	if _target != target:
		clear()
		_target = target
	if _occupied != occupied:
		_occupied = occupied
		_route.clear()
		_retry = 0.0
	_retry -= delta
	var next := _closest_segment(origin)
	if _retry <= 0.0 and (next < 0 or _distance_from_route(origin, next) > 0.95):
		_retry = 0.22
		_route = _build_route(player, origin, _ground_point(target.global_position), aisle, occupied)
		next = _closest_segment(origin)
	if next < 0 or _distance_from_route(origin, next) > 1.5:
		hide()
		return
	show()
	_pulse = fposmod(_pulse + delta, PULSE_PERIOD)
	_place_marks(origin, next)


func _build_route(player: CharacterBody3D, origin: Vector3, goal: Vector3, aisle: Node3D, occupied: Array[Vector3]) -> PackedVector3Array:
	var points := PackedVector3Array()
	for anchor in aisle.get_children():
		points.append(_ground_point(anchor.global_position))
	var best := PackedVector3Array()
	var best_length := INF
	# A row crossing must end within one tile of the plot. The approach stops
	# just inside F range without drawing over the plot itself.
	for row in range(1, points.size()):
		var row_point := points[row]
		if absf(goal.z - row_point.z) > 2.8:
			continue
		var turn := Vector3(goal.x, goal.y, row_point.z)
		var end := goal.move_toward(turn, 1.0)
		for entry in points.size() + 1:
			var path := PackedVector3Array([origin])
			if entry < points.size():
				var step := 1 if entry <= row else -1
				for index in range(entry, row + step, step):
					path.append(points[index])
			path.append(turn)
			path.append(end)
			var distance := _walkable_length(player, path, occupied)
			if distance < best_length:
				best = path
				best_length = distance
	return best


func _walkable_length(player: CharacterBody3D, path: PackedVector3Array, occupied: Array[Vector3]) -> float:
	var length := 0.0
	for index in range(1, path.size()):
		var start := path[index - 1]
		var finish := path[index]
		if start.distance_squared_to(finish) < 0.01:
			continue
		for crop in occupied:
			var center := _ground_point(crop)
			var extent := Vector3(CLEARANCE, 0.5, CLEARANCE)
			var footprint := AABB(center - extent, extent * 2.0)
			if not (index == 1 and footprint.has_point(start)) and footprint.intersects_segment(start, finish) != null:
				return INF
		var pose := player.global_transform
		pose.origin = start - Vector3.UP * 0.16
		if player.test_move(pose, finish - start):
			return INF
		length += start.distance_to(finish)
	return length


func _ground_point(world_point: Vector3) -> Vector3:
	return Vector3(world_point.x, 1.14, world_point.z)


func _closest_segment(origin: Vector3) -> int:
	var nearest := -1
	var distance := INF
	for index in range(_route.size() - 1):
		if _route[index].distance_squared_to(_route[index + 1]) < 0.01:
			continue
		var candidate := _distance_from_route(origin, index)
		if candidate < distance:
			nearest = index
			distance = candidate
	return nearest


func _distance_from_route(origin: Vector3, segment: int) -> float:
	return origin.distance_to(Geometry3D.get_closest_point_to_segment(origin, _route[segment], _route[segment + 1]))


func _place_marks(origin: Vector3, segment: int) -> void:
	var start := Geometry3D.get_closest_point_to_segment(origin, _route[segment], _route[segment + 1])
	var remaining := start.distance_to(_route[segment + 1])
	for index in range(segment + 1, _route.size() - 1):
		remaining += _route[index].distance_to(_route[index + 1])
	var spacing := minf(1.04, remaining / (MARK_COUNT + 0.5))
	for index in MARK_COUNT:
		var distance := spacing * (0.85 if index == 0 else 1.0)
		while segment < _route.size() - 2 and start.distance_to(_route[segment + 1]) <= distance:
			distance -= start.distance_to(_route[segment + 1])
			segment += 1
			start = _route[segment]
		var direction := start.direction_to(_route[segment + 1])
		var mark := _marks[index]
		mark.visible = direction != Vector3.ZERO and spacing >= 0.19
		if not mark.visible:
			continue
		start += direction * distance
		var yaw := atan2(-direction.z, direction.x)
		mark.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), start)
		var phase := fposmod(_pulse - index * 0.19, PULSE_PERIOD)
		var glow := maxf(0.0, 1.0 - absf(phase - 0.18) / 0.24)
		var alpha := 0.32 + glow * 0.68
		mark.modulate = Color(GOLD, alpha)
		mark.outline_modulate = Color(OUTLINE, alpha)
