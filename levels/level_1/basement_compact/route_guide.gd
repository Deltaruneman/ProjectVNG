extends Node3D
## Scene-local, actionable main objective. Never marks undiscovered secrets.
const OBJECTIVE := preload("res://ui/objective_panel.gd")
@export var floor_number := 1
@export var exit_hint := ""
var _stage: Node
var _objective: PanelContainer
var _timer := 0.0
var current_target: Node3D
var _arrow: MeshInstance3D
var _door: MeshInstance3D
var _annex_arrow: MeshInstance3D
var _annex_ring: MeshInstance3D
const ANNEX_PURPLE := Color("ca92ff")
var _route_point := Vector3.ZERO
var _route_lead := 3.0
var _rooms: Array[BasementRoom] = []
var _active_encounter: BasementRoom
var _annex_door: Node3D
const ARROW_TURN_RESPONSE := 12.0

func _ready() -> void:
	# Boss showcases pause gameplay on entry. Hide route art on that same pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent()
	var layer := CanvasLayer.new()
	layer.name = "ObjectiveHUD"
	layer.layer = 27
	add_child(layer)
	_objective = OBJECTIVE.new()
	layer.add_child(_objective)
	get_viewport().size_changed.connect(_layout_objective.call_deferred)
	_arrow = _marker(false)
	_door = _marker(true)
	if floor_number == 3:
		_annex_arrow = _marker(false, ANNEX_PURPLE)
		_annex_ring = _marker(true, ANNEX_PURPLE)
		_annex_arrow.hide()
		_annex_ring.hide()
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


func _marker(ring: bool, color := Color(1, 0.78, 0.2)) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	if ring:
		var shape := TorusMesh.new()
		shape.inner_radius = 0.75
		shape.outer_radius = 0.9
		result.mesh = shape
	else:
		var shape := ImmediateMesh.new()
		shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for vertex in [Vector3(0, 0, 0.6), Vector3(-0.35, 0, -0.3), Vector3(0.35, 0, -0.3)]: shape.surface_add_vertex(vertex)
		shape.surface_end()
		result.mesh = shape
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Keep the nearby direction readable through doorway lintels/cover.
	# The distant goal ring retains normal world occlusion.
	material.no_depth_test = not ring
	result.material_override = material
	result.set_meta("mentor_route_direction", not ring)
	add_child(result)
	return result

func _invalidate() -> void:
	var finder = _stage.get_node("B%d/Pathfinder" % floor_number)
	finder._built = false
	finder._astar.clear()
	finder._ids.clear()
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
	_arrow.hide()
	_door.hide()
	_hide_b3_annex_route()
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
	if not is_instance_valid(_annex_door) or not GameManager.is_door_unlocked("bsm3_boss"):
		return false
	var seal := _stage.get_node_or_null("B%d/FairySeal" % floor_number) as Node3D
	return seal != null and actor.global_position.x < seal.global_position.x \
			and actor.global_position.z >= seal.global_position.z - 5.0 \
			and actor.global_position.z < seal.global_position.z + 35.0


func _update_annex(actor: Player, arrow_was_visible: bool) -> void:
	var annex := _annex_door.get_parent()
	var first: BasementRoom = annex.get_node("Ossuary" if floor_number == 1 else "SealedArchive")
	var mechanism := annex.get_node("WardenStores" if floor_number == 1 else "RitualStudy")
	var boss: BasementRoom = _annex_door.reveal_root.get_node("DemonSlime" if floor_number == 1 else "Warden")
	var instruction := ""
	var destination := Vector3.INF
	if not first.is_cleared:
		current_target = first.get_node("Trigger")
		destination = first.global_position + Vector3.UP
		instruction = "Đến phòng chiến đấu khu mở rộng."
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
		instruction = "Đến phòng chiến đấu tiếp theo."
	else:
		current_target = (_annex_door.reveal_root.get_node("ExitToB3") if floor_number == 1
			else annex.get_node("ToAnnexB1"))
		instruction = "Quay về B3." if floor_number == 1 else "Xuống B1 mở rộng."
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
		var annex := _stage.get_node("B3/ToAnnexB2")
		if annex.is_unlocked() and ResourceLoader.exists(annex.target_stage):
			_draw_b3_route(actor, $Annex.global_position, _annex_arrow, _annex_ring, 1.55)
	if not quest.is_empty():
		text += ("\n" if not text.is_empty() else "") + "Giải cứu tù nhân · " + quest
	_objective.present(int(cleared), 1, text)


func _hide_b3_annex_route() -> void:
	if _annex_arrow != null:
		_annex_arrow.hide()
		_annex_ring.hide()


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
	var path: PackedVector3Array = finder.find_path(actor.global_position, destination)
	# The pathfinder snaps both endpoints to the nearest grid cell.
	if path.is_empty() or path[-1].distance_to(destination) > 3.0:
		return false
	_door.global_position = destination + Vector3.UP * 0.08
	_door.show()
	_set_arrow_route(path, actor, arrow_was_visible, annex_route)
	return true


func _set_arrow_route(path: PackedVector3Array, actor: Node3D, was_visible: bool, annex_route: bool) -> void:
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
		_hide_b3_annex_route()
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
