extends Node
## Adds a scene-local clearance around standard Basement wall tile collision.
## The shared MeshLibrary and its other scene users stay unchanged.

const HiddenPassage := preload("res://levels/level_1/basement_expansion/hidden_passage.gd")

const HORIZONTAL_PADDING := 0.35
const MIN_WALL_BOX_DEPTH := 1.2
const FOOT_BLOCKER_HEIGHT := 1.2
const FOOT_BLOCKER_DEPTH := 2.3
const FOOT_BLOCKER_WIDTH_SCALE := 1.3
const FOOT_BLOCKER_SCALE := 1.35
const GATE_CLEARANCE_MARGIN := 0.25
# A 3 m approach plus character clearance, including narrow B3 corridors.
const GATE_APPROACH_HALF_DEPTH := 3.5


func _ready() -> void:
	call_deferred("_pad_wall_collision")


func _pad_wall_collision() -> void:
	var local_libraries: Dictionary = {}
	var gates: Array[RoomGate] = []
	var doorways := _doorway_clearances()
	for candidate: Node in get_parent().find_children("*", "Node3D", true, false):
		if candidate is RoomGate:
			gates.append(candidate as RoomGate)
	for candidate: Node in get_parent().find_children("*", "GridMap", true, false):
		var grid := candidate as GridMap
		if grid == null or str(grid.name) != "Wall" or grid.mesh_library == null:
			continue
		var source := grid.mesh_library
		var source_id := source.get_instance_id()
		var local_library: MeshLibrary
		if local_libraries.has(source_id):
			local_library = local_libraries[source_id]
		else:
			local_library = source.duplicate() as MeshLibrary
			var changed := false
			for item_id: int in source.get_item_list():
				var item_name := source.get_item_name(item_id).to_lower()
				# Keep the authored arch/frame shapes; padding them narrows the passage.
				if not item_name.begins_with("wall") or item_name.begins_with("wall_doorway"):
					continue
				var shapes: Array = source.get_item_shapes(item_id)
				var expanded_shapes := shapes.duplicate()
				var item_changed := false
				for shape_index in range(0, shapes.size(), 2):
					var shape: Variant = shapes[shape_index]
					if not shape is BoxShape3D:
						continue
					var expanded := (shape as BoxShape3D).duplicate() as BoxShape3D
					expanded.size.x += HORIZONTAL_PADDING * 2.0
					expanded.size.z = maxf(expanded.size.z, MIN_WALL_BOX_DEPTH)
					expanded_shapes[shape_index] = expanded
					item_changed = true
				if item_changed:
					local_library.set_item_shapes(item_id, expanded_shapes)
					changed = true
			if not changed:
				continue
			local_libraries[source_id] = local_library
		grid.mesh_library = local_library
		_add_wall_foot_blockers(grid, source, gates, doorways)


func _add_wall_foot_blockers(grid: GridMap, library: MeshLibrary, gates: Array[RoomGate], doorways: Array[Dictionary]) -> void:
	var blocker_body: StaticBody3D
	for cell: Vector3i in grid.get_used_cells():
		var item_id := grid.get_cell_item(cell)
		if library.get_item_name(item_id).to_lower() != "wall":
			continue
		var shapes: Array = library.get_item_shapes(item_id)
		for shape_index in range(0, shapes.size(), 2):
			var wall_shape: Variant = shapes[shape_index]
			if not wall_shape is BoxShape3D:
				continue
			var box := wall_shape as BoxShape3D
			var wall_shape_transform: Transform3D = shapes[shape_index + 1]
			var blocker_transform := wall_shape_transform
			var scaled_blocker_height := FOOT_BLOCKER_HEIGHT * FOOT_BLOCKER_SCALE
			blocker_transform.origin.y += (scaled_blocker_height - box.size.y) * 0.5
			var foot_box := BoxShape3D.new()
			foot_box.size = Vector3((box.size.x + HORIZONTAL_PADDING * 2.0) * FOOT_BLOCKER_WIDTH_SCALE, FOOT_BLOCKER_HEIGHT * FOOT_BLOCKER_SCALE, FOOT_BLOCKER_DEPTH * FOOT_BLOCKER_SCALE)
			var cell_basis := grid.get_cell_item_basis(cell).scaled(Vector3.ONE * grid.cell_scale)
			var item_transform := Transform3D(cell_basis, grid.map_to_local(cell)) * library.get_item_mesh_transform(item_id)
			var global_blocker_transform := grid.global_transform * item_transform * blocker_transform
			if _overlaps_gate_clearance(gates, global_blocker_transform, foot_box.size) \
					or _overlaps_doorway_clearance(doorways, global_blocker_transform, foot_box.size):
				continue
			if blocker_body == null:
				blocker_body = StaticBody3D.new()
				blocker_body.name = "_InvisibleWallFootBlockers"
				blocker_body.collision_layer = grid.collision_layer
				blocker_body.collision_mask = 0
				get_parent().add_child(blocker_body)
			var collision := CollisionShape3D.new()
			collision.shape = foot_box
			blocker_body.add_child(collision)
			collision.transform = blocker_body.global_transform.affine_inverse() * global_blocker_transform
			break


func _overlaps_gate_clearance(gates: Array[RoomGate], blocker_transform: Transform3D, blocker_size: Vector3) -> bool:
	for gate in gates:
		if not is_instance_valid(gate):
			continue
		var local_transform := gate.global_transform.affine_inverse() * blocker_transform
		var basis := local_transform.basis
		var half_lateral := (
			absf(basis.x.x) * blocker_size.x
			+ absf(basis.y.x) * blocker_size.y
			+ absf(basis.z.x) * blocker_size.z
		) * 0.5
		var half_depth := (
			absf(basis.x.z) * blocker_size.x
			+ absf(basis.y.z) * blocker_size.y
			+ absf(basis.z.z) * blocker_size.z
		) * 0.5
		if absf(local_transform.origin.x) <= gate.width * 0.5 + half_lateral + GATE_CLEARANCE_MARGIN \
				and absf(local_transform.origin.z) <= half_depth + GATE_APPROACH_HALF_DEPTH:
			return true
	return false


## Standalone arches and secret/transition doorways need the same clearance as
## RoomGate doors. Read authored bounds without changing tile or barrier shapes.
func _doorway_clearances() -> Array[Dictionary]:
	var clearances: Array[Dictionary] = []
	for candidate: Node in get_parent().find_children("*", "GridMap", true, false):
		var grid := candidate as GridMap
		if grid.mesh_library == null:
			continue
		var library := grid.mesh_library
		for cell: Vector3i in grid.get_used_cells():
			var item_id := grid.get_cell_item(cell)
			if not library.get_item_name(item_id).to_lower().begins_with("wall_doorway"):
				continue
			var mesh := library.get_item_mesh(item_id)
			if mesh == null:
				continue
			var bounds := mesh.get_aabb()
			var cell_basis := grid.get_cell_item_basis(cell).scaled(Vector3.ONE * grid.cell_scale)
			var mesh_transform := grid.global_transform * Transform3D(cell_basis, grid.map_to_local(cell)) * library.get_item_mesh_transform(item_id)
			clearances.append({
				"transform": mesh_transform * Transform3D(Basis.IDENTITY, bounds.get_center()),
				"size": bounds.size,
			})
	# Secret passages can have no painted doorway tile (e.g. B2 ForgottenCache).
	# Use their authored barrier bounds even after opening clears the concealed tiles.
	for candidate: Node in get_parent().find_children("*", "Area3D", true, false):
		if not candidate is HiddenPassage:
			continue
		var barrier := candidate.get_node_or_null("WallCollision/CollisionShape3D") as CollisionShape3D
		if barrier == null or not barrier.shape is BoxShape3D:
			continue
		clearances.append({
			"transform": barrier.global_transform,
			"size": (barrier.shape as BoxShape3D).size,
		})
	return clearances


func _overlaps_doorway_clearance(doorways: Array[Dictionary], blocker_transform: Transform3D, blocker_size: Vector3) -> bool:
	for doorway: Dictionary in doorways:
		var doorway_transform: Transform3D = doorway.transform
		var local_transform := doorway_transform.affine_inverse() * blocker_transform
		var basis := local_transform.basis
		var half_size := (
			basis.x.abs() * blocker_size.x
			+ basis.y.abs() * blocker_size.y
			+ basis.z.abs() * blocker_size.z
		) * 0.5
		var doorway_half_size: Vector3 = doorway.size * 0.5
		doorway_half_size.x += GATE_CLEARANCE_MARGIN
		doorway_half_size.z = maxf(doorway_half_size.z, GATE_APPROACH_HALF_DEPTH)
		var offset := local_transform.origin.abs()
		if offset.x <= doorway_half_size.x + half_size.x \
				and offset.y <= doorway_half_size.y + half_size.y \
				and offset.z <= doorway_half_size.z + half_size.z:
			return true
	return false
