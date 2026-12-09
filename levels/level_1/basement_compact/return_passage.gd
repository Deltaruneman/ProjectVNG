extends InteractiveArea3D
@export var required_clear_flag := ""
@export var destination: Marker3D

func _ready() -> void:
	super._ready()
	_prompt.font_size = 26
	_prompt.text = "F: Lối tắt về sảnh"
	interacted.connect(_return)

func _someone_can_interact() -> bool:
	if not GameManager.is_door_unlocked(required_clear_flag) or GameManager.is_changing() or Dialogic.current_timeline != null: return false
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact(): return true
	return false

func _process(_delta: float) -> void:
	$Door.visible = GameManager.is_door_unlocked(required_clear_flag)
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)

func _return() -> void:
	if not _someone_can_interact() or destination == null: return
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact():
			actor.stop_automatic_stairs()
			actor.global_position = destination.global_position
			actor.velocity = Vector3.ZERO
			GameManager.current_stage.camera_rig.snap_to_target()
			break
