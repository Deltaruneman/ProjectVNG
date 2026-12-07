extends Node3D
## Required B1 practice. Result-based steps, native checkpoint and finite sample wave.
const HUD := preload("res://ui/practice_hud.gd")
const STATE_KEY := "b1_practice_v2"
enum Lesson { MOVE, JUMP, MELEE, DASH, PARRY, BOOK, CAST, INTERACT, WAVE, DONE }
var step := Lesson.MOVE
var _stage: Stage
var _player: Player
var _dummy: EnemyCharacter
var _gate: RoomGate
var _checkpoint: InteractiveArea3D
var _spawner: RoomWaveSpawner
var _enemies: Node3D
var _hud: CanvasLayer
var _goal: MeshInstance3D
var _hits := 0
var _walked := 0.0
var _book_seen := false
var _guided_book_tutorial_started := false
var _dash_seen := false
var _dash_origin := Vector3.ZERO
var _previous_position := Vector3.ZERO
var _feedback := ""
var _feedback_left := 0.0
var _done_left := 5.0
var _dummy_layer := 0
var _bypassed := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup.call_deferred()

func setup() -> void:
	_stage = get_parent().get_parent() as Stage
	if _stage == null: return
	_player = _stage.player
	_dummy = get_parent().get_node("TrainingDummy") as EnemyCharacter
	_gate = get_parent().get_node("Room1/Gates/Exit1") as RoomGate
	_checkpoint = get_parent().get_node("Checkpoint_start") as InteractiveArea3D
	_spawner = get_node("WaveSpawner") as RoomWaveSpawner
	_enemies = get_parent().get_node("Room1/Enemies") as Node3D
	_spawner.process_mode = Node.PROCESS_MODE_PAUSABLE
	_enemies.process_mode = Node.PROCESS_MODE_PAUSABLE
	_dummy_layer = _dummy.collision_layer
	_previous_position = _player.global_position
	_player.get_node("Direction/HitArea3D").hitted.connect(_on_practice_hit)
	_spawner.waves_completed.connect(_on_wave_completed)
	_enemies.child_entered_tree.connect(_on_sample_enemy)
	_checkpoint.interacted.connect(_on_checkpoint_interacted)
	var bar := _dummy.get_node("EnemyHealthBar") as Control
	bar.process_mode = Node.PROCESS_MODE_DISABLED
	bar.hide()
	var saved: Variant = GameManager.flags.get(STATE_KEY, {})
	if saved is Dictionary:
		step = clampi(int(saved.get("step", 0)), Lesson.MOVE, Lesson.DONE)
		_hits = clampi(int(saved.get("hits", 0)), 0, 3)
	_bypassed = GameManager.is_door_unlocked("bsm1_room2") or GameManager.is_door_unlocked("bsm1_room3") or bool(GameManager.flags.get("story_b1_clear", false))
	if _bypassed: step = Lesson.DONE
	if step == Lesson.JUMP: step = Lesson.MELEE # Preserve legacy numeric steps.
	# A death before checkpoint F can roll back skill spending; return to learning.
	if step in [Lesson.CAST, Lesson.INTERACT] and _first_skill().is_empty(): step = Lesson.BOOK
	_hud = HUD.new()
	add_child(_hud)
	_goal = MeshInstance3D.new()
	_goal.name = "PracticeGoal"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.15
	_goal.mesh = ring
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffd56b")
	_goal.material_override = material
	add_child(_goal)
	if step == Lesson.DONE:
		_gate.open(false)
		_spawner.mark_completed()
		_hud.hide()
	else:
		_gate.close(false)
	_update_hud()

func mentor_replay_allowed() -> bool:
	return step < Lesson.DONE and step != Lesson.INTERACT and _playable()

func is_practice_active() -> bool:
	return step < Lesson.DONE

func _playable() -> bool:
	return is_instance_valid(_player) and _player.health > 0 and not _player.is_talking \
		and not get_tree().paused and not GameManager.is_changing() and Dialogic.current_timeline == null

func _first_skill() -> String:
	var id := GameManager.active_skill_loadout()[0]
	return id if GameManager.unlocked_skills.has(id) else ""

func _book_open() -> bool:
	return bool(_player.get_node("Hud").get("_skill_tree_is_open"))

func _save_state() -> void:
	GameManager.flags[STATE_KEY] = {"step": step, "hits": _hits}
	GameManager.save_game()

func _advance() -> void:
	if step >= Lesson.WAVE: return
	_feedback = "✓ " + ["Đã di chuyển", "Đã nhảy và tiếp đất", "Đã chém trúng 3 lần", "Đã lướt né", "Đã vào thế đỡ", "Đã học phép", "Đã dùng phép", "Đã lưu tại trạm"][step]
	_feedback_left = 2.0
	step += 1
	if step == Lesson.JUMP: step = Lesson.MELEE
	_dash_seen = false
	_save_state()
	_update_hud()

func _on_practice_hit(area: Area3D) -> void:
	# Count the native melee hitbox's post-contact signal, never burn/spell HP ticks.
	if area != _dummy.get_node("Direction/HurtArea3D") or step != Lesson.MELEE or not _playable(): return
	if _player.fsm.current_state != _player.fsm.states.attack: return
	_hits = mini(3, _hits + 1)
	_save_state()
	if _hits == 3: _advance()

func _on_checkpoint_interacted() -> void:
	# Native checkpoint _activate() runs first and snapshots learned skills.
	if step != Lesson.INTERACT or not _playable() or not _checkpoint.overlaps_body(_player): return
	if GameManager.checkpoint_stage != _stage.scene_file_path or GameManager.checkpoint_id != "f1_start": return
	_advance()
	_start_sample_wave()

func _on_sample_enemy(node: Node) -> void:
	if node is EnemyCharacter:
		# This finite practice encounter has no repeatable economy reward.
		node.exp_point_drop = 0

func _start_sample_wave() -> void:
	if step != Lesson.WAVE or _spawner._started or not _playable(): return
	_gate.close(false)
	# The high-HP dummy must not intercept automatic targeting during combat.
	_dummy.hide()
	_dummy.collision_layer = 0
	_dummy.remove_from_group("enemies")
	_spawner.start_waves()

func _on_wave_completed() -> void:
	if step != Lesson.WAVE or not _playable(): return
	step = Lesson.DONE
	GameManager.flags["bsm1_room1"] = true
	_save_state()
	_gate.open()
	_dummy.collision_layer = _dummy_layer
	_dummy.add_to_group("enemies")
	_dummy.show()
	_feedback = "✓ Đã hạ hết quái — cửa phòng đã mở"
	_done_left = 5.0
	_update_hud()

func _key(action: String) -> String:
	var mobile := get_tree().get_first_node_in_group("mobile_controls") as Control
	if mobile != null and mobile.is_visible_in_tree():
		var labels: Dictionary = mobile.get("_button_labels")
		var caption := labels.get(action) as Label
		if caption != null: return caption.text
	var keys: Array[String] = []
	for event in InputMap.action_get_events(action):
		var text := ""
		if event is InputEventKey: text = OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
		elif event is InputEventMouseButton: text = "Chuột trái" if event.button_index == MOUSE_BUTTON_LEFT else "Chuột phải"
		if not text.is_empty() and not keys.has(text): keys.append(text)
	return " / ".join(keys) if not keys.is_empty() else action

func _update_hud() -> void:
	if _hud == null: return
	var title := ""
	var hint := ""
	match step:
		Lesson.MOVE:
			title = "Di chuyển trong phòng"
			hint = "Dùng %s / %s / %s / %s hoặc cần trái. Đi thêm %.1f m để làm quen." % [_key("up"), _key("left"), _key("down"), _key("right"), maxf(0, 3 - _walked)]
		Lesson.MELEE:
			title = "Chém hình nộm · %d/3" % _hits
			hint = "Đến vòng vàng. Giữ %s để chém liên tục; bàn phím tự nhắm mục tiêu gần." % _key("attack")
		Lesson.DASH:
			title = "Thử lướt né"
			hint = "Vừa di chuyển vừa nhấn %s. Lướt qua ít nhất 1 m." % _key("dash")
		Lesson.PARRY:
			title = "Vào thế đỡ"
			hint = "Nhấn %s để giơ vũ khí đỡ. Trong trận, canh lúc đòn đánh sắp tới." % _key("parry")
		Lesson.BOOK:
			title = "Học phép đầu tiên"
			hint = "Mở sách %s → chọn nguyên tố (1 SP) → học chiêu 1 (1 SP), rồi đóng sách. Nếu đã tiêu SP: Hoàn điểm trong sách." % _key("skill_tree")
		Lesson.CAST:
			title = "Dùng phép vừa học"
			hint = "Nhấn rồi thả %s để dùng phép đầu. Hai ô phép: Z / X; tuyệt kỹ: C khi đủ nộ. Giữ %s để ngắm riêng." % [_key("active_skill_1"), _key("active_skill_1")]
		Lesson.INTERACT:
			title = "Lưu và bắt đầu thử sức"
			hint = "Quay lại trạm lưu ở vòng vàng đầu phòng. Nhấn %s tại trạm để lưu và gọi 1 wave mẫu gồm 3 quái." % _key("interact")
		Lesson.WAVE:
			title = "Hạ hết quái để mở cửa"
			hint = "1 wave: 2 kiếm sĩ + 1 pháp sư. Kết hợp chém, phép, lướt và đỡ. Còn %d quái." % (_spawner._remaining.size() + _spawner._pending_spawns)
		Lesson.DONE:
			title = "Bạn đã sẵn sàng!"
			hint = "Theo dấu vàng qua cửa vừa mở để vào hầm ngục. Các trận tiếp theo có nhiều wave."
	_hud.present(step, title, hint, _feedback)

func _process(delta: float) -> void:
	if _hud == null or not is_instance_valid(_player): return
	var playable := _playable()
	var position_now := _player.global_position
	var travel := Vector2(position_now.x - _previous_position.x, position_now.z - _previous_position.z).length()
	_previous_position = position_now
	if step == Lesson.BOOK and _player.health > 0 and not _player.is_talking and not GameManager.is_changing():
		if _book_open():
			_book_seen = true
			if _first_skill().is_empty() and not _guided_book_tutorial_started:
				var skill_tree := _player.get_node("Hud/SkillTreeLayer/SkillTree")
				if skill_tree.has_method("begin_guided_upgrade_tutorial"):
					_guided_book_tutorial_started = skill_tree.call("begin_guided_upgrade_tutorial")
		# Preserve the existing starting budget; repair only old unprogressed saves
		# missing the minimum two total points required for form + first spell.
		var missing := maxi(0, 2 - GameManager.total_skill_points())
		if missing > 0:
			GameManager.skill_points += missing
			GameManager.skill_progress_changed.emit()
			_save_state()
		var tutorial_complete := not _guided_book_tutorial_started
		if _guided_book_tutorial_started:
			var skill_tree := _player.get_node("Hud/SkillTreeLayer/SkillTree")
			tutorial_complete = skill_tree.has_method("is_guided_upgrade_tutorial_complete") and skill_tree.call("is_guided_upgrade_tutorial_complete")
		if playable and _book_seen and tutorial_complete and not _book_open() and not _first_skill().is_empty(): _advance()
	if playable:
		_feedback_left = maxf(0, _feedback_left - delta)
		if _feedback_left == 0 and step < Lesson.DONE: _feedback = ""
		match step:
			Lesson.MOVE:
				if travel < 1.0 and _player._get_movement_vector().length() > 0.1 and not _player.is_climbing_stairs():
					_walked += travel
				if _walked >= 3.0: _advance()
			Lesson.DASH:
				if _player.fsm.current_state == _player.fsm.states.dash:
					if not _dash_seen:
						_dash_seen = true
						_dash_origin = position_now
					if Vector2(position_now.x - _dash_origin.x, position_now.z - _dash_origin.z).length() >= 1.0: _advance()
			Lesson.PARRY:
				if _player.parrying and _player.fsm.current_state == _player.fsm.states.parry: _advance()
			Lesson.CAST:
				if _first_skill().is_empty():
					step = Lesson.BOOK
					_book_seen = false
					_save_state()
				elif _player.fsm.current_state == _player.fsm.states.skill and _player.get_active_skill_cooldown_for_id(_first_skill()) > 0.0: _advance()
			Lesson.WAVE:
				if _spawner._completed: _on_wave_completed()
				else: _start_sample_wave()
			Lesson.DONE: _done_left = maxf(0, _done_left - delta)
	_hud.visible = playable and not _bypassed and (step < Lesson.DONE or _done_left > 0)
	_goal.visible = playable and step in [Lesson.MELEE, Lesson.CAST, Lesson.INTERACT]
	_goal.global_position = (_checkpoint.global_position if step == Lesson.INTERACT else _dummy.global_position) + Vector3.UP * 0.06
	_dummy.get_node("TrainingDummyLabel").visible = playable and step in [Lesson.MELEE, Lesson.CAST, Lesson.DONE]
	_update_hud()
