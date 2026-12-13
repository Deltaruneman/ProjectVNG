@tool
extends RoomGate

## Four instances replace only the F1 Executioner arena's red X visuals.
## BasementRoom still owns the existing entry-gate state and save lifecycle.
const GateVisual := preload("res://levels/level_1/kaykit_gate_visual.gd")
const ApproachClearance := preload("res://levels/objects/approach_clearance.gd")
const ROWS := 3
const BARS_WIDTH := 3.621445
const BARS_BOTTOM := 0.607715
const BARS_HEIGHT := 2.469594
const DROP_SECONDS := 0.5

@export_range(1, 32, 1) var module_count := 8
@export_range(0.0, 3.0, 0.05) var exterior_stop_offset := 0.0
@export_range(0.0, 12.0, 0.1) var interior_sight_depth := 0.0

var _sections: Array[Node3D] = []
var _exterior_stop: CollisionShape3D
var _interior_sight: Area3D
var _interior_materials: Dictionary[Material, Material] = {}
var _motion: Tween
var _applied := false


func _rebuild() -> void:
	if is_instance_valid(_built):
		_built.queue_free()
	_built = Node3D.new()
	_built.name = "_Built"
	add_child(_built, false, Node.INTERNAL_MODE_BACK)
	_sections.clear()
	var bars := GateVisual._extract_ironwork()
	var row_height := height / float(ROWS)
	var step := width / float(module_count)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.19, 0.22, 0.25)
	metal.metallic = 0.45
	metal.roughness = 0.58
	for row in ROWS:
		var section := Node3D.new()
		section.name = "BarsRow%d" % (row + 1)
		section.position.y = row * row_height
		_built.add_child(section)
		_sections.append(section)
		for column in module_count:
			var module := MeshInstance3D.new()
			module.name = "KayKitIron%02d" % (column + 1)
			module.mesh = bars
			module.scale = Vector3(step / BARS_WIDTH, row_height / BARS_HEIGHT, 1.0)
			module.position = Vector3(-width * 0.5 + (column + 0.5) * step,
				-BARS_BOTTOM * module.scale.y, 0.0)
			section.add_child(module)
		# Thin metal rails join the reused KayKit bars and hide row seams.
		for y in [0.06, row_height - 0.06]:
			var rail := MeshInstance3D.new()
			var rail_mesh := BoxMesh.new()
			rail_mesh.size = Vector3(width, 0.12, 0.17)
			rail_mesh.material = metal
			rail.mesh = rail_mesh
			rail.position.y = y
			section.add_child(rail)
	_build_collision()
	_exterior_stop = null
	if exterior_stop_offset > 0.0:
		var stop_shape := BoxShape3D.new()
		stop_shape.size = Vector3(width, 1.6, 0.1)
		var stop := ApproachClearance.new()
		stop.name = "ExteriorApproach"
		stop.shape = stop_shape
		stop.position = Vector3(0, 0.8, 0.25)
		stop.stop_offset = exterior_stop_offset
		stop.disabled = start_open
		_body.add_child(stop)
		_exterior_stop = stop
	_interior_sight = null
	_interior_materials.clear()
	if interior_sight_depth > 0.0 and not Engine.is_editor_hint():
		_build_interior_sight()
	# A retry may instantiate during a paused boss presentation. Deferred physics
	# updates wait for unpause, so the initial open collider must start disabled.
	_shape.disabled = start_open
	_applied = false


func _build_interior_sight() -> void:
	# The camera looks through the tall bars from this side. Preserve the
	# arena's walkable space and fade the ironwork while the player is behind it.
	var zone := Area3D.new()
	zone.name = "InteriorSight"
	zone.collision_layer = 0
	zone.collision_mask = 2
	zone.monitorable = false
	zone.position = Vector3(0, height * 0.5, -interior_sight_depth * 0.5)
	var bounds := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, interior_sight_depth)
	bounds.shape = box
	zone.add_child(bounds)
	_interior_sight = zone
	_built.add_child(zone)
	zone.body_entered.connect(_update_interior_sight.unbind(1))
	zone.body_exited.connect(_update_interior_sight.unbind(1))


func _update_interior_sight() -> void:
	if not is_instance_valid(_interior_sight):
		return
	var fade := false
	if not is_open:
		for body in _interior_sight.get_overlapping_bodies():
			if body is Player:
				fade = true
				break
	for section in _sections:
		for child in section.get_children():
			var part := child as MeshInstance3D
			if not fade:
				part.material_override = null
				continue
			var source := part.mesh.surface_get_material(0) as StandardMaterial3D
			if source == null:
				continue
			if not _interior_materials.has(source):
				var faded := source.duplicate() as StandardMaterial3D
				faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				faded.albedo_color.a = 0.25
				_interior_materials[source] = faded
			part.material_override = _interior_materials[source]


func _set_open_state(want_open: bool) -> void:
	super._set_open_state(want_open)
	if is_instance_valid(_exterior_stop):
		_exterior_stop.set_deferred("disabled", want_open)
	_update_interior_sight()


func _apply(want_open: bool, animated: bool) -> void:
	if _applied and want_open == is_open:
		return
	_set_open_state(want_open)
	if _sections.is_empty():
		return
	if is_instance_valid(_motion):
		_motion.kill()
	var parked_y := height * (ROWS - 1.0) / ROWS
	if not animated:
		for row in _sections.size():
			_sections[row].position.y = parked_y if want_open else row * height / ROWS
			_sections[row].visible = not want_open
		_applied = true
		return
	# The boss introduction pauses the tree. Finish the drop while that shot plays.
	_motion = create_tween().set_parallel(true).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for row in _sections.size():
		var section := _sections[row]
		section.visible = true
		var destination := parked_y if want_open else row * height / ROWS
		_motion.tween_property(section, "position:y", destination, DROP_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if want_open:
		_motion.chain().tween_callback(_hide_sections)
	_applied = true


func _hide_sections() -> void:
	for section in _sections:
		section.visible = false
