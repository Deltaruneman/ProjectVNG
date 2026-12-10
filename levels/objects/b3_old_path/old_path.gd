@tool
extends Node3D

const KKD: MeshLibrary = preload("res://assets/meshes/KKD_library.tres")

func _ready() -> void:
	var built := get_node_or_null("PathVisuals")
	if built != null:
		built.free()
	built = Node3D.new()
	built.name = "PathVisuals"
	add_child(built)
	var earth := _material(Color("34352f"))
	var moss := _material(Color("344c36"))
	var stone := _material(Color("777d76"))
	# Visual overlay only: Foxy continues to walk on the existing continuous GridMap floor.
	for i in 9:
		var x := float(i) * 1.22
		var offset := sin(float(i) * 1.8) * 0.24
		_box(built, "Earth", Vector3(x, 0.018, offset), Vector3(1.60, 0.025, 2.9), earth)
		for lane in [-1, 1]:
			var tile := MeshInstance3D.new()
			tile.name = "BrokenFlagstone"
			tile.mesh = KKD.get_item_mesh(109 if (i + lane) % 3 == 0 else 110)
			tile.position = Vector3(x + lane * 0.12, 0.055, offset + lane * 0.72)
			tile.rotation.y = 0.045 * sin(float(i * 3 + lane))
			tile.scale = Vector3(0.65 + float(i % 3) * 0.08, 0.16, 0.62)
			built.add_child(tile)
		if i % 2 == 0:
			_box(built, "MossPatch", Vector3(x + 0.22, 0.038, offset + (1.49 if i % 4 == 0 else -1.49)), Vector3(0.54, 0.025, 0.43), moss)
	# These staggered boulders take over from the dungeon walls at the end of the hall.
	# Their colliders overlap along each edge while leaving the middle route clear.
	var rock_positions := [
		Vector3(3.7, 0, -3.78), Vector3(5.0, 0, -3.88), Vector3(6.35, 0, -3.69),
		Vector3(7.75, 0, -3.88), Vector3(9.18, 0, -3.71), Vector3(10.45, 0, -3.91),
		Vector3(3.72, 0, 3.83), Vector3(5.12, 0, 3.70), Vector3(6.52, 0, 3.91),
		Vector3(7.9, 0, 3.73), Vector3(9.25, 0, 3.90), Vector3(10.55, 0, 3.72),
	]
	for i in rock_positions.size():
		var pos: Vector3 = rock_positions[i]
		var radius := 0.72 + float((i * 3) % 4) * 0.14
		var height := 0.95 + float((i * 5) % 3) * 0.28
		var boulder := StaticBody3D.new()
		boulder.name = "BorderBoulder%02d" % i
		boulder.position = pos
		boulder.collision_layer = 1
		boulder.collision_mask = 0
		built.add_child(boulder)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(radius * 1.65, height * 0.82, radius * 1.65)
		shape.shape = box
		shape.position.y = height * 0.41
		boulder.add_child(shape)
		var visual := MeshInstance3D.new()
		visual.name = "LowPolyStone"
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 7
		mesh.rings = 3
		mesh.material = stone
		visual.mesh = mesh
		visual.scale = Vector3(radius, height * 0.5, radius * 0.85)
		visual.position.y = height * 0.45
		visual.rotation.y = float(i) * 0.47
		boulder.add_child(visual)
		_box(built, "RockMoss", pos + Vector3(-0.18, height * 0.82, 0.11), Vector3(0.48, 0.06, 0.38), moss)

func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.98
	return result

func _box(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.position = position
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	parent.add_child(instance)
