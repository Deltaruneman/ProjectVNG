extends PlayerState
## Ranged arcane basic attack state for all 9 implement archetypes.
## Supports 3-beat combo casts, hold-to-charge explosive orbs, and hold-to-channel laser beams,
## with per-attack Stamina consumption, strafe mobility, Dash/Parry cancel, and exhaustion handoff.

const ARCANE := preload("res://scenes/player/arcane_attacks.gd")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")

const PHASE_CAST := 1
const PHASE_LINK := 2
const PHASE_CHARGE := 3
const PHASE_CHANNEL := 4

const COMBO_END_RECOVERY := 0.46
const COMBO_LINK_TIME := 0.38
const PARRY_BUFFER_SECONDS := 0.15
const LASER_STAMINA_PER_SEC := 14.0
const CHARGE_STAGE2_TIME := 0.45
const CHARGE_STAGE3_TIME := 1.00

var _phase := PHASE_CAST
var _pattern := "arcane_bolt"
var _element := ""
var _normal_element := ""
var _normal_speed_multiplier := 1.0
var _tier := 0
var _max_range := 8.0
var _move_scale := 0.72
var _base_stamina := 6.0
var _weapon: Node3D
var _sprite: Sprite3D
var _home_transform := Transform3D.IDENTITY
var _sprite_transform := Transform3D.IDENTITY
var _sprite_offset := Vector2.ZERO
var _weapon_processing := true
var _elapsed := 0.0
var _cast_duration := 0.24
var _strike_index := 0
var _next_strike := 0
var _buffered := false
var _attack_was_pressed := false
var _parry_buffer := 0.0
var _fired_this_beat := false
var _exhaust_after_beat := false

# Charge orb visuals (Fire Greatstaff — PixelFX fire/fire-charge + fire/magma-sigil)
var _charge_elapsed := 0.0
var _charge_orb_fx: AnimatedSprite3D
var _charge_ring_fx: AnimatedSprite3D

# Laser beam state (Ice Prism Staff)
var _channel_elapsed := 0.0
var _laser_beam: Node3D
var _laser_tick_cd := 0.0
var _laser_shatter_cd := 0.0


func _enter() -> void:
	var player := obj as Player
	if player == null or player.stamina_exhausted:
		change_state(fsm.states.idle)
		return
	var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
	if equipment.is_empty():
		change_state(fsm.states.idle)
		return

	_pattern = str(equipment.get("attack_pattern", "arcane_bolt"))
	_tier = GameManager.weapon_evolution_tier()
	_max_range = float(equipment.get("range", 8.0))
	_move_scale = float(equipment.get("move_scale", 0.7))
	_base_stamina = float(equipment.get("stamina_cost", 6.0))
	_normal_element = player.get_normal_attack_element()
	_normal_speed_multiplier = player.normal_attack_speed_multiplier(_normal_element)
	_element = _normal_element if _normal_element != "" else str(equipment.get("resonance", ""))

	_weapon = obj.get_node_or_null("Direction/Blade") as Node3D
	if is_instance_valid(_weapon):
		_home_transform = _weapon.transform
		_weapon_processing = _weapon.is_processing()
		_sprite = _weapon.get_node_or_null("Sprite3D") as Sprite3D
		if is_instance_valid(_sprite):
			_sprite_transform = _sprite.transform
			_sprite_offset = _sprite.offset

	_elapsed = 0.0
	_strike_index = 0
	_next_strike = 0
	_buffered = false
	_parry_buffer = 0.0
	_exhaust_after_beat = false
	_charge_elapsed = 0.0
	_channel_elapsed = 0.0
	_laser_tick_cd = 0.0
	_laser_shatter_cd = 0.0
	_attack_was_pressed = Input.is_action_pressed("attack")

	if _pattern == "charge_orb":
		_start_charge_phase()
	elif _pattern == "laser_beam":
		_start_channel_phase()
	else:
		_start_combo_beat()


func _update(delta: float) -> void:
	if control_dash():
		return
	_parry_buffer = maxf(0.0, _parry_buffer - delta)
	if Input.is_action_just_pressed("defend"):
		_parry_buffer = PARRY_BUFFER_SECONDS
	if _parry_buffer > 0.0 and (_phase != PHASE_CAST or _elapsed > _cast_duration * 0.55):
		_parry_buffer = 0.0
		if control_defend(true):
			return

	match _phase:
		PHASE_CAST:
			_capture_next_click()
			_update_cast(delta)
		PHASE_LINK:
			_capture_next_click()
			_update_link(delta)
		PHASE_CHARGE:
			_update_charge(delta)
		PHASE_CHANNEL:
			_update_channel(delta)


func _capture_next_click() -> void:
	var pressed := Input.is_action_pressed("attack")
	if pressed and not _attack_was_pressed:
		_buffered = true
	_attack_was_pressed = pressed


func _apply_strafe_movement(scale_override: float = -1.0) -> void:
	var input: Vector3 = obj.get_camera_movement_input()
	if input.length() <= 0.1 or obj.encounter_move_multiplier <= 0.0:
		obj.stop_horizontal()
		obj.change_animation("idle")
		return
	var scale := scale_override if scale_override >= 0.0 else _move_scale
	var drift: Vector3 = input * obj.movement_speed * scale * obj.encounter_move_multiplier
	obj.velocity.x = drift.x
	obj.velocity.z = drift.z
	obj.change_animation("run")


func _stamina_cost_for_beat(beat: int) -> float:
	match _pattern:
		"summon_swords":
			return 6.0 if beat == 0 else (8.0 if beat == 1 else 11.0)
		"chain_arc":
			return 7.0
		"meteor_rune":
			return 13.0 if beat == 2 else 8.0
		"frost_fan":
			return 11.0 if beat == 2 else 7.0
		"boomerang_chakram":
			return 10.0 if beat == 2 else 6.0
		"homing_wave":
			return 9.0 if beat == 2 else 5.0
		_:
			return 8.0 if beat == 2 else _base_stamina


# =============================================================================
# COMBO RHYTHMIC CASTING (7 archetypes)
# =============================================================================
func _start_combo_beat() -> void:
	var player := obj as Player
	var cost := _stamina_cost_for_beat(_next_strike)
	if not player.consume_basic_attack_stamina(cost):
		_finish_and_exit(true)
		return
	_exhaust_after_beat = player.stamina <= 0.0001

	var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
	var tempo := maxf(0.45, float(equipment.get("tempo", 0.9))) * _normal_speed_multiplier
	_strike_index = _next_strike
	_cast_duration = (0.42 if _strike_index == 2 else 0.33) / tempo
	_elapsed = 0.0
	_fired_this_beat = false
	_phase = PHASE_CAST

	var aim := player.get_melee_attack_direction()
	if aim.length_squared() > 0.01:
		obj.face_movement(aim)
	_fire_combo_projectile(aim)


func _fire_combo_projectile(aim: Vector3) -> void:
	_fired_this_beat = true
	var player := obj as Player
	var base_dmg := player.attack_damage * player.begin_fire_god_swing()
	var dir := Vector3(aim.x, 0.0, aim.z)
	dir = dir.normalized() if dir.length_squared() > 0.001 else player.forward().normalized()

	match _pattern:
		"summon_swords":
			BattleFX.play_skill_sound(obj, "active_lightning_1", float(_strike_index) * 0.06)
			ARCANE.fire_summon_swords(player, dir, base_dmg, _element, _strike_index, _tier, _max_range)
		"chain_arc":
			BattleFX.play_skill_sound(obj, "active_lightning_2", float(_strike_index) * 0.06)
			ARCANE.fire_chain_arc(player, dir, base_dmg, _element, _strike_index, _tier, _max_range)
		"meteor_rune":
			BattleFX.play_skill_sound(obj, "active_fire_1", float(_strike_index) * 0.06)
			var target_pt := player.get_basic_attack_target_point(_max_range)
			ARCANE.fire_meteor_rune(player, target_pt, base_dmg, _element, _strike_index, _tier)
		"frost_fan":
			BattleFX.play_skill_sound(obj, "active_ice_1", float(_strike_index) * 0.06)
			ARCANE.fire_frost_fan(player, dir, base_dmg, _element, _strike_index, _tier, _max_range)
		"boomerang_chakram":
			BattleFX.play_skill_sound(obj, "active_wind_1", float(_strike_index) * 0.06)
			ARCANE.fire_boomerang_chakram(player, dir, base_dmg, _element, _strike_index, _tier, _max_range)
		"homing_wave":
			BattleFX.play_skill_sound(obj, "active_wind_2", float(_strike_index) * 0.06)
			ARCANE.fire_homing_wave(player, dir, base_dmg, _element, _strike_index, _tier, _max_range)
		_:
			BattleFX.play_skill_sound(obj, "orb_white", float(_strike_index) * 0.05)
			ARCANE.fire_arcane_bolt(player, dir, base_dmg, _element, _strike_index, _max_range)


func _update_cast(delta: float) -> void:
	_elapsed += delta
	_apply_strafe_movement()
	var progress := clampf(_elapsed / maxf(0.05, _cast_duration), 0.0, 1.0)
	_animate_cast_recoil(progress)
	if progress >= 1.0:
		if _exhaust_after_beat:
			_finish_and_exit(true)
			return
		if _strike_index >= 2:
			_buffered = false
			var player := obj as Player
			if player != null:
				player.attack_input_cooldown = maxf(player.attack_input_cooldown, COMBO_END_RECOVERY / _normal_speed_multiplier)
			_finish_and_exit(false)
		else:
			_phase = PHASE_LINK
			_elapsed = 0.0
			_try_consume_next_beat()


func _update_link(delta: float) -> void:
	_apply_strafe_movement(1.0)
	if _try_consume_next_beat():
		return
	_elapsed += delta
	if _elapsed >= COMBO_LINK_TIME:
		_finish_and_exit(false)


func _try_consume_next_beat() -> bool:
	if not _buffered and not Input.is_action_pressed("attack"):
		return false
	_buffered = false
	_next_strike = (_strike_index + 1) % 3
	_start_combo_beat()
	return true


# =============================================================================
# HOLD-TO-CHARGE EXPLOSIVE ORB (Fire Greatstaff)
# =============================================================================
func _start_charge_phase() -> void:
	_phase = PHASE_CHARGE
	_charge_elapsed = 0.0
	_spawn_charge_visuals()


func _update_charge(delta: float) -> void:
	var player := obj as Player
	_charge_elapsed += delta
	var aim := player.get_melee_attack_direction()
	if aim.length_squared() > 0.01:
		obj.face_movement(aim)
	_apply_strafe_movement(_move_scale)

	var max_stage := 3 if _tier >= 1 else 2
	var stage := 3 if (_charge_elapsed >= CHARGE_STAGE3_TIME and max_stage >= 3) else (2 if _charge_elapsed >= CHARGE_STAGE2_TIME else 1)
	_update_charge_visuals(aim, stage)

	var still_held := Input.is_action_pressed("attack")
	# Release on button up, or auto-release after full overcharge (1.35s) or if player lacks stamina for next tier.
	if not still_held or _charge_elapsed >= 1.35:
		var cost := 6.0 if stage == 1 else (13.0 if stage == 2 else 20.0)
		var paid := player.consume_basic_attack_stamina(cost)
		_cleanup_charge_visuals()
		if paid:
			var base_dmg := player.attack_damage * player.begin_fire_god_swing()
			var dir := Vector3(aim.x, 0.0, aim.z).normalized() if aim.length_squared() > 0.01 else player.forward().normalized()
			BattleFX.play_skill_sound(obj, "active_fire_1")
			ARCANE.fire_charged_orb(player, dir, base_dmg, _element, stage, _tier, _max_range)
			player.attack_input_cooldown = maxf(player.attack_input_cooldown, (0.38 if stage == 1 else 0.50) / _normal_speed_multiplier)
		_finish_and_exit(player.stamina <= 0.0001)


func _spawn_charge_visuals() -> void:
	_cleanup_charge_visuals()
	var root := ARCANE.stage_root(obj as Player)
	if root == null:
		return
	_charge_orb_fx = ARCANE.CORE.make_pixelfx_sprite("fire/fire-charge", 2.4, 1.5, true, true)
	if _charge_orb_fx != null:
		root.add_child(_charge_orb_fx)
	_charge_ring_fx = ARCANE.CORE.make_ground_pixelfx_sprite("fire/magma-sigil", 2.6, 1.4, true)
	if _charge_ring_fx != null:
		root.add_child(_charge_ring_fx)


func _update_charge_visuals(aim: Vector3, stage: int) -> void:
	var dir := Vector3(aim.x, 0.0, aim.z).normalized() if aim.length_squared() > 0.01 else obj.forward().normalized()
	if is_instance_valid(_charge_orb_fx):
		_charge_orb_fx.global_position = obj.global_position + Vector3.UP * 0.95 + dir * 0.85
		var s := 0.72 + clampf(_charge_elapsed, 0.0, 1.0) * 0.85
		_charge_orb_fx.scale = Vector3.ONE * s
	if is_instance_valid(_charge_ring_fx):
		_charge_ring_fx.global_position = obj.global_position + Vector3.UP * 0.06
		var rs := 0.85 + stage * 0.20
		_charge_ring_fx.scale = Vector3(rs, rs * 1.40, rs)


func _cleanup_charge_visuals() -> void:
	if is_instance_valid(_charge_orb_fx):
		_charge_orb_fx.queue_free()
	_charge_orb_fx = null
	if is_instance_valid(_charge_ring_fx):
		_charge_ring_fx.queue_free()
	_charge_ring_fx = null


# =============================================================================
# HOLD-TO-CHANNEL LASER BEAM (Ice Prism Staff)
# =============================================================================
func _start_channel_phase() -> void:
	var player := obj as Player
	if not player.consume_basic_attack_stamina(_base_stamina):
		_finish_and_exit(true)
		return
	_phase = PHASE_CHANNEL
	_channel_elapsed = 0.0
	_laser_tick_cd = 0.0
	_laser_shatter_cd = 0.0
	_laser_beam = ARCANE.create_laser_beam(player, _element)
	BattleFX.play_skill_sound(obj, "active_ice_1")
	# Immediate tap pulse so quick clicks always deal crisp laser damage!
	var aim := player.get_melee_attack_direction()
	if aim.length_squared() > 0.01:
		obj.face_movement(aim)
	_tick_laser_beam(aim, 1)
	if player.stamina <= 0.0001:
		_cleanup_laser_beam()
		_finish_and_exit(true)


func _update_channel(delta: float) -> void:
	var player := obj as Player
	_channel_elapsed += delta
	_laser_tick_cd -= delta
	_laser_shatter_cd = maxf(0.0, _laser_shatter_cd - delta)

	var aim := player.get_melee_attack_direction()
	if aim.length_squared() > 0.01:
		obj.face_movement(aim)
	_apply_strafe_movement(_move_scale)

	var stage := 3 if _channel_elapsed >= 1.10 else (2 if _channel_elapsed >= 0.45 else 1)
	_update_laser_visual(aim, stage)

	# Keep beam visible briefly on a quick tap (0.14s), then drain stamina while held.
	var held := Input.is_action_pressed("attack")
	if _channel_elapsed > 0.14:
		if not held:
			_cleanup_laser_beam()
			player.attack_input_cooldown = maxf(player.attack_input_cooldown, 0.34 / _normal_speed_multiplier)
			_finish_and_exit(false)
			return
		var drained := player.consume_basic_attack_stamina(LASER_STAMINA_PER_SEC * delta)
		if not drained or player.stamina <= 0.0001:
			_cleanup_laser_beam()
			_finish_and_exit(true)
			return

	if _laser_tick_cd <= 0.0:
		_laser_tick_cd = 0.22 if stage >= 3 else 0.28
		if _tick_laser_beam(aim, stage):
			_laser_shatter_cd = 0.80


func _tick_laser_beam(aim: Vector3, stage: int) -> bool:
	var player := obj as Player
	var dir := Vector3(aim.x, 0.0, aim.z).normalized() if aim.length_squared() > 0.01 else player.forward().normalized()
	var origin := player.global_position + Vector3.UP * 0.92 + dir * 0.55
	var base_dmg := player.attack_damage * player.begin_fire_god_swing()
	return ARCANE.apply_laser_tick(player, origin, dir, _max_range, base_dmg, _element, stage, _tier, _laser_shatter_cd <= 0.0)


func _update_laser_visual(aim: Vector3, stage: int) -> void:
	if not is_instance_valid(_laser_beam):
		return
	var player := obj as Player
	var dir := Vector3(aim.x, 0.0, aim.z).normalized() if aim.length_squared() > 0.01 else player.forward().normalized()
	var origin := player.global_position + Vector3.UP * 0.92 + dir * 0.55
	var end_pt := origin + dir * _max_range
	var wall := player.attack_obstruction(origin, end_pt)
	if not wall.is_empty():
		end_pt = wall.position
	_laser_beam.call("update_beam", origin, end_pt, stage, _tier)


func _cleanup_laser_beam() -> void:
	if is_instance_valid(_laser_beam):
		_laser_beam.queue_free()
	_laser_beam = null


# =============================================================================
# POSE & LIFECYCLE
# =============================================================================
func _animate_cast_recoil(progress: float) -> void:
	if not is_instance_valid(_weapon):
		return
	var kick := sin(progress * PI) * 0.16
	if _weapon.has_method("set_temporary_position"):
		_weapon.call("set_temporary_position", Vector3(0.18, 0.95 + kick * 0.4, 0.35 + kick))


func _finish_and_exit(exhausted: bool) -> void:
	_cleanup_charge_visuals()
	_cleanup_laser_beam()
	var player := obj as Player
	if exhausted and player != null and player.stamina <= 0.0001:
		player._begin_stamina_exhaustion()
		return
	change_state(fsm.states.idle)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_parry_buffer = 0.0
		_buffered = false


func _exit() -> void:
	_parry_buffer = 0.0
	_cleanup_charge_visuals()
	_cleanup_laser_beam()
	if is_instance_valid(_weapon):
		if _weapon.has_method("clear_temporary_position"):
			_weapon.call("clear_temporary_position")
		if is_instance_valid(_sprite):
			_sprite.transform = _sprite_transform
			_sprite.offset = _sprite_offset
		_weapon.set_process(_weapon_processing)
	if is_instance_valid(obj):
		obj.stop_horizontal()


# Compatibility stubs retained so legacy HitArea signals never error if fired.
func accept_melee_contact(_area: Area3D) -> bool:
	return false


func on_melee_contact(_area: Area3D) -> void:
	pass
