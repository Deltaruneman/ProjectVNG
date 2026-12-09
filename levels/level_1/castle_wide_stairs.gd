@tool
extends Node3D

## Widen the tread span while keeping the KayKit side rails at their original thickness.
## Only the F1 stair instance uses this mesh; the imported GLTF remains untouched.
const SOURCE := preload("res://assets/vendor/KayKit_Dungeon/Assets/gltf/stairs_long.gltf")
const INNER_EDGE := 2.0
const OLD_HALF := 2.5
const NEW_HALF := 5.0
const INNER_SCALE := (NEW_HALF - (OLD_HALF - INNER_EDGE)) / INNER_EDGE
const RUN := 8.0
const UPPER_TREAD_LIFT := 1.1


func _ready() -> void:
	var display := get_node_or_null("stairs_long") as MeshInstance3D
	var template := SOURCE.instantiate()
	var original := template.get_node_or_null("stairs_long") as MeshInstance3D
	if display == null or original == null or original.mesh == null:
		push_error("Castle stair KayKit mesh is missing.")
		template.free()
		return
	var widened := ArrayMesh.new()
	for surface in original.mesh.get_surface_count():
		var arrays := original.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var point := vertices[i]
			var distance := absf(point.x)
			point.x = signf(point.x) * (distance * INNER_SCALE if distance <= INNER_EDGE else NEW_HALF - OLD_HALF + distance)
			# KayKit's upper walking tread is Y=4 while its rail reaches Y=5.1.
			# The original scene scaled by the rail, leaving the tread 1.73 m below F2.
			# Raise the walking profile toward the top; at the lower end it stays put.
			point.y += UPPER_TREAD_LIFT * (1.0 - clampf(point.z / RUN, 0.0, 1.0))
			vertices[i] = point
		arrays[Mesh.ARRAY_VERTEX] = vertices
		widened.add_surface_from_arrays(original.mesh.surface_get_primitive_type(surface), arrays)
		widened.surface_set_material(surface, original.mesh.surface_get_material(surface))
	display.mesh = widened
	template.free()
