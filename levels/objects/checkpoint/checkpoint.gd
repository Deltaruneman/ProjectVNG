extends InteractiveArea3D

## This checkpoint's name - unique within its stage. The save file stores
## this, not coordinates.
@export var id := ""

@onready var _rune_material: ShaderMaterial = $PillarVisual/Runes.material_override
@onready var _activated_label: Label3D = $ActivatedLabel
var _shown_active := false
var _rune_tween: Tween
var _stage: Stage
var _feedback: Label3D
var _feedback_seconds := 0.0

func _ready() -> void:
	add_to_group("spawn_points")
	add_to_group("checkpoints")
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage:
		ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
	super._ready()
	interacted.connect(_activate)
	_prompt.text = _save_hint()
	GameSettings.changed.connect(func() -> void: _prompt.text = _save_hint())
	_prompt.font_size = 32
	_prompt.position.y += 0.95
	_feedback = _create_prompt()
	_feedback.name = "ActivationFeedback"
	_feedback.position.y = 2.65
	_feedback.font_size = 32
	add_child(_feedback)
	_refresh_marker(false)
	var readability := preload("res://levels/objects/checkpoint/checkpoint_readability.gd").new()
	readability.name = "CheckpointReadability"
	add_child(readability)

func _save_hint() -> String:
	if preload("res://ui/mobile_controls.gd").is_mobile_device():
		return "Chạm tương tác để lưu"
	var slots: Array = GameSettings.bindings.interact
	var key := GameSettings.binding_text(slots[1] if slots[0].is_empty() else slots[0])
	return "Nhấn %s để lưu" % key

func _someone_can_interact() -> bool:
	return is_instance_valid(_stage) and GameManager.current_stage == _stage \
		and not GameManager.is_changing() and _stage.player.can_interact() \
		and overlaps_body(_stage.player)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo():
		super._unhandled_input(event)


func _activate() -> void:
	if not _someone_can_interact() or id.is_empty():
		return
	var accepted := GameManager.set_checkpoint(_stage.scene_file_path, id)
	_feedback.text = "Đã lưu · Hồi đầy máu" if accepted else "Điểm hồi sinh không đổi"
	_feedback_seconds = 2.0
	_refresh_marker()


func _process(delta: float) -> void:
	var eligible := _someone_can_interact()
	set_process_unhandled_input(eligible)
	_feedback_seconds = maxf(0.0, _feedback_seconds - delta)
	_feedback.visible = _feedback_seconds > 0.0
	_refresh_marker()
	_prompt.visible = eligible and not _feedback.visible and not _shown_active
	_activated_label.visible = _shown_active and not _feedback.visible


func _refresh_marker(animate := true) -> void:
	var active := _is_current()
	if _shown_active == active:
		return
	_shown_active = active
	_activated_label.visible = active
	if _rune_tween != null:
		_rune_tween.kill()
	if active and animate:
		_rune_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_rune_tween.tween_property(_rune_material, "shader_parameter/active_mix", 1.0, 0.35)
	else:
		_rune_material.set_shader_parameter("active_mix", 1.0 if active else 0.0)

## `owner` is the root of the scene this checkpoint was saved in - the stage.
func _is_current() -> bool:
	if not is_instance_valid(_stage) or GameManager.checkpoint_id != id:
		return false
	if GameManager.checkpoint_stage == _stage.scene_file_path:
		return true
	return GameManager.is_basement_reference(GameManager.checkpoint_stage) \
		and GameManager.LEGACY_BASEMENT_CHECKPOINTS.get(_stage.scene_file_path, "") == id
