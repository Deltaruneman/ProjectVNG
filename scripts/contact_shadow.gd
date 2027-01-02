extends Node3D
## Cosmetic only: no collision body and no gameplay state changes.
@export var target: CharacterBody3D
var strength := 0.42
var surface_found := false
var height_above_floor := 0.0
var _plane: MeshInstance3D
var _material: ShaderMaterial

func _ready() -> void:
	_plane = MeshInstance3D.new()
	_plane.name = "ContactShadowSurface"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.2, 1.7)
	_plane.mesh = mesh
	_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float opacity = 0.42;
void fragment() {
	float radius = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.025, 0.018, 0.055);
	ALPHA = (1.0 - smoothstep(0.10, 1.0, radius)) * opacity;
}
"""
	_material = ShaderMaterial.new()
	_material.shader = shader
	_plane.material_override = _material
	add_child(_plane)
	# Let the camera see the shader under the loading cover before the first floor query.
	if is_instance_valid(target) and get_tree().paused and GameManager.is_changing():
		_plane.global_position = target.global_position
		_material.set_shader_parameter("opacity", 0.0)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target):
		_plane.hide()
		return
	var ray := PhysicsRayQueryParameters3D.create(target.global_position + Vector3.UP * 0.45, target.global_position + Vector3.DOWN * 8.0, 1, [target.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	surface_found = not hit.is_empty() and (hit.get("normal", Vector3.ZERO) as Vector3).y > 0.65
	_plane.visible = visible and surface_found and target.visible
	if not surface_found:
		return
	var normal: Vector3 = hit.normal
	_plane.global_position = hit.position + normal * 0.025
	var tangent := Vector3.RIGHT.slide(normal).normalized()
	_plane.global_basis = Basis(tangent, normal, tangent.cross(normal)).orthonormalized()
	height_above_floor = maxf(0.0, target.global_position.y - hit.position.y - 0.85)
	var spread := 1.0 + minf(height_above_floor, 3.0) * 0.16
	_plane.scale = Vector3(spread, 1.0, spread)
	_material.set_shader_parameter("opacity", strength * clampf(1.0 - height_above_floor / 5.0, 0.12, 1.0))
