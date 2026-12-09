extends Node3D
## B2 has solid furniture painted into the Wall GridMap with no native shape.

const SOLID_PROPS := [120, 159, 341, 589, 598]

@export var wall: GridMap


func _ready() -> void:
	var library := wall.mesh_library
	transform = wall.transform
	for item in SOLID_PROPS:
		if not library.get_item_shapes(item).is_empty():
			continue
		var cells := wall.get_used_cells_by_item(item)
		if cells.is_empty():
			continue
		var mesh := library.get_item_mesh(item)
		var shape := mesh.create_trimesh_shape()
		for cell in cells:
			var solid := StaticBody3D.new()
			solid.collision_layer = 1
			solid.collision_mask = 0
			var basis := wall.get_cell_item_basis(cell).scaled(Vector3.ONE * wall.cell_scale)
			solid.transform = Transform3D(basis, wall.map_to_local(cell)) * library.get_item_mesh_transform(item)
			var collider := CollisionShape3D.new()
			collider.shape = shape
			solid.add_child(collider)
			add_child(solid)
