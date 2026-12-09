@tool
extends StaticBody3D

## Body layer 32 is the existing normal-melee body-contact mask; layer 1 blocks Foxy.
@export var blocking := true
@export_range(0.8, 2.5, 0.05) var half_width := 2.3
@export_range(1.0, 3.4, 0.05) var web_height := 3.1

var broken := false
var _visual: Node3D
var _shape: CollisionShape3D

func _ready() -> void:
	collision_layer = 33 if blocking else 0
	collision_mask = 0
	_visual = Node3D.new()
	_visual.name = "Silk"
	add_child(_visual)
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color("ccd7d5")
	silk.roughness = 0.9
	silk.emission_enabled = true
	silk.emission = Color("526a70")
	silk.emission_energy_multiplier = 0.15
	var center := Vector3(0, web_height * 0.53, 0)
	var tips: Array[Vector3] = []
	for index in 12:
		var angle := TAU * float(index) / 12.0
		var tip := Vector3(0, web_height * (0.52 + 0.47 * sin(angle)), half_width * cos(angle))
		tips.append(tip)
		_strand(_visual, center, tip, silk, 0.019)
	for ring in [0.28, 0.53, 0.78, 0.98]:
		for index in 12:
			var a: Vector3 = center.lerp(tips[index], ring)
			var b: Vector3 = center.lerp(tips[(index + 1) % 12], ring)
			_strand(_visual, a, b, silk, 0.013)
	# A few loose, uneven strands make the panel look aged rather than like a flat decal.
	_strand(_visual, tips[2], Vector3(0, web_height * 0.70, half_width * 0.33), silk, 0.012)
	_strand(_visual, tips[9], Vector3(0, web_height * 0.13, -half_width * 0.25), silk, 0.012)
	if blocking:
		_shape = CollisionShape3D.new()
		_shape.name = "BlockingShape"
		var box := BoxShape3D.new()
		box.size = Vector3(0.22, web_height, half_width * 2.0)
		_shape.shape = box
		_shape.position.y = web_height * 0.5
		add_child(_shape)

func destroy_by_melee() -> bool:
	if broken or not blocking:
		return false
	broken = true
	# Release the path in the same contact, before the short silk-collapse animation.
	collision_layer = 0
	_shape.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(0.06, 0.55, 0.55), 0.18)
	tween.tween_callback(queue_free)
	return true

func _strand(parent: Node3D, start: Vector3, end: Vector3, material: Material, radius: float) -> void:
	var delta := end - start
	var line := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = delta.length()
	tube.radial_segments = 5
	tube.material = material
	line.mesh = tube
	line.position = (start + end) * 0.5
	line.quaternion = Quaternion(Vector3.UP, delta.normalized())
	parent.add_child(line)
