extends Node3D
## Scene-local, actionable main objective. Never marks undiscovered secrets.
const OBJECTIVE := preload("res://ui/objective_panel.gd")
const NAV_ART := preload("res://ui/navigation_art.gd")
const TRAIL := preload("res://ui/navigation_trail.gd")
@export var floor_number := 1
@export var exit_hint := ""
var _stage: Node
var _objective: PanelContainer
var _timer := 0.0
var current_target: Node3D
var _arrow: MeshInstance3D
var _door: MeshInstance3D
var _route_point := Vector3.ZERO
var _route_lead := 3.0
var _rooms: Array[BasementRoom] = []
var _active_encounter: BasementRoom
var _annex_door: Node3D
var _route_dirty := true
var _cached_origin := Vector3.INF
var _cached_destination := Vector3.INF
var _cached_annex := false
var _cached_path := PackedVector3Array()
const ARROW_TURN_RESPONSE := 12.0

func _ready() -> void:
	# Boss showcases pause gameplay on entry. Hide route art on that same pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent()
	var layer := CanvasLayer.new()
	layer.name = "ObjectiveHUD"
	layer.visible = not preload("res://ui/mobile_controls.gd").is_mobile_device()
	layer.layer = 27
	add_child(layer)
	_objective = OBJECTIVE.new()
	layer.add_child(_objective)
	get_viewport().size_changed.connect(_layout_objective.call_deferred)
	_arrow = _marker(false)
	_door = _marker(true)
	for node in _stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom:
			_rooms.append(node)
			node.cleared.connect(_invalidate)
	if floor_number in [1, 2]:
		var annex := _stage.get_node_or_null("B%d/Expansion" % floor_number)
		if annex != null:
			_annex_door = annex.get_node_or_null("SlimeArenaDoor" if floor_number == 1 else "SealedArenaDoor")
			if _annex_door != null:
				_annex_door.passage_opened.connect(_invalidate)
	_update_goal.call_deferred()


func _layout_objective() -> void:
	if not is_instance_valid(_stage.player):
		return
	var hud := _stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud != null and is_instance_valid(hud._bar):
		if not hud.objective_anchor_changed.is_connected(_layout_objective):
			hud.objective_anchor_changed.connect(_layout_objective)
		_objective.anchor_to(hud.health_frame_bounds(), hud.transform.x.length(), hud.active_effects_bottom())


func _marker(ring: bool) -> MeshInstance3D:
	var result := NAV_ART.marker(ring, false)
	add_child(result)
	if not ring:
		var trail := TRAIL.new()
		trail.name = "NavigationTrail"
		result.add_child(trail)
	return result

func _invalidate() -> void:
	var finder = _stage.get_node("B%d/Pathfinder" % floor_number)
	finder._built = false
	finder._astar.clear()
	finder._ids.clear()
	_route_dirty = true
	_cached_path.clear()
	_timer = 0

func _update_goal() -> void:
	_layout_objective()
	# The Practice Guide owns the immediate goal until the first sample is complete.
	var practice := _stage.get_node_or_null("B1/Onboarding")
	if practice != null and practice.is_practice_active():
		_objective.hide()
		_arrow.hide()
		_door.hide()
		current_target = null
		return
	var actor: Player = _stage.player
	var active := actor.health > 0 and not actor.is_talking and Dialogic.current_timeline == null \
		and not GameManager.is_changing() and not get_tree().paused
	var arrow_was_visible := _arrow.visible
	if floor_number in [1, 2]:
		var hud := _stage.get_node_or_null("AreaNameHUD")
		if hud != null:
			var section := "THE VOID · II" if floor_number == 1 else "THE VOID · I"
			hud.stage_title = section if _in_annex(actor) else "BASEMENT · B%d" % floor_number
	_arrow.hide()
	_door.hide()
	_objective.visible = active
	if not active:
		return
	if floor_number == 3:
		if _active_encounter != null:
			current_target = null
			_objective.present(0, 1, "Hạ Dark Fairy để mở lối lên Garden.")
			return
		_update_b3_routes(actor)
		return

	var prefix := "bsm%d_room" % floor_number
	var required_rooms := [2, 3] if floor_number == 1 else [1, 2, 3]
	var completed := 0
	var target := "Exit"
	for number in required_rooms:
		if GameManager.is_door_unlocked(prefix + str(number)):
			completed += 1
		elif target == "Exit":
			match number:
				1: target = "Main1"
				2: target = "Main2" if floor_number == 2 else "Main1"
				3: target = "Boss"
	current_target = get_node_or_null(target) as Marker3D
	if _active_encounter != null:
		current_target = null
		var provider := _active_encounter.wave_spawner
		var instruction := "Hạ quái để mở lối tiếp."
		if provider != null and provider.config != null and not provider.config.waves.is_empty():
			var total := provider.config.waves.size()
			var remaining := provider._remaining.size() + provider._pending_spawns
			instruction = "Đợt %d/%d · Còn %d quái." % [clampi(provider._active_wave + 1, 1, total), total, remaining]
		_objective.present(completed, required_rooms.size(), instruction)
		return

	if _in_annex(actor):
		_update_annex(actor, arrow_was_visible)
		return

	var has_route := _show_route(actor, arrow_was_visible)
	var next_step := "Theo dấu vàng đến phòng chiến đấu." if has_route else "Tìm lối đến phòng chiến đấu."
	if target == "Boss":
		next_step = "Theo dấu vàng đến phòng boss." if has_route else "Tìm phòng boss để mở lối xuống."
	elif target == "Exit":
		next_step = "Tìm lối xuống tầng tiếp theo."
		if has_route:
			next_step = exit_hint if not exit_hint.is_empty() else "Theo dấu vàng xuống B%d." % (floor_number + 1)
	_objective.present(completed, required_rooms.size(), next_step)


func _in_annex(actor: Player) -> bool:
	if not is_instance_valid(_annex_door):
		return false
	var seal := _stage.get_node_or_null("B%d/FairySeal" % floor_number) as Node3D
	return seal != null and seal.is_open and actor.global_position.x < seal.global_position.x \
			and actor.global_position.z >= seal.global_position.z - 5.0 \
			and actor.global_position.z < seal.global_position.z + 35.0


func _update_annex(actor: Player, arrow_was_visible: bool) -> void:
	var annex := _annex_door.get_parent()
	var first: BasementRoom = annex.get_node("Ossuary" if floor_number == 1 else "SealedArchive")
	var mechanism := annex.get_node("WardenStores" if floor_number == 1 else "RitualStudy")
	var boss: BasementRoom = _annex_door.reveal_root.get_node("TheVoid" if floor_number == 1 else "DemonSlime")
	var instruction := ""
	var destination := Vector3.INF
	if not first.is_cleared:
		current_target = first.get_node("Trigger")
		destination = first.global_position + Vector3.UP
		instruction = "The Void II · Vượt qua Hầm xương." if floor_number == 1 else "The Void I · Vượt qua Kho lưu trữ."
	elif not _annex_door.opened and not mechanism.is_cleared:
		current_target = null
		for index in mechanism.seal_count:
			if not mechanism.activated.has(index):
				current_target = mechanism.get_node("Control%d" % (index + 1))
				break
		instruction = "Tìm Ấn còn thiếu (%d/%d)." % [mechanism.activated.size(), mechanism.seal_count]
	elif not _annex_door.opened:
		current_target = _annex_door
		destination = _annex_door.connector_approach()
		instruction = "Quay lại vách phong ấn."
	elif not boss.is_cleared:
		current_target = boss.get_node("Trigger")
		destination = boss.global_position + Vector3.UP
		instruction = "Đối mặt The Void." if floor_number == 1 else "Đánh bại Demon Slime."
	else:
		current_target = (_annex_door.reveal_root.get_node("ExitToGarden") if floor_number == 1
			else annex.get_node("ToAnnexB1"))
		instruction = "Nhặt rương rồi lên cầu thang về Garden." if floor_number == 1 else "Xuống The Void II."
	var has_route := _show_route(actor, arrow_was_visible, destination, true)
	if has_route:
		instruction = "Theo dấu vàng. " + instruction
	_objective.present(int(first.is_cleared) + int(boss.is_cleared), 2, instruction)


func _update_b3_routes(actor: Player) -> void:
	current_target = null
	var cleared := GameManager.is_door_unlocked("bsm3_boss")
	var quest := preload("res://scripts/b3_rescue_quest.gd").progress_text()
	_objective.visible = cleared or not quest.is_empty()
	var text := ""
	if cleared:
		var garden := _stage.get_node("B3/ExitToGarden")
		if ResourceLoader.exists(garden.target_stage) and GameManager.is_door_unlocked(garden.required_clear_flag):
			current_target = $Exit
			var reachable := _draw_b3_route(actor, $Exit.global_position, _arrow, _door, 3.0)
			text = "Theo dấu vàng tới lối lên Garden." if reachable else "Tìm lối lên Garden."
	if not quest.is_empty():
		text += ("\n" if not text.is_empty() else "") + "Giải cứu tù nhân · " + quest
	_objective.present(int(cleared), 1, text)


func _draw_b3_route(actor: Player, destination: Vector3, arrow: MeshInstance3D, ring: MeshInstance3D, lead: float) -> bool:
	var finder := _stage.get_node("B3/Pathfinder") as GridPathfinder
	var path := finder.find_path(actor.global_position, destination)
	if path.is_empty() or path[-1].distance_to(destination) > 2.0:
		return false
	var webs := _stage.get_node("B3/OvergrownPassage").get_children().filter(
		func(node: Node) -> bool: return node.has_method("destroy_by_melee") and node.blocking and not node.broken)
	for index in path.size():
		var point := path[index]
		if webs.any(func(web: Node3D) -> bool:
			return absf(web.global_position.x - point.x) < 1.0 \
				and absf(web.global_position.z - point.z) < web.half_width):
			# Guide as far as the next intact web. Normal melee opens the
			# rest of this route, including when coming back from Garden.
			if index == 0:
				return false
			path.resize(index)
			destination = Vector3(path[-1].x, destination.y, path[-1].z)
			break
	ring.global_position = destination + Vector3.UP * 0.08
	ring.show()
	var heading := Vector3.ZERO
	for point in path:
		var offset := point - actor.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < 0.65:
			continue
		if distance > lead + 2.0 or actor.test_move(actor.global_transform, offset):
			break
		heading = offset
	if not heading.is_zero_approx():
		var direction := heading.normalized()
		arrow.rotation.y = atan2(direction.x, direction.z)
		arrow.global_position = actor.global_position + direction * minf(lead, heading.length() * lead / 3.5) + Vector3.UP * 0.08
		arrow.show()
		arrow.get_node("NavigationTrail").set_path(path, actor.global_position)
	return true


func _show_route(actor: Node3D, arrow_was_visible: bool, destination := Vector3.INF, annex_route := false) -> bool:
	if not is_instance_valid(current_target):
		return false
	if current_target.name == "Exit" and floor_number in [1, 2]:
		var exit = _stage.get_node_or_null("B%d/ExitToB%d" % [floor_number, floor_number + 1])
		if exit == null or not ResourceLoader.exists(exit.target_stage):
			return false
		if not exit.required_clear_flag.is_empty() and not GameManager.is_door_unlocked(exit.required_clear_flag):
			return false
	var finder = _stage.get_node_or_null("B%d/Pathfinder" % floor_number)
	if finder == null:
		return false
	if not destination.is_finite():
		destination = current_target.global_position
	var origin := actor.global_position
	var path: PackedVector3Array
	if not _route_dirty and not _cached_path.is_empty() and _cached_annex == annex_route \
			and _cached_destination.distance_squared_to(destination) < 0.0025 \
			and _cached_origin.distance_squared_to(origin) < 0.0225:
		path = _cached_path
	else:
		path = finder.find_path(origin, destination)
		# The pathfinder snaps both endpoints to the nearest grid cell.
		if path.is_empty() or path[-1].distance_to(destination) > 3.0:
			_cached_path.clear()
			return false
		# Grid endpoints snap to cell centres; finish at the actual goal when the
		# short final segment is clear, preserving walls and locked gates.
		var finish := actor.global_transform
		finish.origin = path[-1]
		var offset := destination - path[-1]
		if offset.length() > 0.05 and absf(offset.y) < 1.25 and not actor.test_move(finish, offset):
			path.append(destination)
		_cached_origin = origin
		_cached_destination = destination
		_cached_annex = annex_route
		_cached_path = path
		_route_dirty = false
	_door.global_position = destination + Vector3.UP * 0.08
	_door.show()
	_set_arrow_route(path, actor, arrow_was_visible, annex_route)
	return true


func _set_arrow_route(path: PackedVector3Array, actor: Node3D, was_visible: bool, annex_route: bool) -> void:
	_arrow.get_node("NavigationTrail").set_path(path, actor.global_position)
	# In the annex take the next nearby node, stopping at bends around walls.
	var lead := 1.3 if annex_route else 3.0
	for point in path:
		var offset := point - actor.global_position
		offset.y = 0.0
		if offset.length() >= lead:
			_route_point = point
			_route_lead = minf(3.0, offset.length()) if annex_route else 3.0
			if not was_visible:
				_arrow.rotation.y = atan2(offset.x, offset.z)
			_arrow.show()
			_update_arrow(0.0)
			break

func _update_arrow(delta: float) -> void:
	if not _arrow.visible: return
	var actor: Node3D = _stage.player
	var offset := _route_point - actor.global_position
	if Vector2(offset.x, offset.z).length_squared() > 0.0001:
		# Angular interpolation crosses +/-PI by the short arc, without a full-turn snap.
		var target_yaw := atan2(offset.x, offset.z)
		_arrow.rotation.y = lerp_angle(_arrow.rotation.y, target_yaw, 1.0 - exp(-ARROW_TURN_RESPONSE * delta))
# Position and heading share one smoothed angle; keep the marker a little farther ahead.
	var direction := Vector3(sin(_arrow.rotation.y), 0.0, cos(_arrow.rotation.y))
	_arrow.global_position = actor.global_position + direction * _route_lead + Vector3.UP * 0.05
func _process(delta: float) -> void:
	if get_tree().paused:
		_arrow.hide()
		_door.hide()
		_timer = 0.0
		return
	var encounter: BasementRoom
	for room in _rooms:
		if is_instance_valid(room) and room._locked_in and not room.is_cleared:
			encounter = room
			break
	if encounter != _active_encounter:
		_active_encounter = encounter
		_timer = 0.0
	_timer -= delta
	if _timer <= 0:
		_timer = 0.2
		_update_goal()
	if floor_number != 3:
		_update_arrow(delta)
