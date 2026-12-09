extends Node3D
## The B3 Wall GridMap mixes solid walls with decorative items without shapes.

const CRACKED_WALL := 192
const SOLID_PROPS := [125, 497] # KayKit pillar_decorated and box_stacked.

@export var wall: GridMap


func _ready() -> void:
	var library := wall.mesh_library
	for item in [CRACKED_WALL] + SOLID_PROPS:
		if not library.get_item_shapes(item).is_empty():
			continue
		var mesh := library.get_item_mesh(item)
		var shape: Shape3D
		var offset := Vector3.ZERO
		if item == CRACKED_WALL:
			# The backing is solid. Small chips in the surface do not make a doorway.
			var box := BoxShape3D.new()
			box.size = Vector3(mesh.get_aabb().size.x, 3.0, 1.0)
			shape = box
			offset.y = 1.5
		else:
			shape = mesh.create_trimesh_shape()
		for cell in wall.get_used_cells_by_item(item):
			var collider := CollisionShape3D.new()
			collider.position = offset
			collider.shape = shape
			var solid := StaticBody3D.new()
			solid.collision_layer = 1
			solid.collision_mask = 0
			var basis := wall.get_cell_item_basis(cell).scaled(Vector3.ONE * wall.cell_scale)
			solid.transform = Transform3D(basis, wall.map_to_local(cell)) * library.get_item_mesh_transform(item)
			solid.add_child(collider)
			add_child(solid)
