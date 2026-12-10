extends Node3D
## Scene-local, actionable main objective. Never marks undiscovered secrets.
@export var floor_number := 1
var _stage: Node
var _label: Label
var _timer := 0.0
var current_target: Marker3D
var _arrow: MeshInstance3D
var _door: MeshInstance3D
var _route_point := Vector3.ZERO
const ARROW_TURN_RESPONSE := 12.0

func _ready() -> void:
	_stage = get_parent()
	var layer := CanvasLayer.new()
	layer.name = "ObjectiveHUD"
	layer.layer = 27
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(12, 34)
	_label.size = Vector2(235, 27)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_label)
	get_viewport().size_changed.connect(_layout_objective.call_deferred)
	_layout_objective.call_deferred()
	_arrow = _marker(false)
	_door = _marker(true)
	for room in _stage.find_children("*", "Node3D", true, false):
		if room is BasementRoom: room.cleared.connect(_invalidate)
	_update_goal.call_deferred()

func _layout_objective() -> void:
	if not is_instance_valid(_label) or not is_instance_valid(_stage.player): return
	var meter := _stage.player.get_node_or_null("Hud/RageMeter") as Control
	if meter == null: return
	# Convert canonical HUD bounds into this scene-local objective canvas.
	var shown := meter.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, meter.size)
	var local := _label.get_canvas_transform().affine_inverse() * shown
	_label.position = Vector2(local.position.x, local.end.y + 4.0)
	_label.size.x = minf(235.0, maxf(1.0, _label.get_viewport_rect().size.x - _label.position.x - 8.0))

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
	# B1 practice owns the immediate objective until its sample wave is complete.
	var practice := _stage.get_node_or_null("B1/Onboarding")
	if practice != null and practice.has_method("is_practice_active") and practice.is_practice_active():
		_label.hide()
		_arrow.hide()
		_door.hide()
		return
	if floor_number == 3:
		_update_garden_route()
		return
	var prefix := "bsm%d_room" % floor_number
	var completed := 0
	var required_rooms := [2, 3] if floor_number == 1 else [1, 2, 3]
	for number in required_rooms:
		if GameManager.is_door_unlocked(prefix + str(number)): completed += 1
	var progress := "Tuyến chính · %d/%d phòng\n" % [completed, required_rooms.size()]
	var target := "Main1"
	var text := "Mục tiêu: Theo dấu vàng tới phòng chiến đấu"
	if floor_number == 2 and not GameManager.is_door_unlocked(prefix + "1"):
		target = "Main1"
	elif not GameManager.is_door_unlocked(prefix + "2"):
		target = "Main2" if floor_number == 2 else "Main1"
	elif not GameManager.is_door_unlocked(prefix + "3"):
		target = "Boss"
		text = "Mục tiêu: Hạ boss để mở lối xuống B%d" % (floor_number + 1)
	else:
		target = "Exit"
		text = "Mục tiêu: Theo dấu vàng xuống B%d" % (floor_number + 1)
	current_target = get_node(target)
	var optional := ""
	var mechanism = _stage.get_node("B%d/Expansion/%s" % [floor_number, "WardenStores" if floor_number == 1 else "RitualStudy"])
	var near: Vector3 = mechanism.global_position - _stage.player.global_position
	if GameManager.is_door_unlocked("bsm3_boss") and Vector2(near.x, near.z).length() < 10 and not mechanism.is_cleared:
		optional = "\nTùy chọn: " + ("Kéo cần mở kho" if floor_number == 1 else "Kích hoạt hai ấn")
	_label.text = progress + text + optional
	var actor = _stage.player
	var engaged := false
	for room in _stage.find_children("*", "Node3D", true, false):
		if room is BasementRoom and room._locked_in and not room.is_cleared and room.wave_spawner != null:
			engaged = true
			var provider: RoomWaveSpawner = room.wave_spawner
			var remaining: int = provider._remaining.size() + provider._pending_spawns
			var wave_count: int = provider.config.waves.size() if provider.config != null else 0
			_label.text = "Wave %d/%d · Còn %d quái\n" % [provider._active_wave + 1, wave_count, remaining] + ("Phòng phụ — quay lại dấu vàng khi xong" if "Expansion" in str(_stage.get_path_to(room)) else "Tuyến chính — lối đi tiếp sáng sau trận")
			break
	var active: bool = actor.health > 0 and not actor.is_talking and Dialogic.current_timeline == null
	var exploring := GameManager.is_door_unlocked("bsm3_boss")
	if exploring and not engaged:
		var annex_goal := "Cổng về B3 đã mở tại phòng boss" if GameManager.is_door_unlocked("b1_secret_slime_clear") else "Hạ boss bí mật để mở lối về B3"
		if floor_number == 2:
			annex_goal = "Cổng xuống B1 đã mở tại phòng boss" if GameManager.is_door_unlocked("b2_secret_warden_clear") else "Hạ boss bí mật để mở lối xuống B1"
		_label.text = ("Khám phá khu mở rộng B%d · " % floor_number) + annex_goal + optional
	_label.visible = active
	_door.visible = active and not engaged and not exploring
	var arrow_was_visible := _arrow.visible
	_arrow.hide()
	_door.global_position = current_target.global_position + Vector3.UP * 0.08
	if not active or engaged or exploring: return
	var finder = _stage.get_node("B%d/Pathfinder" % floor_number)
	var path: PackedVector3Array = finder.find_path(actor.global_position, current_target.global_position)
	_set_arrow_route(path, actor, arrow_was_visible)

func _update_garden_route() -> void:
	current_target = $Exit
	var actor = _stage.player
	var active: bool = GameManager.is_door_unlocked("bsm3_boss") and actor.health > 0 and not actor.is_talking and Dialogic.current_timeline == null and not GameManager.is_changing() and not get_tree().paused
	_label.text = "Mục tiêu: Theo dấu vàng tới lối lên Garden"
	var quest := preload("res://scripts/b3_rescue_quest.gd").progress_text()
	if not quest.is_empty():
		_label.text = (_label.text + "\n" if active else "") + "Giải cứu tù nhân · " + quest
	var quest_visible: bool = not quest.is_empty() and actor.health > 0 and not actor.is_talking \
		and Dialogic.current_timeline == null and not GameManager.is_changing() and not get_tree().paused
	_label.visible = active or quest_visible
	_door.visible = active
	var arrow_was_visible := _arrow.visible
	_arrow.hide()
	_door.global_position = current_target.global_position + Vector3.UP * 0.08
	if not active: return
	var finder = _stage.get_node("B3/Pathfinder")
	var path: PackedVector3Array = finder.find_path(actor.global_position, current_target.global_position)
	_set_arrow_route(path, actor, arrow_was_visible)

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
	_timer -= delta
	if _timer <= 0:
		_timer = 0.2
		_update_goal()
	_update_arrow(delta)
