class_name BasementRoom
extends Node3D

## Một phòng chiến đấu của tầng hầm.
##  - Lúc đầu: rào ở lối RA đóng, rào ở lối VÀO mở.
##  - Người chơi bước hẳn vào phòng (vùng Trigger) mà phòng chưa clear: đóng luôn rào lối vào.
##  - Diệt hết quái trong `enemies`: mở mọi rào, lưu cờ `clear_flag`, rơi rương nếu có.
## Quái nào đã chết thì không hồi lại sau khi chết/checkpoint (giống ClearPortal).
## Phòng chưa có quái nào được coi là đã clear (để thử đường đi khi chưa đặt quái).

signal entered
signal cleared

## Tên cờ duy nhất của phòng, ví dụ "bsm1_room2". Không đổi sau khi đã có save.
@export var clear_flag := ""
## Node chứa quái của phòng. Mọi con EnemyCharacter bên trong phải chết thì phòng mới clear.
@export var enemies: Node3D
@export var entry_gates: Array[RoomGate] = []
@export var exit_gates: Array[RoomGate] = []
## Cờ bật thêm khi clear (ví dụ cờ cốt truyện của cả tầng).
@export var extra_clear_flags: PackedStringArray = []
## Nơi rơi rương khi clear (để trống = không có rương).
@export var clear_reward: Marker3D
@export var clear_reward_chest_id := ""
## Opt-in room-wide awareness for authored enemies, without waves or spawn effects.
@export var preplaced_pursuit := false
## Optional finite waves. Rooms without a provider keep the existing static-enemy flow.
@export var wave_spawner: RoomWaveSpawner
## Optional local gate-drop lead-in; zero keeps the established Basement timing.
@export_range(0.0, 2.0, 0.05) var wave_gate_drop_delay := 0.0

const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")

var is_cleared := false
var _remaining: Array[EnemyCharacter] = []
var _had_enemies := false
var _boss_encounter := false
var _locked_in := false
var _battle_music := false
var night_at_entry := false


func _ready() -> void:
	add_to_group(&"world_cycle_rooms")
	# Classify before restored enemies are removed; secret/puzzle chests use their own flow.
	_boss_encounter = preload("res://scripts/boss_catalog.gd").room_has_boss(self)
	if clear_flag.is_empty():
		push_error("%s thiếu clear_flag." % get_path())
	var trigger := get_node_or_null("Trigger") as Area3D
	if trigger != null:
		trigger.body_entered.connect(_on_body_entered)
	var restored := not clear_flag.is_empty() and GameManager.is_door_unlocked(clear_flag)
	if wave_spawner != null:
		add_to_group("arcana_reward_rooms")
		_had_enemies = true
		wave_spawner.waves_completed.connect(_on_waves_completed)
		if restored:
			wave_spawner.mark_completed()
			_complete(false)
			return
		_set_gates_open(entry_gates,true,false)
		_set_gates_open(exit_gates,false,false)
		return
	if enemies != null:
		for child in enemies.get_children():
			if not child is EnemyCharacter:
				continue
			_had_enemies = true
			if restored or GameManager.is_door_unlocked(_defeat_key(child)):
				child.hide()
				child.process_mode = Node.PROCESS_MODE_DISABLED
				child.queue_free()
				continue
			_remaining.append(child)
			if child.has_signal("defeated"):
				child.connect("defeated", _record_defeat.bind(child))
			else:
				child.health_changed.connect(_on_health_changed.bind(child))
			child.tree_exiting.connect(_on_enemy_exiting.bind(child))
	if restored or _remaining.is_empty():
		_complete(false)
		return
	_set_gates_open(entry_gates,true,false)
	_set_gates_open(exit_gates,false,false)


func _on_body_entered(body: Node3D) -> void:
	if not body is Player:
		return
	entered.emit()
	if is_cleared or _locked_in:
		return
	night_at_entry = GameManager.capture_room_phase(clear_reward_chest_id)
	_locked_in = true
	if _had_enemies or wave_spawner != null:
		_battle_music = true
		BackgroundMusic.enter_battle(_boss_encounter)
	_set_gates_open(entry_gates,false)
	if wave_spawner != null:
		_set_gates_open(exit_gates,false)
		wave_spawner.play_gate_sound(true)
		if wave_gate_drop_delay > 0.0:
			await get_tree().create_timer(wave_gate_drop_delay, false).timeout
			if not is_inside_tree() or is_cleared:
				return
		if has_meta(&"story_before_wave"):
			var story := get_tree().current_scene.get_node("ArcanaStory")
			if not await story.before_wave(get_meta(&"story_before_wave")):
				return
		wave_spawner.start_waves()


func _on_waves_completed() -> void:
	_complete(true)


func _defeat_key(enemy: Node) -> String:
	return "encounter_defeated:%s:%s" % [clear_flag, enemies.get_path_to(enemy)]


func _on_health_changed(current: float, _maximum: float, enemy: EnemyCharacter) -> void:
	if current <= 0:
		_record_defeat(enemy)


func _on_enemy_exiting(enemy: EnemyCharacter) -> void:
	# Scene bị dỡ khi quái còn sống thì không tính là giết.
	if not enemy.is_queued_for_deletion() or enemy.health > 0:
		return
	_record_defeat(enemy)


func _record_defeat(enemy: EnemyCharacter) -> void:
	if enemy not in _remaining or enemy.health > 0:
		return
	GameManager.flags[_defeat_key(enemy)] = true
	_remaining.erase(enemy)
	if _remaining.is_empty():
		_complete(true)
	else:
		GameManager.save_game()


func _complete(animated: bool) -> void:
	if is_cleared:
		return
	is_cleared = true
	_end_battle_music()
	# Phòng trống (chưa đặt quái) chỉ mở rào, KHÔNG ghi cờ vào save: nếu ghi, quái đặt sau này
	# sẽ bị coi như đã chết sẵn.
	if _had_enemies and not GameManager.is_door_unlocked(clear_flag):
		if not clear_flag.is_empty():
			GameManager.flags[clear_flag] = true
		for flag in extra_clear_flags:
			GameManager.flags[flag] = true
		GameManager.record_cycle_room_clear(clear_flag)
		GameManager.save_game()
	_set_gates_open(entry_gates,true,animated)
	_set_gates_open(exit_gates,true,animated)
	if animated and wave_spawner != null:
		wave_spawner.play_gate_sound(false)
	# Rương chỉ rơi ở phòng thật sự có quái; floor_clear_chest tự nhớ đã nhặt hay chưa.
	if clear_reward != null and _had_enemies and _boss_encounter:
		var chest := CHEST.instantiate()
		if not clear_reward_chest_id.is_empty():
			chest.set("chest_id", clear_reward_chest_id)
		clear_reward.add_child.call_deferred(chest)
	cleared.emit()


func _set_gates_open(gates: Array[RoomGate], opened: bool, animated: bool = true) -> void:
	# Optional Inspector slots or gates removed with a scene can be null/freed.
	# Update every remaining gate without interrupting room completion/save.
	for gate in gates:
		if not is_instance_valid(gate): continue
		if opened: gate.open(animated)
		else: gate.close(animated)


func _end_battle_music() -> void:
	if _battle_music:
		_battle_music = false
		BackgroundMusic.exit_battle()


func _exit_tree() -> void:
	_end_battle_music()
