extends GridMap
## Safety collision follows the painted wall cells when the game starts.
@export var safety_height := 8.0
func _ready() -> void:
	var guards := StaticBody3D.new()
	guards.name = "PaintedWallSafety"
	guards.collision_layer = 256
	guards.collision_mask = 0
	add_child(guards)
	for cell in get_used_cells():
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0,safety_height,0.45)
		shape.shape = box
		var basis := get_cell_item_basis(cell)
		shape.transform = Transform3D(basis,map_to_local(cell)+Vector3.UP*safety_height*0.5)
		guards.add_child(shape)
