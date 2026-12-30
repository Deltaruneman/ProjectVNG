extends Node3D
## Scene-local gold guidance for Castle and Castle B2.
@export var castle_b2 := false

const OBJECTIVE_PANEL := preload("res://ui/objective_panel.gd")
const NAV_ART := preload("res://ui/navigation_art.gd")
const TRAIL := preload("res://ui/navigation_trail.gd")
const GOLD := Color(1.0, 0.78, 0.2)
const ARROW_LEAD_DISTANCE := 3.0
const B2_ROOMS := ["Hall", "Armory", "Archives", "Observatory", "Sanctum"]
const CASTLE_F2_ROOMS := [
	["RoomA", "castle_f2_room_a", "UpperA"],
	["RoomB", "castle_f2_room_b", "UpperB"],
	["RoomC", "castle_f2_room_c", "UpperC"],
]

var _stage: Stage
var _panel: PanelContainer
var _arrow: MeshInstance3D
var _ring: MeshInstance3D
var _phase := 0.0
var _encounters: Array[BasementRoom] = []
var _trail_timer := 0.0
var _trail_endpoint := Vector3.INF
var _trail_target: Node3D


func _ready() -> void:
	# Boss showcases pause gameplay on entry. Hide route art on that same pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent() as Stage
	for node in _stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom:
			_encounters.append(node)
	_arrow = _make_marker(false)
	_ring = _make_marker(true)
	var layer := CanvasLayer.new()
	layer.name = "ObjectiveHUD"
	layer.visible = not preload("res://ui/mobile_controls.gd").is_mobile_device()
	layer.layer = 27
	add_child(layer)
	_panel = OBJECTIVE_PANEL.new()
	layer.add_child(_panel)
	get_viewport().size_changed.connect(_layout_panel.call_deferred)
	_layout_panel.call_deferred()


func _process(delta: float) -> void:
	if not is_instance_valid(_stage) or not is_instance_valid(_stage.player):
		_set_visible(false)
		_panel.hide()
		return
	var actor := _stage.player
	var active := not get_tree().paused and actor.health > 0 \
			and not actor.is_talking and Dialogic.current_timeline == null \
			and not GameManager.is_changing()

	_panel.visible = active
	if active:
		_update_panel()
	if not active or _encounter_blocks_route() or (castle_b2 and actor.is_climbing_stairs()):
		_set_visible(false)
		return
	var target := _objective()
	if target == null:
		_set_visible(false)
		return
	_phase += delta
	var destination := target.global_position
	var direction := destination - actor.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		_set_visible(false)
		return
	_arrow.global_position = actor.global_position + direction.normalized() * ARROW_LEAD_DISTANCE \
			+ Vector3.UP * (0.08 + sin(_phase * 3.2) * 0.05)
	_arrow.global_rotation = Vector3(0.0, atan2(direction.x, direction.z), 0.0)
	_ring.global_position = (_trail_endpoint if _trail_target == target and _trail_endpoint.is_finite() else destination) + Vector3.UP * 0.12
	_ring.rotation.y += delta * 0.6
	_set_visible(true)
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.2
		var path := _destination_path(actor, destination)
		_arrow.get_node("NavigationTrail").set_path(path, actor.global_position)
		_trail_target = target
		_trail_endpoint = path[-1] if not path.is_empty() else destination
		if not path.is_empty():
			_ring.global_position = path[-1] + Vector3.UP * 0.12


func _destination_path(actor: Player, destination: Vector3) -> PackedVector3Array:
	var finder := _stage.get_node_or_null("Pathfinder" if castle_b2 else ("F1Pathfinder" if _castle_level() == 0 else "F2/Pathfinder")) as GridPathfinder
	if finder == null:
		return PackedVector3Array()
	if castle_b2 and _stage.call("tower_passage_open"):
		return _tower_path(actor, finder)
	var path := finder.find_path(actor.global_position, destination)
	if path.is_empty() or path[0].distance_to(actor.global_position) > 3.0 or path[-1].distance_to(destination) > 3.0:
		return PackedVector3Array()
	var finish := actor.global_transform
	finish.origin = path[-1]
	var offset := destination - path[-1]
	if offset.length() > 0.05 and absf(offset.y) < 1.25 and not actor.test_move(finish, offset):
		path.append(destination)
	# The graph is shared with existing NPCs. Validate its edges against current
	# world geometry without rebuilding/mutating their graph or crossing gates.
	for i in path.size() - 1:
		var from := actor.global_transform
		from.origin = path[i]
		if actor.test_move(from, path[i + 1] - path[i]):
			path.resize(i + 1)
			break
	return path


func _tower_path(actor: Player, finder: GridPathfinder) -> PackedVector3Array:
	# Reuse the same authored polyline as automatic stair climbing.
	var ascent := _stage.get_node("TowerAscent")
	var route: PackedVector3Array = ascent.route
	if route.size() < 2:
		return PackedVector3Array()
	var closest := route[0]
	var segment := 0
	var best := INF
	for i in route.size() - 1:
		var point := Geometry3D.get_closest_point_to_segment(actor.global_position, route[i], route[i + 1])
		var distance := point.distance_squared_to(actor.global_position)
		if distance < best:
			best = distance
			closest = point
			segment = i
	var path := PackedVector3Array()
	if best <= 9.0:
		path.append(closest)
	else:
		path = finder.find_path(actor.global_position, route[0])
		if path.is_empty() or path[-1].distance_to(route[0]) > 3.0:
			return PackedVector3Array()
		path.append(route[0])
		segment = 0
	for i in range(segment + 1, route.size()):
		path.append(route[i])
	var gate := _node("SkyAscent/SummitSunArch/MistGate")
	if gate != null and path[-1].distance_to(gate.global_position) < 4.0:
		path.append(gate.global_position)
	return path


func _encounter_blocks_route() -> bool:
	for room in _encounters:
		if not is_instance_valid(room):
			continue
		if room._locked_in and not room.is_cleared:
			return true
		if room.is_cleared:
			for gate in room.entry_gates + room.exit_gates:
				if is_instance_valid(gate) and gate.is_open and is_instance_valid(gate._shape) and not gate._shape.disabled:
					return true
	return false


func _layout_panel() -> void:
	if not is_instance_valid(_stage.player):
		return
	var hud := _stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud != null and is_instance_valid(hud._bar):
		if not hud.objective_anchor_changed.is_connected(_layout_panel):
			hud.objective_anchor_changed.connect(_layout_panel)
		_panel.anchor_to(hud.health_frame_bounds(), hud.transform.x.length(), hud.active_effects_bottom())


func _update_panel() -> void:
	if castle_b2:
		_present_rooms(B2_ROOMS.size(), "Tiến lên phía bắc, theo lối lên tháp.")
	elif _castle_level() == 0:
		var cleared := GameManager.is_door_unlocked("castle_executioner_defeated")
		_panel.present(int(cleared), 1, "Lên cầu thang tới lầu trên." if cleared else "Hạ Tử Thần để mở cầu thang.")
	else:
		_present_rooms(CASTLE_F2_ROOMS.size(), "Qua cửa phía đông sang Tower of Time B2.")


func _present_rooms(total: int, exit_text: String) -> void:
	var completed := 0
	var next := ""
	var encounter := ""
	var entries := _room_entries()
	for entry in entries:
		var room := _stage.get_node_or_null(entry[0]) as BasementRoom
		if room == null:
			continue
		if room.is_cleared or GameManager.is_door_unlocked(room.clear_flag):
			completed += 1
		else:
			if next.is_empty():
				var area := _node("AreaNames/" + entry[1])
				next = str(area.get("display_name")) if area != null else "phòng chiến đấu tiếp theo"
			if room._locked_in and room.wave_spawner != null:
				encounter = "Hạ hết quái trong phòng để mở lối."
	var message := encounter
	if message.is_empty():
		message = exit_text if next.is_empty() else "Tiến tới %s." % next
	_panel.present(completed, total, message)


func _room_entries() -> Array:
	var entries := []
	if castle_b2:
		for room_name in B2_ROOMS:
			entries.append(["Rooms/" + room_name, room_name])
	else:
		for entry in CASTLE_F2_ROOMS:
			entries.append(["F2/Rooms/" + entry[0], entry[2]])
	return entries


func _castle_level() -> int:
	return int(_stage.call("current_level")) if _stage.has_method("current_level") else 0


func _objective() -> Node3D:
	return _b2_objective() if castle_b2 else _castle_objective()


func _castle_objective() -> Node3D:
	if _castle_level() == 0:
		if not GameManager.is_door_unlocked("castle_executioner_defeated"):
			return _node("UndeadExecutionerEncounter/UndeadExecutioner")
		return _node("F1/ArenaGates/Stairs")
	for objective in CASTLE_F2_ROOMS:
		if not GameManager.is_door_unlocked(objective[1]):
			return _node("F2/Rooms/%s/Trigger" % objective[0])
	var exit := _node("F2/Transitions/Door_to_next")
	return exit if exit != null and not exit.call("is_locked") else null


func _b2_objective() -> Node3D:
	for room_name in B2_ROOMS:
		var room := _stage.get_node_or_null("Rooms/%s" % room_name) as BasementRoom
		if is_instance_valid(room) and not room.is_cleared:
			return room.get_node_or_null("Trigger") as Node3D
	if not _stage.call("tower_passage_open"):
		return null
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
	var marker := NAV_ART.marker(ring)
	marker.hide()
	add_child(marker)
	if not ring:
		var trail := TRAIL.new()
		trail.name = "NavigationTrail"
		marker.add_child(trail)
	return marker


func _set_visible(value: bool) -> void:
	if is_instance_valid(_arrow):
		_arrow.visible = value
	if is_instance_valid(_ring):
		_ring.visible = value
