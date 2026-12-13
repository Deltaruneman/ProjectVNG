extends Node3D
## Rải vết nứt lên sàn lúc màn chạy. Chỉ để nhìn, không có va chạm.
## Vị trí cố định theo seed. Stage tự thêm node này.

const STAGES := ["basement_1.tscn", "basement_2.tscn", "basement_3.tscn",
		"castle.tscn", "castle_b2.tscn", "castle_summit.tscn"]
const DIR := "res://assets/effects/floor_cracks/"
const STONE := ["crack_0", "crack_1", "crack_2", "crack_3", "crack_4", "pit_0", "pit_1"]
const CELLS_PER_MARK := 6
const HALF := 0.95

var _avoid: Array[Vector3] = []
var _meshes := {}


func _ready() -> void:
	var stage := get_parent()
	if not stage.scene_file_path.get_file() in STAGES:
		return
	# Đợi va chạm của GridMap vào physics space.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_collect_avoid(stage)
	for grid: GridMap in stage.find_children("*", "GridMap", true, false):
		if str(grid.name).contains("Floor") and grid.mesh_library != null:
			_scatter(grid, _grid_points(grid), STONE)
	for shape: CollisionShape3D in stage.find_children("Floor", "CollisionShape3D", true, false):
		_scatter(shape.get_parent(), _shape_points(shape), STONE)


func _collect_avoid(node: Node) -> void:
	if node is Node3D and (node.scene_file_path.contains("_tile")
			or str(node.name).contains("MagicTile")):
		_avoid.append((node as Node3D).global_position)
	for child in node.get_children():
		_collect_avoid(child)


func _grid_points(grid: GridMap) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for cell in grid.get_used_cells():
		points.append(grid.to_global(grid.map_to_local(cell)))
	return points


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
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 3.0, point + Vector3.DOWN * 1.5)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider != owner_node or hit.normal.y < 0.95:
		return NAN
	return hit.position.y


func _scatter(owner_node: Node3D, points: Array[Vector3], textures: Array) -> void:
	var valid: Array[Vector3] = []
	for point in points:
		if _avoid.any(func(a: Vector3): return absf(a.y - point.y) < 3.0 and Vector2(a.x - point.x, a.z - point.z).length() < 2.6):
			continue
		var y := _floor_y(owner_node, point)
		if is_nan(y):
			continue
		var flat := true
		for corner in [Vector3(HALF, 0, HALF), Vector3(HALF, 0, -HALF), Vector3(-HALF, 0, HALF), Vector3(-HALF, 0, -HALF)]:
			flat = flat and absf(_floor_y(owner_node, Vector3(point.x, y, point.z) + corner) - y) < 0.05
		if flat:
			valid.append(Vector3(point.x, y, point.z))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(owner_node.get_parent().name) + str(owner_node.name))
	for i in range(valid.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := valid[i]
		valid[i] = valid[j]
		valid[j] = swap
	var chosen: Array[Vector3] = []
	var wanted := roundi(valid.size() / float(CELLS_PER_MARK))
	for point in valid:
		if chosen.size() >= wanted:
			break
		if chosen.all(func(other: Vector3): return other.distance_to(point) > 2.9):
			chosen.append(point)
	# Mỗi vết là một node riêng: sương khám phá ẩn/hiện theo từng node, gộp MultiMesh sẽ bị ẩn cả cụm.
	var inverse := owner_node.global_transform.affine_inverse()
	for point in chosen:
		var basis := Basis(Vector3.UP, rng.randi_range(0, 3) * PI / 2.0)
		var view := MeshInstance3D.new()
		view.name = "Crack"
		view.mesh = _mesh(textures[rng.randi_range(0, textures.size() - 1)])
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Đặt làm con của sàn để ẩn/hiện cùng tầng.
		view.transform = inverse * Transform3D(basis, point + Vector3.UP * 0.015)
		view.add_to_group("floor_cracks")
		owner_node.add_child(view, true)


func _mesh(key: String) -> PlaneMesh:
	if not _meshes.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + key + ".png")
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var quad := PlaneMesh.new()
		quad.size = Vector2(HALF * 2.0, HALF * 2.0)
		quad.material = material
		_meshes[key] = quad
	return _meshes[key]
