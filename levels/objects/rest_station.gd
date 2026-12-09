extends Node3D
## An explicit Garden rest point; no healing, reset or loot reroll.
var _label: Label3D
func _ready() -> void:
	var bench := preload("res://assets/vendor/KayKit_Dungeon/Assets/gltf/bed_frame.gltf").instantiate() as Node3D
	bench.scale = Vector3.ONE * 1.3
	add_child(bench)
	var bedding := preload("res://assets/vendor/KayKit_Dungeon/Assets/gltf/bed_floor.gltf").instantiate() as Node3D
	bedding.scale = Vector3.ONE * 1.3
	bedding.position.y = 0.15
	add_child(bedding)
	_label = Label3D.new()
	_label.position.y = 2.2
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 32
	_label.pixel_size = 0.008
	add_child(_label)
	var area := InteractiveArea3D.new()
	area.name = "Interaction"
	area.prompt_height = 2.8
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.8
	collision.shape = sphere
	collision.position.y = 0.8
	area.add_child(collision)
	area.interacted.connect(_rest)
	add_child(area)
	GameManager.world_cycle_changed.connect(_refresh)
	_refresh()
func _refresh() -> void:
	_label.text = "Điểm nghỉ · Đợi đến ngày" if GameManager.is_night() else "Điểm nghỉ · Đợi đến đêm"
func _rest() -> void:
	GameManager.rest_until_next_phase()
