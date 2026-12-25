extends Stage

## Stage của castle.tscn. Các tầng (F1, F2) chồng thật lên nhau nên chỉ hiện tầng player đang đứng
## và các tầng bên dưới nó: đứng ở F1 thì sàn F2 không che camera top-down, đứng ở F2 vẫn nhìn
## xuống F1 qua lỗ cầu thang.
##
## Một tầng là con trực tiếp của Stage có metadata `floor_level` (0 = F1, 1 = F2, …).
## Chỉ đổi phần hiển thị: va chạm vẫn còn, quái ở tầng bị ẩn vẫn chạy.
## Trần/mái từng tầng do castle_roof.gd tự bật tắt, dựa vào current_level().

## Mặt sàn tầng 0.
@export var base_height := 1.0
## Chênh độ cao giữa hai tầng.
@export var floor_height := 8.0

var _floors: Array[Node3D] = []
var _level := 0


func _enter_tree() -> void:
	if GameManager.is_door_unlocked("castle_f2_cleared"):
		for id in ["a", "b", "c"]:
			GameManager.flags["castle_f2_room_" + id] = true


func _ready() -> void:
	super._ready()
	var boss := get_node_or_null("UndeadExecutionerEncounter/UndeadExecutioner") as EnemyCharacter
	if boss != null:
		boss._combat_room = $UndeadExecutionerReward
		boss._room_trigger = $UndeadExecutionerReward/Trigger/CollisionShape3D
	var necromancer := get_node_or_null("NecromancerEncounter/Necromancer") as EnemyCharacter
	if necromancer != null:
		necromancer._combat_room = $F2/Rooms/RoomC
		necromancer._room_trigger = $F2/Rooms/RoomC/Trigger/CollisionShape3D
	for child: Node in get_children():
		var node := child as Node3D
		if node != null and node.has_meta("floor_level"):
			_floors.append(node)
	_level = _level_at(player.global_position.y)
	_apply()


func _physics_process(_delta: float) -> void:
	# Chỉ đổi tầng khi đang đứng trên sàn/cầu thang, để lúc nhảy không chớp tầng.
	if not player.is_on_floor():
		return
	var level := _level_at(player.global_position.y)
	if level != _level:
		_level = level
		_apply()
		if _level >= 1:
			GameManager.record_visited_checkpoint(scene_file_path, "castle_f2_start")


## Tầng player đang đứng (0 = F1).
func current_level() -> int:
	return _level


## Lên gần hết cầu thang (cách sàn trên 1 m) thì tính là tầng trên.
func _level_at(y: float) -> int:
	return maxi(0, floori((y - base_height + 1.0) / floor_height))


func _apply() -> void:
	for node in _floors:
		node.visible = int(node.get_meta("floor_level")) <= _level
	# The lower floor stays visible through the stairwell. Its banquet is
	# across the map, and its screen-space health bars must stay downstairs.
	$F1/BanquetEncounter/Enemies.visible = _level == 0
