extends Node3D
## Authored cover stays physical; footprint markers make the native graph respect its full size.
const CLEARANCE := 0.85
func _ready() -> void:
	set_meta("layout_version", 1)
	var floor_map := get_parent().get_node_or_null("World/Floor") as GridMap
	if floor_map == null:
		return
	var rectangles: Array[Rect2] = []
	for child in find_children("*", "Node3D", true, false):
		if child is DecorProp and child.collision_size != Vector3.ZERO:
			var prop := child as DecorProp
			var dimensions := prop.collision_size
			var box: AABB = prop.global_transform * AABB(prop.collision_offset + Vector3(-dimensions.x * 0.5, 0, -dimensions.z * 0.5), dimensions)
			rectangles.append(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)).grow(CLEARANCE))
	var markers := Node3D.new()
	markers.name = "CoverFootprints"
	add_child(markers)
	for cell in floor_map.get_used_cells():
		var point := floor_map.to_global(floor_map.map_to_local(cell))
		for rectangle in rectangles:
			if rectangle.has_point(Vector2(point.x, point.z)):
				var marker := Marker3D.new()
				markers.add_child(marker)
				marker.global_position = point
				marker.add_to_group("path_blockers")
				break
