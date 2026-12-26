extends Node3D
## Optional B1 practice. Result-based steps, native checkpoint and finite sample wave.
const HUD := preload("res://ui/practice_hud.gd")
const EXTRAS := preload("res://levels/level_1/basement_practice_extras.gd")
const STATE_KEY := "b1_practice_v2"
const REQUIRED_HITS := 2
const ACTION_GRACE := 0.45
# Keep the IDs already stored in b1_practice_v2. Order is defined here, not by the enum.
enum Lesson { MOVE, JUMP, MELEE, DASH, PARRY, BOOK, CAST, INTERACT, WAVE, DONE, SPIKE, LAVA, SECRET, BAG }
const FLOW_REVISION := 4
const NEXT := {
	Lesson.MOVE: Lesson.MELEE, Lesson.MELEE: Lesson.DASH, Lesson.DASH: Lesson.PARRY,
	Lesson.PARRY: Lesson.BOOK, Lesson.BOOK: Lesson.CAST, Lesson.CAST: Lesson.SPIKE,
	Lesson.SPIKE: Lesson.LAVA, Lesson.LAVA: Lesson.SECRET, Lesson.SECRET: Lesson.BAG,
	Lesson.BAG: Lesson.INTERACT, Lesson.INTERACT: Lesson.WAVE,
}
const SUCCESS := {
	Lesson.MOVE: "Đã di chuyển", Lesson.MELEE: "Đã bắn trúng 2 lần", Lesson.DASH: "Đã lướt né",
	Lesson.PARRY: "Đã dựng khiên phòng thủ", Lesson.BOOK: "Đã học phép", Lesson.CAST: "Đã dùng phép",
	Lesson.SPIKE: "Đã rời ô chông", Lesson.LAVA: "Đã rời ô lava", Lesson.SECRET: "",
	Lesson.BAG: "Đã mở túi đồ",
	Lesson.INTERACT: "Đã lưu điểm hồi sinh",
}
var step := Lesson.MOVE
var _stage: Stage
var _player: Player
var _dummy: EnemyCharacter
var _target_label: Label3D
var _gate: RoomGate
var _checkpoint: InteractiveArea3D
var _spawner: RoomWaveSpawner
var _enemies: Node3D
var _hud: CanvasLayer
var _mobile: Control
var _extras: Node
var _goal: MeshInstance3D
var _hits := 0
var _walked := 0.0
var _book_seen := false
var _bag_seen := false
var _guided_book_tutorial_started := false
var _dash_seen := false
var _dash_origin := Vector3.ZERO
var _previous_position := Vector3.ZERO
var _feedback := ""
var _feedback_left := 0.0
var _done_left := 5.0
var _dummy_layer := 0
var _bypassed := false
var _advance_pending := false
var _settled_seconds := 0.0
var _trap_skipped := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup.call_deferred()

func setup() -> void:
	_stage = get_parent().get_parent() as Stage
	if _stage == null: return
	_player = _stage.player
	_mobile = _player.get_node_or_null("Hud/MobileLayer/MobileControls") as Control
	_dummy = get_parent().get_node("TrainingDummy") as EnemyCharacter
	_target_label = _dummy.get_node("TrainingDummyLabel")
	# Below the ring to keep the counter clear of the objective panel.
	_target_label.position = Vector3(0, 0.22, 1.7)
	_gate = get_parent().get_node("Room1/Gates/Exit1") as RoomGate
	_checkpoint = get_parent().get_node("Checkpoint_start") as InteractiveArea3D
	_spawner = get_node("WaveSpawner") as RoomWaveSpawner
	_enemies = get_parent().get_node("Room1/Enemies") as Node3D
	_spawner.process_mode = Node.PROCESS_MODE_PAUSABLE
	_enemies.process_mode = Node.PROCESS_MODE_PAUSABLE
	_dummy_layer = _dummy.collision_layer
	_previous_position = _player.global_position
	_player.basic_attack_landed.connect(_on_practice_hit)
	_spawner.waves_completed.connect(_on_wave_completed)
	_enemies.child_entered_tree.connect(_on_sample_enemy)
	_checkpoint.interacted.connect(_on_checkpoint_interacted)
	InventoryMenu.menu_opened.connect(_on_bag_opened)
	InventoryMenu.menu_closed.connect(_on_bag_closed)
	var bar := _dummy.get_node("EnemyHealthBar") as Control
	bar.process_mode = Node.PROCESS_MODE_DISABLED
	bar.hide()
	var saved: Variant = GameManager.flags.get(STATE_KEY, {})
	if saved is Dictionary:
		step = clampi(int(saved.get("step", 0)), Lesson.MOVE, Lesson.BAG)
		_hits = clampi(int(saved.get("hits", 0)), 0, REQUIRED_HITS)
		var revision := int(saved.get("flow", 0))
		if step == Lesson.INTERACT:
			if revision < 3:
				step = Lesson.SPIKE
			elif revision < FLOW_REVISION:
				step = Lesson.BAG
	_bypassed = GameManager.is_door_unlocked("bsm1_room2") or GameManager.is_door_unlocked("bsm1_room3") or bool(GameManager.flags.get("story_b1_clear", false))
	if _bypassed: step = Lesson.DONE
	if step == Lesson.JUMP: step = Lesson.MELEE # Preserve legacy numeric steps.
	if step == Lesson.MELEE and _hits >= REQUIRED_HITS:
		step = Lesson.DASH
	# A death before checkpoint F can roll back skill spending; return to learning.
	if step in [Lesson.CAST, Lesson.SPIKE, Lesson.LAVA, Lesson.SECRET, Lesson.BAG, Lesson.INTERACT] and _first_skill().is_empty():
		step = Lesson.BOOK
	_hud = HUD.new()
	add_child(_hud)
	var map_layer := _stage.get_node_or_null("MiniMapHUD")
	if map_layer != null and map_layer.get_child_count() > 0:
		_hud.minimap = map_layer.get_child(0) as Control
	_hud.skip_requested.connect(skip_tutorial)
	_hud.skip_trial_requested.connect(skip_trap_step)
	_extras = EXTRAS.new()
	add_child(_extras)
	_extras.setup(_stage, _hud)
	# Death can roll back unbanked loot while leaving the lesson flag intact.
	if step in [Lesson.BAG, Lesson.INTERACT] and not _extras.secret_loot_received():
		step = Lesson.SECRET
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
	return is_practice_active() and step not in [Lesson.INTERACT, Lesson.SPIKE, Lesson.LAVA, Lesson.SECRET, Lesson.BAG] and _playable() \
		and not _checkpoint.overlaps_body(_player) and not _extras.secret_interaction_available()

func is_practice_active() -> bool:
	return step != Lesson.DONE

func _playable() -> bool:
	return is_instance_valid(_player) and _player.health > 0 and not _player.is_talking \
		and not get_tree().paused and not GameManager.is_changing() and Dialogic.current_timeline == null

func _first_skill() -> String:
	var id := GameManager.active_skill_loadout()[0]
	return id if GameManager.unlocked_skills.has(id) else ""

func _book_open() -> bool:
	return bool(_player.get_node("Hud").get("_skill_tree_is_open"))

func _save_state() -> void:
	GameManager.flags[STATE_KEY] = {"step": step, "hits": _hits, "flow": FLOW_REVISION}
	GameManager.save_game()

func action_is_settled() -> bool:
	return _player.is_on_floor() and _player.fsm.current_state.name.to_lower() in ["idle", "run"] \
		and not _player.defending and not _player._skill_aim_active

func mentor_dialogue_allowed() -> bool:
	return _playable() and not _advance_pending and _settled_seconds >= ACTION_GRACE

func _advance() -> void:
	if not NEXT.has(step) or _advance_pending: return
	_advance_pending = true
	_settled_seconds = 0.0
	_feedback = "Đã nhận thao tác" if step != Lesson.INTERACT else "Đã lưu điểm hồi sinh"

func _complete_advance() -> void:
	_advance_pending = false
	_settled_seconds = 0.0
	_feedback = "Đã bỏ qua bài thử" if _trap_skipped else SUCCESS[step]
	_feedback_left = 2.0
	step = NEXT[step]
	_trap_skipped = false
	_dash_seen = false
	_save_state()
	_update_hud()

func _on_practice_hit(target: EnemyCharacter) -> void:
	# Projectiles may arrive after the player has left the attack state.
	if target != _dummy or step != Lesson.MELEE or _advance_pending or not _playable(): return
	_hits = mini(REQUIRED_HITS, _hits + 1)
	_feedback = "Trúng đích! Còn 1 lần."
	_feedback_left = 1.0
	_save_state()
	if _hits == REQUIRED_HITS:
		_advance()
		_feedback = "Trúng cả 2 lần!"

func _on_bag_opened() -> void:
	if step == Lesson.BAG:
		_bag_seen = true

func _on_bag_closed() -> void:
	if step == Lesson.BAG and _bag_seen:
		_complete_advance()

func _on_checkpoint_interacted() -> void:
	# Native checkpoint _activate() runs first and snapshots learned skills.
	if step != Lesson.INTERACT or not _playable() or not _checkpoint.overlaps_body(_player): return
	if GameManager.checkpoint_stage != _stage.scene_file_path or GameManager.checkpoint_id != "f1_start": return
	_advance()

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
	if not GameManager.flags.get(EXTRAS.WAVE_CLEAR, false):
		GameManager.flags[EXTRAS.WAVE_CLEAR] = true
		_extras.restore_after_sample()
	_save_state()
	_gate.open()
	_dummy.collision_layer = _dummy_layer
	_dummy.add_to_group("enemies")
	_dummy.show()
	_feedback = "Cửa phòng đã mở"
	_done_left = 5.0
	_update_hud()

func skip_tutorial() -> void:
	if not is_practice_active() or not is_instance_valid(_player) or _player.health <= 0 or GameManager.is_changing(): return
	var story := _stage.get_node_or_null("BasementStory")
	if story != null and story.busy:
		if story._active not in ["mentor_hint", "basement_practice"]: return
		Dialogic.end_timeline(true) # Only our tutorial conversation; native restore releases control.
	elif Dialogic.current_timeline != null:
		return
	step = Lesson.DONE
	_advance_pending = false
	_bypassed = true
	_spawner.mark_completed() # Cancels pending announcement/reveal before more actors enter.
	for enemy in _enemies.get_children():
		if enemy is EnemyCharacter: enemy.queue_free()
	_dummy.collision_layer = _dummy_layer
	_dummy.add_to_group("enemies")
	_dummy.show()
	_gate.open()
	GameManager.flags["bsm1_room1"] = true
	GameManager.flags["story_basement_practice"] = true
	var book := _player.get_node("Hud/SkillTreeLayer/SkillTree")
	book.cancel_guided_upgrade_tutorial()
	if book._is_open: book.set_open(false)
	if InventoryMenu.is_open:
		InventoryMenu.close_menu()
	_save_state()
	_hud.hide()
	_goal.hide()
	if is_instance_valid(_mobile):
		_mobile.set_tutorial_action("")

func skip_trap_step() -> void:
	if not _playable() or step not in [Lesson.SPIKE, Lesson.LAVA] or _advance_pending:
		return
	_trap_skipped = true
	_advance()

func _trial_kind() -> String:
	match step:
		Lesson.SPIKE: return "spike"
		Lesson.LAVA: return "lava"
		Lesson.SECRET: return "secret"
	return ""

func _key(action: String) -> String:
	if is_instance_valid(_mobile) and _mobile.is_visible_in_tree():
		var labels: Dictionary = _mobile.get("_button_labels")
		var caption := labels.get(action) as Label
		if caption != null: return caption.text
	var keys: Array[String] = []
	for event in InputMap.action_get_events(action):
		var text := ""
		if event is InputEventKey: text = OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
		elif event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT: text = "Chuột trái"
			elif event.button_index == MOUSE_BUTTON_RIGHT: text = "Chuột phải"
			elif event.button_index == MOUSE_BUTTON_MIDDLE: text = "Chuột giữa"
			else: text = "Chuột %d" % event.button_index
		if not text.is_empty() and not keys.has(text): keys.append(text)
	return " / ".join(keys) if not keys.is_empty() else action

func _update_hud() -> void:
	if _hud == null: return
	var title := ""
	var hint := ""
	var action := ""
	var binding := ""
	var counter := ""
	var mobile := is_instance_valid(_mobile) and _mobile.is_visible_in_tree()
	match step:
		Lesson.MOVE:
			title = "Di chuyển"
			hint = "Đi vòng thêm %.1f m." % maxf(0, 2 - _walked)
			action = "move"
			binding = "Cần trái" if mobile else "%s   %s   %s   %s" % [
				_key("up").get_slice(" / ", 0), _key("left").get_slice(" / ", 0),
				_key("down").get_slice(" / ", 0), _key("right").get_slice(" / ", 0)]
		Lesson.MELEE:
			title = "Bắn hình nộm"
			counter = "%d/%d" % [_hits, REQUIRED_HITS]
			var gear := GameManager.inventory.definition_for_slot("main")
			var gap := _dummy.global_position - _player.global_position
			var distance := Vector2(gap.x, gap.z).length()
			var reach := float(gear.get("range", 8.0))
			var ready_to_fire := distance <= reach
			if _advance_pending:
				hint = "Thả nút đánh để học lướt."
			elif not ready_to_fire:
				hint = "Tiến thêm %.1f m về phía vòng vàng." % (distance - reach + 0.3)
			elif mobile:
				hint = "Giữ nút đánh hoặc kéo về phía hình nộm."
			elif not GameSettings.values.get("auto_aim_basic", true):
				hint = "Trỏ chuột vào hình nộm rồi nhấn đánh."
			else:
				hint = "Đứng yên và giữ nút đánh để tự ngắm."
			_target_label.text = ("TRONG TẦM" if ready_to_fire else "HÌNH NỘM") + " · " + counter
			_target_label.modulate = Color("85ffcd") if ready_to_fire else Color("ffd56b")
			_goal.material_override.albedo_color = _target_label.modulate
			action = "attack"
		Lesson.DASH:
			title = "Thử lướt né"
			hint = "Vừa di chuyển vừa nhấn lướt."
			action = "dash"
		Lesson.PARRY:
			title = "Thử phòng thủ"
			hint = "Giữ để bật khiên cổ ngữ (-75% ST). Bật đúng lúc để hất địch."
			action = "defend"
		Lesson.BOOK:
			title = "Mở Sách"
			hint = "Học phép theo ô sáng, rồi đóng sách."
			if _first_skill().is_empty() and GameManager.skill_points < 1:
				hint = "Hoàn điểm trong Sách để học phép."
			action = "skill_tree"
		Lesson.CAST:
			title = "Dùng phép"
			hint = "Nhấn rồi thả nút phép đầu tiên."
			action = "active_skill_1"
		Lesson.SPIKE, Lesson.LAVA:
			title = "Thử chông" if step == Lesson.SPIKE else "Thử lava"
			hint = "Rời ô để tiếp tục." if _extras.trap_hit(_trial_kind()) else "Theo dấu, dẫm ô rồi bước ra."
		Lesson.SECRET:
			title = "Khe nứt phát sáng"
			hint = "Hướng về dấu tím và bắn vào khe nứt."
			var wall := get_parent().get_node("HiddenGate_B1_5")
			counter = "%d/%d" % [wall.hits, wall.hits_required]
			action = "attack"
			if _extras.wall_open():
				counter = ""
				title = "Rương bí mật"
				hint = "Theo dấu tím. Mở rương khi tới gần."
				action = "interact"
			if _extras.chest_open():
				hint = "Chờ đồ bay vào túi."
				action = ""
		Lesson.BAG:
			title = "Mở túi đồ"
			hint = "Chạm TÚI, rồi đóng túi." if mobile else "Mở túi, rồi đóng để tiếp tục."
			action = "inventory"
		Lesson.INTERACT:
			title = "Lưu tại tinh thể"
			if _checkpoint._is_saved():
				action = "interact"
				hint = "Nhấn tương tác tại tinh thể để lưu và hồi máu."
			else:
				hint = "Đến gần tinh thể lần đầu để tự động lưu và hồi máu."
		Lesson.WAVE:
			title = "Hạ kiếm sĩ"
			hint = "Hạ kiếm sĩ để mở cửa phòng tập."
		Lesson.DONE:
			title = "Bạn đã sẵn sàng!"
			hint = "Theo dấu vàng qua cửa vừa mở."
	if binding.is_empty() and not action.is_empty():
		binding = _key(action)
	var pressed := not action.is_empty() and action != "move" and Input.is_action_pressed(action)
	_hud.present(is_practice_active(), title, hint, _feedback, binding, pressed, mobile,
		not _bypassed and (is_practice_active() or _done_left > 0.0), counter, step in [Lesson.SPIKE, Lesson.LAVA])
	if is_instance_valid(_mobile):
		_mobile.set_tutorial_action(action if _playable() else "")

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
		# missing the point required for the first spell.
		var missing := maxi(0, GameManager.PROGRESSION.INITIAL_SKILL_POINTS - GameManager.total_skill_points())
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
		_settled_seconds = _settled_seconds + delta if action_is_settled() else 0.0
		if _advance_pending and _settled_seconds >= ACTION_GRACE: _complete_advance()
		_feedback_left = maxf(0, _feedback_left - delta)
		if _feedback_left == 0 and is_practice_active() and not _advance_pending: _feedback = ""
		match step:
			Lesson.MOVE:
				if travel < 1.0 and _player._get_movement_vector().length() > 0.1 and not _player.is_climbing_stairs():
					_walked += travel
				if _walked >= 2.0: _advance()
			Lesson.DASH:
				if _player.fsm.current_state == _player.fsm.states.dash:
					if not _dash_seen:
						_dash_seen = true
						_dash_origin = position_now
					if Vector2(position_now.x - _dash_origin.x, position_now.z - _dash_origin.z).length() >= 0.5: _advance()
			Lesson.PARRY:
				if _player.defending and _player.fsm.current_state == _player.fsm.states.defend: _advance()
			Lesson.CAST:
				if _first_skill().is_empty():
					step = Lesson.BOOK
					_book_seen = false
					_save_state()
				elif _player.fsm.current_state == _player.fsm.states.skill and _player.get_active_skill_cooldown_for_id(_first_skill()) > 0.0: _advance()
			Lesson.SPIKE, Lesson.LAVA:
				if _extras.trap_finished(_trial_kind()): _advance()
			Lesson.SECRET:
				if _extras.secret_loot_received(): _complete_advance()
			Lesson.WAVE:
				if _spawner._completed: _on_wave_completed()
				else: _start_sample_wave()
			Lesson.DONE: _done_left = maxf(0, _done_left - delta)
	if not playable: _settled_seconds = 0.0
	var story := _stage.get_node_or_null("BasementStory")
	var tutorial_dialogue: bool = story != null and story.busy and story._active in ["mentor_hint", "basement_practice"]
	var trial := _trial_kind()
	var trial_goal: Variant = _extras.trial_goal(trial)
	_goal.visible = playable and (step in [Lesson.MELEE, Lesson.CAST, Lesson.INTERACT] or trial_goal is Vector3)
	_goal.global_position = trial_goal if trial_goal is Vector3 else (_checkpoint.global_position if step == Lesson.INTERACT else _dummy.global_position) + Vector3.UP * 0.06
	_goal.material_override.albedo_color = Color("d08bff") if step == Lesson.SECRET else (Color("ff9e67") if not trial.is_empty() else Color("ffd56b"))
	_target_label.visible = playable and step in [Lesson.MELEE, Lesson.CAST, Lesson.DONE]
	var book := _player.get_node("Hud/SkillTreeLayer/SkillTree")
	var menu_skip: bool = is_practice_active() and (InventoryMenu.is_open or (_book_open() and not book._guided_tutorial_active))
	_hud.set_dialogue_mode(tutorial_dialogue, menu_skip)
	_update_hud()
	if _target_label.visible and step != Lesson.MELEE:
		_target_label.text = "HÌNH NỘM"
		_target_label.modulate = Color.WHITE
	_hud.mark_target(get_viewport().get_camera_3d(), _goal.global_position + Vector3.UP * 1.4, _goal.visible and trial.is_empty())
	var side_cue: bool = _extras.update(delta, playable, is_practice_active(), step == Lesson.WAVE, trial, trial_goal, _key("interact"))
	_hud.visible = side_cue or menu_skip or (not _bypassed and ((playable and (is_practice_active() or _done_left > 0)) or (tutorial_dialogue and is_practice_active())))
