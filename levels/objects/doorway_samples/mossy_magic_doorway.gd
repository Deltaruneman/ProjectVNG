@tool
extends "res://levels/objects/doorway_samples/magic_doorway.gd"

## B3's old garden threshold. The inherited energy, gem, light and particles keep
## their existing inactive/activating/active behavior; only the stone frame changes.
func _build() -> void:
	super._build()
	var built := get_node("PrototypeGeometry") as Node3D
	for child in built.get_children():
		if child.name.begins_with("KayKitStoneFrame") or child.name.begins_with("Moss") \
				or child.name.begins_with("InsetRune") or child.name.begins_with("ArchStone"):
			child.free()
	var stone := _mat(Color("777c74"), 0.96)
	var dark_stone := _mat(Color("585e58"), 0.98)
	var moss := _mat(Color("405e39"), 0.98)
	var light_moss := _mat(Color("5c7849"), 0.96)
	var vine := _mat(Color("37563c"), 0.97)
	for side in [-1, 1]:
		var x := float(side) * 1.52
		_blob(built, "AncientFoot", Vector3(x, 0.24, 0), Vector3(0.72, 0.24, 0.59), dark_stone, 7)
		for section in 4:
			var y := 0.69 + float(section) * 0.64
			var lean := sin(float(section * 2 + side)) * 0.085
			_blob(built, "AncientPillar", Vector3(x + lean, y, 0), Vector3(0.43, 0.36, 0.38), stone if section % 2 == 0 else dark_stone, 7)
			if section in [1, 3]:
				_blob(built, "PillarMoss", Vector3(x + lean - float(side) * 0.08, y + 0.23, 0.24), Vector3(0.35, 0.10, 0.21), moss, 6)
		_blob(built, "MossyShoulder", Vector3(x, 3.23, 0), Vector3(0.66, 0.28, 0.45), moss, 7)
		var vine_start := Vector3(x + float(side) * 0.26, 3.26, 0.31)
		_strand(built, vine_start, Vector3(x + float(side) * 0.17, 2.46, 0.34), vine, 0.045)
		_strand(built, Vector3(x + float(side) * 0.17, 2.46, 0.34), Vector3(x + float(side) * 0.28, 1.61, 0.40), vine, 0.035)
		_blob(built, "VineLeaf", Vector3(x + float(side) * 0.16, 2.12, 0.41), Vector3(0.13, 0.24, 0.07), light_moss, 5)
	for index in 7:
		var theta := PI * float(index + 1) / 8.0
		var x := 1.55 * cos(theta)
		var y := 3.04 + 0.62 * sin(theta)
		_blob(built, "AncientArch", Vector3(x, y, 0), Vector3(0.49, 0.27, 0.39), stone if index % 2 == 0 else dark_stone, 7)
		if index % 2 == 0:
			_blob(built, "ArchMoss", Vector3(x - 0.07, y + 0.23, 0.03), Vector3(0.41, 0.10, 0.35), moss, 6)
	_blob(built, "CrownMoss", Vector3(-0.12, 3.76, 0.02), Vector3(0.82, 0.16, 0.40), light_moss, 7)
	# Keep every animated component inside the smaller, uneven stone opening.
	var surface := built.get_node("EnergySurface_NoCollision") as MeshInstance3D
	var plane := surface.mesh.duplicate() as PlaneMesh
	plane.size = Vector2(2.24, 2.72)
	surface.mesh = plane
	surface.position.y = 1.55
	var particles := built.get_node("CyanMintParticles") as CPUParticles3D
	particles.emission_box_extents = Vector3(0.98, 1.25, 0.10)

func _blob(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material, facets: int) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	item.position = position
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = facets
	mesh.rings = 3
	mesh.material = material
	item.mesh = mesh
	item.scale = size
	parent.add_child(item)

func _strand(parent: Node3D, start: Vector3, end: Vector3, material: Material, radius: float) -> void:
	var delta := end - start
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = delta.length()
	mesh.radial_segments = 5
	mesh.material = material
	item.mesh = mesh
	item.position = (start + end) * 0.5
	item.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(item)
