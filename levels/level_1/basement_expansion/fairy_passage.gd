extends InteractiveArea3D
## F stair link. Visibility and interaction use completed combat, never dialogue progress.
@export var id := ""
@export_file("*.tscn") var target_stage := ""
@export var target_spawn := ""
const ROUTE := preload("void_route.gd")
## The two exits still require their own guardian victories.
@export var required_clear_flag := ""
@export var caption := ""
var _transitioning := false

func _ready() -> void:
	super._ready()
	add_to_group("spawn_points")
	$Door/Sign.text = caption
	$Door/Sign.position.y = 5.1
	_prompt.position.y = 5.4
	_prompt.font_size = 32
	_prompt.outline_size = 9
	_prompt.text = "F · " + caption
	interacted.connect(_travel)
	_refresh()

func is_unlocked() -> bool:
	return ROUTE.opened(2 if id == "b2_annex_from_b1" else 1) and (required_clear_flag.is_empty() or GameManager.is_door_unlocked(required_clear_flag))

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
	$Door/Sign.visible = not eligible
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
	if story != null and required_clear_flag == "void_defeated" and not GameManager.flags.get("story_void_release", false):
		await story.play_event("void_release", "story_void_release")
		if not is_inside_tree() or not GameManager.flags.get("story_void_release", false):
			_transitioning = false
			return
	if GameManager.current_stage.player.is_climbing_stairs():
		GameManager.current_stage.player.stop_automatic_stairs()
	GameManager.change_stage(target_stage, target_spawn)
