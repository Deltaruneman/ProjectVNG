extends Area3D

## Cuối hành lang tối: người chơi bước vào là chuyển sang tầng/scene khác.
## Nếu đặt `id`, node này còn là điểm xuất hiện (có con Marker3D tên Spawn) khi quay về từ scene
## khác, ví dụ cửa Garden dẫn ngược về tầng hầm.

@export var id := ""
@export_file("*.tscn") var target_stage := "res://levels/level_2.tscn"
@export var target_spawn := ""
@export var required_clear_flag := ""
@export_range(0.0, 3.0, 0.05) var fade_duration := 0.65

var _armed := false
var _transitioning := false


func _ready() -> void:
	if id != "":
		add_to_group("spawn_points")
	body_entered.connect(_on_body_entered)
	# Người chơi vừa xuất hiện ngay trong vùng này (quay về từ Garden) thì không bị đẩy đi lại.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_armed = true


func _on_body_entered(body: Node3D) -> void:
	if not _armed or _transitioning or not body.is_in_group("player") or target_stage.is_empty():
		return
	if not required_clear_flag.is_empty() and not GameManager.is_door_unlocked(required_clear_flag):
		return
	_transitioning = true
	var story := get_tree().current_scene.get_node_or_null("BasementStory")
	if story != null and story.has_method("prepare_departure"):
		var ready_to_leave: bool = await story.prepare_departure()
		if not ready_to_leave or not is_inside_tree():
			_transitioning = false
			return
	await _fade_to_black()
	GameManager.change_stage(target_stage, target_spawn)


func _fade_to_black() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StageTransitionFade"
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(layer)
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 0)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cover)
	var tween := create_tween()
	tween.tween_property(cover, "color:a", 1.0, fade_duration)
	await tween.finished
