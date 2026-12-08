@tool
extends Node3D

## Fixed KayKit wall at the north/upper rear of the stair, below F2 walking height.
## Uses the existing library mesh without modifying the shared MeshLibrary.
const LIBRARY := preload("res://assets/meshes/KKD_library.tres")
const WALL_ITEM := 182
const COLUMNS := 3
const MODULE_WIDTH := 4.0
const LOWER_HEIGHT := 4.0
const UPPER_SCALE := 0.8
const TOTAL_HEIGHT := LOWER_HEIGHT * (1.0 + UPPER_SCALE)

func _ready() -> void:
	var wall_mesh := LIBRARY.get_item_mesh(WALL_ITEM)
	if wall_mesh == null:
		push_error("Castle stair rear wall mesh is missing from KKD_library.")
		return
	for row in 2:
		for column in COLUMNS:
			var piece := MeshInstance3D.new()
			piece.name = "KayKitWall%d_%d" % [row, column]
			piece.mesh = wall_mesh
			piece.position = Vector3((column - 1) * MODULE_WIDTH, row * LOWER_HEIGHT, 0.0)
			if row == 1:
				piece.scale.y = UPPER_SCALE
			add_child(piece, false, Node.INTERNAL_MODE_BACK)
	var body := StaticBody3D.new()
	body.name = "Collision"
	add_child(body, false, Node.INTERNAL_MODE_BACK)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	# Keep the billboard Player's body outside the stone face at camera angles.
	box.size = Vector3(COLUMNS * MODULE_WIDTH, TOTAL_HEIGHT, 2.2)
	shape.shape = box
	shape.position.y = TOTAL_HEIGHT * 0.5
	body.add_child(shape)
