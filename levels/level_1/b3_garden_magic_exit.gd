extends "res://levels/objects/room/floor_exit.gd"

const ACTIVE_FLAG := "b3_garden_magic_portal_active"

@onready var portal: MagicDoorwayVisual = $MagicDoorway
@onready var interaction: InteractiveArea3D = $InteractiveArea3D
var _press_latched := false

func _ready() -> void:
	if id != "":
		add_to_group("spawn_points")
	portal.set_active_immediate(bool(GameManager.flags.get(ACTIVE_FLAG, false)))
	portal.state_changed.connect(_update_prompt.unbind(1))
	portal.activated.connect(_activated)
	interaction.interacted.connect(_interact)
	_update_prompt()

func _input(event: InputEvent) -> void:
	if event.is_action_released("interact"):
		_press_latched = false

func _interact() -> void:
	if _press_latched or _transitioning or GameManager.is_changing():
		return
	_press_latched = true
	if not required_clear_flag.is_empty() and not GameManager.is_door_unlocked(required_clear_flag):
		return
	if portal.state == "inactive":
		portal.activate()
	elif portal.state == "active":
		_depart()

func _activated() -> void:
	GameManager.flags[ACTIVE_FLAG] = true
	GameManager.save_game()
	_update_prompt()

func _update_prompt() -> void:
	if not is_node_ready():
		return
	var prompt := interaction.get_node_or_null("Prompt") as Label3D
	if prompt == null:
		return
	match portal.state:
		"inactive": prompt.text = "F: Kích hoạt cổng"
		"activating": prompt.text = "Đang kích hoạt…"
		_: prompt.text = "F: Đến Garden"

func _depart() -> void:
	_transitioning = true
	var story := get_tree().current_scene.get_node_or_null("BasementStory")
	if story != null and story.has_method("prepare_departure"):
		var ready_to_leave: bool = await story.prepare_departure()
		if not ready_to_leave or not is_inside_tree():
			_transitioning = false
			return
	await _fade_to_black()
	if is_inside_tree():
		GameManager.change_stage(target_stage, target_spawn)
