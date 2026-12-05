extends BasementRoom
## Reuses old room/reward IDs, but completion comes from visible nearby mechanisms.
@export_range(1, 2) var seal_count := 1
var activated := {}

func _ready() -> void:
	for index in seal_count:
		if GameManager.flags.get(_seal_key(index), false): activated[index] = true
	var trigger := get_node_or_null("Trigger") as Area3D
	if trigger != null: trigger.body_entered.connect(_on_visit)
	if GameManager.is_door_unlocked(clear_flag): _complete(false)
	_refresh()

func _seal_key(index: int) -> String:
	return clear_flag + ":mechanism:" + str(index)

func _on_visit(body: Node3D) -> void:
	if body is Player: entered.emit()

func activate(index: int) -> bool:
	if is_cleared or index < 0 or index >= seal_count or activated.has(index): return false
	activated[index] = true
	GameManager.flags[_seal_key(index)] = true
	GameManager.save_game()
	_refresh()
	if activated.size() == seal_count: _complete(true)
	return true

func _refresh() -> void:
	$Instruction.text = "CƠ QUAN ĐÃ MỞ • Kiểm tra vách sáng" if is_cleared else ("KÉO CẦN MỞ KHO" if seal_count == 1 else "KÍCH HOẠT HAI ẤN: %d/2" % activated.size())

func _complete(_animated: bool) -> void:
	if is_cleared: return
	is_cleared = true
	if not GameManager.is_door_unlocked(clear_flag):
		GameManager.flags[clear_flag] = true
		GameManager.save_game()
	# Retain the old unique reward contract without recording a combat clear/cycle.
	if clear_reward != null:
		var chest := CHEST.instantiate()
		chest.chest_id = clear_reward_chest_id
		clear_reward.add_child.call_deferred(chest)
	_refresh()
	cleared.emit()
