extends Node3D
## B1 lesson. Keep the persisted lesson numbers used by previous builds.
const HUD := preload("res://ui/practice_hud.gd")
const TRAIL := preload("res://ui/navigation_trail.gd")
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const EXTRAS := preload("res://levels/level_1/basement_practice_extras.gd")
const CHEST_ID := "basement_b1_practice"
const REWARD_KEY := "chest_loot:" + CHEST_ID
const STATE_KEY := "b1_practice_v2"
const FLOW_REVISION := 5
const REQUIRED_HITS := 2
const ACTION_GRACE := 0.45
const GUARD_SWING_SPEED := 0.55
enum Lesson { MOVE, JUMP, MELEE, DASH, PARRY, BOOK, CAST, INTERACT, WAVE, DONE, SPIKE, LAVA, SECRET, BAG, REWARD, RECOVER }

var _practice_injury := false
var _last_player_hp := 0.0

var step := Lesson.MOVE
var _stage: Stage
var _player: Player
var _dummy: EnemyCharacter
var _target_label: Label3D
var _gate: RoomGate
var _spawner: RoomWaveSpawner
var _enemies: Node3D
var _first_room: BasementRoom
var _hud: CanvasLayer
var _mobile: Control
var _extras: Node
var _goal: MeshInstance3D
var _trail: Node3D
var _sample: EnemyCharacter
var _chest: Node3D
var _hits := 0
var _book_seen := false
var _guided_book_tutorial_started := false
var _bypassed := false
var _advance_pending := false
var _settled_seconds := 0.0
var _sample_hp := 0.0
var _last_enemy_hp := 0.0
var _spell_launched := false
var _guard_movement_locked := false
var _guard_slowed := false
var _guard_speed_before := 1.0
var _guard_contact := 0.0
var _guard_confirmed := false
var _intro: Tween
var _camera_offset: Vector3
var _camera_fov: float
var _intro_active := false
var _route_elapsed := 0.0
var _reward_position := Vector3.ZERO
var _first_wave_cleared := false
var _earned_point := false
var _point_prompt := false
var _mana_hint := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup.call_deferred()


func setup() -> void:
	_stage = get_parent().get_parent() as Stage
	_player = _stage.player
	_mobile = _player.get_node_or_null("Hud/MobileLayer/MobileControls") as Control
	if is_instance_valid(_mobile) and _mobile._button_nodes.has("skill_tree"):
		# A touch may begin and end between two paused tutorial frames.
		_mobile._button_nodes.skill_tree.pressed.connect(_open_point_book, CONNECT_DEFERRED)
	_dummy = get_parent().get_node("TrainingDummy")
	_target_label = _dummy.get_node("TrainingDummyLabel")
	_gate = get_parent().get_node("Room1/Gates/Exit1")
	_spawner = $WaveSpawner
	_enemies = get_parent().get_node("Room1/Enemies")
	_first_room = get_parent().get_node("Room2")
	_last_player_hp = _player.health
	_player.health_changed.connect(_track_practice_health)
	_player.basic_attack_landed.connect(_on_practice_hit)
	_player.get_node("Direction/HurtArea3D").hurt.connect(_on_player_hit)
	_spawner.waves_completed.connect(_on_wave_completed)
	_spawner.wave_spawned.connect(_on_sample_spawned)
	_enemies.child_entered_tree.connect(_on_sample_enemy)
	InventoryMenu.menu_opened.connect(_on_bag_opened)
	_first_room.wave_spawner.wave_changed.connect(_on_first_room_wave_changed)
	_first_room.cleared.connect(_on_first_room_cleared)
	GameManager.level_rewarded.connect(_on_level_rewarded)
	var bar := _dummy.get_node("EnemyHealthBar") as Control
	bar.process_mode = Node.PROCESS_MODE_DISABLED
	bar.hide()
	_restore_step()
	_hud = HUD.new()
	add_child(_hud)
	var map_layer := _stage.get_node_or_null("MiniMapHUD")
	if map_layer != null and map_layer.get_child_count() > 0:
		_hud.minimap = map_layer.get_child(0) as Control
	_hud.skip_requested.connect(skip_tutorial)
	_hud.continue_requested.connect(_close_point_prompt)
	_extras = EXTRAS.new()
	add_child(_extras)
	_extras.setup(_stage, _hud)
	_goal = preload("res://ui/navigation_art.gd").marker(true)
	_goal.set_meta("mentor_route_direction", true)
	add_child(_goal)
	_trail = TRAIL.new()
	add_child(_trail)
	if step == Lesson.DONE:
		_gate.open(false)
		_spawner.mark_completed()
	else:
		_gate.close(false)
		if step == Lesson.REWARD:
			_spawn_chest()
	_update_hud()


func _restore_step() -> void:
	var saved: Dictionary = GameManager.flags.get(STATE_KEY, {})
	step = int(saved.get("step", Lesson.MOVE))
	_practice_injury = bool(saved.get("injured", false))
	_hits = clampi(int(saved.get("hits", 0)), 0, REQUIRED_HITS)
	var reward: Dictionary = GameManager.flags.get(REWARD_KEY, {})
	var saved_position: Array = saved.get("reward_position", [])
	_reward_position = $RewardSpot.global_position
	if saved_position.size() == 3:
		_reward_position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
	_bypassed = GameManager.is_door_unlocked("bsm1_room2") or GameManager.is_door_unlocked("bsm1_room3") or bool(GameManager.flags.get("story_b1_clear", false))
	if _bypassed or step == Lesson.DONE:
		step = Lesson.DONE
	elif _claimed_potion():
		step = Lesson.RECOVER if step == Lesson.RECOVER else Lesson.BAG
	elif not reward.is_empty():
		step = Lesson.REWARD
	elif step == Lesson.JUMP:
		step = Lesson.MELEE
	elif step == Lesson.MELEE and _hits == REQUIRED_HITS:
		step = Lesson.BOOK
	elif step not in [Lesson.MOVE, Lesson.MELEE, Lesson.BOOK, Lesson.REWARD]:
		# Resume in-progress fights from the spell cue. Old hazard, secret and
		# checkpoint lessons never skip the new fight or start a second one.
		step = Lesson.BOOK if _first_skill().is_empty() else Lesson.CAST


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
	GameManager.flags[STATE_KEY] = {
		"step": step, "hits": _hits, "flow": FLOW_REVISION, "injured": _practice_injury,
		"reward_position": [_reward_position.x, _reward_position.y, _reward_position.z],
	}
	GameManager.save_game()


func action_is_settled() -> bool:
	return _player.is_on_floor() and _player.fsm.current_state.name.to_lower() in ["idle", "run"] \
		and not _player.defending and not _player._skill_aim_active


func mentor_dialogue_allowed() -> bool:
	return _playable() and not _advance_pending and not _intro_active \
		and not _guard_movement_locked and _settled_seconds >= ACTION_GRACE


func mentor_replay_allowed() -> bool:
	return step in [Lesson.MOVE, Lesson.MELEE, Lesson.BOOK] and mentor_dialogue_allowed() \
		and not get_parent().get_node("Checkpoint_start").overlaps_body(_player) \
		and not _extras.secret_interaction_available()


func _go_to(next: Lesson) -> void:
	step = next
	_advance_pending = false
	_settled_seconds = 0.0
	_save_state()


func _on_practice_hit(target: EnemyCharacter) -> void:
	if target != _dummy or step != Lesson.MELEE or _advance_pending or not _playable():
		return
	_hits = mini(REQUIRED_HITS, _hits + 1)
	_advance_pending = _hits == REQUIRED_HITS
	_settled_seconds = 0.0
	_save_state()


func _track_practice_health(current: float, _maximum: float) -> void:
	if step in [Lesson.CAST, Lesson.PARRY, Lesson.WAVE] and current < _last_player_hp:
		_practice_injury = true
	_last_player_hp = current


func _on_bag_opened() -> void:
	if step != Lesson.BAG:
		return
	if _practice_injury and _player.health < _player.max_health:
		_go_to(Lesson.RECOVER)
	else:
		_finish()


func _finish() -> void:
	_gate.open()
	GameManager.flags["bsm1_room1"] = true
	_go_to(Lesson.DONE)
	# Refresh navigation immediately after opening the practice gate.
	_stage.get_node("RouteGuide")._invalidate()


func _can_skip_tutorial() -> bool:
	return step != Lesson.BOOK or not _book_open()


func skip_tutorial() -> void:
	if not is_practice_active() or not _can_skip_tutorial() or _player.health <= 0 or GameManager.is_changing():
		return
	var story := _stage.get_node_or_null("BasementStory")
	if story != null and story.busy:
		if story._active not in ["mentor_hint", "basement_practice"]:
			return
		Dialogic.end_timeline(true)
	elif Dialogic.current_timeline != null:
		return
	_bypassed = true
	_end_intro()
	_release_guard_swing()
	_spawner.mark_completed()
	for enemy in _enemies.get_children():
		if enemy is EnemyCharacter:
			enemy.queue_free()
	var book := _player.get_node("Hud/SkillTreeLayer/SkillTree")
	book.cancel_guided_upgrade_tutorial()
	if book._is_open:
		book.set_open(false)
	if InventoryMenu.is_open:
		InventoryMenu.close_menu()
	GameManager.flags["story_basement_practice"] = true
	_finish()
	_show_dummy()


func _show_dummy() -> void:
	if not _dummy.visible:
		_dummy.collision_layer = _dummy.get_meta("practice_layer", _dummy.collision_layer)
		_dummy.add_to_group("enemies")
		_dummy.show()


func _start_sample() -> void:
	if _spawner._started:
		return
	_dummy.set_meta("practice_layer", _dummy.collision_layer)
	_dummy.hide()
	_dummy.collision_layer = 0
	_dummy.remove_from_group("enemies")
	_spawner.start_waves()


func _on_sample_enemy(node: Node) -> void:
	if node is EnemyCharacter and step == Lesson.CAST:
		node.exp_point_drop = 0


func _on_sample_spawned(_wave: int, _count: int) -> void:
	for enemy in _enemies.get_children():
		if enemy is EnemyCharacter and enemy.health > 0.0:
			# The phase profile also initializes deferred during enemy _ready.
			_prepare_sample.call_deferred(enemy)
			break


func _prepare_sample(enemy: EnemyCharacter) -> void:
	if not is_instance_valid(enemy) or step != Lesson.CAST:
		return
	_sample = enemy
	_sample_hp = enemy.max_health
	# Leave room for the initial spell. Restore normal encounter HP once the
	# player has practiced the guard, without changing the shared enemy scene.
	enemy.max_health = maxf(enemy.max_health, 60.0)
	enemy.health = enemy.max_health
	_last_enemy_hp = enemy.health
	enemy.set_physics_process(false)
	enemy.health_changed.connect(_sample_health_changed)
	_intro_active = true
	var rig := _stage.camera_rig
	_camera_offset = rig.focus_offset
	_camera_fov = rig.camera.fov
	var framing := enemy.global_position - _player.global_position
	framing.y = 0.0
	_intro = create_tween().set_trans(Tween.TRANS_SINE)
	_intro.tween_property(rig, "focus_offset", _camera_offset + framing, 0.32)
	_intro.parallel().tween_property(rig.camera, "fov", _camera_fov * 0.72, 0.32)
	_intro.tween_interval(0.32)
	_intro.tween_property(rig, "focus_offset", _camera_offset, 0.34)
	_intro.parallel().tween_property(rig.camera, "fov", _camera_fov, 0.34)
	_intro.tween_callback(_end_intro)


func _end_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	if _intro != null and _intro.is_running():
		_intro.kill()
	if is_instance_valid(_stage) and is_instance_valid(_stage.camera_rig) and is_instance_valid(_stage.camera_rig.camera):
		_stage.camera_rig.focus_offset = _camera_offset
		_stage.camera_rig.camera.fov = _camera_fov


func _sample_health_changed(current: float, _maximum: float) -> void:
	var landed := current < _last_enemy_hp
	_last_enemy_hp = current
	if not landed or current <= 0.0 or step != Lesson.CAST:
		return
	var hurt := _sample.get_node("Direction/HurtArea3D") as HurtArea3D
	var skill_state := _player.fsm.states.skill as PlayerSkillState
	var direct_spell := hurt.attacker == _player and (_player.fsm.current_state == skill_state \
		or (_spell_launched and hurt.element == _first_skill().get_slice("_", 1) \
		and _player.get_active_skill_cooldown_for_id(_first_skill()) > 0.0))
	var skill_projectile := is_instance_valid(skill_state.active) and hurt.attacker == skill_state.active
	# Initial wind, ice and lightning can apply contact damage during cast entry,
	# before the Skill state starts the cooldown.
	if direct_spell or skill_projectile:
		_begin_guard.call_deferred()


func _begin_guard() -> void:
	if step != Lesson.CAST or not is_instance_valid(_sample) or _sample.health <= 0.0:
		return
	_end_intro()
	_sample.invincible = true
	# Lightning can briefly suspend enemy physics on the same hit as the
	# tutorial release. Let the existing stun restore active pursuit.
	if _sample._skill_stun_running:
		_sample._stun_previous_physics = true
	else:
		_sample.set_physics_process(true)
	_go_to(Lesson.PARRY)


func _update_guard() -> void:
	if not is_instance_valid(_sample) or _sample.health <= 0.0:
		_release_guard_swing()
		return
	var state: StringName = _sample.get("state")
	var animation := _sample.anim_player
	if state not in [&"windup", &"attack", &"heavy_attack"]:
		_release_guard_swing()
		return
	if state != &"windup" and animation.current_animation != state:
		_release_guard_swing()
		return
	if state != &"windup" and not _guard_slowed:
		_guard_contact = _sample._heavy_contact if state == &"heavy_attack" else _sample.get("tactics")._attack_impact_time(1.0)
	if state != &"windup" and animation.current_animation_position >= _guard_contact:
		_release_guard_swing()
		return
	# Preserve the player's ground contact and let the native FSM accept Defend.
	# Only movement is suspended while the enemy's attack is committed.
	if not _guard_movement_locked and _player.is_on_floor() and _player.movement_enabled:
		_guard_movement_locked = true
		_player.movement_enabled = false
		_player.velocity = Vector3.ZERO
	if state != &"windup" and not _guard_slowed:
		_guard_speed_before = animation.speed_scale
		animation.speed_scale = GUARD_SWING_SPEED
		var tactics: RefCounted = _sample.get("tactics")
		if state == &"attack" and is_instance_valid(tactics.slash_warning):
			var remaining := _guard_contact - animation.current_animation_position
			tactics.slash_warning.set_duration(tactics.slash_warning._charge_elapsed + remaining / GUARD_SWING_SPEED)
		_guard_slowed = true


func _release_guard_swing() -> void:
	if _guard_movement_locked and is_instance_valid(_player):
		_player.velocity = Vector3.ZERO
		_player.movement_enabled = true
	_guard_movement_locked = false
	if _guard_slowed and is_instance_valid(_sample) and is_instance_valid(_sample.anim_player):
		if is_equal_approx(_sample.anim_player.speed_scale, GUARD_SWING_SPEED):
			_sample.anim_player.speed_scale = _guard_speed_before
	_guard_slowed = false


func _on_player_hit(_direction: Vector3, _damage: float) -> void:
	var hurt := _player.get_node("Direction/HurtArea3D") as HurtArea3D
	if step != Lesson.PARRY or not is_instance_valid(_sample) or hurt.attacker != _sample:
		return
	var defense := _player.fsm.states.defend as DefendState
	var blocked := _player.defending and (defense._perfect_triggered or defense._phase == DefendState.Phase.GUARD)
	_release_guard_swing.call_deferred()
	if blocked and _player.health > 0.0 and not _guard_confirmed:
		_guard_confirmed = true
		_finish_guard.call_deferred()


func _finish_guard() -> void:
	if step != Lesson.PARRY or not is_instance_valid(_sample):
		return
	_release_guard_swing()
	_go_to(Lesson.WAVE)
	_sample.invincible = false
	_sample.max_health = _sample_hp
	_sample.health = clampf(_sample.health, 1.0, _sample_hp)


func _on_wave_completed() -> void:
	if step not in [Lesson.CAST, Lesson.PARRY, Lesson.WAVE] or not is_instance_valid(_player) or _player.health <= 0.0:
		return
	_end_intro()
	_release_guard_swing()
	if is_instance_valid(_sample) and _sample.health <= 0.0:
		# The Trigger overlap can already be gone when the dying skeleton
		# loses its collider. Use the ground at its final X/Z instead.
		var at := _sample.global_position
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.35, at - Vector3.UP, 1)
		ray.exclude = [_sample.get_rid(), _player.get_rid()]
		var ground := get_world_3d().direct_space_state.intersect_ray(ray)
		if not ground.is_empty() and ground.normal.y > 0.6:
			_reward_position = ground.position
	GameManager.flags["b1_practice_wave_finished"] = true
	_go_to(Lesson.REWARD)
	_spawn_chest.call_deferred()


func _spawn_chest() -> void:
	if is_instance_valid(_chest) or GameManager.flags.has(REWARD_KEY):
		return
	_chest = CHEST.instantiate()
	_chest.chest_id = CHEST_ID
	_chest.guaranteed_weapon = false
	_stage.add_child(_chest)
	_chest.global_position = _reward_position


func _claimed_potion() -> bool:
	var reward: Dictionary = GameManager.flags.get(REWARD_KEY, {})
	return not reward.get("items", []).is_empty() and reward.get("claimed", []).has("0")


func _on_first_room_wave_changed(wave: int, _total: int) -> void:
	if wave == 2:
		_on_first_room_cleared()


func _on_first_room_cleared() -> void:
	if _first_wave_cleared or step != Lesson.DONE or not _first_room._locked_in:
		return
	_first_wave_cleared = true
	# The first main wave now grants its fixed EXP through the wave spawner.
	if GameManager.player_level >= 2 and GameManager.skill_points > 0:
		_earned_point = true


func _on_level_rewarded(_level: int, points: int) -> void:
	if points > 0 and _first_room._locked_in:
		_earned_point = true


func _update_room_hints(delta: float, playable: bool) -> void:
	_mana_hint = maxf(0.0, _mana_hint - delta)
	var waves := _first_room.wave_spawner
	if playable and not _first_wave_cleared and waves._active_wave == 0 and waves._advancing_wave:
		# The inter-wave timer is pausable. Give the level banner and the Book
		# prompt this gap before the next batch starts.
		_on_first_room_cleared()
	if playable and _first_room._locked_in and not _first_room.is_cleared and _player.stamina_exhausted \
			and not GameManager.flags.get("b1_wave_mana_hint", false):
		_mana_hint = 4.0
		GameManager.flags["b1_wave_mana_hint"] = true
	if _point_prompt:
		if Input.is_action_just_pressed("skill_tree"):
			_open_point_book()
		elif Input.is_action_just_pressed("ui_accept") or GameManager.is_changing():
			_close_point_prompt()
		return
	if playable and _first_wave_cleared and _earned_point and not GameManager.flags.get("b1_wave_point_hint", false):
		var player_hud := _player.get_node("Hud") as PlayerHUD
		if not player_hud._pending_level_notices.is_empty():
			return
		for banner in get_tree().get_nodes_in_group(&"wave_announcements"):
			if banner.is_visible_in_tree():
				return
		_point_prompt = true
		get_tree().paused = true


func _open_point_book() -> void:
	if not _point_prompt:
		return
	_close_point_prompt()
	_player.get_node("Hud/SkillTreeLayer/SkillTree").set_open.call_deferred(true)


func _close_point_prompt() -> void:
	if not _point_prompt:
		return
	_point_prompt = false
	get_tree().paused = false
	GameManager.flags["b1_wave_point_hint"] = true
	GameManager.save_game()


func _tick_book(playable: bool) -> void:
	if _book_open():
		_book_seen = true
		if _first_skill().is_empty() and not _guided_book_tutorial_started:
			_guided_book_tutorial_started = _player.get_node("Hud/SkillTreeLayer/SkillTree").begin_guided_upgrade_tutorial()
	var missing := maxi(0, GameManager.PROGRESSION.INITIAL_SKILL_POINTS - GameManager.total_skill_points())
	if missing > 0:
		GameManager.skill_points += missing
		GameManager.skill_progress_changed.emit()
		_save_state()
	if playable and _book_seen and not _book_open() and not _first_skill().is_empty():
		_go_to(Lesson.CAST)


func _process(delta: float) -> void:
	if _hud == null or not is_instance_valid(_player):
		return
	var playable := _playable()
	if _player.health <= 0.0 or GameManager.is_changing():
		_release_guard_swing()
	if step == Lesson.BOOK and _player.health > 0.0 and not _player.is_talking and not GameManager.is_changing():
		_tick_book(playable)
	if playable:
		_settled_seconds = _settled_seconds + delta if action_is_settled() else 0.0
		match step:
			Lesson.MOVE:
				if _player.is_on_floor() and _player.global_position.distance_to($WalkTarget.global_position) <= 1.1:
					_go_to(Lesson.MELEE)
			Lesson.MELEE:
				if _advance_pending and _settled_seconds >= ACTION_GRACE:
					_go_to(Lesson.BOOK)
			Lesson.CAST:
				_start_sample()
				if is_instance_valid(_sample) and not _first_skill().is_empty():
					_spell_launched = _spell_launched or _player.fsm.current_state == _player.fsm.states.skill
			Lesson.PARRY:
				_update_guard()
			Lesson.REWARD:
				if _claimed_potion():
					_go_to(Lesson.BAG)
			Lesson.RECOVER:
				if _player.health >= _player.max_health:
					_finish()
			Lesson.DONE:
				_show_dummy()
	if step == Lesson.DONE:
		_update_room_hints(delta, playable)
	_extras.update(delta, playable, is_practice_active(), step in [Lesson.CAST, Lesson.PARRY, Lesson.WAVE], "", null, "")
	_draw_guide(delta, playable)
	_update_hud()


func _draw_guide(delta: float, playable: bool) -> void:
	var target: Node3D
	match step:
		Lesson.MOVE: target = $WalkTarget
		Lesson.MELEE: target = _dummy
		Lesson.CAST, Lesson.PARRY, Lesson.WAVE: target = _sample
		Lesson.REWARD: target = _chest
		Lesson.RECOVER: target = get_parent().get_node("Checkpoint_start")
	_goal.visible = playable and is_instance_valid(target) and not _intro_active
	_trail.visible = _goal.visible and step in [Lesson.MOVE, Lesson.RECOVER]
	_target_label.visible = playable and step == Lesson.MELEE
	if _goal.visible:
		_goal.global_position = target.global_position + Vector3.UP * 0.05
	if _trail.visible:
		_route_elapsed -= delta
		if _route_elapsed <= 0.0:
			_route_elapsed = 0.24
			var origin := _player.global_position
			var path: PackedVector3Array = get_parent().get_node("Pathfinder").find_path(origin, target.global_position)
			if not path.is_empty() and path[-1].distance_to(target.global_position) <= 2.0:
				path.append(target.global_position)
			_trail.set_path(path, origin)
	_hud.mark_target(get_viewport().get_camera_3d(), _goal.global_position + Vector3.UP * 1.5, _goal.visible)


func _update_hud() -> void:
	var playable := _playable()
	var mobile := is_instance_valid(_mobile) and _mobile.is_visible_in_tree()
	var title := ""
	var hint := ""
	var action := ""
	var counter := ""
	match step:
		Lesson.MOVE:
			title = "Di chuyển"
			hint = "Kéo ở góc dưới bên trái để đi theo dấu vàng." if mobile else "Theo dấu vàng đến vòng đánh dấu."
			action = "move"
		Lesson.MELEE:
			title = "Đánh hình nộm"
			hint = "Tiến vào tầm đánh rồi đánh trúng hai lần."
			counter = "%d/%d" % [_hits, REQUIRED_HITS]
			action = "attack"
		Lesson.BOOK:
			title = "Học phép đầu tiên"
			hint = "Mở Sách, nâng một nguyên tố và đóng Sách."
			action = "skill_tree"
		Lesson.CAST:
			title = "Thử phép lên kiếm sĩ"
			hint = "Ngắm vào kiếm sĩ, giữ rồi thả phép ở ô đầu tiên."
			if not _intro_active and is_instance_valid(_sample):
				action = "active_skill_1"
		Lesson.PARRY:
			title = "Đỡ đòn kiếm sĩ"
			hint = "Chờ kiếm sĩ vung kiếm."
			if _guard_movement_locked or _guard_slowed:
				hint = "Nhấn đúng lúc để đỡ hoàn hảo. Giữ khiên để giảm sát thương. Giữ càng lâu càng hao mana."
				action = "defend"
		Lesson.WAVE:
			title = "Hạ kiếm sĩ"
			hint = "Kết hợp đòn thường, phép và khiên để thắng."
		Lesson.REWARD:
			title = "Nhận potion"
			hint = "Đến gần rương và mở để nhận một potion."
			action = "interact"
			if GameManager.flags.has(REWARD_KEY):
				hint = "Đã nhận potion." if _claimed_potion() else "Chờ potion bay vào túi."
				action = ""
		Lesson.BAG:
			title = "Xem potion trong túi"
			hint = "Mở Túi đồ để xem potion vừa nhận."
			action = "inventory"
		Lesson.RECOVER:
			title = "Hồi đầy máu"
			var stone := get_parent().get_node("Checkpoint_start") as Area3D
			if stone.overlaps_body(_player):
				hint = "Tương tác với bia để hồi đầy máu."
				action = "interact"
			else:
				hint = "Theo mũi tên đến bia hồi sinh."
				action = "move"
		Lesson.DONE:
			if _point_prompt:
				title = "Bạn có điểm nâng"
				hint = "Chạm vào Sách để tiếp tục." if mobile else "Bấm nút Sách hoặc Enter để tiếp tục."
				action = "skill_tree"
			elif _mana_hint > 0.0:
				title = "Cạn năng lượng"
				hint = "Bạn bị choáng 1 giây. Ngừng ra chiêu để hồi năng lượng."
	var story := _stage.get_node_or_null("BasementStory")
	var in_dialogue: bool = story != null and story.busy and story._active in ["mentor_hint", "basement_practice"]
	var menu_skip := is_practice_active() and (_book_open() or InventoryMenu.is_open)
	_hud.set_dialogue_mode(in_dialogue, menu_skip)
	_hud.visible = _point_prompt or menu_skip or in_dialogue or (playable and (is_practice_active() or _mana_hint > 0.0))
	var binding := _binding(action, mobile)
	_hud.present(is_practice_active(), title, hint, "", binding,
		not action.is_empty() and action != "move" and Input.is_action_pressed(action),
		mobile, _hud.visible, counter, false, _can_skip_tutorial())
	_hud.show_continue(_point_prompt)
	if is_instance_valid(_mobile):
		_mobile.set_tutorial_action(action if playable or _point_prompt else "")
	var control := _action_rect(action, mobile) if _hud.visible and not menu_skip and not in_dialogue else Rect2()
	var focus := Vector2(-1000, -1000)
	if action in ["active_skill_1", "defend"] and is_instance_valid(_sample):
		focus = get_viewport().get_camera_3d().unproject_position(_sample.global_position + Vector3.UP)
	var menu_spotlight := (step == Lesson.BOOK and action == "skill_tree") or action == "inventory"
	var readable := Rect2()
	if step == Lesson.BAG:
		readable = (_player.get_node("Hud") as PlayerHUD).item_receipts_screen_rect()
	_hud.highlight_action(control, focus,
		menu_spotlight or action == "defend" or (action == "active_skill_1" and not _spell_launched),
		not menu_spotlight, readable)


func _action_rect(action: String, mobile: bool) -> Rect2:
	if action not in ["active_skill_1", "defend", "skill_tree", "inventory"]:
		return Rect2()
	if mobile and _mobile._button_centers.has(action):
		var size := Vector2.ONE * float(_mobile._button_sizes[action])
		var center: Vector2 = _mobile._button_centers[action]
		return _mobile.get_global_transform_with_canvas() * Rect2(center - size / 2.0, size)
	var hud := _player.get_node("Hud") as PlayerHUD
	var control: Control
	if action == "inventory":
		control = hud.get_node_or_null("MenuShortcuts/BackpackShortcut")
	else:
		var index := ["active_skill_1", "active_skill_2", "ultimate", "dash", "defend", "skill_tree"].find(action)
		if index < hud._skill_slot_panels.size():
			control = hud._skill_slot_panels[index]
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size) if control != null else Rect2()


func _binding(action: String, mobile: bool) -> String:
	if action.is_empty(): return ""
	if action == "move": return "Cần trái" if mobile else "W A S D"
	if mobile:
		var caption := _mobile._button_labels.get(action) as Label
		if caption != null:
			return caption.text
	if action == "defend":
		var labels: PackedStringArray = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				labels.append(OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode))
			elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
				labels.append("Chuột phải")
		return " / ".join(labels)
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			return "Chuột trái" if event.button_index == MOUSE_BUTTON_LEFT else "Chuột phải"
	return ""


func _key(action: String) -> String:
	return _binding(action, is_instance_valid(_mobile) and _mobile.is_visible_in_tree())


func _exit_tree() -> void:
	_end_intro()
	_release_guard_swing()
	if _point_prompt:
		get_tree().paused = false
