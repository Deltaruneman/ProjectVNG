extends RefCounted
## Floor components split at authored walls and door thresholds. No physics/nav mutation.
const HIDDEN_PASSAGE := preload("res://levels/level_1/basement_expansion/hidden_passage.gd")
const STEPS := [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.FORWARD, Vector3i.BACK]
var points: Dictionary[Vector3i, Vector3] = {}
var regions: Dictionary[Vector3i, int] = {}
var seams: Dictionary[Vector3i, bool] = {}
var walls: Dictionary[Vector3i, bool] = {}
var world_walls: Dictionary[Vector3i, GridMap] = {}
var counts: Array[int] = []
var seeds: Array[Vector3i] = []
var _wall_owners: Dictionary = {}
var _floor_layers: Dictionary[int, bool] = {}

static func cell(point: Vector3) -> Vector3i:
	return Vector3i(floori(point.x / 2), floori(point.y / 4), floori(point.z / 2))

func build(stage: Node, floors: Array[Dictionary]) -> void:
	for floor in floors:
		for point: Vector3 in floor.points:
			points[cell(point)] = point
			_floor_layers[cell(point).y] = true
	for candidate in stage.find_children("*", "GridMap", true, false):
		var grid := candidate as GridMap
		if not str(grid.name).to_lower().contains("wall") or grid.mesh_library == null: continue
		# These corridor doors have a persistent threshold. The temporary stone
		# face is cleared on open and must not change region IDs across reloads.
		var passage := grid.get_parent() as HIDDEN_PASSAGE
		if passage != null and passage.reveal_connector and grid.name == &"ConcealedWall":
			continue
		for at: Vector3i in grid.get_used_cells():
			var key := cell(grid.to_global(grid.map_to_local(at)))
			if not points.has(key): continue
			var item := grid.get_cell_item(at)
			if grid.mesh_library.get_item_name(item).begins_with("wall_doorway_"):
				seams[key] = true
			else:
				walls[key] = true
				if grid.name == &"Wall" and grid.get_parent().name == &"World":
					world_walls[key] = grid
	# A gate can be wider than one floor tile, including optional annex entries.
	# Open/closed states never merge regions: visibility changes at the threshold.
	for node in stage.find_children("*", "Node3D", true, false):
		# Breakable secret walls have an authored hurt volume even after their
		# GridMap is cleared. Keep that volume as a room threshold after reload.
		if node.has_signal("wall_broken"):
			var hurt := node.get_node_or_null("HurtArea3D")
			if hurt != null:
				for shape_node in hurt.find_children("*","CollisionShape3D",true,false):
					if not shape_node.shape is BoxShape3D: continue
					var bounds: AABB = shape_node.global_transform * AABB(-shape_node.shape.size/2,shape_node.shape.size)
					for key: Vector3i in points:
						var at: Vector3 = points[key]
						if at.x >= bounds.position.x and at.x <= bounds.end.x and at.z >= bounds.position.z and at.z <= bounds.end.z: seams[key] = true
		if not node is RoomGate and not ("reveal_root" in node and "opened" in node): continue
		var width: float = node.width if node is RoomGate else 6.0
		var depth := 1.05 if node is HIDDEN_PASSAGE and node.reveal_connector else 0.95
		for key: Vector3i in points:
			var local: Vector3 = node.to_local(points[key])
			if absf(local.y) < 2 and absf(local.z) < depth and absf(local.x) < width / 2:
				seams[key] = true
	for key: Vector3i in points:
		if regions.has(key) or walls.has(key) or seams.has(key): continue
		var id := counts.size()
		var queue: Array[Vector3i] = [key]
		regions[key] = id
		var cursor := 0
		while cursor < queue.size():
			var at := queue[cursor]
			cursor += 1
			for step: Vector3i in STEPS:
				var next := at + step
				if not points.has(next) or regions.has(next) or walls.has(next) or seams.has(next): continue
				regions[next] = id
				queue.append(next)
		counts.append(queue.size())
		seeds.append(key)

func region_at(point: Vector3, previous := -1) -> int:
	var key := cell(point)
	if regions.has(key): return regions[key]
	# Within a doorway/edge use the closest real floor on the current side.
	# A small tie preference prevents flicker when standing on the exact seam.
	var best := 10.0
	var result := -1
	for layer: int in _floor_layers:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var candidate := Vector3i(key.x+dx,layer,key.z+dz)
				if not regions.has(candidate): continue
				var at: Vector3 = points[candidate]
				# Airborne enemies and tall prop pivots belong to the floor below.
				var distance := Vector2(at.x-point.x,at.z-point.z).length_squared()+absf(at.y-point.y)*0.01
				if regions[candidate] == previous: distance -= 0.15
				if distance < best:
					best = distance
					result = regions[candidate]
	return result

func seed_key(region: int) -> String:
	var at := seeds[region]
	return "%d:%d:%d" % [at.x,at.y,at.z]

## An outer corner can be a one-cell island because both adjacent wall cells
## were excluded from the flood fill. Keep its owner for floor rendering only.
func corner_floor_owner(key: Vector3i, grid: GridMap) -> int:
	var island: int = regions.get(key, -1)
	if island < 0 or counts[island] != 1:
		return -1
	var owner := -1
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			if world_walls.get(key + Vector3i(dx, 0, 0)) != grid \
					or world_walls.get(key + Vector3i(0, 0, dz)) != grid:
				continue
			var diagonal: int = regions.get(key + Vector3i(dx, 0, dz), -1)
			if diagonal < 0 or counts[diagonal] == 1:
				continue
			if owner >= 0 and owner != diagonal:
				return -1
			owner = diagonal
	return owner

func wall_owners(key: Vector3i) -> Array[int]:
	if _wall_owners.has(key): return _wall_owners[key]
	var result: Array[int] = []
	for step: Vector3i in STEPS:
		if regions.has(key+step) and not result.has(regions[key+step]): result.append(regions[key+step])
	# A pure outer corner has walls on its cardinal sides and floor diagonally.
	# Never let a diagonal room override a corridor that owns a cardinal face.
	if result.is_empty():
		for dx in [-1,1]:
			for dz in [-1,1]:
				var adjacent := key+Vector3i(dx,0,dz)
				if regions.has(adjacent) and not result.has(regions[adjacent]): result.append(regions[adjacent])
	_wall_owners[key] = result
	return result
