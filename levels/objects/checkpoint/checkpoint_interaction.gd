extends InteractiveArea3D

## First contact is automatic per saved checkpoint. Merely visiting a stage or
## unlocking its Astral destination does not count as saving at its monolith.
@export var id := ""

var _stage: Stage
var _feedback: Label3D
var _feedback_seconds := 0.0
var _attempted_auto := false


func _ready() -> void:
	add_to_group("spawn_points")
	add_to_group("checkpoints")
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage:
		ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
	super._ready()
	_prompt.font_size = 32
	_prompt.outline_size = 8
	_refresh_prompt()
	GameSettings.changed.connect(_refresh_prompt)
	_feedback = get_node_or_null("ActivationFeedback") as Label3D
	if _feedback == null:
		_feedback = _create_prompt()
		_feedback.name = "ActivationFeedback"
		_feedback.font_size = 32
		add_child(_feedback)
	_prompt.position.y = 3.15
	_feedback.position.y = 3.15


func _refresh_prompt() -> void:
	var key := "DÙNG" if preload("res://ui/mobile_controls.gd").is_mobile_device() else GameSettings.primary_binding_text(interact_input_action)
	_prompt.text = "%s · Lưu và hồi máu" % key
	if is_instance_valid(_stage) and GameManager.is_checkpoint_reference(_stage.scene_file_path, id):
		_prompt.text = "%s · Hồi máu" % key


func _on_body_entered(body: Node3D) -> void:
	if is_instance_valid(_stage) and body == _stage.player:
		set_process_unhandled_input(true)
		interaction_available.emit()


func _on_body_exited(body: Node3D) -> void:
	if is_instance_valid(_stage) and body == _stage.player:
		_attempted_auto = false
		_feedback_seconds = 0.0
		super._on_body_exited(body)


func _someone_can_interact() -> bool:
	return not id.is_empty() and is_instance_valid(_stage) and GameManager.current_stage == _stage \
		and is_instance_valid(_stage.player) and overlaps_body(_stage.player) \
		and not get_tree().paused and not GameManager.is_changing() \
		and not GameManager.is_dialogue_active() and _stage.player.can_interact()


func _is_saved() -> bool:
	return is_instance_valid(_stage) and GameManager.is_checkpoint_saved(_stage.scene_file_path, id)


func _process(delta: float) -> void:
	var eligible := _someone_can_interact()
	if eligible and not _attempted_auto and not _is_saved():
		_attempted_auto = true
		_activate()
	_feedback_seconds = maxf(0.0, _feedback_seconds - delta)
	_feedback.visible = _feedback_seconds > 0.0
	_prompt.visible = eligible and not _feedback.visible and _is_saved()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(interact_input_action) and _someone_can_interact() and _is_saved():
		get_viewport().set_input_as_handled()
		_activate()


func _activate() -> void:
	var result := "rejected"
	if GameManager.is_checkpoint_reference(_stage.scene_file_path, id):
		if owner != _stage:
			return
		result = GameManager.activate_basement_checkpoint(_stage.scene_file_path, id, true)
	elif GameManager.set_checkpoint(_stage.scene_file_path, id):
		result = "accepted"
	_prompt.hide()
	_feedback_seconds = 2.2
	_feedback.show()
	if result in ["accepted", "healed"]:
		_feedback.text = "Đã lưu · Hồi đầy máu" if result == "accepted" else "Đã hồi đầy máu"
		interacted.emit()
	else:
		_feedback.text = "Điểm hồi sinh không đổi"
