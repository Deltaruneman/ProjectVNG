class_name HiddenRoomReveal
extends Node3D

@export var wall_path: NodePath = ^"../B1/HiddenGate_B1_5"
@export_range(0.1, 2.0, 0.05) var fade_duration := 0.7

var _revealed := false


func _ready() -> void:
	visible = false
	if GameManager.flags.get("b1_secret_wall_broken", false):
		_reveal(false)
		return
	var wall := get_node_or_null(wall_path)
	if wall != null and wall.has_signal("wall_broken"):
		wall.connect("wall_broken", _on_wall_broken)
	else:
		push_warning("Hidden room reveal cannot find its secret wall: %s" % wall_path)


func _on_wall_broken() -> void:
	_reveal(true)


func _reveal(animated: bool) -> void:
	if _revealed:
		return
	_revealed = true
	visible = true
	if not animated:
		return
	# A short black overlay dissolves away as the newly opened room comes into view.
	var layer := CanvasLayer.new()
	layer.name = "HiddenRoomRevealFade"
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(layer)
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 1)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)
	var tween := create_tween()
	tween.tween_property(cover, "color:a", 0.0, fade_duration)
	await tween.finished
	if is_instance_valid(layer):
		layer.queue_free()
