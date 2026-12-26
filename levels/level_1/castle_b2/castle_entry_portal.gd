extends Node3D
## Portal presentation for the Castle B2 return gate; the parent Door keeps its interaction and collision.
const MIST_SHADER := preload("res://levels/level_1/castle_b2/mist_veil.gdshader")

var _mist: ShaderMaterial
var _phase := 0.0


func _ready() -> void:
	var door_sprite := get_parent().get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
	if is_instance_valid(door_sprite):
		door_sprite.hide()
	_build_portal()


func _process(delta: float) -> void:
	_phase += delta
	if is_instance_valid(_mist):
		_mist.set_shader_parameter("phase", _phase)


func _build_portal() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("323548")
	stone.metallic = 0.22
	stone.roughness = 0.68
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("8a6638")
	gold.metallic = 0.65
	gold.roughness = 0.38
	gold.emission_enabled = true
	gold.emission = Color("3d2711")
	for side in [-1.0, 1.0]:
		var column_mesh := CylinderMesh.new()
		column_mesh.top_radius = 0.24
		column_mesh.bottom_radius = 0.36
		column_mesh.height = 3.35
		_add_piece("PearlColumn", column_mesh, Vector3(side * 1.3, 1.68, 0.0), stone)
		var capital_mesh := BoxMesh.new()
		capital_mesh.size = Vector3(0.68, 0.22, 0.56)
		_add_piece("GoldCapital", capital_mesh, Vector3(side * 1.3, 3.42, 0.0), gold)
	var crown_mesh := TorusMesh.new()
	crown_mesh.inner_radius = 1.2
	crown_mesh.outer_radius = 1.42
	crown_mesh.rings = 40
	crown_mesh.ring_segments = 8
	var crown := _add_piece("GoldenCrown", crown_mesh, Vector3(0.0, 1.72, 0.0), gold)
	crown.rotation.x = PI / 2.0
	var veil_mesh := PlaneMesh.new()
	veil_mesh.size = Vector2(2.68, 3.22)
	var veil := MeshInstance3D.new()
	veil.name = "MistVeil"
	veil.mesh = veil_mesh
	veil.position = Vector3(0.0, 1.7, 0.04)
	veil.rotation.x = PI / 2.0
	_mist = ShaderMaterial.new()
	_mist.shader = MIST_SHADER
	_mist.set_shader_parameter("opacity", 0.78)
	veil.material_override = _mist
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)


func _add_piece(label: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.position = at
	piece.material_override = material
	add_child(piece)
	return piece
