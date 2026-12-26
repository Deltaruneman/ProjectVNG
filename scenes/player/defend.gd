class_name DefendState
extends PlayerState
## Arcane Rune Defend state (replaces Parry).
## - Opening window (PERFECT_WINDOW): timed activation reflects projectiles, knocks enemies back
##   radially with a golden ancient-rune shockwave, negates 100% damage, and refunds all mana spent.
## - Sustained hold (GUARD): envelops the Player in a rotating circular ancient-rune shield,
##   reducing incoming damage by 75%, preventing hit-stagger, and draining Mana continuously.
## - Mana depletion while guarding triggers Guard Break (shield shatter + stamina exhaustion).

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const BOSS_CATALOG := preload("res://scripts/boss_catalog.gd")
const CALLOUT := preload("res://ui/combat_damage_number.gd")

enum Phase { PERFECT_WINDOW, GUARD, PERFECT_COUNTER, RELEASE }

const RAISE_TIME := 0.08
const RELEASE_TIME := 0.10
const PERFECT_COUNTER_TIME := 0.32
const GUARD_MOVE_SCALE := 0.35
const WINDOW_MOVE_SCALE := 0.25
const PERFECT_REPULSE_RADIUS := 3.8
const REPULSE_MOB_SPEED := 13.5
const REPULSE_BOSS_SPEED := 7.2
const REPULSE_DURATION := 0.22

var _phase: Phase = Phase.PERFECT_WINDOW
var _set_invincible := false
var _body_scale := Vector3.ONE
var _hitstop := 0.0
var _mana_spent_in_window := 0.0
var _perfect_triggered := false
var _guard_broken := false
var _recoil_velocity := Vector3.ZERO
var _window_elapsed := 0.0


func _enter() -> void:
	_phase = Phase.PERFECT_WINDOW
	_set_invincible = false
	_hitstop = 0.0
	_mana_spent_in_window = 0.0
	_perfect_triggered = false
	_guard_broken = false
	_recoil_velocity = Vector3.ZERO
	_window_elapsed = 0.0
	obj.defending = true
	obj.parrying = true
	obj.stop_horizontal()
	obj.change_animation("idle")
	_body_scale = obj.sprite.scale
	if is_instance_valid(obj.blade):
		obj.blade.set_guarding(true)
	if is_instance_valid(obj.defend_shield_vfx):
		obj.defend_shield_vfx.activate()
	if _is_defend_held():
		BattleFX.play_skill_sound(obj, "defend_raise")
	timer = obj.parry_window
	_update_pose()


func _exit() -> void:
	if is_instance_valid(obj.blade):
		obj.blade.set_guarding(false)
	if is_instance_valid(obj.defend_shield_vfx):
		obj.defend_shield_vfx.deactivate()
	obj.sprite.scale = _body_scale
	obj.defending = false
	obj.parrying = false
	if _set_invincible:
		obj.invincible = false
	if _guard_broken:
		obj.parry_cooldown_timer = Player.DEFEND_BREAK_COOLDOWN
	elif _perfect_triggered:
		obj.parry_cooldown_timer = Player.DEFEND_PERFECT_COOLDOWN
	else:
		obj.parry_cooldown_timer = Player.DEFEND_COOLDOWN


func _is_defend_held() -> bool:
	return Input.is_action_pressed("defend")


func _update(delta: float) -> void:
	if _hitstop > 0.0:
		_hitstop = maxf(0.0, _hitstop - delta)
		obj.stop_horizontal()
		return

	if _recoil_velocity.length_squared() > 0.001:
		_recoil_velocity = _recoil_velocity.move_toward(Vector3.ZERO, 24.0 * delta)

	match _phase:
		Phase.PERFECT_WINDOW:
			_window_elapsed += delta
			var spent: float = obj.drain_stamina(Player.DEFEND_MANA_DRAIN_PER_SEC * delta)
			_mana_spent_in_window += spent
			var moved := move_by_input(WINDOW_MOVE_SCALE)
			obj.change_animation("run" if moved else "idle")
			if update_timer(delta):
				obj.parrying = false
				if obj.stamina <= 0.0001:
					_trigger_guard_break()
					return
				if _is_defend_held():
					_phase = Phase.GUARD
				else:
					_phase = Phase.RELEASE
					timer = RELEASE_TIME

		Phase.GUARD:
			if control_dash():
				return
			if not _is_defend_held():
				_phase = Phase.RELEASE
				timer = RELEASE_TIME
				_update_pose()
				return
			obj.drain_stamina(Player.DEFEND_MANA_DRAIN_PER_SEC * delta)
			if obj.stamina <= 0.0001:
				_trigger_guard_break()
				return
			var moved := move_by_input(GUARD_MOVE_SCALE)
			obj.velocity.x += _recoil_velocity.x
			obj.velocity.z += _recoil_velocity.z
			obj.change_animation("run" if moved else "idle")

		Phase.PERFECT_COUNTER:
			obj.stop_horizontal()
			if control_dash():
				return
			if obj.stamina > 0.0001 and control_attack():
				return
			if update_timer(delta):
				if _set_invincible:
					obj.invincible = false
					_set_invincible = false
				if _is_defend_held() and obj.stamina >= Player.DEFEND_MIN_MANA:
					_phase = Phase.GUARD
				else:
					finish_defense()
					return

		Phase.RELEASE:
			obj.stop_horizontal()
			if control_dash():
				return
			if obj.stamina > 0.0001 and control_attack():
				return
			if update_timer(delta):
				finish_defense()
				return

	_update_pose()


func _trigger_guard_break() -> void:
	_guard_broken = true
	obj.defending = false
	obj.parrying = false
	if is_instance_valid(obj.defend_shield_vfx):
		obj.defend_shield_vfx.deactivate()
	BattleFX.defend_shield_break(obj)
	BattleFX.camera_impulse(obj, 0.14, 0.22)
	CALLOUT.show_callout(obj, "VỠ KHIÊN!", Color("ff9457"), Color("3d1216"), true)
	obj._begin_stamina_exhaustion()


func _update_pose() -> void:
	var raised := 1.0
	var deflection := 0.0
	var phase_key := "guard"
	match _phase:
		Phase.PERFECT_WINDOW:
			phase_key = "perfect_window"
			raised = smoothstep(0.0, RAISE_TIME, maxf(0.0, _window_elapsed))
		Phase.GUARD:
			phase_key = "guard"
			raised = 1.0
		Phase.PERFECT_COUNTER:
			phase_key = "perfect_counter"
			var elapsed := PERFECT_COUNTER_TIME - timer
			deflection = sin(clampf(elapsed / 0.22, 0.0, 1.0) * PI)
			raised = smoothstep(0.0, 0.12, maxf(0.0, timer))
		Phase.RELEASE:
			phase_key = "release"
			raised = smoothstep(0.0, RELEASE_TIME, maxf(0.0, timer))

	obj.sprite.scale = _body_scale * Vector3(1.0 + 0.025 * raised, 1.0 - 0.045 * raised, 1.0)
	if is_instance_valid(obj.blade):
		obj.blade.set_guard_pose(raised, deflection)
	if is_instance_valid(obj.defend_shield_vfx):
		var mana_ratio := clampf(obj.stamina / Player.MAX_STAMINA, 0.0, 1.0)
		obj.defend_shield_vfx.set_state(phase_key, mana_ratio, raised)


## Handles an incoming hit while in Defend state. Returns true if the hit was mitigated or countered.
func handle_incoming_hit(damage: float) -> bool:
	match _phase:
		Phase.PERFECT_WINDOW:
			return try_parry()
		Phase.PERFECT_COUNTER:
			return true
		Phase.GUARD:
			_absorb_guard_hit(damage)
			return true
		_:
			return false


func _absorb_guard_hit(damage: float) -> void:
	var attacker: Node3D = obj.get_node("Direction/HurtArea3D").attacker
	var reduced := maxf(0.0, damage * (1.0 - Player.DEFEND_DAMAGE_REDUCTION))
	var hp_damage: float = obj.absorb_potion_damage(obj.absorb_passive_ward(reduced))
	if is_instance_valid(obj.defend_shield_vfx):
		obj.defend_shield_vfx.pulse_block_hit()
	BattleFX.defend_block_impact(obj, attacker)
	BattleFX.camera_impulse(obj, 0.06, 0.12)
	if obj.hurt_push_direction.length_squared() > 0.001:
		_recoil_velocity = obj.hurt_push_direction.normalized() * 4.2
	CALLOUT.show_callout(obj, "CHẮN -75%", Color("7eeeff"), Color("0f283b"), false)
	if hp_damage > 0.0:
		obj.take_damage(hp_damage)
		if obj.health <= 0.0:
			change_state(fsm.states.dead)


## Perfect Defend trigger (retains method name `try_parry` for compatibility with existing callers/tests).
func try_parry() -> bool:
	if _phase != Phase.PERFECT_WINDOW:
		return false
	_phase = Phase.PERFECT_COUNTER
	_perfect_triggered = true
	obj.parrying = false
	obj.invincible = true
	_set_invincible = true
	timer = PERFECT_COUNTER_TIME

	# Timed Defend costs ZERO mana: refund every drop drained during the opening window.
	if _mana_spent_in_window > 0.0:
		obj.restore_stamina(_mana_spent_in_window)
		_mana_spent_in_window = 0.0
	obj._stamina_regen_delay = 0.0

	_update_pose()
	var attacker: Node3D = obj.get_node("Direction/HurtArea3D").attacker
	BattleFX.parry_success(obj, attacker)
	BattleFX.defend_perfect_wave(obj)
	CALLOUT.show_callout(obj, "PHẢN THỦ!", Color("ffe57f"), Color("3d2208"), true)

	var kick_dir := (attacker.global_position - obj.global_position) if is_instance_valid(attacker) else obj.forward()
	kick_dir.y = 0.0
	if kick_dir.length_squared() < 0.001:
		kick_dir = obj.forward()
	BattleFX.camera_impulse(obj, 0.16, 0.22)
	BattleFX.camera_kick(obj, kick_dir.normalized(), 0.14, 0.14)
	BattleFX.hit_flash_and_squash(obj, Vector3.ZERO, true, false, false)
	preload("res://scenes/player/combat_screen.gd").play(obj, 0.5)
	_hitstop = 0.065

	var rewards := obj.get_parent().get_node_or_null("ArcanaRewards")
	if rewards != null:
		rewards.on_parry(obj)

	var repulsed_targets: Array[EnemyCharacter] = []
	if is_instance_valid(attacker) and attacker.has_method("parry_from_player"):
		attacker.parry_from_player(obj)
	elif is_instance_valid(attacker) and attacker is EnemyCharacter:
		var enemy_attacker := attacker as EnemyCharacter
		var hit_direction: Vector3 = enemy_attacker.global_position - obj.global_position
		hit_direction.y = 0.0
		if hit_direction.length_squared() < 0.001:
			hit_direction = obj.forward()
		enemy_attacker.on_parried(hit_direction.normalized())
		repulsed_targets.append(enemy_attacker)

	# Radial arcane repulse shockwave knocks back the attacker and nearby enemies cleanly.
	var tree := obj.get_tree()
	if tree != null:
		for candidate: Node in tree.get_nodes_in_group("enemies"):
			if not is_instance_valid(candidate) or not (candidate is EnemyCharacter):
				continue
			var enemy := candidate as EnemyCharacter
			if enemy.health <= 0.0 or enemy.is_queued_for_deletion():
				continue
			var offset := enemy.global_position - obj.global_position
			if absf(offset.y) > 2.5:
				continue
			if Vector2(offset.x, offset.z).length() <= PERFECT_REPULSE_RADIUS:
				if not repulsed_targets.has(enemy):
					repulsed_targets.append(enemy)

	_apply_radial_knockback(repulsed_targets)
	return true


func _apply_radial_knockback(targets: Array[EnemyCharacter]) -> void:
	var valid_entries: Array[Dictionary] = []
	for enemy: EnemyCharacter in targets:
		if not is_instance_valid(enemy) or enemy.health <= 0.0 or not enemy.movement_enabled:
			continue
		if enemy.name == "TrainingDummy":
			continue
		# Preserve stationary turret/barrel actors whose FSM has no hurt/movement states.
		if enemy.fsm != null and not enemy.fsm.states.has("hurt"):
			continue
		var away := enemy.global_position - obj.global_position
		away.y = 0.0
		if away.length_squared() < 0.0001:
			away = obj.forward()
		away = away.normalized()
		var is_boss := BOSS_CATALOG.is_boss(enemy) or enemy.is_in_group("mini_bosses")
		var speed := REPULSE_BOSS_SPEED if is_boss else REPULSE_MOB_SPEED
		if enemy.fsm != null and enemy.fsm.states.has("hurt"):
			enemy.velocity.x = away.x * speed
			enemy.velocity.z = away.z * speed
		valid_entries.append({"enemy": enemy, "dir": away, "speed": speed})

	if valid_entries.is_empty():
		return
	var stage := obj.get_tree().current_scene
	if stage == null:
		return
	var impulse := _DefendRepulseImpulse.new()
	impulse.name = "DefendRepulseImpulse"
	impulse.configure(valid_entries, REPULSE_DURATION)
	stage.add_child(impulse)


class _DefendRepulseImpulse extends Node:
	var _entries: Array[Dictionary] = []
	var _elapsed := 0.0
	var _duration := 0.22

	func configure(entries: Array[Dictionary], duration: float) -> void:
		_entries = entries
		_duration = maxf(0.05, duration)

	func _physics_process(delta: float) -> void:
		_elapsed += delta
		var progress := clampf(_elapsed / _duration, 0.0, 1.0)
		var ease_k := (1.0 - progress) * (1.0 - progress)
		var any_alive := false
		for entry: Dictionary in _entries:
			var raw: Variant = entry["enemy"]
			if not is_instance_valid(raw) or not (raw is EnemyCharacter):
				continue
			var enemy := raw as EnemyCharacter
			if enemy.is_queued_for_deletion() or enemy.health <= 0.0 or not enemy.movement_enabled:
				continue
			any_alive = true
			var dir := entry["dir"] as Vector3
			var speed := float(entry["speed"])
			var step := dir * speed * ease_k * delta
			if step.length_squared() > 0.000001:
				enemy.move_and_collide(step)
		if _elapsed >= _duration or not any_alive:
			queue_free()
