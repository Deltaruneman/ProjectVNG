extends Node3D
## Scene-local gold guidance for Castle and Castle B2.
@export var castle_b2 := false

const GOLD := Color(1.0, 0.78, 0.2)
const ARROW_LEAD_DISTANCE := 3.0
const B2_ROOMS := ["Hall", "Armory", "Archives", "Observatory", "Sanctum"]
const CASTLE_F2_ROOMS := [
	["RoomA", "castle_f2_room_a"],
	["RoomB", "castle_f2_room_b"],
	["RoomC", "castle_f2_room_c"],
]

var _stage: Stage
var _arrow: MeshInstance3D
var _ring: MeshInstance3D
var _phase := 0.0


func _ready() -> void:
	_stage = get_parent() as Stage
	_arrow = _make_marker(false)
	_ring = _make_marker(true)


func _process(delta: float) -> void:
	if not is_instance_valid(_stage) or not is_instance_valid(_stage.player):
		_set_visible(false)
		return
	var actor := _stage.player
	var target := _objective()
	var active := target != null and not get_tree().paused and actor.health > 0 \
			and not actor.is_talking and Dialogic.current_timeline == null \
			and not GameManager.is_changing()
	_set_visible(active)
	if not active:
		return
	_phase += delta
	var destination := target.global_position
	var direction := destination - actor.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		return
	_arrow.global_position = actor.global_position + direction.normalized() * ARROW_LEAD_DISTANCE \
			+ Vector3.UP * (0.08 + sin(_phase * 3.2) * 0.05)
	_arrow.global_rotation = Vector3(0.0, atan2(direction.x, direction.z), 0.0)
	_ring.global_position = destination + Vector3.UP * 0.12
	_ring.rotation.y += delta * 0.6


func _objective() -> Node3D:
	return _b2_objective() if castle_b2 else _castle_objective()


func _castle_objective() -> Node3D:
	var level := int(_stage.call("current_level")) if _stage.has_method("current_level") else 0
	if level == 0:
		if not GameManager.is_door_unlocked("castle_executioner_defeated"):
			return _node("UndeadExecutionerEncounter/UndeadExecutioner")
		return _node("F1/ArenaGates/Stairs")
	for objective in CASTLE_F2_ROOMS:
		if not GameManager.is_door_unlocked(objective[1]):
			return _node("F2/Rooms/%s/Trigger" % objective[0])
	return _node("F2/Transitions/Door_to_next")


func _b2_objective() -> Node3D:
	for room_name in B2_ROOMS:
		var room := _stage.get_node_or_null("Rooms/%s" % room_name) as BasementRoom
		if is_instance_valid(room) and not room.is_cleared:
			return room.get_node_or_null("Trigger") as Node3D
	var points_root := _stage.get_node_or_null("TowerAscent/RoutePoints") as Node3D
	if points_root == null:
		return null
	var points: Array[Marker3D] = []
	for child in points_root.get_children():
		if child is Marker3D:
			points.append(child)
	if points.is_empty():
		return _node("SkyAscent/SummitSunArch/MistGate")
	var actor_position: Vector3 = _stage.player.global_position
	if actor_position.distance_to(points.back().global_position) < 3.5:
		return _node("SkyAscent/SummitSunArch/MistGate")
	var closest_index := 0
	var closest_distance := INF
	for index in range(points.size() - 1):
		var closest := Geometry3D.get_closest_point_to_segment(actor_position, points[index].global_position, points[index + 1].global_position)
		var distance := actor_position.distance_squared_to(closest)
		if distance < closest_distance:
			closest_distance = distance
			closest_index = index
	if actor_position.distance_to(points[closest_index].global_position) < 1.8:
		closest_index += 1
	return points[mini(closest_index, points.size() - 1)]


func _node(path: String) -> Node3D:
	return _stage.get_node_or_null(path) as Node3D


func _make_marker(ring: bool) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	if ring:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.75
		mesh.outer_radius = 0.9
		marker.mesh = mesh
	else:
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		mesh.surface_add_vertex(Vector3(0, 0, 0.62))
		mesh.surface_add_vertex(Vector3(-0.36, 0, -0.3))
		mesh.surface_add_vertex(Vector3(0.36, 0, -0.3))
		mesh.surface_end()
		marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = GOLD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = not ring
	marker.material_override = material
	add_child(marker)
	return marker


func _set_visible(value: bool) -> void:
	if is_instance_valid(_arrow):
		_arrow.visible = value
	if is_instance_valid(_ring):
		_ring.visible = value
