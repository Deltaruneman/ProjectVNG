extends Node
## Cảnh phục kích bãi quái bàn ăn: khi người chơi bước vào, các quái giật mình,
## bu lại một cục rồi mới bật AI để đuổi và đánh. Chỉ chạy một lần mỗi lần vào cảnh.

const HOP_HEIGHT := 0.45
const HOP_SECONDS := 0.12
const FLINCH_STAGGER := 0.12
const FLINCH_TAIL := 0.3
const GATHER_SECONDS := 0.55
const GATHER_RADIUS := 1.1
const PAUSE_AFTER_GATHER := 0.5
const ALERT_SECONDS := 0.55

var _played := false
var _room: BasementRoom


func _ready() -> void:
	_room = get_parent() as BasementRoom
	if _room != null:
		_room.entered.connect(_on_room_entered)


func _on_room_entered() -> void:
	if _played or _room == null or _room.enemies == null:
		return
	_played = true
	_run_ambush()


func _run_ambush() -> void:
	var stage := _room.get_parent().get_parent()
	var player := stage.get_node_or_null("Player") as Player
	if player == null:
		return
	var guards: Array[EnemyCharacter] = []
	for child in _room.enemies.get_children():
		if child is EnemyCharacter and child.health > 0 and child.is_visible_in_tree() and not child.is_queued_for_deletion():
			guards.append(child)
	if guards.is_empty():
		return

	# Đóng băng AI của cả nhóm trong lúc diễn cảnh, để không ai đánh trước khi bu lại xong.
	var previous_modes: Array[int] = []
	for guard in guards:
		previous_modes.append(guard.process_mode)
		guard.process_mode = Node.PROCESS_MODE_DISABLED

	var center := Vector3.ZERO
	for guard in guards:
		center += guard.global_position
	center /= guards.size()
	var ring_center := center.lerp(player.global_position, 0.25)
	var flinch_total := guards.size() * FLINCH_STAGGER + FLINCH_TAIL

	var gather := create_tween().set_parallel(true)
	for i in guards.size():
		var guard := guards[i]
		var delay := i * FLINCH_STAGGER
		guard.sprite.flip_h = player.global_position.x < guard.global_position.x
		_flinch(guard, delay)
		_show_alert(guard, delay)
		var angle := TAU * float(i) / float(guards.size()) + PI / 4.0
		var target := ring_center + Vector3(cos(angle), 0.0, sin(angle)) * GATHER_RADIUS
		target.y = guard.global_position.y
		gather.tween_property(guard, "global_position", target, GATHER_SECONDS) \
			.set_delay(flinch_total).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await gather.finished
	await get_tree().create_timer(PAUSE_AFTER_GATHER, false).timeout

	for i in guards.size():
		var guard := guards[i]
		if not is_instance_valid(guard):
			continue
		guard.process_mode = previous_modes[i]
		guard.try_engage_player(player)


## Nhảy lên một cái rồi rơi xuống, lệch nhau theo thứ tự.
func _flinch(guard: EnemyCharacter, delay: float) -> void:
	var rest_y := guard.sprite.position.y
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(guard.sprite, "position:y", rest_y + HOP_HEIGHT, HOP_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(guard.sprite, "position:y", rest_y, HOP_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Dấu "!" đỏ hiện trên đầu quái rồi biến mất.
func _show_alert(guard: EnemyCharacter, delay: float) -> void:
	var label := Label3D.new()
	label.text = "!"
	label.font_size = 96
	label.pixel_size = 0.01
	label.outline_size = 12
	label.modulate = Color("ff5a4a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, guard.sprite.position.y + 1.0, 0.0)
	label.scale = Vector3.ZERO
	guard.add_child(label)
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(label, "scale", Vector3.ONE, 0.1)
	tween.tween_interval(ALERT_SECONDS)
	tween.tween_callback(label.queue_free)
