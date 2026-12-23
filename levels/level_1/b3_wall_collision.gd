extends Node3D
## The B3 Wall GridMap mixes solid walls with decorative items without shapes.

const CRACKED_WALL := 192
const FOOTPRINTS := preload("res://assets/map/arcana_25d/footprints.gd")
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
		for cell in wall.get_used_cells_by_item(item):
			var collider := CollisionShape3D.new()
			collider.position = offset
			var solid := StaticBody3D.new()
			solid.collision_layer = 1
			solid.collision_mask = 0
			var basis := wall.get_cell_item_basis(cell).scaled(Vector3.ONE * wall.cell_scale)
			solid.transform = Transform3D(basis, wall.map_to_local(cell)) * library.get_item_mesh_transform(item)
			if item == CRACKED_WALL:
				collider.shape = shape
			else:
				var prop := BoxShape3D.new()
				prop.size = FOOTPRINTS.local_size(library.get_item_name(item), global_basis * solid.basis)
				collider.shape = prop
				collider.position.y = prop.size.y * 0.5
			solid.add_child(collider)
			add_child(solid)
