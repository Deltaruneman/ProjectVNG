extends Node3D
## Editable presentation bounds. Reuses combat bounds without touching their signals/collision.
@export var display_name := ""
@export var priority := 10
@export var source_bounds: CollisionShape3D
@export var region_size := Vector3(16, 4, 14)
@export var bounds_padding := Vector3.ZERO
@export var visible_with: Node3D

func contains_actor(actor: Node3D) -> bool:
	if visible_with != null and not visible_with.is_visible_in_tree(): return false
	var local := to_local(actor.global_position)
	var extent := region_size * 0.5
	if source_bounds != null:
		if not source_bounds.is_visible_in_tree() or not source_bounds.shape is BoxShape3D: return false
		local = source_bounds.to_local(actor.global_position)
		extent = source_bounds.shape.size * 0.5

	extent += bounds_padding
	return absf(local.x) <= extent.x and absf(local.y) <= extent.y and absf(local.z) <= extent.z
