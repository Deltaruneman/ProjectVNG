extends InteractiveArea3D
## Optional annex secrets use their own persistent flags, independent of old rooms.
@export var flag := ""
@export var required_clear_flag := ""
@export var reveal_root: Node3D
var opened := false

func _ready() -> void:
	super._ready()
	_prompt.text = "F: Kiểm tra vách tường"
	_prompt.font_size = 26
	interacted.connect(_discover)
	if bool(GameManager.flags.get(flag, false)):
		_apply_open()
	elif is_instance_valid(reveal_root):
		reveal_root.hide()

func _someone_can_interact() -> bool:
	if opened or GameManager.is_changing() or not GameManager.is_door_unlocked(required_clear_flag):
		return false
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact():
			return true
	return false

func _process(_delta: float) -> void:
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo():
		super._unhandled_input(event)

func _discover() -> void:
	if not _someone_can_interact():
		return
	GameManager.flags[flag] = true
	GameManager.save_game()
	_apply_open()

func _apply_open() -> void:
	opened = true
	$ConcealedWall.hide()
	$ConcealedWall.clear()
	$WallCollision.set_deferred("collision_layer", 0)
	$LightLeak.hide()
	_prompt.hide()
	set_process_unhandled_input(false)
	if is_instance_valid(reveal_root):
		reveal_root.show()
