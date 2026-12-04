extends Stage
## Arrival/return scaffold only. The user will describe the summit's final content later.
const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
func _init() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	ARCH.floor_map(world,"Landing",[Rect2(-8,-8,16,16)],24)
	ARCH.walls(world,Rect2(-8,-8,16,16),{})
	ARCH.sign(world,Vector3(0,3,1),"ĐỈNH LÂU ĐÀI",30)
	ARCH.sign(world,Vector3(0,2.1,1),"Khu vực chờ thiết kế",22)
	var door := preload("res://levels/objects/door/door.tscn").instantiate()
	door.name = "Door_to_b2"
	door.id = "summit_from_b2"
	door.target_stage = "res://levels/level_1/castle_b2.tscn"
	door.target_door = "castle_b2_from_summit"
	door.position = Vector3(0,1,-7)
	add_child(door)
func _ready() -> void:
	super._ready()
	player.set_collision_mask_value(9,true)
