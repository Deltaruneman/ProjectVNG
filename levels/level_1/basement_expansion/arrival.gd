extends Node3D
## Stable destination for the one-way B2 descent; no return interaction or portal art.
@export var id := ""

func _ready() -> void:
	add_to_group("spawn_points")
