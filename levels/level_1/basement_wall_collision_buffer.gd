extends Node
## Adds a scene-local clearance around standard Basement wall tile collision.
## The shared MeshLibrary and its other scene users stay unchanged.

const HORIZONTAL_PADDING := 0.35
const MIN_WALL_BOX_DEPTH := 1.2
const FOOT_BLOCKER_HEIGHT := 1.2
const FOOT_BLOCKER_DEPTH := 2.3
const FOOT_BLOCKER_WIDTH_SCALE := 1.3
const FOOT_BLOCKER_SCALE := 1.35


func _ready() -> void:
	call_deferred("_pad_wall_collision")


func _pad_wall_collision() -> void:
	var local_libraries: Dictionary = {}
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
				if not source.get_item_name(item_id).to_lower().begins_with("wall"):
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
		_add_wall_foot_blockers(grid, source)


func _add_wall_foot_blockers(grid: GridMap, library: MeshLibrary) -> void:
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
			var cell_basis := grid.get_cell_item_basis(cell).scaled(Vector3.ONE * grid.cell_scale)
			var item_transform := Transform3D(cell_basis, grid.map_to_local(cell)) * library.get_item_mesh_transform(item_id)
			if blocker_body == null:
				blocker_body = StaticBody3D.new()
				blocker_body.name = "_InvisibleWallFootBlockers"
				blocker_body.collision_layer = grid.collision_layer
				blocker_body.collision_mask = 0
				get_parent().add_child(blocker_body)
			var collision := CollisionShape3D.new()
			var foot_box := BoxShape3D.new()
			foot_box.size = Vector3((box.size.x + HORIZONTAL_PADDING * 2.0) * FOOT_BLOCKER_WIDTH_SCALE, FOOT_BLOCKER_HEIGHT * FOOT_BLOCKER_SCALE, FOOT_BLOCKER_DEPTH * FOOT_BLOCKER_SCALE)
			collision.shape = foot_box
			blocker_body.add_child(collision)
			collision.transform = blocker_body.global_transform.affine_inverse() * grid.global_transform * item_transform * blocker_transform
			break
