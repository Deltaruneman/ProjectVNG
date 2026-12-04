@tool
extends Node3D
## The authored Doorway GridMap supplies the stone frame. Only the ironwork fades.

const KAYKIT := preload("res://assets/meshes/KKD_library.tres")
const GATED_WALL := 201
const FADE_SECONDS := 0.5
const MODEL_OPENING_WIDTH := 3.34

static var _bars_mesh: ArrayMesh

var _bars: MeshInstance3D
var _iron: StandardMaterial3D
var _fade: Tween


func build(opening_width: float) -> void:
	scale = Vector3(opening_width / MODEL_OPENING_WIDTH, 1.0, 0.6)
	if _bars_mesh == null:
		_bars_mesh = _extract_ironwork()
	_bars = MeshInstance3D.new()
	_bars.name = "IronBars"
	_bars.mesh = _bars_mesh
	_iron = _bars_mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	_bars.material_override = _iron
	add_child(_bars)
	set_barred(false, false)


func set_barred(barred: bool, animated: bool) -> void:
	if _bars == null:
		return
	if is_instance_valid(_fade):
		_fade.kill()
	var opacity := 1.0 if barred else 0.0
	if not animated:
		_finish_fade(barred)
		return
	_iron.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bars.show()
	_fade = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fade.tween_property(_iron, "albedo_color:a", opacity, FADE_SECONDS)
	_fade.tween_callback(_finish_fade.bind(barred))


func _finish_fade(barred: bool) -> void:
	_bars.visible = barred
	_iron.albedo_color.a = 1.0 if barred else 0.0
	_iron.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED


static func _extract_ironwork() -> ArrayMesh:
	var source := KAYKIT.get_item_mesh(GATED_WALL)
	var surface := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
	var bars := PackedInt32Array()
	# In wall_gated, all ten iron bars lie in this thin central depth band.
	# Keep the original UVs and normals while omitting the stone and rubble triangles.
	for i in range(0, indices.size(), 3):
		if _is_iron_vertex(vertices[indices[i]]) and _is_iron_vertex(vertices[indices[i + 1]]) and _is_iron_vertex(vertices[indices[i + 2]]):
			bars.append_array(indices.slice(i, i + 3))
	surface[Mesh.ARRAY_INDEX] = bars
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, source.surface_get_material(0))
	return mesh


static func _is_iron_vertex(vertex: Vector3) -> bool:
	return absf(vertex.z) <= 0.08 and vertex.y >= 0.60 and vertex.y <= 3.09
