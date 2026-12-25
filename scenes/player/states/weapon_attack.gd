extends PlayerState

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const RANGE_VFX := preload("res://scenes/player/melee_range_vfx.gd")
const BODY_ROWS_WITH_SWORD := 24 # Original Foxy body sheet: its attack rows already contain the sword.
const COMBO_END_RECOVERY := 0.5
const SWORD_END_RECOVERY := 0.35
const STRIKE_RECOVERY := 0.2
const COMBO_COUNTS := {"sword": 3, "axe": 3, "spear": 4, "dagger": 3}
const COMBO_BEATS := {"sword": 0.25, "axe": 0.32, "spear": 0.2, "dagger": 0.2}

const PHASE_COMBO := 1
const PHASE_RECOVER := 6
const PHASE_LINK := 7
const COMBO_LINK_TIME := 0.3
const PARRY_BUFFER_SECONDS := 0.15
const HIT_WINDOW_END := 0.66
const LIGHT_IMPACT_HOLD := 0.045
const HEAVY_IMPACT_HOLD := 0.065

var _swing_contacts: Dictionary = {}
var _contact_health: Dictionary = {}
var _impact_remaining := 0.0
var _impact_played := false

var _phase := PHASE_COMBO
var _kind := "sword"
var _element := ""
var _normal_element := ""
var _normal_speed_multiplier := 1.0
var _element_contacts: Dictionary = {}
var _weapon: Node3D
var _home_position := Vector3.ZERO
var _home_rotation := Vector3.ZERO
var _recovery_start_position := Vector3.ZERO
var _recovery_start_rotation := Vector3.ZERO
var _hand_position := Vector3(0.34, 1.05, 0.24)
var _elapsed := 0.0
var _strike_index := -1
var _hit_active := false
var _previous_shape_scale := Vector3.ONE
var _previous_shape_position := Vector3.ZERO
var _hit_shape: CollisionShape3D
var _range_vfx: Node3D
var _hit_area: HitArea3D
var _previous_hit_mask := 16
var _combo_beat := 0.25
var _combo_count := 1
var _combo_recovery := COMBO_END_RECOVERY
var _sprite: Sprite3D
var _home_transform := Transform3D.IDENTITY
var _sprite_transform := Transform3D.IDENTITY
var _sprite_offset := Vector2.ZERO
var _weapon_processing := true
var _buffered := false
var _parry_buffer := 0.0
var _attack_was_pressed := false
var _pose_origin := Vector3.ZERO
var _pose_tip_origin := Vector3.FORWARD
var _last_grip := Vector3.ZERO
var _last_tip := Vector3.FORWARD
var _return_from := Transform3D.IDENTITY
var _return_sprite := Transform3D.IDENTITY
var _return_offset := Vector2.ZERO
var _return_basis := Basis.IDENTITY
var _next_strike := 0
var _old_anim_speed := 1.0
var _body_offset := Vector2.ZERO
var _legacy_blade := false
var _legacy_blade_suppressed := false
var _source_tip_angle := 3.0 * PI / 4.0
var _recovery_lock_duration := STRIKE_RECOVERY


func _enter() -> void:
	_reset_swing_contacts()
	obj.stop_horizontal()
	var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
	# Blade cũ only uses the body's own sword motion when the body sheet still draws a sword (original 24-row Foxy sheet).
	# Newer sheets (27+ rows) have no sword, so the floating blade must stay visible and follow the combo.
	var body_sprite := obj.get_node("Sprite3D") as Sprite3D
	_legacy_blade = bool(equipment.get("legacy", false)) and body_sprite.vframes <= BODY_ROWS_WITH_SWORD
	if _legacy_blade:
		obj.suppress_blade(true)
		_legacy_blade_suppressed = true
	obj.change_animation("attack" if _legacy_blade else "idle")
	_kind = str(equipment.get("kind", "sword"))
	if _kind not in COMBO_COUNTS:
		_kind = "sword" # Blade cũ uses the sword motion while keeping its neutral identity.
	_element = str(equipment.get("resonance", ""))
	_weapon = obj.get_node_or_null("Direction/Blade") as Node3D
	if is_instance_valid(_weapon):
		_home_position = _weapon.position
		_home_rotation = _weapon.rotation
		_home_transform = _weapon.transform
		_weapon_processing = _weapon.is_processing()
		_sprite = _weapon.get_node("Sprite3D") as Sprite3D
		_sprite_transform = _sprite.transform
		_sprite_offset = _sprite.offset
		_weapon.set_process(false)
		_last_grip = _home_position
		_last_tip = Vector3(0.0, 0.3, 1.0)
		_sprite.transform = Transform3D.IDENTITY
		# Every atlas weapon points upper-left; move its lower-right handle onto the grip.
		var size := _sprite.texture.get_size()
		_source_tip_angle = PI / 2.0 if equipment.get("legacy", false) else 3.0 * PI / 4.0
		_sprite.offset = Vector2(0.0, size.y * 0.3) if equipment.get("legacy", false) else Vector2(-size.x * 0.25, size.y * 0.25)
		# Held left/right mirroring also mirrors the visible tip axis and handle.
		if _sprite.flip_h:
			_source_tip_angle = PI - _source_tip_angle
			_sprite.offset.x = -_sprite.offset.x
	_hit_area = obj.get_node("Direction/HitArea3D") as HitArea3D
	_previous_hit_mask = _hit_area.collision_mask
	_hit_area.collision_mask |= 32
	if not _hit_area.body_entered.is_connected(_on_projectile_body):
		_hit_area.body_entered.connect(_on_projectile_body)
	_hit_shape = _hit_area.get_node("CollisionShape3D") as CollisionShape3D
	if not is_instance_valid(_range_vfx):
		_range_vfx = RANGE_VFX.new()
		_range_vfx.name = "MeleeRangeFX"
		_hit_shape.add_child(_range_vfx)
	_range_vfx.configure(_hit_shape, BattleFX._load_pixelfx_frames("melee/sword-slash"), RANGE_VFX.color_for_element(_element))
	_previous_shape_scale = _hit_shape.scale
	_previous_shape_position = _hit_shape.position
	_pose_origin = _home_position
	_elapsed = 0.0
	_strike_index = -1
	_next_strike = 0
	_buffered = false
	_old_anim_speed = obj.anim_player.speed_scale
	_body_offset = (obj.get_node("Sprite3D") as Sprite3D).offset
	_hit_active = false
	_set_hit_active(false)
	_attack_was_pressed = Input.is_action_pressed("attack")
	_start_combo() # Press starts a normal strike immediately; holding only repeats it.


func _update(delta: float) -> void:
	# Dash is an immediate movement cancel: discard the current attack phase/buffer by exiting this state.
	if control_dash():
		return
	_parry_buffer = maxf(0.0, _parry_buffer - delta)
	if Input.is_action_just_pressed("parry"):
		_parry_buffer = PARRY_BUFFER_SECONDS
	if _parry_buffer > 0.0 and (_phase != PHASE_COMBO or _elapsed > _combo_beat * HIT_WINDOW_END):
		_parry_buffer = 0.0
		if control_parry(true):
			return
	if _phase in [PHASE_COMBO, PHASE_LINK]:
		_capture_next_click(delta)
	if _impact_remaining > 0.0:
		_impact_remaining = maxf(0.0, _impact_remaining - delta)
		obj.stop_horizontal()
		return
	match _phase:
		PHASE_COMBO:
			_update_combo(delta)
		PHASE_RECOVER:
			_update_recovery(delta)
		PHASE_LINK:
			_update_link(delta)


func _capture_next_click(_delta: float) -> void:
	var pressed := Input.is_action_pressed("attack")
	if pressed and not _attack_was_pressed:
		_buffered = true
	_attack_was_pressed = pressed


func _consume_next_click() -> bool:
	if not _buffered and not Input.is_action_pressed("attack"):
		return false
	_buffered = false
	_next_strike = (_strike_index + 1) % _combo_count
	_pose_origin = _last_grip
	_start_combo()
	return true


func _update_link(delta: float) -> void:
	obj.stop_horizontal()
	if _consume_next_click():
		return
	_elapsed += delta
	if control_moving():
		return
	if _elapsed >= COMBO_LINK_TIME:
		change_state(fsm.states.idle)

func _start_combo() -> void:
	if is_instance_valid(_range_vfx):
		_range_vfx.cancel()
	_prepare_swing(true)
	_hit_area.is_critical = randf() < obj.melee_crit_chance()
	_hit_area.damage = obj.attack_damage * (2.0 if _hit_area.is_critical else 1.0) * obj.begin_fire_god_swing()
	_hit_area.damage_modifier = obj.potion_normal_attack_damage
	_phase = PHASE_COMBO
	_elapsed = 0.0
	_strike_index = _next_strike
	BattleFX.play_skill_sound(obj, "weapon_attack_" + _kind, float(_strike_index) * 0.065)
	_pose_origin = _last_grip
	_pose_tip_origin = _last_tip
	_play_attack_pose(0.0)
	var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
	_normal_element = obj.get_normal_attack_element()
	_normal_speed_multiplier = obj.normal_attack_speed_multiplier(_normal_element)
	_element = _normal_element if _normal_element != "" else str(equipment.get("resonance", ""))
	_hit_area.element = _element
	_range_vfx.configure(_hit_shape, BattleFX._load_pixelfx_frames("melee/sword-slash"), RANGE_VFX.color_for_element(_element))
	var tempo := maxf(0.35, float(equipment.get("tempo", 1.0))) * _normal_speed_multiplier
	var reach := float(equipment.get("reach", 1.0)) * Player.NORMAL_MELEE_RANGE_SCALE
	_hit_shape.scale = _previous_shape_scale * Vector3(float(equipment.get("width", 1.0)) * Player.NORMAL_MELEE_RANGE_SCALE, 1.0, reach)
	_hit_shape.position.z = _previous_shape_position.z * reach
	_set_hit_active(false)
	_combo_beat = float(COMBO_BEATS[_kind]) / tempo
	_combo_count = int(COMBO_COUNTS[_kind])
	_combo_recovery = SWORD_END_RECOVERY if equipment.get("kind", "") == "sword" else COMBO_END_RECOVERY


func _update_combo(delta: float) -> void:
	_elapsed += delta
	var progress := clampf(_elapsed / _combo_beat, 0.0, 1.0)
	var hit_window := progress >= 0.34 and progress <= HIT_WINDOW_END
	_apply_combo_pose(progress, _strike_index)
	_set_hit_active(hit_window)
	if is_instance_valid(_range_vfx):
		_range_vfx.advance_swing(progress, hit_window, _strike_index % 2 == 1)
	_play_attack_pose(progress)
	_apply_combo_movement()
	if _kind == "spear" and hit_window:
		var forward := obj.forward().normalized()
		obj.velocity.x = forward.x * 2.6
		obj.velocity.z = forward.z * 2.6
	if progress >= 1.0:
		_set_hit_active(false)
		obj.stop_horizontal()
		if _strike_index >= _combo_count - 1:
			# The final hit closes this combo. Discard surplus buffered clicks so
			# button mashing cannot skip the end-of-combo recovery.
			_buffered = false

			_finish_attacking(true)
		else:
			_phase = PHASE_LINK
			_elapsed = 0.0
			_consume_next_click()

func _apply_combo_pose(progress: float, strike: int) -> void:
	if _legacy_blade:
		return # The original Blade uses Player's attack animation; it never flies out from the back.
	# Coordinates are in Direction space: +Z forward, +X right, +Y up.
	# Grip stays near the hands; tip follows an arc around it, never the floating rest tilt.
	var start := Vector3(0.35, 1.0, 0.22)
	var end := Vector3(-0.28, 0.96, 0.55)
	var from_tip := Vector3(1.0, 0.2, -0.25)
	var to_tip := Vector3(-0.85, -0.15, 0.5)
	var sweep := true
	match _kind:
		"sword":
			if strike == 1:
				start = Vector3(-0.3, 1.12, 0.3)
				end = Vector3(0.34, 0.95, 0.5)
				from_tip = Vector3(-0.9, 0.5, -0.1)
				to_tip = Vector3(0.8, -0.35, 0.65)
			elif strike == 2:
				start = Vector3(0.2, 1.5, 0.05)
				end = Vector3(0.12, 0.75, 0.7)
				from_tip = Vector3(0.0, 1.0, -0.3)
				to_tip = Vector3(0.0, -0.65, 1.0)
		"axe":
			start = Vector3(0.35, 1.25, 0.05)
			end = Vector3(-0.2, 0.8, 0.65)
			from_tip = Vector3(1.0, 0.75, -0.3)
			to_tip = Vector3(-0.8, -0.45, 0.8)
			if strike == 1:
				start.x = -0.35
				end.x = 0.25
				from_tip.x = -1.0
				to_tip.x = 0.8
			elif strike == 2:
				start = Vector3(0.15, 1.6, 0.0)
				end = Vector3(0.15, 0.62, 0.8)
				from_tip = Vector3(0.0, 1.0, -0.4)
				to_tip = Vector3(0.0, -0.85, 0.65)
		"spear":
			start = Vector3(0.22, 0.95, -0.2)
			end = Vector3(0.12, 1.0, 1.0 if strike == 3 else 0.75)
			from_tip = Vector3(0.0, 0.05, 1.0)
			to_tip = from_tip
			sweep = false
			if strike == 1:
				start.y = 0.75
				end.y = 1.05
				to_tip.y = 0.18
			elif strike == 2:
				start = Vector3(-0.35, 1.0, 0.1)
				end = Vector3(0.3, 0.92, 0.55)
				from_tip = Vector3(-1.0, 0.0, 0.2)
				to_tip = Vector3(1.0, 0.0, 0.3)
				sweep = true
		"dagger":
			start = Vector3(0.25, 1.05, 0.15)
			end = Vector3(0.1, 0.98, 0.9)
			from_tip = Vector3(0.0, 0.0, 1.0)
			to_tip = from_tip
			sweep = false
	var grip: Vector3
	var tip: Vector3
	if progress < 0.3:
		var t := smoothstep(0.0, 0.3, progress)
		grip = _pose_origin.lerp(start, t)
		tip = _pose_tip_origin.normalized().slerp(from_tip.normalized(), t)
	elif progress < 0.68:
		var t := _ease_out((progress - 0.3) / 0.38)
		grip = start.lerp(end, t)
		tip = from_tip.normalized().slerp(to_tip.normalized(), t)
		if sweep:
			# Arc bulges forward through contact rather than cutting through the torso.
			grip.z += sin(t * PI) * 0.2
	else:
		var t := smoothstep(0.68, 1.0, progress)
		grip = end.lerp(end + Vector3(0.0, 0.08, -0.15), t)
		tip = to_tip.normalized()
	_set_weapon_pose(grip, tip)

func _apply_combo_movement() -> void:
	# Light attacks stay steerable without turning the committed swing toward each input flick.
	var input: Vector3 = obj.get_camera_movement_input()
	if input.length() <= 0.1:
		obj.stop_horizontal()
		return
	var drift: Vector3 = input * obj.movement_speed * 0.45 * obj.encounter_move_multiplier
	obj.velocity.x = drift.x
	obj.velocity.z = drift.z

func _update_recovery(delta: float) -> void:
	_elapsed += delta
	var t := smoothstep(0.0, 0.2, _elapsed)
	if is_instance_valid(_weapon):
		_weapon.transform = Transform3D(_return_basis.slerp(_home_transform.basis.orthonormalized(), t).scaled(_return_from.basis.get_scale().lerp(_home_transform.basis.get_scale(), t)), _return_from.origin.lerp(_home_transform.origin, t))
		_sprite.transform = _return_sprite.interpolate_with(_sprite_transform, t)
		_sprite.offset = _return_offset.lerp(_sprite_offset, t)
	obj.stop_horizontal()
	if _elapsed >= _recovery_lock_duration:
		change_state(fsm.states.idle)

func _finish_attacking(combo_finished: bool = false) -> void:
	if is_instance_valid(_range_vfx):
		_range_vfx.cancel()
	_set_hit_active(false)
	if combo_finished:
		# Only attack input is locked after the full combo; other states handle movement and dash.
		var player := obj as Player
		if player != null:
			player.attack_input_cooldown = maxf(player.attack_input_cooldown, _combo_recovery / _normal_speed_multiplier)
		obj.anim_player.speed_scale = _old_anim_speed
		(obj.get_node("Sprite3D") as Sprite3D).offset = _body_offset
		if _legacy_blade_suppressed:
			obj.suppress_blade(false)
			_legacy_blade_suppressed = false
		obj.change_animation("idle")
		obj.call("_check_changed_animation")
		change_state(fsm.states.idle)
		return
	# Recovery still locks actions, but the body must no longer hold the last attack frame.
	obj.anim_player.speed_scale = _old_anim_speed
	(obj.get_node("Sprite3D") as Sprite3D).offset = _body_offset
	if _legacy_blade_suppressed:
		obj.suppress_blade(false)
		_legacy_blade_suppressed = false
	obj.change_animation("idle")
	obj.call("_check_changed_animation")
	_phase = PHASE_RECOVER
	_elapsed = 0.0
	_recovery_lock_duration = STRIKE_RECOVERY
	if is_instance_valid(_weapon):
		_recovery_start_position = _weapon.position
		_recovery_start_rotation = _weapon.rotation
		_return_from = _weapon.transform
		_return_basis = _weapon.basis.orthonormalized()
		_return_sprite = _sprite.transform
		_return_offset = _sprite.offset
	obj.stop_horizontal()


func _reset_swing_contacts() -> void:
	_element_contacts.clear()
	_swing_contacts.clear()
	_contact_health.clear()
	_impact_remaining = 0.0
	_impact_played = false


func _prepare_swing(aim_normal_attack: bool = false) -> void:
	_reset_swing_contacts()
	# Commit direction at a new strike, never rotate through an active swing.
	var aim: Vector3 = obj.get_melee_attack_direction() if aim_normal_attack else obj.get_camera_movement_input()
	if aim.length() > 0.1:
		obj.face_movement(aim)


func accept_melee_contact(area: Area3D) -> bool:
	# Shape disabling is deferred; reject queued contacts immediately on cancellation.
	if not _hit_active or fsm.current_state != self or fsm._next_state != self:
		return false
	if not is_instance_valid(area) or area.is_queued_for_deletion() or not area is HurtArea3D:
		return false
	var enemy := obj.call("_get_enemy_from_hurt_area", area) as EnemyCharacter
	var target: Node = enemy if enemy != null else area
	if target.is_queued_for_deletion() or (enemy != null and enemy.health <= 0):
		return false
	var target_position: Vector3 = enemy.global_position + Vector3.UP * 0.75 if enemy != null else area.global_position
	# Destructible secret walls remain valid direct targets; only enemies need occlusion.
	if enemy != null and not obj.attack_path_clear(obj.global_position + Vector3.UP * 0.75, target_position):
		return false
	var id := target.get_instance_id()
	if _swing_contacts.has(id):
		return false
	# Reserve before damage callbacks to make nested/re-entrant delivery safe.
	_swing_contacts[id] = true
	if enemy != null:
		_contact_health[area.get_instance_id()] = enemy.health
	return true


func on_melee_contact(area: Area3D) -> void:
	if not _hit_active or _phase != PHASE_COMBO:
		return
	var enemy := obj.call("_get_enemy_from_hurt_area", area) as EnemyCharacter
	if enemy == null or enemy.health >= float(_contact_health.get(area.get_instance_id(), enemy.health)):
		return
	var id := enemy.get_instance_id()
	if not _element_contacts.has(id):
		_element_contacts[id] = true
		obj.apply_normal_attack_element(enemy, _normal_element)
	if _impact_played:
		return
	_impact_played = true
	if _hit_area.is_critical:
		obj.on_melee_critical(enemy.global_position + Vector3.UP * 0.85)
	var strong := _combo_count > 1 and _strike_index == _combo_count - 1
	var big_hit := strong or _hit_area.is_critical
	_impact_remaining = 0.075 if _hit_area.is_critical else (HEAVY_IMPACT_HOLD if strong else LIGHT_IMPACT_HOLD)
	BattleFX.melee_contact(obj, enemy.global_position + Vector3.UP * 0.8, _element, obj.forward(), big_hit)
	if not strong:
		BattleFX.camera_impulse(obj, 0.045, 0.11)
		BattleFX.camera_kick(obj, obj.forward(), 0.055, 0.12)


func _on_projectile_body(body: Node3D) -> void:
	if not _hit_active or _phase != PHASE_COMBO or fsm.current_state != self or fsm._next_state != self:
		return
	if not is_instance_valid(body) or body.is_queued_for_deletion() or not body.has_method("destroy_by_melee"):
		return
	var origin := obj.global_position + Vector3.UP * 0.75
	var at := Vector3(body.global_position.x, origin.y, body.global_position.z)
	var obstruction: Dictionary = obj.attack_obstruction(origin, at)
	# Solid destructibles can be both the overlap target and the first surface hit by the ray.
	if not obstruction.is_empty() and obstruction.get("collider") != body:
		return
	if body.destroy_by_melee():
		BattleFX.melee_contact(obj, at, _element, obj.forward(), false)


func _set_hit_active(active: bool) -> void:
	if not is_instance_valid(_hit_shape) or _hit_active == active:
		return
	_hit_active = active
	_hit_shape.set_deferred("disabled", not active)


func _set_weapon_pose(local_position: Vector3, tip_direction: Vector3) -> void:
	_last_grip = local_position
	_last_tip = tip_direction.normalized()
	if not is_instance_valid(_weapon):
		return
	_weapon.position = local_position
	var camera := obj.get_viewport().get_camera_3d()
	var view_basis := camera.global_basis if camera != null else Basis.IDENTITY
	var world_tip: Vector3 = obj.get_node("Direction").global_basis * _last_tip
	var projected := Vector2(world_tip.dot(view_basis.x), world_tip.dot(view_basis.y))
	if projected.length_squared() < 0.001:
		projected = Vector2(1.0, 0.0)
	# Atlas tip is NW (135deg), handle SE. Align this axis with projected world tip.
	_weapon.global_basis = view_basis * Basis(Vector3.BACK, projected.angle() - _source_tip_angle)
	_sprite.position = Vector3.ZERO
	obj.call("place_weapon_below_body", _sprite)

func _play_attack_pose(progress: float) -> void:
	var body_sprite := obj.get_node("Sprite3D") as Sprite3D
	if _legacy_blade or body_sprite.vframes == 38:
		# Quan's elemental sheets contain weapon-free strike poses in rows11–14.
		obj.change_animation("attack")
	else:
		# Other weapons use a compact run-step with a short forward body pulse;
		# the weapon's own hand path carries the strike, without the two-arm pose.
		obj.change_animation("run")
	obj.call("_check_changed_animation")
	obj.anim_player.speed_scale = 0.0
	obj.anim_player.seek(clampf(progress, 0.0, 0.99) * obj.anim_player.current_animation_length, true)
	if not _legacy_blade:
		var camera := obj.get_viewport().get_camera_3d()
		var forward := obj.forward().normalized()
		var advance := Vector2.ZERO
		if camera != null:
			advance = Vector2(forward.dot(camera.global_basis.x), -forward.dot(camera.global_basis.y)).normalized()
		var pulse := sin(clampf(progress, 0.0, 1.0) * PI)
		var hit_recoil := -sin(clampf((progress - 0.46) / 0.22, 0.0, 1.0) * PI) * 1.5
		body_sprite.offset = _body_offset + advance * pulse * 2.0 + Vector2(0.0, pulse * 0.6 + hit_recoil)
	else:
		body_sprite.offset = _body_offset + Vector2(0.0, sin(clampf(progress, 0.0, 1.0) * PI) * (1.5 if _kind == "axe" else 0.8))


func _ease_out(value: float) -> float:
	var t := clampf(value, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_parry_buffer = 0.0
		_buffered = false


func _exit() -> void:
	_parry_buffer = 0.0
	if is_instance_valid(_hit_area):
		_hit_area.collision_mask = _previous_hit_mask
		if _hit_area.body_entered.is_connected(_on_projectile_body):
			_hit_area.body_entered.disconnect(_on_projectile_body)
	if is_instance_valid(_range_vfx):
		_range_vfx.cancel()
	_reset_swing_contacts()
	if is_instance_valid(_hit_area):
		_hit_area.damage_modifier = Callable()
		_hit_area.is_critical = false
		_hit_area.element = ""
	if is_instance_valid(_hit_shape):
		_hit_shape.set_deferred("disabled", true)
		_hit_shape.scale = _previous_shape_scale
		_hit_shape.position = _previous_shape_position
	_hit_active = false
	if is_instance_valid(_weapon):
		_weapon.transform = _home_transform
		_sprite.transform = _sprite_transform
		_sprite.offset = _sprite_offset
		_weapon.set_process(_weapon_processing)
	if _legacy_blade_suppressed and is_instance_valid(obj):
		obj.suppress_blade(false)
		_legacy_blade_suppressed = false
	if is_instance_valid(obj):
		obj.anim_player.speed_scale = _old_anim_speed
		(obj.get_node("Sprite3D") as Sprite3D).offset = _body_offset
		obj.stop_horizontal()
