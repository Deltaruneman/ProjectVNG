extends Node3D
## Scene-local, actionable main objective. Never marks undiscovered secrets.
const OBJECTIVE := preload("res://ui/objective_panel.gd")
@export var floor_number := 1
@export var exit_hint := ""
var _stage: Node
var _objective: PanelContainer
var _timer := 0.0
var current_target: Marker3D
var _arrow: MeshInstance3D
var _door: MeshInstance3D
var _route_point := Vector3.ZERO
var _rooms: Array[BasementRoom] = []
var _active_encounter: BasementRoom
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
	for node in _stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom:
			_rooms.append(node)
			node.cleared.connect(_invalidate)
	_update_goal.call_deferred()


func _layout_objective() -> void:
	if not is_instance_valid(_stage.player):
		return
	var hud := _stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud != null and is_instance_valid(hud._bar):
		_objective.anchor_to(hud.health_frame_bounds(), hud.transform.x.length())


func _marker(ring: bool) -> MeshInstance3D:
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
	material.albedo_color = Color(1, 0.78, 0.2)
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
	_objective.visible = active
	if not active:
		return
	if floor_number == 3:
		if _active_encounter != null:
			current_target = null
			_objective.present(0, 1, "Hạ Dark Fairy để mở lối lên Garden.")
			return
		_update_garden_route(arrow_was_visible)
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

	if GameManager.is_door_unlocked("bsm3_boss"):
		var mechanism = _stage.get_node_or_null("B%d/Expansion/%s" % [floor_number, "WardenStores" if floor_number == 1 else "RitualStudy"])
		var text := "Khám phá khu mở rộng B%d." % floor_number
		if mechanism != null:
			var near: Vector3 = mechanism.global_position - actor.global_position
			if Vector2(near.x, near.z).length() < 10.0 and not mechanism.is_cleared:
				text += "\nKéo cần để mở kho." if floor_number == 1 else "\nKích hoạt hai ấn để mở lối."
		var annex_flag := "b1_secret_slime_clear" if floor_number == 1 else "b2_secret_warden_clear"
		if GameManager.is_door_unlocked(annex_flag):
			text += "\nCổng ở phòng boss đã mở."
		elif floor_number == 2:
			if not GameManager.is_door_unlocked("b2_annex_1"):
				text += "\nĐi về trái, dọn phòng chiến đấu."
			elif not GameManager.is_door_unlocked("b2_annex_2"):
				text = "Kích hoạt hai ấn ở phòng phía dưới."
			elif not GameManager.is_door_unlocked("b2_secret_warden_open"):
				text = "Mở vách cuối hành lang trái phòng chiến đấu."
			else:
				text = "Hạ Warden để mở lối xuống B1."
		_objective.present(completed, required_rooms.size(), text)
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


func _update_garden_route(arrow_was_visible: bool) -> void:
	current_target = $Exit
	var cleared := GameManager.is_door_unlocked("bsm3_boss")
	var quest := preload("res://scripts/b3_rescue_quest.gd").progress_text()
	_objective.visible = cleared or not quest.is_empty()
	var text := ""
	if cleared:
		text = "Theo dấu vàng tới lối lên Garden." if _show_route(_stage.player, arrow_was_visible) else "Tìm lối lên Garden."
	if not quest.is_empty():
		text += ("\n" if not text.is_empty() else "") + "Giải cứu tù nhân · " + quest
	_objective.present(int(cleared), 1, text)


func _show_route(actor: Node3D, arrow_was_visible: bool) -> bool:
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
	var path: PackedVector3Array = finder.find_path(actor.global_position, current_target.global_position)
	# The pathfinder snaps both endpoints to the nearest grid cell.
	if path.is_empty() or path[-1].distance_to(current_target.global_position) > 3.0:
		return false
	_door.global_position = current_target.global_position + Vector3.UP * 0.08
	_door.show()
	_set_arrow_route(path, actor, arrow_was_visible)
	return true


func _set_arrow_route(path: PackedVector3Array, actor: Node3D, was_visible: bool) -> void:
	for point in path:
		var offset := point - actor.global_position
		offset.y = 0.0
		if offset.length() >= 3.0:
			_route_point = point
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
	_arrow.global_position = actor.global_position + direction * 3.0 + Vector3.UP * 0.05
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
	_update_arrow(delta)
