extends CanvasLayer
## One nonstacking reward per wave room. Choices remain scoped to this stage.
const FX = preload("res://scenes/player/battle_vfx.gd")
const BLESSINGS := {
	"ember": ["Tàn lửa", "Đòn thường gây Thiêu đốt. Hồi hiệu ứng: 2 giây."],
	"frost": ["Sương lạnh", "Đòn thường làm chậm mục tiêu 1,5 giây. Hồi: 2 giây."],
	"tempo": ["Nhịp phép", "Đánh thường trúng giảm 0,5 giây hồi kỹ năng. Hồi: 1 giây."],
	"fury": ["Chiến ý", "Đánh thường trúng nhận thêm 5 Nộ. Hồi: 1 giây."],
	"resolve": ["Định tâm", "Parry thành công hồi 20 Thể lực. Hồi: 1 giây."],
	"reprise": ["Phản kích", "Parry thành công giảm 1 giây hồi kỹ năng và thêm 10 Nộ. Hồi: 2 giây."],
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

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_key = "arcana_rewards:" + get_parent().scene_file_path
	var saved: Variant = GameManager.flags.get(_key, {})
	if saved is Dictionary:
		for room: Variant in saved:
			if str(saved[room]) in BLESSINGS:
				choices[str(room)] = str(saved[room])
	var saved_slots: Variant = GameManager.flags.get(_key + ":slots", [])
	var source: Array = saved_slots if saved_slots is Array and GameManager.flags.has(_key + ":slots") else choices.values()
	for value: Variant in source:
		if str(value) in BLESSINGS and str(value) not in slots and slots.size() < 3:
			slots.append(str(value))
	_build_ui()
	_refresh_badge()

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
		if room.is_cleared and not room.clear_flag.is_empty() and not _seen.has(room.clear_flag):
			_seen[room.clear_flag] = true
			if not choices.has(room.clear_flag) and not available_ids().is_empty():
				pending.append(room.clear_flag)
				_notify("Có ấn mới · mở trang ◈ trong cổ thư.")
	_refresh_badge()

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
	if not _safe_to_open():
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
	GameManager.save_game()
	pending.erase(_room)
	cooldowns.clear()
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
	_badge.tooltip_text = "Có hiệu lực trong màn này; giữ khi tải lại.\n" + "\n".join(descriptions)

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
