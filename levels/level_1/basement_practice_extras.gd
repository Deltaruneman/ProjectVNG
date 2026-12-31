extends Node
## B1-specific target and feedback adapter. The lesson controller owns ordering.
const CUES := preload("res://ui/tutorial_side_cues.gd")
const WARNING := preload("res://assets/ui/hud_symbols/warning-v1.png")
const CRACK := preload("res://assets/ui/arcana/icon-crack.png")
const TREASURE := preload("res://assets/ui/arcana/icon-inventory.png")
const WAVE_CLEAR := "b1_practice_wave_finished"
const SECRET_REWARD := "chest_loot:basement_b1_secret"
const RECOVERY_DELAY := 4.0

var _actor: Player
var _stage: Stage
var _room: Area3D
var _traps: Array[Area3D]
var _hud: CanvasLayer
var _cues: Control
var _health_bar: Control
var _wall_target: Node3D
var _chest_target: Vector3
var _previous_health := 0.0
var _recovery_left := RECOVERY_DELAY
var _active_trial := ""
var _hit_trial := ""
var _damage_text := ""
var _damage_left := 0.0

func setup(stage: Stage, hud: CanvasLayer) -> void:
	_stage = stage
	_actor = stage.player
	_hud = hud
	_room = stage.get_node("B1/Room1/Trigger")
	_wall_target = stage.get_node("B1/HiddenGate_B1_5/HurtArea3D")
	_actor.get_node("States/Attack").fired.connect(_on_shot)
	# Declaration survives when the opened chest queues itself for removal.
	_chest_target = stage.get_node("B1_5/TutorialChestTarget").global_position
	_health_bar = _actor.get_node("Hud").get("_bar")
	for tile_name in ["SpikeTileA", "LavaTile", "SpikeTileB", "LavaTile2"]:
		var tile := _room.get_parent().get_node(tile_name) as Area3D
		_traps.append(tile)
		tile.connect("damage_landed", _on_trap_damage.bind(tile))
	_previous_health = _actor.health
	_actor.health_changed.connect(_health_changed)
	_cues = CUES.new()
	_hud._root.add_child(_cues)

func _on_shot(direction: Vector3, reach: float) -> void:
	# The crack is scenery, so enemy-only auto-targeting cannot deliver a hit.
	if wall_open() or not is_instance_valid(_wall_target):
		return
	var origin := _actor.global_position + Vector3.UP * 0.85
	var hit := _actor.attack_obstruction(origin, origin + direction * reach)
	if not hit.is_empty() and hit.collider == _wall_target.get_node("../B1_5Side"):
		_wall_target.take_damage(direction, 1.0, _actor)

func _health_changed(current: float, _maximum: float) -> void:
	if current < _previous_health:
		_recovery_left = RECOVERY_DELAY
	elif current > _previous_health and _previous_health > 0.0 and _room.overlaps_body(_actor):
		_cues.show_gain(_health_bar, current - _previous_health)
	_previous_health = current

func _trial_tile(kind: String) -> Area3D:
	return _traps[0] if kind == "spike" else _traps[1]

func _on_trap_damage(player: Player, tile: Area3D) -> void:
	if player != _actor or player.health <= 0.0 or _active_trial not in ["spike", "lava"] or tile != _trial_tile(_active_trial):
		return
	_hit_trial = _active_trial
	_damage_text = "Trúng chông. Rời ô!" if _active_trial == "spike" else "Trúng lava. Rời ô!"
	_damage_left = 2.4
	_cues.pulse(_health_bar)

func trap_hit(kind: String) -> bool:
	return _hit_trial == kind

func trap_finished(kind: String) -> bool:
	return trap_hit(kind) and not _trial_tile(kind).is_player_in_danger(_actor)

func wall_open() -> bool:
	return GameManager.flags.get("b1_secret_wall_broken", false)

func chest_open() -> bool:
	return GameManager.flags.has(SECRET_REWARD)

func secret_loot_received() -> bool:
	var state: Dictionary = GameManager.flags.get(SECRET_REWARD, {})
	var items: Array = state.get("items", [])
	var claimed: Array = state.get("claimed", [])
	if items.is_empty():
		return false
	# The chest saves grants by index, including stackable items. EXP has separate indices.
	for index in items.size():
		if not claimed.has(str(index)):
			return false
	return true

func secret_interaction_available() -> bool:
	var area := _stage.get_node_or_null("B1_5/SecretChest/InteractiveArea3D") as InteractiveArea3D
	return area != null and area.is_visible_in_tree() and area.is_processing_unhandled_input() and area.overlaps_body(_actor)

func trial_goal(kind: String) -> Variant:
	match kind:
		"spike", "lava":
			var position := _trial_tile(kind).global_position + Vector3.UP * 0.06
			if trap_hit(kind):
				position.z -= 2.4
			return position
		"secret":
			if chest_open():
				return null
			if wall_open():
				return _chest_target + Vector3.UP * 0.06
			return _wall_target.global_position + Vector3(-1.45, -0.95, 0)
	return null

func update(delta: float, playable: bool, practicing: bool, in_wave: bool, kind: String, target: Variant, interact_label: String) -> bool:
	if _active_trial != kind:
		_active_trial = kind
		_hit_trial = ""
		_damage_left = 0.0
	_cues.visible = playable
	if not playable:
		return false
	_update_notice(delta)
	var in_room := _room.overlaps_body(_actor)
	var on_trap := _traps.any(func(tile: Area3D) -> bool: return tile.is_player_in_danger(_actor))
	_update_recovery(delta, practicing and in_room and not in_wave and not on_trap)
	var caption := ""
	var icon: Texture2D = WARNING
	var color := Color("ff9e67")
	match kind:
		"spike", "lava":
			caption = "Vùng an toàn" if trap_hit(kind) else ("Ô chông" if kind == "spike" else "Ô lava")
		"secret":
			color = Color("d08bff")
			if wall_open():
				icon = TREASURE
				caption = "Rương bí mật"
				if secret_interaction_available():
					caption = interact_label + "  Mở rương"
			else:
				icon = CRACK
				caption = "Đánh vào vết nứt"
	var position: Vector3 = target + Vector3.UP * 0.6 if target is Vector3 else Vector3.ZERO
	_cues.mark(get_viewport().get_camera_3d(), position, caption if target is Vector3 else "", icon, color, _hud.reserved_rects())
	return target is Vector3 or _damage_left > 0.0 or _cues.gain_active()

func _update_notice(delta: float) -> void:
	_damage_left = maxf(0.0, _damage_left - delta)
	_cues.notice(_damage_text if _damage_left > 0.0 else "", false)


func _update_recovery(delta: float, safe: bool) -> void:
	if not safe or _actor.health >= _actor.max_health or _actor.fsm.current_state == null \
			or _actor.fsm.current_state.name.to_lower() not in ["idle", "run"]:
		_recovery_left = RECOVERY_DELAY
		return
	_recovery_left -= delta
	if _recovery_left <= 0.0:
		_actor.health = minf(_actor.max_health, _actor.health + 1.0)
		_recovery_left = 0.45

func restore_after_sample() -> void:
	var before := _actor.health
	_actor.health = _actor.max_health
	if _actor.health > before and not _room.overlaps_body(_actor):
		_cues.show_gain(_health_bar, _actor.health - before)
	if GameManager.checkpoint_stage == _stage.scene_file_path and GameManager.checkpoint_id == "f1_start":
		GameManager._checkpoint_progress["health"] = _actor.health
