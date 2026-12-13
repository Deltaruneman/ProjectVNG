extends Node3D

const NECROMANCER := "res://scenes/enemies/arcane/necromancer.tscn"
# Ground pixels of the cloak in the idle and walk rows of the 160×128 cells.
const IDLE_GROUND_ROW := [114, 113, 111, 110, 110, 111, 113, 114]
const WALK_GROUND_ROW := [114, 115, 116, 118, 117, 116, 114, 113]
const WALK_FIRST_FRAME := 17
const HALF_FRAME_HEIGHT := 64.0


func _enter_tree() -> void:
	child_entered_tree.connect(_apply_visual)


func _exit_tree() -> void:
	child_entered_tree.disconnect(_apply_visual)


func _apply_visual(enemy: Node) -> void:
	if enemy.scene_file_path != NECROMANCER:
		return
	var sprite := enemy.get_node("Sprite3D") as Sprite3D
	sprite.pixel_size *= 1.5
	sprite.position.y = 0.0
	sprite.frame_changed.connect(_align_feet.bind(sprite))
	_align_feet(sprite)


func _align_feet(sprite: Sprite3D) -> void:
	var frame := sprite.frame
	var row := 114
	if frame < IDLE_GROUND_ROW.size():
		row = IDLE_GROUND_ROW[frame]
	elif frame >= WALK_FIRST_FRAME and frame < WALK_FIRST_FRAME + WALK_GROUND_ROW.size():
		row = WALK_GROUND_ROW[frame - WALK_FIRST_FRAME]
	sprite.offset.y = float(row + 1) - HALF_FRAME_HEIGHT
