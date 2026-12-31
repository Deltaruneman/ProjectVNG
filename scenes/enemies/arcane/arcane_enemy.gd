extends EnemyCharacter
const Spell := preload("res://scenes/enemies/spell_fx.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")

signal defeated

const BULLET := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")
const PROJECTILE_SCRIPT := preload("res://scenes/enemies/evolved/elite_projectile.gd")
const BOSS_HAZARD := preload("res://scenes/enemies/arcane/boss_hazard.gd")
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
var _extra_warnings: Array[MeshInstance3D] = []
var _slash_warning: MeshInstance3D
var _warning_state: StringName = &""
var _warning_impact_cleared := false
var _impact_counter := 0
var _pending_attack: StringName = &""
var _prepare_remaining := 0.0
var _recovery_remaining := 0.0
var _dash_remaining := 0.0
var _dash_speed := 0.0
var _dash_afterimage_timer := 0.0
var _dash_end_pos := Vector3.ZERO
var _cast_origin := Vector3.ZERO
var _nova_cooldown := 0.0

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
	_nova_cooldown = maxf(0.0, _nova_cooldown - delta)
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
	if state == &"phantom_dash" and _dash_remaining > 0.0:
		_dash_remaining = maxf(0.0, _dash_remaining - delta)
		_dash_afterimage_timer -= delta
		if _dash_afterimage_timer <= 0.0:
			_dash_afterimage_timer = 0.065
			BattleFX.dash_trail_afterimage(self, attack_direction)
		var safe_dash: Vector3 = tactics.safe_direction(attack_direction, _dash_speed * delta + 0.45)
		if safe_dash.is_zero_approx():
			_dash_remaining = 0.0
		velocity.x = safe_dash.x * _dash_speed if _dash_remaining > 0.0 else 0.0
		velocity.z = safe_dash.z * _dash_speed if _dash_remaining > 0.0 else 0.0
		_update_movement(delta)
		if _dash_remaining <= 0.0:
			_on_phantom_dash_landed()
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
			var dist := offset.length()
			var engage_range := attack_range
			if kind == "executioner":
				engage_range = 8.4 if cooldown <= 0.0 else attack_range
			if dist <= engage_range and _has_line_of_sight():
				if cooldown <= 0.0:
					_begin_attack(offset)
				else:
					if kind == "necromancer":
						var closing := dist > 5.0
						var step: Vector3 = _approach_direction(delta) if closing else tactics.spacing(offset, 3.8)
						var pace := movement_speed if closing else movement_speed * 0.72
						velocity.x = step.x * pace
						velocity.z = step.z * pace
						_play(&"idle" if step.is_zero_approx() else &"walk")
					else:
						_play(&"idle")
			elif kind != "wizard_1" or has_wave_pursuit():
				if kind == "wizard_2" and cooldown <= 0.0 and dist <= attack_range + 2.4 and _has_line_of_sight():
					attack_target = found_player.global_position
					attack_direction = offset.normalized()
					attack_count += 1
					tactics.begin(offset, false)
					return
				var approach := _approach_direction(delta)
				var move_pace := movement_speed * (1.2 if enraged else 1.0)
				velocity.x = approach.x * move_pace
				velocity.z = approach.z * move_pace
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
	if attack_direction.is_zero_approx():
		attack_direction = Vector3.FORWARD
	_cast_origin = global_position
	attack_count += 1
	var dist := offset.length()
	# Check stale references before any typed callback conversion, retaining the typed array.
	_prune_summons()
	var effective_summon_limit := summon_limit + (1 if enraged and kind == "executioner" else 0)
	if kind in ["necromancer", "executioner"] and summon_timer <= 0.0 and summons.size() < effective_summon_limit:
		_play(&"summon")
	elif kind == "executioner":
		if dist > attack_range:
			if attack_count % 2 == 0:
				_prepare_attack(&"scythe_wave")
			else:
				_prepare_attack(&"phantom_dash")
		else:
			match attack_count % 4:
				0: _prepare_attack(&"void_eruption")
				2: _prepare_attack(&"skill")
				3: _prepare_attack(&"scythe_wave")
				_: _prepare_attack(&"attack")
	elif kind == "necromancer":
		if dist < 3.8 and _nova_cooldown <= 0.0:
			_nova_cooldown = 4.2
			_prepare_attack(&"soul_nova")
		else:
			match attack_count % 4:
				1: _prepare_attack(&"skull_barrage")
				2: _prepare_attack(&"dark_rift")
				3: _prepare_attack(&"attack")
				_: _prepare_attack(&"skull_barrage" if enraged else &"attack")
	elif kind == "wizard_2" and attack_count % 2 == 0:
		_play(&"attack2")
	else:
		_prepare_attack(&"attack")


## Animation method tracks call this only at the visible impact frame.
func attack() -> void:
	if health <= 0 or is_skill_frozen() or _fallback_hurt_running:
		return
	if state == &"summon":
		Spell.burst(get_parent(), global_position + Vector3.UP, 4.5, Color("adffd8"))
		_spawn_summon()
		return
	if state not in [&"attack", &"attack2", &"skill", &"phantom_dash", &"scythe_wave", &"void_eruption", &"skull_barrage", &"dark_rift", &"soul_nova"]:
		return
	if not has_boss_pursuit() and not _has_target():
		return
	if kind == "wizard_1" and not can_cast_at(found_player, attack_range):
		return
	if kind == "executioner":
		_executioner_attack_impact()
		return
	if kind == "necromancer":
		_necromancer_attack_impact()
		return
	if kind == "wizard_1":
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
		Spell.play(bullet, Spell.ORB, bullet.global_position, 1.9, Color("c993ff"))
		register_projectile(bullet)
	else:
		# Melee wizard_2 duelist & summons: bigger cleave + vivid slash VFX
		if tactics != null:
			tactics.clear_slash_warning()
		_clear_attack_warning()
		_warning_impact_cleared = true
		var slash_reach := attack_range * (1.15 if kind == "wizard_2" else 1.0)
		if kind == "wizard_2":
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 0.9, attack_direction, slash_reach * 1.5, Color("f080ff"))
		if _has_target() and _has_line_of_sight():
			var offset := found_player.global_position - global_position
			offset.y = 0.0
			if offset.length() > slash_reach:
				return
			var min_dot := 0.05 if kind == "wizard_2" else 0.3
			if offset.length() > 0.2 and attack_direction.dot(offset.normalized()) < min_dot:
				return
			var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
			if hurt != null:
				hurt.take_damage(offset.normalized(), basic_attack_damage() if state == &"attack" else attack_damage, self)


func _executioner_void_eruption_specs(origin: Vector3, dir: Vector3) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var space := get_world_3d().direct_space_state
	for i in 4:
		var pt := origin + dir * (2.2 + float(i) * 1.85)
		var ray := PhysicsRayQueryParameters3D.create(pt + Vector3.UP * 0.9, pt - Vector3.UP * 1.4, 1)
		var floor_hit := space.intersect_ray(ray)
		if not floor_hit.is_empty() and absf(floor_hit.position.y - origin.y) <= 0.65:
			specs.append({
				"point": pt,
				"floor_pos": floor_hit.position,
				"radius": 1.55,
				"damage": attack_damage * 1.1,
				"warn_time": 0.48,
				"delay": float(i) * 0.14,
				"fx_width": 3.4,
			})
	if enraged:
		var side := Vector3(-dir.z, 0.0, dir.x)
		for s: float in [-1.0, 1.0]:
			var pt := origin + dir * 3.8 + side * s * 2.4
			var ray := PhysicsRayQueryParameters3D.create(pt + Vector3.UP * 0.9, pt - Vector3.UP * 1.4, 1)
			var floor_hit := space.intersect_ray(ray)
			if not floor_hit.is_empty() and absf(floor_hit.position.y - origin.y) <= 0.65:
				specs.append({
					"point": pt,
					"floor_pos": floor_hit.position,
					"radius": 1.5,
					"damage": attack_damage,
					"warn_time": 0.52,
					"delay": 0.22,
					"fx_width": 3.2,
				})
	return specs


func _necromancer_dark_rift_specs(origin_pos: Vector3, dir: Vector3) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var steps := 4 if enraged else 3
	var side := Vector3(-dir.z, 0.0, dir.x)
	var space := get_world_3d().direct_space_state
	for i in steps:
		var pt: Vector3
		if i == 0:
			pt = origin_pos
		else:
			var offset_along := (float(i) - 1.5) * 2.1
			var offset_side := (1.5 if i % 2 == 1 else -1.5)
			pt = origin_pos + dir * offset_along + side * offset_side
		var ray := PhysicsRayQueryParameters3D.create(pt + Vector3.UP * 0.9, pt - Vector3.UP * 1.4, 1)
		var floor_hit := space.intersect_ray(ray)
		if not floor_hit.is_empty() and absf(floor_hit.position.y - global_position.y) <= 0.65:
			specs.append({
				"point": pt,
				"floor_pos": floor_hit.position,
				"radius": 1.65,
				"delay": float(i) * 0.18,
			})
	return specs


func _executioner_attack_impact() -> void:
	var dir := attack_direction
	if dir.is_zero_approx():
		dir = Vector3.FORWARD
	_impact_counter += 1
	match state:
		&"scythe_wave":
			_clear_attack_warning()
			_warning_impact_cleared = true
			var count := 5 if enraged else 3
			var spread := 18.0 if enraged else 20.0
			_spawn_boss_fan(count, spread, 9.2, "bosses/reaper-scythe-wave", 2.1, attack_damage, 11.0)
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.15, dir, attack_range * 1.65, Color("ff5c77"))
		&"void_eruption":
			_clear_attack_warning()
			_warning_impact_cleared = true
			for spec in _executioner_void_eruption_specs(global_position, dir):
				_spawn_boss_hazard(spec.point, spec.radius, spec.damage, spec.warn_time, spec.delay, Color("e74c68"), "bosses/reaper-void-spikes", spec.fx_width)
		&"skill":
			_clear_attack_warning()
			_warning_impact_cleared = true
			var ring_radius := attack_range + 1.1
			BattleFX.play_skill_sound(self, "heavy_contact")
			Impact.floor_burst(self, Impact.FRACTURE, global_position, ring_radius, Color("ff3359"))
			for i in 6:
				var a := TAU * float(i) / 6.0
				var pt := global_position + Vector3(cos(a) * (ring_radius * 0.68), 0.05, sin(a) * (ring_radius * 0.68))
				BattleFX.boss_fx(self, "bosses/reaper-void-spikes", pt, 3.0, Color.WHITE, false, 1.2)
			BattleFX.camera_impulse(self, 0.06, 0.16)
			if _has_target() and _has_line_of_sight():
				var offset := found_player.global_position - global_position
				offset.y = 0.0
				if offset.length() <= ring_radius:
					var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt != null:
						hurt.take_damage(offset.normalized() if offset.length() > 0.05 else dir, attack_damage * 1.15, self)
		&"phantom_dash":
			_dash_remaining = 0.0
			_on_phantom_dash_landed()
			if _impact_counter >= 2:
				_clear_attack_warning()
				_warning_impact_cleared = true
			elif is_instance_valid(_slash_warning):
				_slash_warning._charge_elapsed = 0.0
				_slash_warning.set_duration(0.26 / _action_anim_speed(&"phantom_dash"))
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.15, dir, attack_range * 1.85, Color("ff4766"))
			BattleFX.camera_impulse(self, 0.05, 0.12)
			if _has_target() and _has_line_of_sight():
				var offset := found_player.global_position - global_position
				offset.y = 0.0
				if offset.length() <= attack_range * 1.22:
					var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt != null:
						hurt.take_damage(offset.normalized() if offset.length() > 0.05 else dir, attack_damage * 1.1, self)
		_:
			# Big twin scythe cleave with forward step
			if _impact_counter >= 2:
				_clear_attack_warning()
				_warning_impact_cleared = true
			elif is_instance_valid(attack_warning):
				attack_warning._charge_elapsed = 0.0
				attack_warning.set_duration(0.6 / _action_anim_speed(&"attack"))
			var lunge: Vector3 = tactics.safe_direction(dir, 0.9)
			if not lunge.is_zero_approx():
				velocity.x = lunge.x * 7.5
				velocity.z = lunge.z * 7.5
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.1, dir, attack_range * 1.65, Color("ff667a"))
			if _has_target() and _has_line_of_sight():
				var offset := found_player.global_position - global_position
				offset.y = 0.0
				if offset.length() <= attack_range * 1.12 and (offset.length() <= 0.25 or dir.dot(offset.normalized()) >= 0.05):
					var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt != null:
						hurt.take_damage(offset.normalized(), attack_damage, self)


func _necromancer_attack_impact() -> void:
	var dir := attack_direction
	if dir.is_zero_approx():
		dir = Vector3.FORWARD
	_clear_attack_warning()
	_warning_impact_cleared = true
	match state:
		&"skull_barrage":
			var count := 5 if enraged else 3
			var spread := 15.0 if enraged else 18.0
			_spawn_boss_fan(count, spread, 8.6, "bosses/necro-skull-bolt", 1.85, attack_damage, 12.0)
			Spell.burst(get_parent(), global_position + Vector3.UP * 1.3 + dir * 0.7, 3.2, Color("66ffb2"))
		&"dark_rift":
			var origin_pos := attack_target - Vector3.UP * 0.7
			for spec in _necromancer_dark_rift_specs(origin_pos, dir):
				_spawn_boss_hazard(spec.point, spec.radius, attack_damage * 1.1, 0.62, spec.delay, Color("79e8b0"), "bosses/necro-soul-nova", 3.8)
		&"soul_nova":
			var nova_radius := 4.2
			BattleFX.play_skill_sound(self, "ice_hit", -0.22)
			Impact.floor_burst(self, Impact.BLOOM, global_position, nova_radius, Color("50ffb1"), 1.2)
			BattleFX.boss_fx(self, "bosses/necro-soul-nova", global_position + Vector3.UP * 0.08, 6.2, Color.WHITE, false, 1.15)
			BattleFX.camera_impulse(self, 0.065, 0.16)
			if _has_target() and _has_line_of_sight():
				var offset := found_player.global_position - global_position
				offset.y = 0.0
				if offset.length() <= nova_radius:
					var push := offset.normalized() if offset.length() > 0.05 else dir
					var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt != null:
						hurt.take_damage(push, attack_damage * 1.15, self)
					if found_player is CharacterBody3D:
						found_player.velocity.x = push.x * 9.0
						found_player.velocity.z = push.z * 9.0
			# Glide back slightly to reclaim caster spacing
			var retreat: Vector3 = tactics.safe_direction(-dir, 1.8)
			if not retreat.is_zero_approx():
				velocity.x = retreat.x * 7.5
				velocity.z = retreat.z * 7.5
		_:
			if attack_count % 2 == 0:
				zones = zones.filter(func(zone): return is_instance_valid(zone))
				if zones.size() < 3:
					var zone := ZONE.instantiate()
					zone.source = self
					zone.damage = attack_damage
					zone.radius = 1.55
					get_parent().add_child(zone)
					zone.global_position = attack_target - Vector3.UP * 0.7
					zones.append(zone)
			else:
				var volley := 3 if enraged else 2
				_spawn_boss_fan(volley, 12.0, 8.2, "bosses/necro-skull-bolt", 1.6, attack_damage, 11.5)


func _spawn_boss_fan(count: int, spread_deg: float, speed: float, fx_id: String, fx_width: float, dmg: float, max_range: float) -> void:
	zones = zones.filter(func(z): return is_instance_valid(z))
	var dir := attack_direction
	if dir.is_zero_approx():
		dir = Vector3.FORWARD
	var volley_contacts: Dictionary = {}
	for i in count:
		var angle := deg_to_rad((float(i) - float(count - 1) * 0.5) * spread_deg)
		var ray_dir := dir.rotated(Vector3.UP, angle)
		var bullet := BULLET.instantiate() as RigidBody3D
		bullet.set_script(PROJECTILE_SCRIPT)
		bullet.set("lifetime", max_range / maxf(speed * projectile_speed_scale, 1.0))
		get_parent().add_child(bullet)
		bullet.global_position = global_position + Vector3.UP * 0.95
		bullet.linear_velocity = ray_dir * speed * projectile_speed_scale
		var hit := bullet.get_node("HitArea3D") as HitArea3D
		hit.damage = dmg
		hit.contact_filter = func(area: Area3D) -> bool:
			var id := area.get_instance_id()
			if volley_contacts.has(id):
				bullet.call_deferred("_consume")
				return false
			volley_contacts[id] = true
			return true
		var old_spr := bullet.get_node_or_null("Sprite3D")
		if old_spr != null:
			old_spr.hide()
		var vfx := BattleFX.attach_pixelfx_sprite(bullet, fx_id, fx_width, 0.0, Color.WHITE, true)
		if vfx != null:
			vfx.flip_h = ray_dir.x < 0.0
		register_projectile(bullet)
		zones.append(bullet)


func _spawn_boss_hazard(point: Vector3, radius: float, dmg: float, warn_time: float, delay: float, tint: Color, fx_id: String, fx_width: float) -> void:
	zones = zones.filter(func(z): return is_instance_valid(z))
	var hazard_count := 0
	for z in zones:
		if z.is_in_group("boss_hazards"):
			hazard_count += 1
	if hazard_count >= 12:
		return
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.9, point - Vector3.UP * 1.4, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or absf(floor_hit.position.y - global_position.y) > 0.65:
		return
	var hazard := Node3D.new()
	hazard.set_script(BOSS_HAZARD)
	hazard.source = self
	hazard.radius = radius
	hazard.damage = dmg
	hazard.warning_time = warn_time
	hazard.delay = delay
	hazard.tint = tint
	hazard.fx_id = fx_id
	hazard.fx_width = fx_width
	get_parent().add_child(hazard)
	hazard.global_position = floor_hit.position + Vector3.UP * 0.05
	zones.append(hazard)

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
	if invincible or state in [&"death", &"appear"] or damage <= 0.0:
		return
	var stagger := _can_stagger_from_damage()
	if stagger:
		tactics.cancel()
	take_damage(damage)
	if not stagger:
		if health <= 0:
			_die()
		elif kind in ["executioner", "necromancer"] and not enraged and health * 2 <= max_health:
			_enter_enrage()
		return
	stop_horizontal()
	if health <= 0:
		_die()
	else:
		if kind in ["executioner", "necromancer"] and not enraged and health * 2 <= max_health:
			_enter_enrage()
		state = &"hurt"
		if has_hurt_animation():
			_play_damage_flinch()


func _enter_enrage() -> void:
	enraged = true
	if sprite != null:
		var tint := Color(1.18, 0.76, 0.78, 1.0) if kind == "executioner" else Color(0.84, 1.15, 0.94, 1.0)
		sprite.modulate = tint
		sprite.set_meta(&"vfx_base_modulate", tint)
	Spell.burst(get_parent(), global_position + Vector3.UP * 1.1, 5.2, Color("ff5c77") if kind == "executioner" else Color("66ffb2"))
	BattleFX.camera_impulse(self, 0.06, 0.18)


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
			if "_reflected" in zone and zone.get("_reflected"):
				continue
			zone.queue_free()
	zones.clear()
	for unit in summons:
		if is_instance_valid(unit):
			unit.queue_free()
	summons.clear()


func _exit_tree() -> void:
	_clear_summons()


func _action_anim_speed(action: StringName) -> float:
	var speed := 1.8 if kind == "necromancer" and action == &"summon" else (1.28 if action in [&"attack", &"attack2", &"skill", &"phantom_dash", &"scythe_wave", &"void_eruption", &"skull_barrage", &"dark_rift", &"soul_nova", &"summon"] else 1.0)
	if enraged and action not in [&"idle", &"walk", &"death", &"hurt"]:
		speed *= 1.12
	return speed


func _prepare_attack(next: StringName) -> void:
	if kind not in ["executioner", "necromancer"] or attack_warning_lead <= 0.0:
		_play(next)
		return
	_pending_attack = next
	_prepare_remaining = attack_warning_lead
	_warning_impact_cleared = false
	_impact_counter = 0
	state = &"prepare"
	stop_horizontal()
	anim_player.play("idle")
	anim_player.pause()
	_sync_attack_warning(0.0)


func _play(next: StringName) -> void:
	if state == next:
		return
	if _warning_state != next:
		_warning_impact_cleared = false
		_impact_counter = 0
	_pending_attack = &""
	_prepare_remaining = 0.0
	_dash_remaining = 0.0
	state = next
	if state == &"phantom_dash":
		_dash_remaining = 0.31
		_dash_speed = 18.0 if enraged else 16.0
		_dash_afterimage_timer = 0.0
	var speed := _action_anim_speed(state)
	anim_player.speed_scale = 1.0
	anim_player.play(state, -1.0, speed)
	_sync_attack_warning(0.0)


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		queue_free()
	elif state != &"death":
		_dash_remaining = 0.0
		_clear_attack_warning()
		if tactics != null:
			tactics.clear_slash_warning()
		anim_player.speed_scale = 1.0
		if animation != &"hurt":
			cooldown = attack_cooldown * (0.68 if enraged else 1.0)
			if kind == "executioner" and animation in [&"skill", &"void_eruption"]:
				cooldown = attack_cooldown * (0.95 if enraged else 1.2)
			if kind in ["executioner", "necromancer"] and animation != &"hurt":
				_recovery_remaining = minf(recovery_hold * (0.75 if enraged else 1.0), cooldown)
		_play(&"idle")


func _on_phantom_dash_landed() -> void:
	if is_instance_valid(_slash_warning):
		_slash_warning.global_position = Vector3(global_position.x, global_position.y + 0.065, global_position.z)
		if is_instance_valid(attack_warning) and attack_warning != _slash_warning:
			attack_warning.queue_free()
			attack_warning = _slash_warning
			_extra_warnings.erase(_slash_warning)


func _clear_attack_warning() -> void:
	if is_instance_valid(attack_warning):
		attack_warning.queue_free()
	attack_warning = null
	for extra in _extra_warnings:
		if is_instance_valid(extra):
			extra.queue_free()
	_extra_warnings.clear()
	if is_instance_valid(_slash_warning):
		_slash_warning.queue_free()
	_slash_warning = null
	_warning_state = &""


func _warning_duration(action: StringName) -> float:
	var clip := anim_player.get_animation(action)
	var speed := _action_anim_speed(action)
	var impact := clip.length / maxf(speed, 0.01)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key in clip.track_get_key_count(track):
			var event: Dictionary = clip.track_get_key_value(track, key)
			if event.get("method") == &"attack":
				impact = minf(impact, clip.track_get_key_time(track, key) / maxf(speed, 0.01))
	return _prepare_remaining + impact


func _sync_attack_warning(delta: float) -> void:
	if kind not in ["executioner", "necromancer", "wizard_2"]:
		return
	var action := _pending_attack if state == &"prepare" else state
	if kind == "wizard_2":
		if action not in [&"attack", &"attack2"] or health <= 0 or (tactics != null and tactics.has_active_warning()):
			_clear_attack_warning()
			return
		if _warning_impact_cleared:
			return
		if _warning_state != action or not is_instance_valid(attack_warning):
			_clear_attack_warning()
			var telegraph_script := preload("res://scenes/enemies/castle/boss_telegraph.gd")
			attack_warning = telegraph_script.new()
			attack_warning.name = "DuelistCleaveWarning"
			attack_warning.setup_sector(attack_range * 1.15, acos(0.05), Color("d668ff"))
			attack_warning.set_duration(_warning_duration(action))
			add_child(attack_warning)
			attack_warning.position = Vector3.UP * 0.055
			attack_warning.rotation.y = atan2(attack_direction.x, attack_direction.z)
			_warning_state = action
		attack_warning.advance(delta)
		return
	if action not in [&"attack", &"skill", &"phantom_dash", &"scythe_wave", &"void_eruption", &"skull_barrage", &"dark_rift", &"soul_nova"] or health <= 0:
		_clear_attack_warning()
		return
	if _warning_impact_cleared:
		return
	if _warning_state != action or not is_instance_valid(attack_warning):
		_clear_attack_warning()
		var telegraph_script := preload("res://scenes/enemies/castle/boss_telegraph.gd")
		var charge_color := Color("ff5c77") if kind == "executioner" else Color("7ef2b8")
		var warn_dur := _warning_duration(action)
		var yaw := atan2(attack_direction.x, attack_direction.z)
		if kind == "executioner":
			var tint := Color(1.0, 0.24, 0.16)
			match action:
				&"skill":
					attack_warning = telegraph_script.new()
					attack_warning.name = "ExecutionerAttackWarning"
					attack_warning.setup_ring(attack_range + 1.1, tint)
					add_child(attack_warning)
					attack_warning.top_level = true
					attack_warning.global_transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.06)
					attack_warning.set_duration(warn_dur)
				&"phantom_dash":
					var dash_spd := 18.0 if enraged else 16.0
					var dash_dur := 0.31
					_dash_end_pos = tactics.predict_dash_end(attack_direction, dash_spd, dash_dur)
					var dash_dist := Vector2(_dash_end_pos.x - global_position.x, _dash_end_pos.z - global_position.z).length()
					var lane_depth := maxf(dash_dist, 1.2)
					attack_warning = telegraph_script.new()
					attack_warning.name = "ExecutionerAttackWarning"
					attack_warning.setup_rectangle(1.5, lane_depth, Color(1.0, 0.38, 0.22))
					attack_warning.add_charge(lane_depth, true)
					add_child(attack_warning)
					attack_warning.top_level = true
					attack_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + attack_direction * lane_depth * 0.5 + Vector3.UP * 0.055)
					attack_warning.set_duration(_prepare_remaining + dash_dur)
					# Show the post-dash slash hitbox immediately at the dash destination before slashing!
					_slash_warning = telegraph_script.new()
					_slash_warning.name = "ExecutionerDashSlashWarning"
					_slash_warning.setup_ring(attack_range * 1.22, Color(1.0, 0.18, 0.16))
					add_child(_slash_warning)
					_slash_warning.top_level = true
					_slash_warning.global_transform = Transform3D(Basis.IDENTITY, _dash_end_pos + Vector3.UP * 0.065)
					_slash_warning.set_duration(warn_dur)
					_extra_warnings.append(_slash_warning)
				&"scythe_wave":
					attack_warning = telegraph_script.new()
					attack_warning.name = "ExecutionerAttackWarning"
					attack_warning.setup_sector(11.0, deg_to_rad(42.0 if enraged else 26.0), Color(0.95, 0.22, 0.42))
					add_child(attack_warning)
					attack_warning.top_level = true
					attack_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 0.06)
					attack_warning.set_duration(warn_dur)
				&"void_eruption":
					var specs := _executioner_void_eruption_specs(global_position, attack_direction)
					for i in specs.size():
						var spec: Dictionary = specs[i]
						var ring: MeshInstance3D = telegraph_script.new()
						ring.name = "ExecutionerAttackWarning" if i == 0 else "VoidEruptionPreview_%d" % i
						ring.setup_ring(float(spec.radius), Color(0.92, 0.2, 0.38))
						add_child(ring)
						ring.top_level = true
						ring.global_transform = Transform3D(Basis.IDENTITY, (spec.floor_pos as Vector3) + Vector3.UP * 0.06)
						ring.set_duration(warn_dur)
						if i == 0:
							attack_warning = ring
						else:
							_extra_warnings.append(ring)
					if attack_warning == null:
						attack_warning = telegraph_script.new()
						attack_warning.name = "ExecutionerAttackWarning"
						attack_warning.setup_rectangle(3.1, 8.65, Color(0.88, 0.18, 0.36))
						add_child(attack_warning)
						attack_warning.top_level = true
						attack_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + attack_direction * 4.975 + Vector3.UP * 0.06)
						attack_warning.set_duration(warn_dur)
				_:
					attack_warning = telegraph_script.new()
					attack_warning.name = "ExecutionerAttackWarning"
					attack_warning.setup_sector(attack_range * 1.12, acos(0.05), tint)
					add_child(attack_warning)
					attack_warning.position = Vector3.UP * 0.06
					attack_warning.rotation.y = yaw
					attack_warning.set_duration(warn_dur)
		else:
			var tint := Color(0.54, 0.92, 0.72) if action in [&"skull_barrage", &"soul_nova"] else Color(0.72, 0.35, 1.0)
			match action:
				&"soul_nova":
					attack_warning = telegraph_script.new()
					attack_warning.name = "NecromancerAttackWarning"
					attack_warning.setup_ring(4.2, Color(0.32, 0.95, 0.65))
					add_child(attack_warning)
					attack_warning.top_level = true
					attack_warning.global_transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.06)
					attack_warning.set_duration(warn_dur)
				&"skull_barrage":
					attack_warning = telegraph_script.new()
					attack_warning.name = "NecromancerAttackWarning"
					attack_warning.setup_sector(12.0, deg_to_rad(36.0 if enraged else 24.0), tint)
					add_child(attack_warning)
					attack_warning.top_level = true
					attack_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 0.06)
					attack_warning.set_duration(warn_dur)
				&"dark_rift":
					var origin_pos := attack_target - Vector3.UP * 0.7
					var specs := _necromancer_dark_rift_specs(origin_pos, attack_direction)
					for i in specs.size():
						var spec: Dictionary = specs[i]
						var ring: MeshInstance3D = telegraph_script.new()
						ring.name = "NecromancerAttackWarning" if i == 0 else "DarkRiftPreview_%d" % i
						ring.setup_ring(float(spec.radius), Color(0.68, 0.38, 1.0))
						add_child(ring)
						ring.top_level = true
						ring.global_transform = Transform3D(Basis.IDENTITY, (spec.floor_pos as Vector3) + Vector3.UP * 0.06)
						ring.set_duration(warn_dur)
						if i == 0:
							attack_warning = ring
						else:
							_extra_warnings.append(ring)
					if attack_warning == null:
						attack_warning = telegraph_script.new()
						attack_warning.name = "NecromancerAttackWarning"
						attack_warning.setup_ring(1.65, Color(0.68, 0.38, 1.0))
						add_child(attack_warning)
						attack_warning.top_level = true
						attack_warning.global_transform = Transform3D(Basis.IDENTITY, origin_pos + Vector3.UP * 0.06)
						attack_warning.set_duration(warn_dur)
				_:
					attack_warning = telegraph_script.new()
					attack_warning.name = "NecromancerAttackWarning"
					if attack_count % 2 == 0:
						attack_warning.setup_ring(1.55, Color(0.72, 0.35, 1.0))
						add_child(attack_warning)
						attack_warning.top_level = true
						attack_warning.global_transform = Transform3D(Basis.IDENTITY, (attack_target - Vector3.UP * 0.7) + Vector3.UP * 0.06)
					else:
						attack_warning.setup_sector(11.5, deg_to_rad(18.0 if enraged else 12.0), Color(0.72, 0.35, 1.0))
						add_child(attack_warning)
						attack_warning.top_level = true
						attack_warning.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3.UP * 0.06)
					attack_warning.set_duration(warn_dur)
		Spell.play(self, Spell.CHARGE, global_position + Vector3.UP * 1.25, 2.85, charge_color, warn_dur)
		_warning_state = action
	if is_instance_valid(attack_warning):
		attack_warning.advance(delta)
	for extra in _extra_warnings:
		if is_instance_valid(extra):
			extra.advance(delta)
