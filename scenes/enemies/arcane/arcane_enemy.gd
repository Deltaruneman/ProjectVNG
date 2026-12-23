extends EnemyCharacter
const Spell := preload("res://scenes/enemies/spell_fx.gd")

signal defeated

const BULLET := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")
const ZONE := preload("res://scenes/enemies/darkfairy/darkfairy_spell.tscn")
const SKELETON := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn")

@export_enum("wizard_1", "wizard_2", "necromancer", "executioner", "summon") var kind := "wizard_1"
@export var attack_range := 6.0
@export var attack_cooldown := 1.5
@export var attack_warning_lead := 0.0
@export var recovery_hold := 0.0
@export var summon_limit := 2
@export var summon_cooldown := 8.0
@export var summon_scene: PackedScene
@export_range(1, 6) var summon_batch_size := 1
const SUMMON_VARIANTS := [
	preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn"),
	preload("res://scenes/enemies/skeleton/skeleton_mage.tscn"),
	preload("res://scenes/enemies/skeleton/skeleton_grandwarrior.tscn"),
	preload("res://scenes/enemies/skeleton/skeleton_grandmage.tscn"),
]
var attack_warning: MeshInstance3D
var _warning_state: StringName = &""
var _pending_attack: StringName = &""
var _prepare_remaining := 0.0
var _recovery_remaining := 0.0

var state: StringName = &"idle"
var cooldown := 0.8
var summon_timer := 3.0
var attack_count := 0
var attack_target := Vector3.ZERO
var attack_direction := Vector3.FORWARD
var summons: Array[Node3D] = []
var enraged := false
var _frozen_animation := false
var _lifetime := 18.0
var tactics: RefCounted
var zones: Array[Node3D] = []


func _ready() -> void:
	status_effects_immune = kind == "necromancer"
	damage_stagger_enabled = kind not in ["executioner", "necromancer"]
	if kind in ["executioner", "necromancer"]:
		add_to_group("bosses")
	super._ready()
	tactics = preload("res://scenes/enemies/enemy_tactics.gd").new(self)
	if kind in ["wizard_2", "summon"]:
		setup_heavy_attack()
	anim_player.animation_finished.connect(_on_animation_finished)
	fallback_hurt_finished.connect(_on_fallback_finished)
	anim_player.play("idle")
	if kind == "summon":
		_play(&"appear")


func uses_ranged_detection() -> bool:
	return kind == "wizard_1"


func _physics_process(delta: float) -> void:
	if state == &"death":
		return
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation = true
		return
	if _frozen_animation:
		_frozen_animation = false
		if state not in [&"windup", &"prepare"]:
			anim_player.play()
	_sync_attack_warning(delta)
	if kind == "summon":
		_lifetime -= delta
		if _lifetime <= 0.0:
			_die()
			return
	cooldown = maxf(0.0, cooldown - delta)
	summon_timer = maxf(0.0, summon_timer - delta)
	if state == &"prepare":
		stop_horizontal()
		if not _has_target():
			_play(&"idle")
		else:
			_prepare_remaining = maxf(0.0, _prepare_remaining - delta)
			if _prepare_remaining <= 0.0:
				_play(_pending_attack)
		_update_movement(delta)
		return
	if _recovery_remaining > 0.0 and state in [&"idle", &"walk"]:
		_recovery_remaining = maxf(0.0, _recovery_remaining - delta)
		stop_horizontal()
		_play(&"idle")
		_update_movement(delta)
		return
	if tactics.update(delta):
		_update_movement(delta)
		return
	if update_heavy_attack(state in [&"idle", &"walk"], attack_range):
		_update_movement(delta)
		return
	if state in [&"idle", &"walk"]:
		stop_horizontal()
		if _has_target():
			var offset := found_player.global_position - global_position
			offset.y = 0.0
			sprite.flip_h = offset.x < 0.0
			if offset.length() <= attack_range and _has_line_of_sight():
				if cooldown <= 0.0:
					_begin_attack(offset)
				else:
					if kind == "necromancer":
						var closing := offset.length() > 4.4
						var step: Vector3 = _approach_direction(delta) if closing else tactics.spacing(offset, 3.2)
						var pace := movement_speed if closing else movement_speed * 0.55
						velocity.x = step.x * pace
						velocity.z = step.z * pace
						_play(&"idle" if step.is_zero_approx() else &"walk")
					else:
						_play(&"idle")
			elif kind != "wizard_1" or has_wave_pursuit():
				if kind in ["executioner", "wizard_2"] and cooldown <= 0.0 and offset.length() <= attack_range + 1.0 and _has_line_of_sight():
					attack_target = found_player.global_position
					attack_direction = offset.normalized()
					attack_count += 1
					tactics.begin(offset, kind == "executioner")
					if kind == "executioner":
						tactics.windup = 0.70
						tactics.warning.set_duration(tactics.windup)
					return
				var approach := _approach_direction(delta)
				velocity.x = approach.x * movement_speed
				velocity.z = approach.z * movement_speed
				_play(&"idle" if approach.is_zero_approx() else &"walk")
			else:
				_play(&"idle")
		else:
			_play(&"walk" if kind == "wizard_2" and tactics.patrol() else &"idle")
	_update_movement(delta)


func _approach_direction(delta: float) -> Vector3:
	var desired := combat_approach_direction(found_player.global_position, delta)
	if kind in ["executioner", "necromancer"] and desired.is_zero_approx() and _has_line_of_sight():
		var offset := found_player.global_position - global_position
		offset.y = 0.0
		desired = offset.normalized()
	if kind not in ["executioner", "necromancer"] or desired.is_zero_approx():
		return desired
	var safe: Vector3 = tactics.safe_direction(desired, 0.55)
	if not safe.is_zero_approx():
		return safe
	# Local sidesteps retain shared navigation and require body clearance plus floor.
	var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
	for angle in [0.65 * side, -0.65 * side, 1.2 * side, -1.2 * side]:
		safe = tactics.safe_direction(desired.rotated(Vector3.UP, angle), 0.55)
		if not safe.is_zero_approx():
			return safe
	return Vector3.ZERO


func _has_target() -> bool:
	return is_instance_valid(found_player) and found_player is BaseCharacter and found_player.health > 0 and absf(found_player.global_position.y - global_position.y) < 1.5


func _has_line_of_sight() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, found_player.global_position + Vector3.UP * 0.7, 1)
	if kind in ["executioner", "necromancer"]:
		# Legacy enemy movement bodies may be on world layer1, but are not walls.
		var exclusions: Array[RID] = [get_rid()]
		for body: Node in get_tree().get_nodes_in_group("enemies"):
			if body is CollisionObject3D:
				exclusions.append(body.get_rid())
		ray.exclude = exclusions
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _begin_attack(offset: Vector3) -> void:
	attack_target = found_player.global_position + Vector3.UP * 0.7
	attack_direction = offset.normalized()
	attack_count += 1
	# Check stale references before any typed callback conversion, retaining the typed array.
	_prune_summons()
	if kind in ["necromancer", "executioner"] and summon_timer <= 0.0 and summons.size() < summon_limit:
		_play(&"summon")
	elif kind == "executioner" and attack_count % 3 == 0:
		_prepare_attack(&"skill")
	elif kind == "wizard_2" and attack_count % 2 == 0:
		_play(&"attack2")
	else:
		_prepare_attack(&"attack")


## Animation method tracks call this only at the visible impact frame.
func attack() -> void:
	if health <= 0 or is_skill_frozen() or _fallback_hurt_running:
		return
	if state == &"summon":
		Spell.burst(get_parent(),global_position + Vector3.UP,4.5,Color("adffd8"))
		_spawn_summon()
		return
	if state not in [&"attack", &"attack2", &"skill"]:
		return
	if not has_boss_pursuit() and not _has_target():
		return
	if kind == "wizard_1" and not can_cast_at(found_player, attack_range):
		return
	if kind in ["wizard_1", "necromancer"]:
		if attack_count % 2 == 0:
			zones = zones.filter(func(zone): return is_instance_valid(zone))
			if zones.size() < 2:
				var zone := ZONE.instantiate()
				zone.source = self
				zone.damage = attack_damage
				zone.radius = 1.25
				get_parent().add_child(zone)
				zone.global_position = attack_target - Vector3.UP * 0.7
				zones.append(zone)
			return
		var bullet := BULLET.instantiate() as RigidBody3D
		get_parent().add_child(bullet)
		bullet.global_position = global_position + Vector3.UP * 0.7
		bullet.linear_velocity = bullet.global_position.direction_to(attack_target) * 7.0 * projectile_speed_scale
		bullet.get_node("HitArea3D").damage = basic_attack_damage()
		bullet.get_node("Sprite3D").hide()
		Spell.play(bullet,Spell.ORB,bullet.global_position,1.9,Color("c993ff"))
		register_projectile(bullet)
	elif _has_target() and _has_line_of_sight():
		var offset := found_player.global_position - global_position
		offset.y = 0.0
		var reach := attack_range + (1.0 if state == &"skill" else 0.0)
		if offset.length() > reach:
			return
		if state != &"skill" and offset.length() > 0.1 and attack_direction.dot(offset.normalized()) < 0.3:
			return
		var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
		if hurt != null:
			hurt.take_damage(offset.normalized(), basic_attack_damage() if state == &"attack" else attack_damage, self)

func _prune_summons() -> void:
	for index in range(summons.size() - 1, -1, -1):
		if not is_instance_valid(summons[index]) or summons[index].is_queued_for_deletion() or summons[index].health <= 0:
			summons.remove_at(index)

func _spawn_summon() -> void:
	_prune_summons()
	if kind != "necromancer":
		_spawn_single_summon()
		return
	var remaining := mini(summon_batch_size, summon_limit - summons.size())
	for candidate in 24:
		if remaining <= 0:
			break
		var angle := TAU * float(candidate % 12) / 12.0
		var radius := 2.1 if candidate < 12 else 3.3
		var point := global_position + Vector3(cos(angle) * radius, 1.0, sin(angle) * radius)
		var ray := PhysicsRayQueryParameters3D.create(point, point - Vector3.UP * 2.0, 1)
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if floor_hit.is_empty() or absf(floor_hit.position.y - global_position.y) > 0.45:
			continue
		var spawn_position: Vector3 = floor_hit.position + Vector3.UP * 0.05
		if not combat_line_clear(spawn_position):
			continue
		var packed: PackedScene = summon_scene if summon_scene != null else SUMMON_VARIANTS.pick_random()
		var unit := packed.instantiate() as EnemyCharacter
		var body := unit.get_node("CollisionShape3D") as CollisionShape3D
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = body.shape
		query.transform = body.transform
		query.transform.origin += spawn_position
		query.collision_mask = 11
		# Earlier additions in this callback may not be in the physics space yet.
		var crowded := false
		for existing in summons:
			if existing.global_position.distance_to(spawn_position) < 1.2:
				crowded = true
		if crowded or not get_world_3d().direct_space_state.intersect_shape(query).is_empty():
			unit.free()
			continue
		unit.exp_point_drop = 0
		unit.position = get_parent().to_local(spawn_position)
		get_parent().add_child(unit)
		summons.append(unit)
		remaining -= 1
	summon_timer = summon_cooldown

func _spawn_single_summon() -> void:
	if summons.size() >= summon_limit:
		return
	var packed := summon_scene if summon_scene != null else SKELETON
	# Place only on a nearby world surface with room for the summoned body.
	for side in [-1.0, 1.0]:
		var point := global_position + Vector3(side * 1.4, 1.0, 0.0)
		var ray := PhysicsRayQueryParameters3D.create(point, point - Vector3.UP * 2.0, 1)
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if floor_hit.is_empty():
			continue
		var spawn_position: Vector3 = floor_hit.position + Vector3.UP * 0.05
		var query := PhysicsShapeQueryParameters3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.35
		shape.height = 1.2
		query.shape = shape
		query.transform.origin = spawn_position + Vector3.UP * 0.6
		query.collision_mask = 11
		if not get_world_3d().direct_space_state.intersect_shape(query).is_empty():
			continue
		var unit := packed.instantiate() as EnemyCharacter
		unit.exp_point_drop = 0
		get_parent().add_child(unit)
		unit.global_position = spawn_position
		summons.append(unit)
		break
	summon_timer = summon_cooldown


func _can_stagger_from_damage() -> bool:
	# Summons use the base fallback pause, so gate that path as well.
	return super._can_stagger_from_damage() and not _fallback_hurt_running and state not in [&"hurt", &"attack", &"attack2"]


func _on_hurt_area_3d_hurt(_hit_direction: Vector3, damage: float) -> void:
	if invincible or blocks_windup_damage() or state in [&"death", &"appear"] or damage <= 0.0:
		return
	var stagger := _can_stagger_from_damage()
	if stagger:
		tactics.cancel()
	take_damage(damage)
	if not stagger:
		if health <= 0:
			_die()
		elif kind == "executioner" and health * 2 <= max_health:
			enraged = true
		return
	stop_horizontal()
	if health <= 0:
		_die()
	else:
		if kind == "executioner" and health * 2 <= max_health:
			enraged = true
		state = &"hurt"
		if has_hurt_animation():
			_play_damage_flinch()


func _enter_parry_hurt(_hit_direction: Vector3) -> void:
	if status_effects_immune or state == &"death":
		return
	_pending_attack = &""
	_prepare_remaining = 0.0
	_clear_attack_warning()
	tactics.cancel()
	stop_horizontal()
	state = &"hurt"
	if has_hurt_animation():
		anim_player.play("hurt")
	else:
		_play_fallback_hurt()


func _on_fallback_finished() -> void:
	if state == &"hurt" and health > 0:
		_play(&"idle")


func _die() -> void:
	health = 0
	stop_move()
	movement_enabled = false
	$Direction/HurtArea3D.set_deferred("collision_layer", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	_clear_summons()
	_play(&"death")
	defeated.emit()


func _clear_summons() -> void:
	_pending_attack = &""
	_prepare_remaining = 0.0
	_recovery_remaining = 0.0
	_clear_attack_warning()
	if tactics != null:
		tactics.cancel()
	for zone in zones:
		if is_instance_valid(zone):
			zone.queue_free()
	zones.clear()
	for unit in summons:
		if is_instance_valid(unit):
			unit.queue_free()
	summons.clear()


func _exit_tree() -> void:
	_clear_summons()


func _prepare_attack(next: StringName) -> void:
	if kind not in ["executioner", "necromancer"] or attack_warning_lead <= 0.0:
		_play(next)
		return
	_pending_attack = next
	_prepare_remaining = attack_warning_lead
	state = &"prepare"
	stop_horizontal()
	anim_player.play("idle")
	anim_player.pause()
	_sync_attack_warning(0.0)


func _play(next: StringName) -> void:
	if state == next:
		return
	_pending_attack = &""
	_prepare_remaining = 0.0
	state = next
	var speed := 1.8 if kind == "necromancer" and state == &"summon" else (1.2 if state in [&"attack", &"attack2", &"skill", &"summon"] else 1.0)
	anim_player.play(state, -1.0, speed)
	_sync_attack_warning(0.0)


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		queue_free()
	elif state != &"death":
		if animation != &"hurt":
			cooldown = attack_cooldown * (0.65 if enraged else 1.0)
			if kind == "executioner" and animation == &"skill":
				cooldown = attack_cooldown * 1.35
			if kind in ["executioner", "necromancer"] and animation != &"hurt":
				_recovery_remaining = minf(recovery_hold, cooldown)
		_play(&"idle")


func _clear_attack_warning() -> void:
	if is_instance_valid(attack_warning):
		attack_warning.queue_free()
	attack_warning = null
	_warning_state = &""

func _warning_duration(action: StringName) -> float:
	var clip := anim_player.get_animation(action)
	var speed := 1.2 if state == &"prepare" else maxf(absf(anim_player.get_playing_speed()), 0.01)
	var impact := clip.length / speed
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key in clip.track_get_key_count(track):
			var event: Dictionary = clip.track_get_key_value(track, key)
			if event.get("method") == &"attack":
				impact = minf(impact, clip.track_get_key_time(track, key) / speed)
	if kind == "necromancer" and attack_count % 2 == 0:
		impact += 0.6 # Existing phase1 ground-spell windup after animation impact.
	return _prepare_remaining + impact


func _sync_attack_warning(delta: float) -> void:
	if kind not in ["executioner", "necromancer"]:
		return
	var action := _pending_attack if state == &"prepare" else state
	if action not in [&"attack", &"skill"] or health <= 0:
		_clear_attack_warning()
		return
	if _warning_state != action or not is_instance_valid(attack_warning):
		_clear_attack_warning()
		attack_warning = preload("res://scenes/enemies/castle/boss_telegraph.gd").new()
		attack_warning.name = "ExecutionerAttackWarning" if kind == "executioner" else "NecromancerAttackWarning"
		if kind == "executioner":
			var tint := Color(1.0, 0.24, 0.12)
			if action == &"skill":
				attack_warning.setup_ring(attack_range + 1.0, tint)
			else:
				attack_warning.setup_sector(attack_range, acos(0.3), tint)
		elif attack_count % 2 == 0:
			attack_warning.setup_ring(1.25, Color(0.72, 0.35, 1.0))
		else:
			attack_warning.setup_rectangle(0.65, attack_range, Color(0.72, 0.35, 1.0))
		add_child(attack_warning)
		attack_warning.position = Vector3.UP * 0.06
		attack_warning.rotation.y = atan2(attack_direction.x, attack_direction.z)
		if kind == "necromancer":
			if attack_count % 2 == 0:
				attack_warning.position = to_local(attack_target - Vector3.UP * 0.7) + Vector3.UP * 0.06
			else:
				attack_warning.position += attack_direction * attack_range * 0.5
		attack_warning.set_duration(_warning_duration(action))
		Spell.play(self,Spell.CHARGE,global_position + Vector3.UP*1.25,2.85,Color("dda1ff"),_warning_duration(action))
		_warning_state = action
	attack_warning.advance(delta)
