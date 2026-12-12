extends InteractiveArea3D
## Optional annex secrets use their own persistent flags, independent of old rooms.
@export var flag := ""
@export var required_clear_flag := ""
@export var additional_clear_flags: PackedStringArray = []
@export var reveal_root: Node3D
## Authored boss corridor that remains divided from the next room by fog.
@export var reveal_connector := false
var opened := false
var _clue_ready := false
var _clue: Label3D

func _ready() -> void:
	super._ready()
	_prompt.text = "F: Mở lối" if reveal_connector else "Ấn F để phá tường"
	_prompt.font_size = 26
	_prompt.position = Vector3(0, 2.4, 2.0)
	interacted.connect(_discover)
	_clue = Label3D.new()
	_clue.font_size = 22
	_clue.pixel_size = 0.01
	_clue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_clue.position = _prompt.position
	_clue.no_depth_test = true
	_clue.width = 520.0
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clue.text = "Có vẻ bức tường này có thể phá vỡ được"
	_clue.hide()
	add_child(_clue)
	if bool(GameManager.flags.get(flag, false)):
		_apply_open()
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
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)
	if reveal_connector:
		_clue.text = _connector_hint()
	_clue.visible = not opened and not eligible and _player_near()

func _connector_hint() -> String:
	if _requirements_met():
		return "Đến gần để mở lối."
	for prerequisite in additional_clear_flags:
		if not GameManager.is_door_unlocked(prerequisite):
			return "Dọn phòng chiến đấu trước."
	var mechanism := get_parent().get_node_or_null("RitualStudy" if not additional_clear_flags.is_empty() else "WardenStores")
	if mechanism != null and int(mechanism.seal_count) > 1:
		return "Kích hoạt đủ hai ấn (%d/%d)." % [mechanism.activated.size(), mechanism.seal_count]
	return "Kéo cần trong kho để mở lối."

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

func _apply_open() -> void:
	opened = true
	$ConcealedWall.hide()
	$ConcealedWall.clear()
	$WallCollision.set_deferred("collision_layer", 0)
	$LightLeak.hide()
	if _clue != null: _clue.hide()
	_prompt.hide()
	set_process_unhandled_input(false)
	if is_instance_valid(reveal_root):
		reveal_root.show()
