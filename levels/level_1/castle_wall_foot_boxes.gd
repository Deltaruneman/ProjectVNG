extends "res://levels/level_1/basement_wall_collision_buffer.gd"
## Castle-only wall-foot boxes. Keep native wall/library collision unchanged.
## Reuse Basement dimensions and doorway exclusion, with stacked-floor filtering.

func _pad_wall_collision() -> void:
	_add_transition_door_buffers()
	var clearances := _castle_clearances()
	for floor_name in ["F1", "F2"]:
		var floor_root := get_parent().get_node(floor_name) as Node3D
		if floor_root.has_node("_InvisibleWallFootBlockers"):
			continue
		var gates: Array[RoomGate] = []
		for candidate in floor_root.find_children("*", "Node3D", true, false):
			if candidate is RoomGate:
				gates.append(candidate as RoomGate)
		var body := StaticBody3D.new()
		body.name = "_InvisibleWallFootBlockers"
		body.collision_layer = (floor_root.get_node("World/WallCollision") as StaticBody3D).collision_layer
		body.collision_mask = 0
		floor_root.add_child(body)
		var floor_y := floor_root.global_position.y + float(get_parent().base_height)
		for grid_name in ["Wall", "Stair-Wall"]:
			var grid := floor_root.get_node_or_null("World/" + grid_name) as GridMap
			if grid != null and grid.mesh_library != null:
				_add_castle_wall_feet(body, grid, floor_y, gates, clearances)

func _add_transition_door_buffers() -> void:
	for candidate in get_parent().find_children("*", "Node3D", true, false):
		if not candidate.scene_file_path.ends_with("/door.tscn"):
			continue
		var body := candidate.get_node("StaticBody3D") as StaticBody3D
		if body.has_node("FootClearance"):
			continue
		var original := body.get_node("CollisionShape3D") as CollisionShape3D
		var box := BoxShape3D.new()
		box.size = Vector3((original.shape as BoxShape3D).size.x + HORIZONTAL_PADDING * 2.0, FOOT_BLOCKER_HEIGHT * FOOT_BLOCKER_SCALE, FOOT_BLOCKER_DEPTH * FOOT_BLOCKER_SCALE)
		var clearance := CollisionShape3D.new()
		clearance.name = "FootClearance"
		clearance.shape = box
		# Keep the low buffer at the door's ground anchor; the original full-height
		# door plane stays intact. Its F area still overlaps the safe front stance.
		clearance.position.y = box.size.y * 0.5
		body.add_child(clearance)

func _add_castle_wall_feet(body: StaticBody3D, grid: GridMap, floor_y: float, gates: Array[RoomGate], clearances: Array[Dictionary]) -> void:
	var library := grid.mesh_library
	for cell in grid.get_used_cells():
		var item_id := grid.get_cell_item(cell)
		if library.get_item_name(item_id).to_lower() not in ["wall", "wall_cracked", "wall_pillar"]:
			continue
		var shapes: Array = library.get_item_shapes(item_id)
		# Castle's cracked/pillar art has no library shapes: its authored
		# WallCollision is solid. Use the same full wall module as its buffer.
		if shapes.is_empty():
			for source_item: int in library.get_item_list():
				if library.get_item_name(source_item).to_lower() == "wall":
					shapes = library.get_item_shapes(source_item)
					if not shapes.is_empty(): break
		for index in range(0, shapes.size(), 2):
			if not shapes[index] is BoxShape3D:
				continue
			var wall_box := shapes[index] as BoxShape3D
			var shape_transform: Transform3D = shapes[index + 1]
			var cell_basis := grid.get_cell_item_basis(cell).scaled(Vector3.ONE * grid.cell_scale)
			var world := grid.global_transform * Transform3D(cell_basis, grid.map_to_local(cell)) * library.get_item_mesh_transform(item_id)
			var bottom := world * (shape_transform.origin - Vector3.UP * wall_box.size.y * 0.5)
			# Castle walls have two rows; only the foot at this floor gets a buffer.
			if absf(bottom.y - floor_y) > 0.05:
				continue
			var foot_box := BoxShape3D.new()
			foot_box.size = Vector3((wall_box.size.x + HORIZONTAL_PADDING * 2.0) * FOOT_BLOCKER_WIDTH_SCALE, FOOT_BLOCKER_HEIGHT * FOOT_BLOCKER_SCALE, FOOT_BLOCKER_DEPTH * FOOT_BLOCKER_SCALE)
			shape_transform.origin.y += (foot_box.size.y - wall_box.size.y) * 0.5
			var foot_transform := world * shape_transform
			if _overlaps_gate_clearance(gates, foot_transform, foot_box.size) or _overlaps_doorway_clearance(clearances, foot_transform, foot_box.size):
				continue
			var collision := CollisionShape3D.new()
			collision.name = str(grid.name) + "_" + str(cell)
			collision.shape = foot_box
			body.add_child(collision)
			collision.global_transform = foot_transform
			break

func _castle_clearances() -> Array[Dictionary]:
	var clearances := _doorway_clearances()
	# The ramp and its two interaction landings protect the entire stairs route.
	for path in ["F1/Stairs/Ramp/Shape", "F1/Stairs/AutoClimb/Shape", "F2/StairsDown/Shape"]:
		var shape := get_parent().get_node(path) as CollisionShape3D
		clearances.append({"transform": shape.global_transform, "size": (shape.shape as BoxShape3D).size})
	# Transition doors can be placed on an ordinary wall cell, with no arch tile.
	for candidate in get_parent().find_children("*", "Node3D", true, false):
		if candidate.scene_file_path.ends_with("/door.tscn"):
			var shape := candidate.get_node("StaticBody3D/CollisionShape3D") as CollisionShape3D
			clearances.append({"transform": shape.global_transform, "size": (shape.shape as BoxShape3D).size})
	return clearances