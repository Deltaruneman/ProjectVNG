extends RefCounted
## Ranged arcane basic attack actors & emitters for all 9 implement archetypes,
## rendered with exported PixelFX AnimatedSprite3D spritesheets.

const CORE := preload("res://scenes/player/arcane_combat_core.gd")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const COLORS := CORE.COLORS
const ACCENTS := CORE.ACCENTS


static func stage_root(player: Player) -> Node3D:
	return CORE.stage_root(player)


static func deliver_basic_hit(player: Player, enemy: EnemyCharacter, base_damage: float, hit_dir: Vector3, element: String, crit_bonus: float = 0.0, big_hit: bool = false, knockback: float = 0.0) -> bool:
	return CORE.deliver_basic_hit(player, enemy, base_damage, hit_dir, element, crit_bonus, big_hit, knockback)


static func check_ice_pillar_hit(player: Player, point: Vector3, radius: float, hit_dir: Vector3, base_damage: float) -> bool:
	return CORE.check_ice_pillar_hit(player, point, radius, hit_dir, base_damage)


static func spawn_ring_burst(root: Node3D, center: Vector3, radius: float, color: Color, duration: float = 0.28, element: String = "") -> void:
	CORE.spawn_ring_burst(root, center, radius, color, duration, element)


static func spawn_bolt_line(root: Node3D, from: Vector3, to: Vector3, color: Color, width: float = 0.12, duration: float = 0.24) -> void:
	CORE.spawn_bolt_line(root, from, to, color, width, duration)


static func _dist_to_segment_xz(pt: Vector3, a: Vector3, b: Vector3) -> float:
	return CORE.dist_to_segment_xz(pt, a, b)


# =============================================================================
# 1. ARCANE BOLT (Starter Wand) & FROST SHARD (Ice Orb) & HOMING WAVE (Harp)
# =============================================================================
static func fire_arcane_bolt(player: Player, dir: Vector3, damage: float, element: String, beat: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	dir = player.weapon_cast_direction(origin, dir, max_range)
	var proj := _ArcaneProjectile.new()
	proj.volley = volley
	var is_finisher := beat == 2
	var fx_id := "projectiles/orb-" + (element if element in ["fire", "ice", "lightning"] else "white")
	proj.configure(player, dir, 17.5 if not is_finisher else 14.5, max_range, damage * (1.25 if is_finisher else 0.9),
		element, 0.42 if is_finisher else 0.30, 2.2 if is_finisher else 0.0, false, false, false, fx_id, 3.8 if is_finisher else 2.8)
	root.add_child(proj)
	proj.global_position = origin


static func fire_frost_fan(player: Player, dir: Vector3, damage: float, element: String, beat: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	dir = player.weapon_cast_direction(origin, dir, max_range)
	var stored := int(player.get_meta("ice_orb_shards", 0))
	if beat < 2:
		var count := 5 if tier >= 2 else 3
		player.set_meta("ice_orb_shards", mini(4, stored + 1))
		for i in count:
			var frac := (float(i) / float(count - 1) - 0.5) if count > 1 else 0.0
			var shard_dir := dir.rotated(Vector3.UP, frac * deg_to_rad(36.0)).normalized()
			var proj := _ArcaneProjectile.new()
			proj.volley = volley
			proj.configure(player, shard_dir, 18.0, max_range, damage * 0.55, element, 0.30, 0.0, false, false, true, "ice/ice-lance", 2.7)
			root.add_child(proj)
			proj.global_position = origin
	else:
		var shard_count := maxi(2, stored + (2 if tier >= 2 else 1))
		player.set_meta("ice_orb_shards", 0)
		var right := Vector3(-dir.z, 0.0, dir.x).normalized()
		var target_pt := player.get_basic_attack_target_point(max_range)
		for i in shard_count:
			var lateral := (float(i) - float(shard_count - 1) * 0.5) * 0.55
			var aim_dir := target_pt + right * lateral * 0.45 - origin
			aim_dir.y = 0.0
			aim_dir = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else dir
			var proj := _ArcaneProjectile.new()
			proj.volley = volley
			proj.configure(player, aim_dir, 20.5, max_range + 1.5, damage * 0.72, element, 0.36, 0.0, false, false, true, "ice/ice-lance", 3.4)
			root.add_child(proj)
			proj.global_position = origin


static func fire_homing_wave(player: Player, dir: Vector3, damage: float, element: String, beat: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	dir = player.weapon_cast_direction(origin, dir, max_range)
	var pairs := 2 if tier >= 2 else 1
	for i in pairs:
		var offset_ang := (deg_to_rad(-10.0) if i == 0 else deg_to_rad(10.0)) if pairs == 2 else 0.0
		var wave_dir := dir.rotated(Vector3.UP, offset_ang).normalized()
		var proj := _ArcaneProjectile.new()
		proj.volley = volley
		proj.configure(player, wave_dir, 14.5, max_range, damage * (0.95 if beat == 2 else 0.75), element, 0.44, 0.0, true, true, false, "wind/sound-wave", 3.1)
		root.add_child(proj)
		proj.global_position = origin
	if beat == 2:
		CORE.spawn_ring_burst(root, player.global_position + Vector3.UP * 0.35, 3.2, CORE.element_color(element), 0.35, "wind")
		for node: Node in player.get_tree().get_nodes_in_group("enemies"):
			var enemy := node as EnemyCharacter
			if enemy == null or enemy.health <= 0.0:
				continue
			var delta := enemy.global_position - player.global_position
			delta.y = 0.0
			if delta.length() <= 3.2 and delta.length() > 0.05:
				CORE.deliver_basic_hit(player, enemy, damage * 0.55, delta.normalized(), element, 0.0, false, 4.5, volley)
		if tier >= 1 and player.has_method("_apply_timed_buff"):
			player._apply_timed_buff(0.75, 0.0, 1.5)


# =============================================================================
# 2. SUMMON FLYING SWORDS (Lightning Scepter -> projectiles/lightning-sword)
# =============================================================================
static func fire_summon_swords(player: Player, dir: Vector3, damage: float, element: String, beat: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	var count := 1 if beat == 0 else (2 if beat == 1 else (4 if tier >= 2 else 3))
	var right := Vector3(-dir.z, 0.0, dir.x).normalized()
	for i in count:
		var spread := (float(i) / float(count - 1) - 0.5) if count > 1 else 0.0
		var sword := _SummonedSword.new()
		sword.volley = volley
		var spawn_offset := -dir * 0.75 + right * (spread * 1.9) + Vector3.UP * (1.25 + (0.25 if absf(spread) < 0.2 else 0.0))
		sword.configure(player, dir, damage * (0.95 if beat == 2 else 0.82), element, 0.13 + i * 0.055,
			max_range, 1 if beat == 2 else 0, tier)
		root.add_child(sword)
		sword.global_position = origin
		sword.form_up(player.global_position + spawn_offset)


# =============================================================================
# 3. CHAIN ARC LIGHTNING (Lightning Lantern -> lightning/spark-arc + zap-hit)
# =============================================================================
static func fire_chain_arc(player: Player, dir: Vector3, damage: float, element: String, beat: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	var max_jumps := 4 if tier >= 2 else 3
	var jump_radius := 5.2 if tier >= 1 else 4.2
	var falloff := 0.92 if tier >= 1 else 0.82
	var candidates: Array[EnemyCharacter] = []
	for node: Node in player.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyCharacter
		if enemy == null or enemy.health <= 0.0 or not enemy.is_visible_in_tree():
			continue
		var off := enemy.global_position - player.global_position
		if absf(off.y) > 2.2:
			continue
		off.y = 0.0
		if off.length() <= max_range and player.attack_path_clear(origin, enemy.global_position + Vector3.UP * 0.75):
			candidates.append(enemy)
	var first: EnemyCharacter = null
	var best_score := INF
	for e in candidates:
		var off := e.global_position - player.global_position
		off.y = 0.0
		var d := off.length()
		var align := dir.dot(off.normalized()) if d > 0.05 else 1.0
		if align < 0.35:
			continue
		var score := (1.0 - align) * 6.0 + d
		if score < best_score:
			best_score = score
			first = e
	if first == null:
		var end_pt := origin + dir * minf(max_range, 5.5)
		CORE.check_ice_pillar_hit(player, end_pt, 1.0, dir, damage)
		CORE.spawn_bolt_line(root, origin, end_pt, CORE.element_color(element), 0.14, 0.24)
		return
	var hit_list: Array[EnemyCharacter] = [first]
	var current_pt := first.global_position
	while hit_list.size() < max_jumps:
		var next_enemy: EnemyCharacter = null
		var next_dist := jump_radius
		for e in candidates:
			if e in hit_list or e.health <= 0.0:
				continue
			var d := e.global_position.distance_to(current_pt)
			if d < next_dist:
				next_dist = d
				next_enemy = e
		if next_enemy == null:
			break
		hit_list.append(next_enemy)
		current_pt = next_enemy.global_position

	var prev_pt := origin
	var cur_dmg := damage * 0.92
	for idx in hit_list.size():
		var target := hit_list[idx]
		var t_pt := target.global_position + Vector3.UP * 0.85
		CORE.spawn_bolt_line(root, prev_pt, t_pt, CORE.element_color(element) if idx == 0 else CORE.element_accent(element), 0.14, 0.26)
		CORE.deliver_basic_hit(player, target, cur_dmg, t_pt - prev_pt, element, 0.0, idx == 0 and beat == 2, 0.0, volley)
		prev_pt = t_pt
		cur_dmg *= falloff
	if beat == 2 and tier >= 2 and not hit_list.is_empty():
		var last_pt := hit_list[hit_list.size() - 1].global_position + Vector3.UP * 0.35
		CORE.spawn_ring_burst(root, last_pt, 2.5, CORE.element_accent(element), 0.3, "lightning")


# =============================================================================
# 4. CHARGED EXPLOSIVE ORB (Fire Greatstaff -> fire/fireball + small-explosion)
# =============================================================================
static func fire_charged_orb(player: Player, dir: Vector3, damage: float, element: String, stage: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(stage - 1, true)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	dir = player.weapon_cast_direction(origin, dir, max_range)
	var orb := _ExplosiveOrb.new()
	orb.volley = volley
	var spd := 16.0 if stage == 1 else (13.5 if stage == 2 else 11.5)
	var radius := 0.32 if stage == 1 else (0.50 if stage == 2 else 0.72)
	var blast_r := 1.8 if stage == 1 else (3.2 if stage == 2 else 4.4)
	var mult := 0.85 if stage == 1 else (1.75 if stage == 2 else 2.75)
	orb.configure(player, dir, spd, max_range, damage * mult, element, radius, blast_r, stage, tier)
	root.add_child(orb)
	orb.global_position = origin


# =============================================================================
# 5. METEOR RUNE ARTILLERY (Fire Grimoire -> fire/magma-sigil + fire/meteor)
# =============================================================================
static func fire_meteor_rune(player: Player, target_pos: Vector3, damage: float, element: String, beat: int, tier: int) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	CORE.spawn_pixelfx_burst(root, "fire/fire-charge", player.weapon_cast_origin(), 1.7, 2.4, Color.WHITE, 0.25)
	var count := 3 if (beat == 2 and tier >= 2) else 1
	var delay_base := 0.22 if tier >= 1 else 0.28
	var base_r := (2.6 if beat == 2 else 2.0) * (1.15 if tier >= 1 else 1.0)
	for i in count:
		var pos := target_pos
		if count > 1:
			var ang := (TAU * float(i) / float(count)) + randf() * 0.5
			pos += Vector3(cos(ang), 0.0, sin(ang)) * 1.45
		var strike := _MeteorRuneStrike.new()
		strike.volley = volley
		strike.configure(player, pos, base_r, damage * (1.2 if beat == 2 else 0.95), element, delay_base + i * 0.11)
		root.add_child(strike)
		strike.global_position = pos


# =============================================================================
# 6. BOOMERANG WIND CHAKRAM (Wind Chakram Wand -> wind/wind-chakram)
# =============================================================================
static func fire_boomerang_chakram(player: Player, dir: Vector3, damage: float, element: String, beat: int, tier: int, max_range: float) -> void:
	var volley := CORE.Volley.new(beat)
	var root := CORE.stage_root(player)
	if root == null:
		return
	var origin := player.weapon_cast_origin()
	dir = player.weapon_cast_direction(origin, dir, max_range)
	var angles: Array = [deg_to_rad(-16.0), deg_to_rad(16.0)] if beat == 2 else [deg_to_rad(-5.0 if beat == 0 else 5.0)]
	for idx in angles.size():
		var c_dir := dir.rotated(Vector3.UP, float(angles[idx])).normalized()
		var sign_curve := (1.0 if idx == 0 else -1.0) if beat == 2 else (1.0 if beat == 0 else -1.0)
		var chakram := _BoomerangChakram.new()
		chakram.volley = volley
		chakram.configure(player, origin, c_dir, max_range + tier * 0.65, damage * (0.78 if beat == 2 else 0.85), element, sign_curve, tier)
		root.add_child(chakram)
		chakram.global_position = origin


# =============================================================================
# 7. CHANNELED LASER BEAM HELPER (Ice Prism Staff -> ice/cryo-beam)
# =============================================================================
static func create_laser_beam(player: Player, element: String) -> Node3D:
	var root := CORE.stage_root(player)
	if root == null:
		return null
	var beam := _LaserBeamNode.new()
	root.add_child(beam)
	beam.setup(element)
	return beam


static func apply_laser_tick(player: Player, origin: Vector3, dir: Vector3, max_range: float, damage: float, element: String, stage: int, tier: int, can_shatter: bool, volley: CORE.Volley = null) -> bool:
	var end_pt := origin + dir * max_range
	var wall := player.attack_obstruction(origin, end_pt)
	if not wall.is_empty():
		end_pt = wall.position
	var actual_len := origin.distance_to(end_pt)
	var half_w := 0.55 + stage * 0.16 + (0.20 if tier >= 2 else 0.0)
	var mult := 0.42 + stage * 0.18
	var shattered_any := false

	for node: Node in player.get_tree().get_nodes_in_group("arcane_ice_pillars"):
		var pillar := node as Node3D
		if not is_instance_valid(pillar) or pillar.is_queued_for_deletion():
			continue
		if CORE.dist_to_segment_xz(pillar.global_position, origin, end_pt) <= half_w + 0.9:
			if pillar.has_method("on_basic_attack_hit"):
				pillar.call("on_basic_attack_hit", player, dir, damage)

	for node: Node in player.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyCharacter
		if enemy == null or enemy.health <= 0.0 or not enemy.is_visible_in_tree():
			continue
		if absf(enemy.global_position.y - player.global_position.y) > 2.2:
			continue
		if CORE.dist_to_segment_xz(enemy.global_position, origin, end_pt) <= half_w + 0.65:
			if CORE.deliver_basic_hit(player, enemy, damage * mult, dir, element, 0.0, stage >= 3, 0.0, volley):
				enemy.apply_skill_slow(1.2, 0.55)
				if can_shatter and stage >= 3 and tier >= 1 and not shattered_any:
					shattered_any = true
					CORE.spawn_pixelfx_burst(CORE.stage_root(player), "ice/ice-shatter", enemy.global_position + Vector3.UP * 0.06, 3.8, 2.0, Color.WHITE, 1.0, true)
					for other_n: Node in player.get_tree().get_nodes_in_group("enemies"):
						var other := other_n as EnemyCharacter
						if other != null and other != enemy and other.health > 0.0 and other.global_position.distance_to(enemy.global_position) <= 2.8:
							CORE.deliver_basic_hit(player, other, damage * 0.5, other.global_position - enemy.global_position, element, 0.0, false, 3.0, volley)
	if actual_len > 0.4:
		CORE.check_destructible_bodies(player, origin + dir * minf(actual_len, 2.0), 0.75, element)
	return shattered_any


# =============================================================================
# INTERNAL 3D PIXELFX ACTOR CLASSES
# =============================================================================
class _ArcaneProjectile extends Node3D:
	var volley: CORE.Volley
	var _player: Player
	var _dir: Vector3
	var _speed: float
	var _max_dist: float
	var _traveled := 0.0
	var _damage: float
	var _element: String
	var _radius: float
	var _blast_radius: float
	var _pierce: bool
	var _homing: bool
	var _chill: bool
	var _hit_ids: Dictionary = {}
	var _visual: AnimatedSprite3D

	func configure(p: Player, d: Vector3, spd: float, max_d: float, dmg: float, el: String, rad: float, blast: float, pierce: bool, homing: bool, chill: bool, fx_id: String, world_w: float) -> void:
		_player = p
		_dir = Vector3(d.x, 0.0, d.z).normalized()
		_speed = spd
		_max_dist = max_d
		_damage = dmg
		_element = el
		_radius = rad
		_blast_radius = blast
		_pierce = pierce
		_homing = homing
		_chill = chill
		_visual = CORE.make_pixelfx_sprite(fx_id, world_w, 1.5, true, false)
		if _visual != null:
			_visual.top_level = true
			add_child(_visual)

	func _process(_delta: float) -> void:
		CORE.align_directional_sprite(_visual, global_position, _dir)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(_player):
			queue_free()
			return
		if _homing:
			var best: EnemyCharacter = null
			var best_d := 6.0
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e == null or e.health <= 0.0 or _hit_ids.has(e.get_instance_id()):
					continue
				var d := e.global_position.distance_to(global_position)
				if d < best_d:
					best_d = d
					best = e
			if best != null:
				var desired := best.global_position - global_position
				desired.y = 0.0
				if desired.length_squared() > 0.01:
					_dir = _dir.slerp(desired.normalized(), minf(1.0, delta * 5.0)).normalized()

		var step := _dir * (_speed * delta)
		var next_pos := global_position + step
		if not _player.attack_path_clear(global_position, next_pos):
			_explode_and_free()
			return
		global_position = next_pos
		_traveled += step.length()
		CORE.align_directional_sprite(_visual, global_position, _dir)

		CORE.check_destructible_bodies(_player, global_position, _radius + 0.35, _element)
		if CORE.check_ice_pillar_hit(_player, global_position, _radius, _dir, _damage):
			if not _pierce:
				_explode_and_free()
				return

		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as EnemyCharacter
			if enemy == null or enemy.health <= 0.0 or _hit_ids.has(enemy.get_instance_id()):
				continue
			var flat := Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z)
			if flat.length() <= _radius + 0.68 and absf(enemy.global_position.y + 0.75 - global_position.y) <= 1.8:
				_hit_ids[enemy.get_instance_id()] = true
				CORE.deliver_basic_hit(_player, enemy, _damage, _dir, _element, 0.0, _blast_radius > 0.0, 0.0, volley)
				if _chill:
					enemy.apply_skill_slow(1.0, 0.55)
				if not _pierce:
					_explode_and_free()
					return

		if _traveled >= _max_dist:
			_explode_and_free()

	func _explode_and_free() -> void:
		if _blast_radius > 0.0 and is_instance_valid(_player):
			CORE.spawn_ring_burst(CORE.stage_root(_player), global_position, _blast_radius, CORE.element_color(_element), 0.3, _element)
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e == null or e.health <= 0.0 or _hit_ids.has(e.get_instance_id()):
					continue
				if e.global_position.distance_to(global_position) <= _blast_radius:
					CORE.deliver_basic_hit(_player, e, _damage * 0.55, e.global_position - global_position, _element, 0.0, false, 0.0, volley)
		queue_free()


class _SummonedSword extends Node3D:
	var volley: CORE.Volley
	func form_up(at: Vector3) -> void:
		if _player.attack_path_clear(global_position, at):
			create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "global_position", at, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var _player: Player
	var _dir: Vector3
	var _damage: float
	var _element: String
	var _hover_time: float
	var _max_range: float
	var _pierce_left: int
	var _tier: int
	var _flying := false
	var _traveled := 0.0
	var _hit_ids: Dictionary = {}
	var _visual: AnimatedSprite3D

	func configure(p: Player, d: Vector3, dmg: float, el: String, hover: float, max_r: float, pierce: int, tier: int) -> void:
		_player = p
		_dir = Vector3(d.x, 0.0, d.z).normalized()
		_damage = dmg
		_element = el
		_hover_time = hover
		_max_range = max_r
		_pierce_left = pierce
		_tier = tier
		_visual = CORE.make_pixelfx_sprite("projectiles/lightning-sword", 3.3 + tier * 0.25, 1.6, true, false)
		if _visual != null:
			_visual.top_level = true
			add_child(_visual)

	func _process(_delta: float) -> void:
		CORE.align_directional_sprite(_visual, global_position, _dir)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(_player):
			queue_free()
			return
		if not _flying:
			_hover_time -= delta
			var aim_pt := _player.get_basic_attack_target_point(_max_range)
			var to_aim := aim_pt - global_position
			to_aim.y = 0.0
			if to_aim.length_squared() > 0.04:
				_dir = to_aim.normalized()
			CORE.align_directional_sprite(_visual, global_position, _dir)
			if _hover_time <= 0.0:
				_flying = true
			return

		var step := _dir * (21.0 * delta)
		var next_pos := global_position + step
		if not _player.attack_path_clear(global_position, next_pos):
			queue_free()
			return
		global_position = next_pos
		_traveled += step.length()
		CORE.align_directional_sprite(_visual, global_position, _dir)
		CORE.check_destructible_bodies(_player, global_position, 0.48, _element)
		if CORE.check_ice_pillar_hit(_player, global_position, 0.42, _dir, _damage):
			if _pierce_left > 0:
				_pierce_left -= 1
			else:
				queue_free()
				return
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as EnemyCharacter
			if enemy == null or enemy.health <= 0.0 or _hit_ids.has(enemy.get_instance_id()):
				continue
			var flat := Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z)
			if flat.length() <= 0.85 and absf(enemy.global_position.y + 0.85 - global_position.y) <= 1.8:
				_hit_ids[enemy.get_instance_id()] = true
				CORE.deliver_basic_hit(_player, enemy, _damage, _dir, _element, 0.0, _pierce_left > 0, 0.0, volley)
				if _tier >= 2:
					for other_n: Node in get_tree().get_nodes_in_group("enemies"):
						var other := other_n as EnemyCharacter
						if other != null and other != enemy and other.health > 0.0 and other.global_position.distance_to(enemy.global_position) <= 4.0:
							CORE.spawn_bolt_line(CORE.stage_root(_player), enemy.global_position + Vector3.UP * 0.85, other.global_position + Vector3.UP * 0.85, CORE.ACCENTS["lightning"], 0.1, 0.22)
							CORE.deliver_basic_hit(_player, other, _damage * 0.45, other.global_position - enemy.global_position, _element, 0.0, false, 0.0, volley)
							break
				if _pierce_left > 0:
					_pierce_left -= 1
				else:
					queue_free()
					return
		if _traveled >= _max_range + 1.5:
			queue_free()


class _ExplosiveOrb extends Node3D:
	var volley: CORE.Volley
	var _player: Player
	var _dir: Vector3
	var _speed: float
	var _max_range: float
	var _traveled := 0.0
	var _damage: float
	var _element: String
	var _radius: float
	var _blast_r: float
	var _stage: int
	var _tier: int
	var _visual: AnimatedSprite3D

	func configure(p: Player, d: Vector3, spd: float, max_r: float, dmg: float, el: String, rad: float, blast_r: float, stage: int, tier: int) -> void:
		_player = p
		_dir = Vector3(d.x, 0.0, d.z).normalized()
		_speed = spd
		_max_range = max_r
		_damage = dmg
		_element = el
		_radius = rad
		_blast_r = blast_r
		_stage = stage
		_tier = tier
		var world_w := 2.4 if stage == 1 else (3.6 if stage == 2 else 4.8)
		_visual = CORE.make_pixelfx_sprite("fire/fireball", world_w, 1.4, true, false)
		if _visual != null:
			_visual.top_level = true
			add_child(_visual)

	func _process(_delta: float) -> void:
		CORE.align_directional_sprite(_visual, global_position, _dir)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(_player):
			queue_free()
			return
		var step := _dir * (_speed * delta)
		var next_pos := global_position + step
		if not _player.attack_path_clear(global_position, next_pos):
			_detonate()
			return
		global_position = next_pos
		_traveled += step.length()
		CORE.align_directional_sprite(_visual, global_position, _dir)
		if CORE.check_ice_pillar_hit(_player, global_position, _radius, _dir, _damage):
			_detonate()
			return
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var enemy := node as EnemyCharacter
			if enemy == null or enemy.health <= 0.0:
				continue
			var flat := Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z)
			if flat.length() <= _radius + 0.72 and absf(enemy.global_position.y + 0.8 - global_position.y) <= 1.8:
				_detonate()
				return
		if _traveled >= _max_range:
			_detonate()

	func _detonate() -> void:
		if is_instance_valid(_player):
			var root: Node3D = CORE.stage_root(_player)
			var ground_pt := Vector3(global_position.x, _player.global_position.y + 0.08, global_position.z)
			if _stage >= 2:
				CORE.spawn_pixelfx_burst(root, "explosions/small-explosion", ground_pt, _blast_r * 2.1, 2.4, Color.WHITE, 1.4, true)
			CORE.spawn_ring_burst(root, ground_pt + Vector3.UP * 0.1, _blast_r, CORE.COLORS["fire"], 0.34, "fire")
			BattleFX.play_skill_sound(_player, "fire_impact")
			CORE.check_destructible_bodies(_player, global_position, _blast_r, _element)
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e == null or e.health <= 0.0:
					continue
				if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() <= _blast_r + 0.55:
					CORE.deliver_basic_hit(_player, e, _damage, e.global_position - global_position, _element, 0.0, _stage >= 2, _stage * 1.8, volley)
					if _stage >= 2:
						e.apply_skill_burn(_player)
			if _stage >= 2 and _tier >= 1 and is_instance_valid(root):
				var patch := _BurnGroundZone.new()
				patch.configure(_player, _blast_r * 0.72, 2.4, _damage * 0.22)
				root.add_child(patch)
				patch.global_position = ground_pt
			if _stage >= 3 and _tier >= 2 and is_instance_valid(root):
				for i in 3:
					var ang := TAU * float(i) / 3.0 + randf() * 0.5
					var ember_dir := Vector3(cos(ang), 0.0, sin(ang))
					var mini := _ExplosiveOrb.new()
					mini.volley = volley
					mini.configure(_player, ember_dir, 9.5, 2.6, _damage * 0.32, _element, 0.2, 1.5, 1, 0)
					root.add_child(mini)
					mini.global_position = global_position
		queue_free()


class _MeteorRuneStrike extends Node3D:
	var volley: CORE.Volley
	var _player: Player
	var _center: Vector3
	var _radius: float
	var _damage: float
	var _element: String
	var _delay: float

	func configure(p: Player, pos: Vector3, rad: float, dmg: float, el: String, delay: float) -> void:
		_player = p
		_center = pos
		_radius = rad
		_damage = dmg
		_element = el
		_delay = delay
		var sigil := CORE.make_ground_pixelfx_sprite("fire/magma-sigil", rad * 2.0, 2.2, true)
		if sigil != null:
			sigil.position.y = 0.06
			add_child(sigil)

	func _physics_process(delta: float) -> void:
		_delay -= delta
		if _delay <= 0.0:
			if is_instance_valid(_player):
				var root: Node3D = CORE.stage_root(_player)
				CORE.spawn_pixelfx_burst(root, "fire/meteor", _center + Vector3.UP * 0.06, _radius * 2.4, 3.0, Color.WHITE, 1.3, true)
				BattleFX.play_skill_sound(_player, "fire_impact")
				CORE.check_destructible_bodies(_player, _center + Vector3.UP * 0.7, _radius, _element)
				CORE.check_ice_pillar_hit(_player, _center, _radius, Vector3.DOWN, _damage)
				for node: Node in get_tree().get_nodes_in_group("enemies"):
					var e := node as EnemyCharacter
					if e == null or e.health <= 0.0:
						continue
					if Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius + 0.5:
						CORE.deliver_basic_hit(_player, e, _damage, e.global_position - _center, _element, 0.0, true, 0.0, volley)
						e.apply_skill_burn(_player)
			queue_free()


class _BoomerangChakram extends Node3D:
	var volley: CORE.Volley
	var _player: Player
	var _origin: Vector3
	var _dir: Vector3
	var _max_dist: float
	var _damage: float
	var _element: String
	var _curve_sign: float
	var _tier: int
	var _elapsed := 0.0
	var _duration := 0.78
	var _hit_out: Dictionary = {}
	var _hit_back: Dictionary = {}
	var _visual: AnimatedSprite3D

	func configure(p: Player, origin: Vector3, d: Vector3, max_d: float, dmg: float, el: String, curve_sign: float, tier: int) -> void:
		_player = p
		_origin = origin
		_dir = Vector3(d.x, 0.0, d.z).normalized()
		_max_dist = max_d
		_damage = dmg
		_element = el
		_curve_sign = curve_sign
		_tier = tier
		_visual = CORE.make_pixelfx_sprite("wind/wind-chakram", 2.8 + tier * 0.25, 1.8, true, false)
		if _visual != null:
			_visual.top_level = true
			add_child(_visual)

	func _process(_delta: float) -> void:
		var travel_dir := _dir if _elapsed < _duration * 0.5 else -_dir
		CORE.align_directional_sprite(_visual, global_position, travel_dir)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(_player):
			queue_free()
			return
		_elapsed += delta
		var u := clampf(_elapsed / _duration, 0.0, 1.0)
		var apex := _origin + _dir * _max_dist
		var perp := Vector3(-_dir.z, 0.0, _dir.x) * (1.10 * _curve_sign)
		var target_pos: Vector3
		if u < 0.5:
			var k := u * 2.0
			var ease_v := 1.0 - (1.0 - k) * (1.0 - k)
			target_pos = _origin.lerp(apex, ease_v) + perp * sin(k * PI) * 0.6
		else:
			var k := (u - 0.5) * 2.0
			var ease_v := k * k
			var live_home := _player.weapon_cast_origin()
			target_pos = apex.lerp(live_home, ease_v) - perp * sin(k * PI) * 0.5
		global_position = target_pos
		CORE.align_directional_sprite(_visual, global_position, _dir if u < 0.5 else -_dir)

		var hit_dict := _hit_out if u < 0.5 else _hit_back
		CORE.check_destructible_bodies(_player, global_position, 0.65, _element)
		CORE.check_ice_pillar_hit(_player, global_position, 0.65, _dir, _damage)
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var e := node as EnemyCharacter
			if e == null or e.health <= 0.0 or hit_dict.has(e.get_instance_id()):
				continue
			if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() <= 1.25:
				hit_dict[e.get_instance_id()] = true
				CORE.deliver_basic_hit(_player, e, _damage, _dir if u < 0.5 else -_dir, _element, 0.0, false, 0.0, volley)
		if u >= 1.0:
			_player.restore_stamina(3.0 if _tier >= 1 else 2.0)
			queue_free()


class _LaserBeamNode extends Node3D:
	var _sprite: AnimatedSprite3D

	func setup(_element: String) -> void:
		_sprite = CORE.make_pixelfx_sprite("ice/cryo-beam", 1.0, 1.5, true, false)
		if _sprite != null:
			# The solid core starts at (37,60) and ends near x=226. Transparent
			# margin and scattered sparks must not move the beam off the crystal.
			var fs: Array = CORE.get_pixelfx_meta("ice/cryo-beam").get("frameSize", [264, 100])
			_sprite.pixel_size = 1.0 / (226.0 - 37.0)
			_sprite.offset = Vector2(float(fs[0]) * 0.5 - 37.0, 60.0 - float(fs[1]) * 0.5)
			_sprite.render_priority = 2
			add_child(_sprite)

	func update_beam(origin: Vector3, end_pt: Vector3, stage: int, tier: int) -> void:
		if not is_instance_valid(_sprite) or not is_inside_tree():
			return
		var vp := get_viewport()
		if vp == null:
			return
		var camera := vp.get_camera_3d()
		if camera == null:
			return
		# Keep the 3D beam strictly horizontal at origin.y and axially billboarded toward the camera
		# so diagonal/downward aim angles never dip below the floor plane.
		var flat_end := Vector3(end_pt.x, origin.y, end_pt.z)
		var delta := flat_end - origin
		var length := maxf(0.4, delta.length())
		var axis_x := delta.normalized() if delta.length_squared() > 0.0001 else Vector3.RIGHT
		var mid := origin + axis_x * (length * 0.5)
		global_position = origin
		_sprite.global_position = origin
		_sprite.global_basis = CORE.axial_billboard_basis(axis_x, mid, camera)
		var height_scale := (2.4 + stage * 0.65) * (1.15 if tier >= 2 else 1.0)
		_sprite.scale = Vector3(length, height_scale, 1.0)


class _BurnGroundZone extends Node3D:
	var _player: Player
	var _radius: float
	var _life: float
	var _damage: float
	var _tick := 0.45

	func configure(p: Player, rad: float, life: float, dmg: float) -> void:
		_player = p
		_radius = rad
		_life = life
		_damage = dmg
		var sigil := CORE.make_ground_pixelfx_sprite("fire/magma-sigil", rad * 2.0, 1.2, true, Color(1.0, 0.85, 0.75, 0.88))
		if sigil != null:
			sigil.position.y = 0.05
			add_child(sigil)

	func _physics_process(delta: float) -> void:
		_life -= delta
		_tick -= delta
		if _tick <= 0.0 and is_instance_valid(_player):
			_tick = 0.55
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e != null and e.health > 0.0 and Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() <= _radius + 0.4:
					e.apply_skill_burn(_player, _damage, 1.0)
		if _life <= 0.0:
			queue_free()
