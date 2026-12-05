extends GridPathfinder
## Read authored Basement floors and gated doorways; never rewrite painted cells.
@export var additional_floor_maps: Array[GridMap] = []
var _doorway_cells: Dictionary[Vector3i, bool] = {}

func _build_once() -> void:
	if _built or floor_map == null:
		return
	_built = true
	_doorway_cells.clear()
	for node in get_parent().find_children("*", "Node3D", true, false):
		if node is RoomGate:
			_doorway_cells[floor_map.local_to_map(floor_map.to_local(node.global_position))] = true
	var blocked := _blocked_cells()
	var maps: Array[GridMap] = [floor_map]
	maps.append_array(additional_floor_maps)
	for map in maps:
		if map == null: continue
		for cell: Vector3i in map.get_used_cells():
			if _is_walkable(cell) and not blocked.has(cell) and not _ids.has(cell):
				var id := _astar.get_available_point_id()
				_astar.add_point(id, _point_of(cell))
				_ids[cell] = id
	for cell: Vector3i in _ids:
		for step: Vector3i in NEIGHBOURS:
			_join(cell, cell + step)
			if _is_stair(cell):
				_join(cell, cell + step + Vector3i.DOWN)

func _item_name(cell: Vector3i) -> String:
	var name := super._item_name(cell)
	if not name.is_empty(): return name
	for map in additional_floor_maps:
		if map == null or map.mesh_library == null: continue
		var item := map.get_cell_item(cell)
		if item != GridMap.INVALID_CELL_ITEM and map.mesh_library.get_item_list().has(item):
			return map.mesh_library.get_item_name(item)
	return ""

func _is_walkable(cell: Vector3i) -> bool:
	if not _has_prefix(_item_name(cell), walkable_prefixes): return false
	for up in [1, 2]:
		if floor_map.get_cell_item(cell + Vector3i(0, up, 0)) != GridMap.INVALID_CELL_ITEM:
			return false
	for map in obstacle_maps:
		for up in [0, 1, 2]:
			var item := map.get_cell_item(cell + Vector3i(0, up, 0))
			if item == GridMap.INVALID_CELL_ITEM: continue
			# A frame surrounds the passage; the live RoomGate still blocks its
			# cell via path_blockers while closed. Solid/ungated art stays blocked.
			if up == 0 and _doorway_cells.has(cell) and map.mesh_library != null \
					and map.mesh_library.get_item_name(item).begins_with("wall_doorway_"):
				continue
			return false
	for map in additional_floor_maps:
		if map == null: continue
		for up in [1, 2]:
			if map.get_cell_item(cell + Vector3i(0, up, 0)) != GridMap.INVALID_CELL_ITEM:
				return false
	return true
