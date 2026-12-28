extends Node
## Freeze the launch set in camera space once. Never sweep in new targets mid-cast.
const FX := preload("res://scenes/enemies/spell_fx.gd")
const POWERS := preload("res://scripts/divine_powers.gd")
const COST := float(POWERS.DATA.orbit.cost)
const COOLDOWN := float(POWERS.DATA.orbit.cooldown)
const LIFT := 0.48
const HOLD := 0.26
const DROP := 0.18
const HEIGHT := 3.8
const STUN := 2.0
const DAMAGE := 30.0 # Normalized units. CombatStats displays 300.
const RUBY := Color("ff4884")
var active := false
var remaining := 0.0
var cooldown := 0.0
var _lifted := {}
@onready var _hero: Player = get_parent()


func unlocked() -> bool:
	return GameManager.is_door_unlocked("orbit_boss_defeated")


func activate() -> bool:
	if not unlocked() or POWERS.equipped() != "orbit" or POWERS.busy(_hero) or POWERS.cooldown(_hero) > 0:
		return false
	if GameManager.is_changing() or not _hero.can_interact() or not _hero._can_use_skills() or _hero._ultimate_cinematic_running:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var targets: Array[EnemyCharacter] = []
	for actor in get_tree().get_nodes_in_group("enemies"):
		var enemy := actor as EnemyCharacter
		if enemy == null or not enemy.can_process() or not enemy.is_visible_in_tree() or enemy.health <= 0.0 or enemy.is_queued_for_deletion():
			continue
		if enemy.get_meta("mentor_fog_hidden", false) or enemy.get_meta("boss_intro_pending", false) or not enemy.sprite.is_visible_in_tree():
			continue
		var hurt := enemy.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
		if hurt != null and hurt.collision_layer != 0 and enemy.get_viewport() == get_viewport() and camera.is_position_in_frustum(hurt.global_position):
			targets.append(enemy)
	if targets.is_empty() or not _hero.try_spend_stamina(COST):
		return false
	_hero._cancel_skill_aim()
	cooldown = COOLDOWN
	remaining = LIFT + HOLD + DROP
	active = true
	FX.burst(_hero, _hero.global_position + Vector3.UP, 4.6, RUBY)
	for enemy in targets:
		if enemy.has_method("on_orbit_lift"):
			enemy.on_orbit_lift()
		_lifted[enemy] = [enemy.global_position, enemy.process_mode]
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		var rune := FX.play(_hero, FX.CHARGE, enemy.global_position, 3.2, RUBY, remaining)
		rune.top_level = true
	return true


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not active:
		return
	if GameManager.is_changing() or _hero.health <= 0:
		_release(false)
		return
	remaining = maxf(0, remaining - delta)
	if remaining <= 0.0:
		_release(true)
		return
	var offset := 1.0 - pow(maxf(0.0, (remaining - DROP - HOLD) / LIFT), 3)
	if remaining < DROP:
		offset = 1.0 - pow(1.0 - remaining / DROP, 2)
	for enemy in _lifted:
		if is_instance_valid(enemy) and enemy.is_inside_tree():
			enemy.global_position = _lifted[enemy][0] + Vector3.UP * HEIGHT * offset


func _release(slam: bool) -> void:
	active = false
	remaining = 0.0
	var targets := _lifted
	_lifted = {}
	# Restore the whole set before damage callbacks can clear a room or swap stage.
	for enemy in targets:
		if is_instance_valid(enemy):
			if enemy.is_inside_tree():
				enemy.global_position = targets[enemy][0]
			enemy.process_mode = targets[enemy][1]
	if not slam:
		return
	for enemy in targets:
		if not is_instance_valid(enemy) or not enemy.is_inside_tree() or enemy.health <= 0 or enemy.is_queued_for_deletion():
			continue
		FX.burst(_hero, enemy.global_position, 4.8, RUBY)
		enemy.apply_periodic_skill_hit(_hero, Vector3.ZERO, _hero.scaled_skill_damage(DAMAGE))
		if is_instance_valid(enemy) and enemy.health > 0 and not enemy.is_queued_for_deletion():
			enemy.apply_gravity_stun(STUN)
			var sparks := FX.play(_hero, FX.ORB, enemy.global_position + Vector3.UP * 2.25, 0.85, Color("ffcc56"), STUN)
			sparks.top_level = true


func _exit_tree() -> void:
	if active:
		_release(false)
