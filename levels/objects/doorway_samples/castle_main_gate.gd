@tool
extends "res://levels/objects/doorway_samples/castle_doorway.gd"

## Garden → Castle review variant. Inherits the existing hinge API and safety state machine.
const HINGE_X := 2.43
const LEAF_WIDTH := 2.43
const POST_X := 2.90
const SHOULDER_Y := 5.55
const APEX_Y := 7.12

func _build() -> void:
	var built := get_node_or_null("PrototypeGeometry")
	if built != null:
		built.free()
	built = Node3D.new()
	built.name = "PrototypeGeometry"
	add_child(built)
	var stone := _material(Color("747d88"), 0.97, 0.0)
	var stone_light := _material(Color("9199a0"), 0.96, 0.0)
	var stone_dark := _material(Color("545e69"), 0.98, 0.0)
	var wood := _material(Color("4b3025"), 0.94, 0.0)
	var wood_light := _material(Color("72503a"), 0.94, 0.0)
	var wood_dark := _material(Color("39251e"), 0.96, 0.0)
	var iron := _material(Color("273039"), 0.78, 0.28)
	var iron_highlight := _material(Color("67727a"), 0.76, 0.32)

	# Thick segmented posts and a pointed, overlapping Gothic crown. No giant scaled mesh.
	for side in [-1, 1]:
		var x := float(side) * POST_X
		_box(built, "Foundation", Vector3(x, 0.20, 0), Vector3(1.38, 0.40, 1.48), stone_dark)
		_box(built, "FoundationCap", Vector3(x, 0.46, 0), Vector3(1.17, 0.15, 1.30), stone_light)
		for tier in 5:
			var y := 0.99 + float(tier) * 1.03
			_box(built, "PostAshlar%02d" % tier, Vector3(x, y, 0), Vector3(0.88, 0.98, 1.02), stone if tier % 2 == 0 else stone_light)
			_box(built, "PostJoint%02d" % tier, Vector3(x, y + 0.51, 0), Vector3(1.02, 0.11, 1.12), stone_dark)
		_box(built, "ShoulderCap", Vector3(x, 5.56, 0), Vector3(1.22, 0.32, 1.25), stone_dark)
		_fixed_stone(built, "MainPostCollision", Vector3(x, 2.90, 0), Vector3(0.91, 5.80, 1.12))
		var start := Vector3(float(side) * 2.50, SHOULDER_Y, 0)
		var peak := Vector3(0, APEX_Y, 0)
		for part in 5:
			var from := start.lerp(peak, float(part) / 5.0)
			var to := start.lerp(peak, float(part + 1) / 5.0)
			var block := _box(built, "GothicVoussoir%02d" % part,
				(from + to) * 0.5, Vector3(from.distance_to(to) + 0.14, 0.70, 1.10),
				stone_light if part % 2 == 0 else stone)
			block.rotation.z = atan2(to.y - from.y, to.x - from.x)
			_fixed_arch(built, (from + to) * 0.5, Vector3(from.distance_to(to) + 0.12, 0.60, 1.05), block.rotation.z)
	_box(built, "ApexKeystone", Vector3(0, APEX_Y, 0), Vector3(0.82, 0.68, 1.22), stone_light)
	_box(built, "ApexInlay", Vector3(0, APEX_Y + 0.07, 0.63), Vector3(0.22, 0.42, 0.055), iron)

	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "LeftHinge" if side < 0 else "RightHinge"
		hinge.position = Vector3(float(side) * HINGE_X, 0, 0.04)
		built.add_child(hinge)
		var panel := Node3D.new()
		panel.name = "Leaf"
		hinge.add_child(panel)
		var center_x := -float(side) * LEAF_WIDTH * 0.5
		_box(panel, "DarkWoodCore", Vector3(center_x, 2.63, 0), Vector3(LEAF_WIDTH, 5.26, 0.34), wood_dark)
		# The top of each vertical board follows the pointed stone silhouette.
		for board in 7:
			var plank_x := center_x + (float(board) - 3.0) * 0.345
			var world_x := float(side) * HINGE_X + plank_x
			var top := 6.40 - 0.39 * absf(world_x)
			var plank_mat: Material = wood_light if board % 3 == 1 else wood
			_box(panel, "VerticalPlank%02d" % board,
				Vector3(plank_x, top * 0.5, 0.20), Vector3(0.342, top, 0.07), plank_mat)
			_box(panel, "PlankEdge%02d" % board,
				Vector3(plank_x - 0.15, top * 0.5, 0.251), Vector3(0.025, top - 0.12, 0.02), wood_dark)
		for band_y in [0.88, 2.52, 4.72]:
			_box(panel, "WroughtIronStrap", Vector3(center_x, band_y, 0.30),
				Vector3(LEAF_WIDTH - 0.08, 0.19, 0.09), iron)
			for rivet in [-2, -1, 0, 1, 2]:
				_rivet(panel, Vector3(center_x + float(rivet) * 0.45, band_y, 0.355), iron_highlight)
		for hinge_y in [0.92, 4.72]:
			_box(panel, "HingePlate", Vector3(-float(side) * 0.20, hinge_y, 0.38),
				Vector3(0.46, 0.36, 0.13), iron)
			_rivet(panel, Vector3(-float(side) * 0.22, hinge_y, 0.46), iron_highlight)
		# Large scroll and paired ring pulls read at the game's overhead camera distance.
		_scroll(panel, center_x, 3.58, 1.0, iron_highlight)
		_scroll(panel, center_x, 4.08, -1.0, iron_highlight)
		var handle_x := -float(side) * (LEAF_WIDTH - 0.33)
		_box(panel, "RingBackplate", Vector3(handle_x, 3.06, 0.38),
			Vector3(0.40, 0.55, 0.12), iron)
		_ring(panel, Vector3(handle_x, 2.97, 0.49), 0.19, iron_highlight)
		var body := StaticBody3D.new()
		body.name = "LeafCollision"
		panel.add_child(body)
		var leaf_shape := CollisionShape3D.new()
		var leaf_box := BoxShape3D.new()
		leaf_box.size = Vector3(LEAF_WIDTH, 5.30, 0.34)
		leaf_shape.shape = leaf_box
		leaf_shape.position = Vector3(center_x, 2.65, 0)
		body.add_child(leaf_shape)
		if side < 0:
			_left = hinge
			_left_body = body
		else:
			_right = hinge
			_right_body = body

	_sweep = Area3D.new()
	_sweep.name = "SafeClosingArea"
	_sweep.collision_layer = 0
	_sweep.collision_mask = 2
	built.add_child(_sweep)
	var sweep_shape := CollisionShape3D.new()
	var sweep_box := BoxShape3D.new()
	sweep_box.size = Vector3(5.0, 6.3, 3.2)
	sweep_shape.shape = sweep_box
	sweep_shape.position.y = 3.15
	_sweep.add_child(sweep_shape)
	_sweep.body_entered.connect(_on_sweep_entered)
	_sweep.body_exited.connect(_on_sweep_exited)
	_passage_block = StaticBody3D.new()
	_passage_block.name = "StationaryPassageBlock"
	built.add_child(_passage_block)
	var passage_shape := CollisionShape3D.new()
	var passage_box := BoxShape3D.new()
	passage_box.size = Vector3(4.86, 6.18, 0.20)
	passage_shape.shape = passage_box
	passage_shape.position = Vector3(0, 3.09, 0.04)
	_passage_block.add_child(passage_shape)

func _fixed_arch(parent: Node3D, position: Vector3, size: Vector3, angle: float) -> void:
	var body := StaticBody3D.new()
	body.name = "ArchCollision"
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = position
	body.rotation.z = angle
	body.add_child(shape)

func _rivet(parent: Node3D, position: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = "IronRivet"
	var mesh := SphereMesh.new()
	mesh.radius = 0.065
	mesh.height = 0.13
	mesh.radial_segments = 6
	mesh.rings = 2
	mesh.material = material
	node.mesh = mesh
	node.position = position
	parent.add_child(node)

func _bar(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var delta := b - a
	var node := MeshInstance3D.new()
	node.name = "WroughtCurve"
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = delta.length()
	mesh.radial_segments = 6
	mesh.material = material
	node.mesh = mesh
	node.position = (a + b) * 0.5
	node.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(node)

func _scroll(parent: Node3D, x: float, y: float, flip: float, material: Material) -> void:
	var previous := Vector3(x - 0.52 * flip, y - 0.26, 0.37)
	for step in 12:
		var t := float(step + 1) / 12.0
		var point := Vector3(x + flip * (-0.52 + 1.00 * t),
			y - 0.26 + 0.60 * sin(t * PI), 0.37)
		_bar(parent, previous, point, 0.049, material)
		previous = point

func _ring(parent: Node3D, center: Vector3, radius: float, material: Material) -> void:
	for step in 12:
		var a := TAU * float(step) / 12.0
		var b := TAU * float(step + 1) / 12.0
		_bar(parent,
			center + Vector3(cos(a) * radius, sin(a) * radius, 0),
			center + Vector3(cos(b) * radius, sin(b) * radius, 0), 0.035, material)
