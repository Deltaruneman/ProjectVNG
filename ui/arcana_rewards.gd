extends CanvasLayer
## Rewards are claimed once per floor; three active inscriptions follow the run across stages.
const SKIPPED := "skipped"
const RUN_SLOTS_KEY := "arcana_inscriptions:slots"
const FX = preload("res://scenes/player/battle_vfx.gd")
const BLESSINGS := {
	"ember": ["Tàn lửa", "Đánh thường gây Thiêu đốt. Hồi: 2s."],
	"frost": ["Sương lạnh", "Đánh thường làm chậm 1,5s. Hồi: 2s."],
	"tempo": ["Nhịp phép", "Đánh trúng: −0,5s hồi phép. Hồi: 1s."],
	"fury": ["Chiến ý", "Đánh trúng: +5 Nộ. Hồi: 1s."],
	"resolve": ["Định tâm", "Đỡ thành công: +20 Thể lực. Hồi: 1s."],
	"reprise": ["Phản kích", "Đỡ thành công: −1s hồi phép, +10 Nộ. Hồi: 2s."],
}
const FLOOR_REWARDS := {
	"basement_1.tscn": [{"id":"bsm1_room3", "requires":["bsm1_room2","bsm1_room3"]}],
	"basement_2.tscn": [{"id":"bsm2_room3", "requires":["bsm2_room1","bsm2_room2","bsm2_room3"]}],
	"basement_3.tscn": [{"id":"bsm3_boss", "requires":["bsm3_boss"]}],
	"castle.tscn": [
		{"id":"castle_executioner_defeated", "requires":["castle_executioner_defeated"]},
		{"id":"castle_f2_room_c", "requires":["castle_f2_room_a","castle_f2_room_b","castle_f2_room_c","castle_necromancer_defeated"]}
	],
}
signal inscriptions_changed
var slots: Array[String] = []
var choices: Dictionary = {}
var pending: Array[String] = []
var offers: Array[String] = []
var cooldowns: Dictionary = {}
var is_open := false
var _closing := false
var _key := ""
var _room := ""
var _seen: Dictionary = {}
var _scan_time := 0.0
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _badge: Button
var _toast: Label
var _encounter: Label
var _toast_time := 0.0
var _auto_shown: Dictionary = {}
var _effect_room := ""
var _effect_remaining := 0.0

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_key = "arcana_rewards:" + get_parent().scene_file_path
	var saved: Variant = GameManager.flags.get(_key, {})
	if saved is Dictionary:
		for room: Variant in saved:
			if str(saved[room]) in BLESSINGS or str(saved[room]) == SKIPPED:
				choices[str(room)] = str(saved[room])
	_restore_run_slots()
	_build_ui()
	_refresh_badge()

func _restore_run_slots() -> void:
	var saved: Variant = GameManager.flags.get(RUN_SLOTS_KEY)
	var source: Array = []
	if saved is Array:
		# The canonical list, including an explicit empty list, is authoritative.
		source = saved
	else:
		# Recover existing saves. Prefer the current floor's active configuration,
		# then fill remaining slots from older floors in deterministic key order.
		var local: Variant = GameManager.flags.get(_key + ":slots")
		source = local.duplicate() if local is Array else choices.values()
		var legacy_keys := GameManager.flags.keys()
		legacy_keys.sort()
		for raw_key: Variant in legacy_keys:
			var key := str(raw_key)
			if not key.begins_with("arcana_rewards:") or key.ends_with(":slots") or key == _key: continue
			var legacy: Variant = GameManager.flags.get(key + ":slots")
			if legacy is Array:
				source.append_array(legacy)
			else:
				var claimed: Variant = GameManager.flags[key]
				if claimed is Dictionary: source.append_array(claimed.values())
	for value: Variant in source:
		var id := str(value)
		if id in BLESSINGS and id not in slots and slots.size() < 3: slots.append(id)
	GameManager.flags[RUN_SLOTS_KEY] = slots.duplicate()
	if not slots.is_empty() and (not saved is Array or saved != slots):
		GameManager.save_game.call_deferred()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for id: Variant in cooldowns:
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)
	_toast_time = maxf(0.0, _toast_time - delta)
	_toast.visible = _toast_time > 0.0
	_scan_time -= delta
	if _scan_time <= 0.0:
		_scan_time = 0.5
		scan_rooms()
	_try_automatic_open(delta)

func scan_rooms() -> void:
	_encounter.hide()
	for node: Node in get_tree().get_nodes_in_group("arcana_reward_rooms"):
		if not get_parent().is_ancestor_of(node):
			continue
		var room := node as BasementRoom
		if room._locked_in and not room.is_cleared and room.wave_spawner != null:
			var wave := room.wave_spawner
			_encounter.text = "Đợt %d/%d · Còn %d đối thủ" % [wave._active_wave + 1, wave.config.waves.size(), wave._remaining.size() + wave._pending_spawns]
			_encounter.show()
	for id: String in completed_floor_rewards():
		if _seen.has(id): continue
		_seen[id] = true
		if not choices.has(id) and not pending.has(id) and not available_ids().is_empty():
			pending.append(id)
	_refresh_badge()

func completed_floor_rewards() -> Array[String]:
	var result: Array[String] = []
	var file := get_parent().scene_file_path.get_file()
	for reward: Dictionary in FLOOR_REWARDS.get(file, []):
		var complete := true
		for flag: String in reward.requires:
			complete = complete and GameManager.is_door_unlocked(flag)
		if complete: result.append(str(reward.id))
	return result

func _try_automatic_open(delta: float) -> void:
	if pending.is_empty() or _auto_shown.has(pending[0]) or not _safe_to_open(): return
	var id := pending[0]
	if _effect_room != id:
		_effect_room = id
		_effect_remaining = 0.75
		var effect := FX.arcana_reward(_player())
		if effect != null:
			effect.name = "FloorInscriptionAwakening"
			effect.set_meta("floor_reward", id)
		_notify("Boss cuối tầng đã hạ · Cổ thư thức tỉnh")
		return
	_effect_remaining = maxf(0.0, _effect_remaining - delta)
	if _effect_remaining > 0.0: return
	var book := get_parent().find_child("SkillTree", true, false)
	if book != null and book.open_arcana():
		_auto_shown[id] = true

func available_ids() -> Array[String]:
	var result: Array[String] = []
	for id: String in BLESSINGS:
		if id not in slots:
			result.append(id)
	return result

func offers_for(room: String) -> Array[String]:
	var pool := available_ids()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_key + ":" + room)
	var result: Array[String] = []
	while result.size() < 3 and not pool.is_empty():
		var index := rng.randi_range(0, pool.size() - 1)
		result.append(pool[index])
		pool.remove_at(index)
	return result

func _safe_to_open() -> bool:
	if get_tree().paused or is_open or _closing or GameManager.is_changing() or GameManager.is_dialogue_active():
		return false
	var player := _player()
	if player == null or not player.can_interact() or player._ultimate_cinematic_running:
		return false
	for node: Node in get_tree().get_nodes_in_group("arcana_reward_rooms"):
		if get_parent().is_ancestor_of(node) and node._locked_in and not node.is_cleared:
			return false
	return true

func open_choice() -> void:
	if pending.is_empty() or not _safe_to_open():
		return
	var tree := get_parent().find_child("SkillTree", true, false)
	if tree != null:
		tree.open_arcana()

func prepare_offers() -> void:
	_room = pending[0] if not pending.is_empty() else ""
	offers.clear()
	if _room != "":
		offers = offers_for(_room)

func inscribe(id: String, index: int) -> bool:
	if not can_inscribe() or not is_open or id not in offers or choices.has(_room) or index < 0 or index > slots.size() or index >= 3 or id in slots:
		return false
	if index == slots.size():
		slots.append(id)
	else:
		slots[index] = id
	choices[_room] = id
	GameManager.flags[_key] = choices.duplicate()
	GameManager.flags[_key + ":slots"] = slots.duplicate()
	GameManager.flags[RUN_SLOTS_KEY] = slots.duplicate()
	GameManager.save_game()
	pending.erase(_room)
	cooldowns.clear()
	prepare_offers()
	_refresh_badge()
	inscriptions_changed.emit()
	return true

func skip_reward() -> bool:
	if not can_inscribe() or not is_open or _room.is_empty() or not pending.has(_room) or choices.has(_room): return false
	choices[_room] = SKIPPED
	GameManager.flags[_key] = choices.duplicate()
	GameManager.save_game()
	pending.erase(_room)
	prepare_offers()
	_refresh_badge()
	inscriptions_changed.emit()
	return true

func _close() -> void:
	var tree := get_parent().find_child("SkillTree", true, false)
	if tree != null:
		tree.set_open(false)

func owns(id: String) -> bool:
	return id in slots

func _proc(id: String, seconds: float) -> bool:
	if not owns(id) or float(cooldowns.get(id, 0.0)) > 0.0:
		return false
	cooldowns[id] = seconds
	return true

func on_melee_hit(player: Player, area: Area3D) -> void:
	var enemy := player._get_enemy_from_hurt_area(area)
	if enemy == null or enemy.health <= 0:
		return
	if _proc("ember", 2.0):
		enemy.apply_skill_burn(player)
		FX.impact(enemy, enemy.global_position + Vector3.UP, "fire", Vector3.ZERO, 0.45)
	if _proc("frost", 2.0):
		enemy.apply_skill_slow(1.5, 0.5)
		FX.enemy_status(enemy, "slowed", 1.5)
		FX.impact(enemy, enemy.global_position + Vector3.UP, "ice", Vector3.ZERO, 0.45)
	if _proc("tempo", 1.0):
		_reduce_cooldowns(player, 0.5)
		_notify("Nhịp phép · Hồi kỹ năng −0,5s")
	if _proc("fury", 1.0):
		player._gain_rage(5.0)

func on_parry(player: Player) -> void:
	if _proc("resolve", 1.0):
		player.stamina = minf(Player.MAX_STAMINA, player.stamina + 20.0)
		player.stamina_changed.emit(player.stamina, Player.MAX_STAMINA)
		_notify("Định tâm · +20 Thể lực")
	if _proc("reprise", 2.0):
		_reduce_cooldowns(player, 1.0)
		player._gain_rage(10.0)
		_notify("Phản kích · +10 Nộ / Hồi kỹ năng −1s")

func _reduce_cooldowns(player: Player, amount: float) -> void:
	for id: Variant in player._active_skill_cooldowns:
		player._active_skill_cooldowns[id] = maxf(0.0, float(player._active_skill_cooldowns[id]) - amount)

func _player() -> Player:
	return get_parent().get_node_or_null("Player") as Player

func _notify(message: String) -> void:
	_toast.text = message
	_toast_time = 2.5
	_toast.show()

func _refresh_badge() -> void:
	_badge.visible = false
	_badge.text = "◈ +%d" % pending.size() if not pending.is_empty() else "◈ %d/3" % slots.size()
	_badge.disabled = false
	var descriptions: PackedStringArray = []
	for id: Variant in slots:
		descriptions.append(str(BLESSINGS[id][0]) + ": " + str(BLESSINGS[id][1]))
	_badge.tooltip_text = "Ấn đi theo nhân vật qua các tầng và được lưu cùng tiến trình.\n" + "\n".join(descriptions)

func _build_ui() -> void:
	_badge = Button.new()
	_badge.add_theme_font_size_override("font_size", 11)
	_badge.add_theme_color_override("font_disabled_color", Color("e6d7b5"))
	_badge.pressed.connect(open_choice)
	add_child(_badge)
	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 9)
	_toast.add_theme_color_override("font_color", Color("ffdc94"))
	_toast.add_theme_color_override("font_outline_color", Color("101522"))
	_toast.add_theme_constant_override("outline_size", 3)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	_toast.hide()
	_encounter = Label.new()
	_encounter.add_theme_font_size_override("font_size", 12)
	_encounter.add_theme_color_override("font_outline_color", Color("101522"))
	_encounter.add_theme_constant_override("outline_size", 3)
	_encounter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_encounter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_encounter)
	_encounter.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	_badge.position = Vector2(maxf(4.0, size.x - 58.0), size.y - 82.0)
	_badge.size = Vector2(54.0, 24.0)
	_toast.position = Vector2(10.0, maxf(94.0, size.y * 0.16))
	_toast.size = Vector2(maxf(1.0, size.x - 20.0), 40.0)
	_encounter.position = Vector2(4.0, 38.0)
	_encounter.size = Vector2(maxf(1.0, size.x - 8.0), 20.0)

func can_inscribe() -> bool:
	var player := _player()
	if player == null or player.health <= 0 or player.is_talking or player._ultimate_cinematic_running or GameManager.is_changing() or GameManager.is_dialogue_active():
		return false
	for room: Node in get_tree().get_nodes_in_group("arcana_reward_rooms"):
		if get_parent().is_ancestor_of(room) and room._locked_in and not room.is_cleared:
			return false
	return true
