@tool
class_name MagicDoorwayVisual
extends Node3D
## Visual state only. Existing portal triggers/teleport and unlock rules stay external.

signal state_changed(value: String)
signal activated
signal deactivated

const KAYKIT: MeshLibrary = preload("res://assets/meshes/KKD_library.tres")
const SURFACE: Shader = preload("res://levels/objects/doorway_samples/magic_surface.gdshader")
const TRANSITION_TIME := 1.0

@export var start_active := false

var state := "inactive"
var _surface: MeshInstance3D
var _surface_material: ShaderMaterial
var _gem_material: StandardMaterial3D
var _light: OmniLight3D
var _particles: CPUParticles3D
var _motion: Tween
var _energy := 0.0


func _ready() -> void:
	_build()
	set_active_immediate(start_active)


func activate() -> void:
	_command(true)


func deactivate() -> void:
	_command(false)


## 0 = dormant, 1 = fully open. Read by flat artwork that replaces the mesh.
func energy() -> float:
	return _energy


func set_active_immediate(value: bool) -> void:
	if is_instance_valid(_motion):
		_motion.kill()
	_set_energy(1.0 if value else 0.0)
	_particles.emitting = value
	state = "active" if value else "inactive"
	state_changed.emit(state)


func _command(value: bool) -> void:
	if value and (state == "active" or state == "activating"):
		return
	if not value and (state == "inactive" or state == "deactivating"):
		return
	if is_instance_valid(_motion):
		_motion.kill()
	state = "activating" if value else "deactivating"
	state_changed.emit(state)
	if value:
		_particles.emitting = true
	else:
		_particles.emitting = false # Existing particles finish their lifetime.
	var end_value := 1.0 if value else 0.0
	var duration := maxf(0.1, TRANSITION_TIME * absf(end_value - _energy))
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_set_energy, _energy, end_value, duration)
	_motion.tween_callback(_finish.bind(value))


func _finish(value: bool) -> void:
	state = "active" if value else "inactive"
	state_changed.emit(state)
	if value:
		activated.emit()
	else:
		deactivated.emit()


func _set_energy(value: float) -> void:
	_energy = clampf(value, 0.0, 1.0)
	_surface_material.set_shader_parameter("activation", _energy)
	_gem_material.emission_energy_multiplier = 0.1 + _energy * 1.7
	_light.light_energy = _energy * 0.75
	_particles.amount = 20 # Bounded for multiple simultaneous portals.


func _build() -> void:
	var built := get_node_or_null("PrototypeGeometry")
	if built != null:
		built.free()
	built = Node3D.new()
	built.name = "PrototypeGeometry"
	add_child(built)
	var frame := MeshInstance3D.new()
	frame.name = "KayKitStoneFrame"
	frame.mesh = KAYKIT.get_item_mesh(198)
	built.add_child(frame)
	var moss := _mat(Color("63804d"), 0.96)
	var stone := _mat(Color("858e8b"), 0.97)
	var rune := _mat(Color("426c68"), 0.68)
	# Sparse low-poly moss and carved accents; no floating island from the reference.
	for side in [-1, 1]:
		_box(built, "MossFoot", Vector3(side * 1.90, 0.18, 0.30), Vector3(0.78, 0.32, 0.68), moss)
		for height in [1.1, 1.75, 2.4]:
			_box(built, "InsetRune", Vector3(side * 1.64, height, 0.38), Vector3(0.11, 0.28, 0.025), rune)
		_box(built, "MossShoulder", Vector3(side * 1.75, 3.13, 0.15), Vector3(0.53, 0.20, 0.49), moss)
		_box(built, "MossCrown", Vector3(side * 0.86, 3.66, 0.34), Vector3(0.38, 0.12, 0.28), moss)
	for index in 9:
		var theta := PI * float(index + 1) / 10.0
		var piece := _box(built, "ArchStone%02d" % index, Vector3(1.63 * cos(theta), 3.04 + 0.90 * sin(theta), 0.0), Vector3(0.62, 0.40, 0.58), stone)
		piece.rotation.z = theta - PI / 2.0
	_gem_material = _mat(Color("62b9b0"), 0.24)
	_gem_material.emission_enabled = true
	_gem_material.emission = Color("5bd8dd")
	_gem_material.emission_energy_multiplier = 0.1
	var gem := MeshInstance3D.new()
	gem.name = "CrownGem"
	var gem_mesh := SphereMesh.new()
	gem_mesh.radius = 0.25
	gem_mesh.height = 0.52
	gem_mesh.radial_segments = 8
	gem_mesh.rings = 4
	gem_mesh.material = _gem_material
	gem.mesh = gem_mesh
	gem.position = Vector3(0, 4.05, 0.40)
	built.add_child(gem)
	_surface_material = ShaderMaterial.new()
	_surface_material.shader = SURFACE
	_surface = MeshInstance3D.new()
	_surface.name = "EnergySurface_NoCollision"
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.94, 2.95)
	plane.material = _surface_material
	_surface.mesh = plane
	_surface.rotation_degrees.x = 90.0
	_surface.position = Vector3(0, 1.54, 0.06)
	built.add_child(_surface)
	_particles = CPUParticles3D.new()
	_particles.name = "CyanMintParticles"
	_particles.amount = 20
	_particles.lifetime = 1.3
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(1.30, 1.35, 0.12)
	_particles.direction = Vector3(0, 1, 0)
	_particles.spread = 58.0
	_particles.gravity = Vector3(0, 0.15, 0)
	_particles.initial_velocity_min = 0.15
	_particles.initial_velocity_max = 0.52
	_particles.scale_amount_min = 0.50
	_particles.scale_amount_max = 1.0
	_particles.color = Color(1, 1, 1, 0.80)
	var gradient := Gradient.new()
	gradient.set_color(0, Color("55c9e9", 0.90))
	gradient.set_color(1, Color("8feaca", 0.0))
	gradient.add_point(0.55, Color("74e5b8", 0.75))
	_particles.color_ramp = gradient
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.055
	particle_mesh.height = 0.11
	particle_mesh.radial_segments = 6
	particle_mesh.rings = 2
	particle_mesh.material = _mat(Color("6cdbeb"), 0.3)
	_particles.mesh = particle_mesh
	_particles.position = Vector3(0, 1.53, 0.16)
	built.add_child(_particles)
	_light = OmniLight3D.new()
	_light.name = "PortalGlow"
	_light.light_color = Color("52c8d9")
	_light.omni_range = 3.2
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 2.05, 0.25)
	built.add_child(_light)


func _box(parent: Node3D, label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat
