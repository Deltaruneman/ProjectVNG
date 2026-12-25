extends InteractiveArea3D
## Optional annex secrets use their own persistent flags, independent of old rooms.
const SECRET_CUE := preload("res://levels/objects/secret_room_cue.gd")
signal passage_opened
@export var flag := ""
@export var required_clear_flag := ""
@export var additional_clear_flags: PackedStringArray = []
@export var reveal_root: Node3D
## Authored boss corridor that remains divided from the next room by fog.
@export var reveal_connector := false
var opened := false
var _clue_ready := false
var _clue: Label3D
var _secret_cue: SECRET_CUE

func _ready() -> void:
	super._ready()
	_prompt.text = "Phong ấn đã mở. Nhấn F để nối lối đi." if reveal_connector else "Nhấn F để mở lối qua vực"
	if reveal_connector:
		_prompt.width = 450.0
		_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.font_size = 26
	_prompt.position = Vector3(0, 2.4, -2.0 if reveal_connector else 2.0)
	interacted.connect(_discover)
	_clue = Label3D.new()
	_clue.font_size = 22
	_clue.pixel_size = 0.01
	_clue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_clue.position = _prompt.position
	_clue.no_depth_test = true
	_clue.width = 520.0
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clue.text = "Có ánh sáng dưới khe vực. Có lẽ có lối qua."
	_clue.hide()
	add_child(_clue)
	var warm_tint := Color(0.78, 0.96, 0.86) if reveal_connector else Color(1.0, 0.90, 0.64)
	var cool_tint := Color(0.48, 0.98, 0.84) if reveal_connector else Color(0.66, 0.95, 1.0)
	_secret_cue = SECRET_CUE.attach(self, Vector3(0.0, 0.05, 0.0), 4.2, 2.6, 0.0, warm_tint, cool_tint)
	if bool(GameManager.flags.get(flag, false)):
		_apply_open(false)
	elif is_instance_valid(reveal_root):
		reveal_root.hide()

func _requirements_met() -> bool:
	if not GameManager.is_door_unlocked(required_clear_flag): return false
	for prerequisite in additional_clear_flags:
		if not GameManager.is_door_unlocked(prerequisite): return false
	return true

func _someone_can_interact() -> bool:
	if opened or GameManager.is_changing() or not _requirements_met():
		return false
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact():
			return true
	return false

func _process(_delta: float) -> void:
	if not opened and not _clue_ready and _requirements_met():
		_clue_ready = true
		$LightLeak.light_color = Color(0.3, 1, 0.65)
		$LightLeak.light_energy = 2.0
		if is_instance_valid(_secret_cue):
			_secret_cue.set_ready_highlight(true)
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)
	if reveal_connector:
		_clue.text = _connector_hint()
	_clue.visible = not opened and not eligible and not _clue.text.is_empty() and _player_near()

# Both annex connectors face their hidden arena on local +Z.
func connector_approach(distance := 2.2) -> Vector3:
	return to_global(Vector3(0, 0, -distance))


func _connector_hint() -> String:
	if _requirements_met():
		return ""
	for prerequisite in additional_clear_flags:
		if not GameManager.is_door_unlocked(prerequisite):
			return ""
	return "Phong ấn vẫn còn. Hãy tìm cách giải phong ấn."


func _player_near() -> bool:
	var stage = GameManager.current_stage
	if not is_instance_valid(stage): return false
	return stage.player.global_position.distance_to(global_position) < 8 and stage.player.health > 0

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo():
		super._unhandled_input(event)

func _discover() -> void:
	if not _someone_can_interact():
		return
	GameManager.flags[flag] = true
	GameManager.save_game()
	_apply_open()
	passage_opened.emit()

func _apply_open(animated := true) -> void:
	opened = true
	$ConcealedWall.hide()
	$ConcealedWall.clear()
	$WallCollision.set_deferred("collision_layer", 0)
	$LightLeak.hide()
	if is_instance_valid(_secret_cue):
		_secret_cue.play_discovered_and_hide(animated)
	if _clue != null: _clue.hide()
	_prompt.hide()
	set_process_unhandled_input(false)
	if is_instance_valid(reveal_root):
		reveal_root.show()
