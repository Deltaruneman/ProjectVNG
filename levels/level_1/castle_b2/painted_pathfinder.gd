extends GridPathfinder
## Include the saved painted walls while retaining the native floor/cover graph.
@export var wall_maps: Array[GridMap] = []
func _blocked_cells() -> Dictionary[Vector3i,bool]:
	var blocked := super._blocked_cells()
	for map in wall_maps:
		if not is_instance_valid(map): continue
		for cell in map.get_used_cells():
			var center := map.to_global(map.map_to_local(cell))
			var normal := map.global_basis*map.get_cell_item_basis(cell).z*0.55
			for point in [center-normal,center+normal]:
				blocked[floor_map.local_to_map(floor_map.to_local(point))] = true
	return blocked
