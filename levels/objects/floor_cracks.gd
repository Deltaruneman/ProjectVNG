extends Node3D
## Rải vết nứt lên sàn lúc màn chạy. Chỉ để nhìn, không có va chạm.
## Vị trí cố định theo seed. Stage tự thêm node này.

const ROOM_BUDGET := {
	"basement_1.tscn": 36, "basement_2.tscn": 38, "basement_3.tscn": 10,
	"castle.tscn": 28, "castle_b2.tscn": 24, "castle_summit.tscn": 4,
}
# Short, deliberately separated patches. All other connecting floors stay clean.
const HALL_PATCHES := {
	"basement_1.tscn": [Rect2(68, 60, 9, 9), Rect2(38, 10, 8, 8)],
	"basement_2.tscn": [Rect2(42, 21, 7, 9), Rect2(75, 59, 9, 8)],
	"basement_3.tscn": [Rect2(19, -5, 9, 7)],
	"castle.tscn": [Rect2(6, 16, 7, 12), Rect2(83, 24, 8, 8)],
	"castle_b2.tscn": [Rect2(16, 61, 9, 11), Rect2(33, 40, 6, 8)],
}
const DIR := "res://assets/effects/floor_cracks/"
const STONE := ["crack_0", "crack_1", "crack_2", "crack_3", "crack_4", "pit_0", "pit_1"]
const HALF := 0.95

var _avoid: Array[Vector3] = []
var _room_shapes: Array[CollisionShape3D] = []
var _meshes := {}
var _batches := {}
var _placed: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _fog: Node


func _ready() -> void:
	var stage := get_parent()
	var filename: String = stage.scene_file_path.get_file()
	if not ROOM_BUDGET.has(filename):
		return
	# Draw the lit alpha material once under the opaque loader. Physics is still
	# suspended here, so placement and floor raycasts must stay after the wait.
	var warming: bool = stage is Stage and get_tree().paused and GameManager.is_changing() and DisplayServer.get_name() != "headless"
	if warming:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _mesh(STONE[0])
		batch.instance_count = 1
		batch.set_instance_transform(0, Transform3D.IDENTITY)
		var warmup := MultiMeshInstance3D.new()
		warmup.name = "CrackWarmup"
		warmup.multimesh = batch
		warmup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(warmup)
		warmup.global_position = stage.player.global_position
		RenderingServer.frame_post_draw.connect(warmup.queue_free, CONNECT_ONE_SHOT)
		# Map art and deferred fog setup must finish before reading the static cells.
		await get_tree().process_frame
	else:
		await _wait_for_floor()
	if not is_inside_tree():
		return
	_collect_layout(stage)
	var room_points: Array[Dictionary] = []
	var hall_points: Array[Dictionary] = []
	var patches: Array = HALL_PATCHES.get(filename, [])
	for grid: GridMap in stage.find_children("*", "GridMap", true, false):
		if not str(grid.name).contains("Floor") or grid.mesh_library == null:
			continue
		var cells := grid.get_used_cells()
		cells.sort()
		var separate_room := grid.get_parent().get_parent().name in [&"SecretRooms", &"Expansion"]
		for cell in cells:
			var point := grid.to_global(grid.map_to_local(cell))
			var candidate := {"owner": grid, "point": point}
			if separate_room or _inside_room(point):
				room_points.append(candidate)
			elif patches.any(func(patch: Rect2): return patch.has_point(Vector2(point.x, point.z))):
				hall_points.append(candidate)
	for shape: CollisionShape3D in stage.find_children("Floor", "CollisionShape3D", true, false):
		for point in _shape_points(shape):
			room_points.append({"owner": shape.get_parent(), "point": point})
	_room_shapes.clear()
	if warming:
		await _wait_for_floor()
		if not is_inside_tree():
			return
	_rng.seed = hash(stage.scene_file_path)
	_fog = stage.get_node_or_null("ExplorationFog")
	_scatter(room_points, ROOM_BUDGET[filename])
	_scatter(hall_points, 2 if filename == "basement_3.tscn" else 3)
	_build_batches()
	_avoid.clear()


func _wait_for_floor() -> void:
	# The loader suspends stage collisions while warming up the incoming scene.
	while is_inside_tree() and GameManager.is_changing():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	# Wait for the GridMap and its fog materials to finish updating physics.
	await get_tree().physics_frame
	await get_tree().physics_frame


func _collect_layout(node: Node) -> void:
	if node is BasementRoom:
		var trigger := node.get_node_or_null("Trigger/CollisionShape3D") as CollisionShape3D
		if trigger != null and trigger.shape is BoxShape3D:
			_room_shapes.append(trigger)
		for gate in node.entry_gates + node.exit_gates:
			if is_instance_valid(gate):
				_avoid.append(gate.global_position)
	if node is Node3D and (node.is_in_group("floor_hazards") or node.is_in_group("spawn_points")
			or node is InteractiveArea3D or node is RoomGate
			or node.name in [&"ClearReward", &"TowerAscent", &"Treasure", &"Spawn"]
			or str(node.name).begins_with("MagicTile") or str(node.name).ends_with("Merchant")
			or (node is Marker3D and node.get_parent().name == &"SpawnPoints")):
		_avoid.append(node.global_position)
	for child in node.get_children():
		_collect_layout(child)


func _inside_room(point: Vector3) -> bool:
	for trigger in _room_shapes:
		var half := (trigger.shape as BoxShape3D).size * 0.5
		var local := trigger.to_local(point)
		if absf(local.x) < half.x - 1.0 and absf(local.z) < half.z - 1.0 and absf(local.y) < half.y + 2.0:
			return true
	return false


func _shape_points(shape: CollisionShape3D) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var size := Vector3.ZERO
	if shape.shape is BoxShape3D:
		size = (shape.shape as BoxShape3D).size
	elif shape.shape is CylinderShape3D:
		var round_shape := shape.shape as CylinderShape3D
		size = Vector3(round_shape.radius * 2.0, round_shape.height, round_shape.radius * 2.0)
	# Điểm ngoài mép hình tròn sẽ bị raycast loại.
	for x in range(int(size.x / 2.0)):
		for z in range(int(size.z / 2.0)):
			points.append(shape.to_global(Vector3(-size.x / 2.0 + 1.0 + x * 2.0,
					size.y / 2.0, -size.z / 2.0 + 1.0 + z * 2.0)))
	return points


## Độ cao mặt sàn tại điểm, hoặc NAN nếu chỗ đó là tường, đồ vật hay khoảng trống.
func _floor_y(owner_node: Node, point: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3.0, point + Vector3.DOWN * 1.5, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider != owner_node or hit.normal.y < 0.95:
		return NAN
	return hit.position.y


func _scatter(candidates: Array[Dictionary], budget: int) -> void:
	for index in range(candidates.size() - 1, 0, -1):
		var swap := _rng.randi_range(0, index)
		var candidate := candidates[index]
		candidates[index] = candidates[swap]
		candidates[swap] = candidate
	var count := 0
	for candidate in candidates:
		if count >= budget:
			return
		var point: Vector3 = candidate.point
		if not is_instance_valid(candidate.owner):
			continue
		var floor_node: Node3D = candidate.owner
		if _avoid.any(func(a: Vector3): return absf(a.y - point.y) < 3.0 and Vector2(a.x - point.x, a.z - point.z).length_squared() < 11.56):
			continue
		if _placed.any(func(other: Vector3): return other.distance_squared_to(point) < 16.0):
			continue
		var y := _floor_y(floor_node, point)
		if is_nan(y):
			continue
		var flat := true
		for corner in [Vector3(HALF, 0, HALF), Vector3(HALF, 0, -HALF), Vector3(-HALF, 0, HALF), Vector3(-HALF, 0, -HALF)]:
			flat = flat and absf(_floor_y(floor_node, Vector3(point.x, y, point.z) + corner) - y) < 0.05
		if not flat:
			continue
		count += 1
		_placed.append(point)
		var basis := Basis(Vector3.UP, _rng.randi_range(0, 3) * PI / 2.0)
		var transform_on_floor := floor_node.global_transform.affine_inverse() * Transform3D(basis, Vector3(point.x, y + 0.015, point.z))
		_add_mark(floor_node, STONE[_rng.randi_range(0, STONE.size() - 1)], transform_on_floor)


func _add_mark(floor_node: Node3D, key: String, pose: Transform3D) -> void:
	var region := Vector2i.ZERO
	if _fog != null:
		region = _fog.floor_decoration_region(floor_node.to_global(pose.origin))
	var floor_regions: Dictionary = _batches.get_or_add(floor_node, {})
	var textures: Dictionary = floor_regions.get_or_add(region, {})
	var poses: Array = textures.get_or_add(key, [])
	poses.append(pose)


func _build_batches() -> void:
	for floor_node in _batches:
		for textures: Dictionary in _batches[floor_node].values():
			for key: String in textures:
				_attach_batch(floor_node, key, textures[key])
	_batches.clear()


func _attach_batch(floor_node: Node3D, key: String, poses: Array) -> void:
	var anchor: Vector3 = poses[0].origin
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _mesh(key)
	batch.instance_count = poses.size()
	for index in poses.size():
		var relative: Transform3D = poses[index]
		relative.origin -= anchor
		batch.set_instance_transform(index, relative)
	var marks := MultiMeshInstance3D.new()
	marks.name = "Crack"
	marks.position = anchor
	marks.multimesh = batch
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.add_to_group("floor_cracks")
	floor_node.add_child(marks, true)


func _mesh(key: String) -> PlaneMesh:
	if not _meshes.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + key + ".png")
		material.albedo_color = Color(0.72, 0.72, 0.78, 0.86)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var quad := PlaneMesh.new()
		quad.size = Vector2(HALF * 2.0, HALF * 2.0)
		quad.material = material
		_meshes[key] = quad
	return _meshes[key]
