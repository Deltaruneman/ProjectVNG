extends InteractiveArea3D
## F stair link. Visibility and interaction use completed combat, never dialogue progress.
@export var id := ""
@export_file("*.tscn") var target_stage := ""
@export var target_spawn := ""
## Additional local victory required after the shared Dark Fairy seal opens.
@export var required_clear_flag := ""
@export var caption := "Xuống B2 · khu mở rộng"
var _transitioning := false

func _ready() -> void:
	super._ready()
	add_to_group("spawn_points")
	$Door/Sign.text = caption
	_prompt.font_size = 24
	_prompt.text = "F: " + caption
	interacted.connect(_travel)
	_refresh()

func is_unlocked() -> bool:
	return GameManager.is_door_unlocked("bsm3_boss") and (required_clear_flag.is_empty() or GameManager.is_door_unlocked(required_clear_flag))

func _someone_can_interact() -> bool:
	if not is_unlocked() or _transitioning or GameManager.is_changing() or get_tree().paused or Dialogic.current_timeline != null:
		return false
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact(): return true
	return false

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	$Door.visible = is_unlocked()
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)

func _on_body_entered(_body: Node3D) -> void:
	_refresh()

func _travel() -> void:
	if not _someone_can_interact() or target_stage.is_empty(): return
	_transitioning = true
	var story := get_tree().current_scene.get_node_or_null("BasementStory")
	if story != null and not await story.prepare_departure():
		_transitioning = false
		return
	if not is_inside_tree(): return
	GameManager.current_stage.player.stop_automatic_stairs()
	GameManager.change_stage(target_stage, target_spawn)
