extends RefCounted
## Redesigned Element Z skills (active_*_1): tactical spatial setups rendered with PixelFX
## that prime Elemental Marks and synergize with ranged arcane basic attacks + Stamina recovery.

const CORE := preload("res://scenes/player/arcane_combat_core.gd")
const ARCANE := preload("res://scenes/player/arcane_attacks.gd")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")


static func cast_z_skill(player: Player, skill_id: String, aim_dir: Vector3) -> bool:
	var root := CORE.stage_root(player)
	if root == null:
		return false
	var upgraded := GameManager.is_skill_upgraded(skill_id)
	var base_power := player.scaled_skill_damage(player.skill_attack_power())
	# The focus emits the cast while the persistent effect stays at the aimed location.
	CORE.spawn_pixelfx_burst(root, "arcane/mana-burst", player.weapon_cast_origin(), 1.55, 2.4, CORE.element_color(GameManager.weapon_form), 0.24)
	match skill_id:
		"active_wind_1":
			var center := _resolve_target_point(player, aim_dir, 8.5)
			var vortex := _WindVortex.new()
			vortex.configure(player, center, base_power + player.projectile_bonus("wind"), upgraded)
			root.add_child(vortex)
			vortex.global_position = center
		"active_fire_1":
			var center := _resolve_target_point(player, aim_dir, 8.5)
			var sigil := _FireMagmaSigil.new()
			sigil.configure(player, center, base_power + player.projectile_bonus("fire"), upgraded)
			root.add_child(sigil)
			sigil.global_position = center
		"active_ice_1":
			var target := _resolve_target_point(player, aim_dir, 7.5)
			var offset := target - player.global_position
			offset.y = 0.0
			var place := player.global_position + offset.normalized() * clampf(offset.length() * 0.72, 2.0, 5.5) if offset.length() > 0.2 else player.global_position + aim_dir * 2.8
			place.y = player.global_position.y
			for old: Node in player.get_tree().get_nodes_in_group("arcane_ice_pillars"):
				if is_instance_valid(old):
					old.queue_free()
			var pillar := _IceCrystalPillar.new()
			pillar.configure(player, base_power + player.projectile_bonus("ice"), upgraded)
			root.add_child(pillar)
			pillar.global_position = place
			pillar.emit_spawn_burst()
		"active_lightning_1":
			var center := _resolve_target_point(player, aim_dir, 8.5)
			var max_rods := 2 if upgraded else 1
			var existing := player.get_tree().get_nodes_in_group("arcane_lightning_rods")
			while existing.size() >= max_rods:
				var oldest := existing.pop_front() as Node
				if is_instance_valid(oldest):
					oldest.queue_free()
			var rod := _LightningVoltaicRod.new()
			rod.configure(player, base_power + player.projectile_bonus("lightning"), upgraded)
			root.add_child(rod)
			rod.global_position = center
		_:
			return false
	BattleFX.play_skill_sound(player, skill_id)
	BattleFX.skill_release(player, aim_dir, skill_id)
	return true


static func _resolve_target_point(player: Player, aim_dir: Vector3, max_range: float) -> Vector3:
	var pt := player.get_basic_attack_target_point(max_range)
	var origin := player.global_position + Vector3.UP * 0.75
	var check := Vector3(pt.x, origin.y, pt.z)
	var wall := player.attack_obstruction(origin, check)
	if not wall.is_empty():
		var pulled: Vector3 = wall.position + wall.normal * 0.45
		pt = Vector3(pulled.x, player.global_position.y, pulled.z)
	else:
		pt.y = player.global_position.y
	if pt.distance_to(player.global_position) < 0.4:
		pt = player.global_position + Vector3(aim_dir.x, 0.0, aim_dir.z).normalized() * 3.5
	return pt


# =============================================================================
# WIND Z: PHONG XOÁY TỤ ĐIỂM (PixelFX wind/wind-vortex)
# =============================================================================
class _WindVortex extends Node3D:
	var _player: Player
	var _center: Vector3
	var _damage: float
	var _upgraded: bool
	var _radius: float
	var _life: float
	var _pulse_cd := 0.05

	func configure(p: Player, center: Vector3, dmg: float, up: bool) -> void:
		_player = p
		_center = center
		_damage = dmg
		_upgraded = up
		_radius = 4.5 if up else 3.4
		_life = 2.1 if up else 1.6
		var funnel := CORE.make_pixelfx_sprite(BattleFX.skill_effect("wind", "z", "wind/wind-vortex"), _radius * 1.45, 1.5, true, true, Color.WHITE, true)
		if funnel != null:
			funnel.position.y = 0.06
			add_child(funnel)

	func _physics_process(delta: float) -> void:
		_life -= delta
		_pulse_cd -= delta
		if is_instance_valid(_player):
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e == null or e.health <= 0.0:
					continue
				var offset := _center - e.global_position
				offset.y = 0.0
				var dist := offset.length()
				if dist <= _radius and dist > 0.45:
					var pull := offset.normalized() * (3.6 if _upgraded else 2.8)
					e.velocity.x = lerpf(e.velocity.x, pull.x, minf(1.0, delta * 6.0))
					e.velocity.z = lerpf(e.velocity.z, pull.z, minf(1.0, delta * 6.0))
			if _pulse_cd <= 0.0:
				_pulse_cd = 0.55
				for node: Node in get_tree().get_nodes_in_group("enemies"):
					var e := node as EnemyCharacter
					if e == null or e.health <= 0.0:
						continue
					if Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius:
						var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
						if hurt != null:
							hurt.take_damage((_center - e.global_position).normalized(), _damage * 0.45, _player, false, "wind")
							_player._prime_combo(e, "wind")
							_player._gain_rage(6.0)
		if _life <= 0.0:
			if is_instance_valid(_player) and _upgraded:
				CORE.spawn_ring_burst(CORE.stage_root(_player), _center + Vector3.UP * 0.2, _radius, CORE.ACCENTS["wind"], 0.35, "wind")
				for node: Node in get_tree().get_nodes_in_group("enemies"):
					var e := node as EnemyCharacter
					if e != null and e.health > 0.0 and Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius:
						e.apply_skill_stun(0.35)
			queue_free()


# =============================================================================
# FIRE Z: ẤN HỎA NGỤC (PixelFX fire/magma-sigil + fire/flame-pillar)
# =============================================================================
class _FireMagmaSigil extends Node3D:
	var _player: Player
	var _center: Vector3
	var _damage: float
	var _upgraded: bool
	var _radius: float
	var _telegraph := 0.35
	var _erupted := false
	var _burn_life := 3.0
	var _tick_cd := 0.65
	var _secondary_used := false

	func configure(p: Player, center: Vector3, dmg: float, up: bool) -> void:
		_player = p
		_center = center
		_damage = dmg
		_upgraded = up
		_radius = 3.6 if up else 3.0
		var sigil := CORE.make_ground_pixelfx_sprite(BattleFX.skill_effect("fire", "z", "fire/magma-sigil"), _radius * 2.0, 1.6, true)
		if sigil != null:
			sigil.position.y = 0.06
			add_child(sigil)
		add_to_group("arcane_fire_sigils")

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(_player):
			queue_free()
			return
		if not _erupted:
			_telegraph -= delta
			if _telegraph <= 0.0:
				_erupt()
			return
		_burn_life -= delta
		_tick_cd -= delta
		if _tick_cd <= 0.0:
			_tick_cd = 0.75
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				var e := node as EnemyCharacter
				if e != null and e.health > 0.0 and Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius:
					e.apply_skill_burn(_player)
		if _burn_life <= 0.0:
			queue_free()

	func _erupt() -> void:
		_erupted = true
		var root := CORE.stage_root(_player)
		CORE.spawn_pixelfx_burst(root, "fire/flame-pillar", _center + Vector3.UP * 0.06, _radius * 1.65, 2.8, Color.WHITE, 1.5, true)
		CORE.spawn_ring_burst(root, _center + Vector3.UP * 0.1, _radius, CORE.COLORS["fire"], 0.35, "fire")
		BattleFX.play_skill_sound(_player, "fire_impact")
		BattleFX.camera_impulse(self, 0.12, 0.19)
		BattleFX.combat_vibration(26)
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var e := node as EnemyCharacter
			if e == null or e.health <= 0.0:
				continue
			if Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius:
				var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
				if hurt != null:
					var before := e.health
					hurt.take_damage((e.global_position - _center).normalized(), _damage, _player, false, "fire")
					if e.health < before:
						BattleFX.hold_impact_pose(e, 0.06)
					_player._prime_combo(e, "fire")
					e.apply_skill_burn(_player)
					BattleFX.enemy_status(e, "burning", 2.0 if _upgraded else 1.0)
					_player._gain_rage(10.0)

	func trigger_secondary_burst(origin: Vector3) -> void:
		if not _upgraded or _secondary_used or not _erupted or not is_instance_valid(_player):
			return
		if Vector2(origin.x - _center.x, origin.z - _center.z).length() > _radius + 1.2:
			return
		_secondary_used = true
		var root := CORE.stage_root(_player)
		CORE.spawn_pixelfx_burst(root, "fire/flame-pillar", _center + Vector3.UP * 0.06, _radius * 1.85, 3.0, Color.WHITE, 1.3, true)
		CORE.spawn_ring_burst(root, _center + Vector3.UP * 0.12, _radius * 1.15, CORE.ACCENTS["fire"], 0.35, "fire")
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var e := node as EnemyCharacter
			if e != null and e.health > 0.0 and Vector2(e.global_position.x - _center.x, e.global_position.z - _center.z).length() <= _radius * 1.15:
				var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
				if hurt != null:
					hurt.take_damage((e.global_position - _center).normalized(), _damage * 0.75, _player, false, "fire")
					e.apply_skill_burn(_player)


# =============================================================================
# ICE Z: TRỤ TINH THỂ BĂNG (PixelFX ice/ice-crystal + frost-nova + ice-shatter)
# =============================================================================
class _IceCrystalPillar extends StaticBody3D:
	var _player: Player
	var _damage: float
	var _upgraded: bool
	var _hits_left: int
	var _life: float
	var _hit_cooldown := 0.0

	func configure(p: Player, dmg: float, up: bool) -> void:
		_player = p
		_damage = dmg
		_upgraded = up
		_hits_left = 2 if up else 1
		_life = 4.5 if up else 3.5
		add_to_group("arcane_ice_pillars")
		collision_layer = 1
		collision_mask = 0
		var col_shape := CollisionShape3D.new()
		var cyl_shape := CylinderShape3D.new()
		cyl_shape.radius = 0.65
		cyl_shape.height = 1.8
		col_shape.shape = cyl_shape
		col_shape.position.y = 0.9
		add_child(col_shape)

		var crystal := CORE.make_pixelfx_sprite(BattleFX.skill_effect("ice", "z", "ice/ice-crystal"), 2.9, 1.35, true, true, Color.WHITE, true)
		if crystal != null:
			crystal.position.y = 0.06
			add_child(crystal)

	func emit_spawn_burst() -> void:
		if not is_instance_valid(_player):
			return
		CORE.spawn_ring_burst(CORE.stage_root(_player), global_position + Vector3.UP * 0.1, 3.2, CORE.COLORS["ice"], 0.35, "ice")
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			var e := node as EnemyCharacter
			if e == null or e.health <= 0.0:
				continue
			if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() <= 3.2:
				var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
				if hurt != null:
					hurt.take_damage((e.global_position - global_position).normalized(), _damage * 0.85, _player, false, "ice")
					e.apply_skill_slow(2.0 + _player.elemental_status_duration_bonus(true), 0.5)
					BattleFX.enemy_status(e, "slowed", 2.0)
					_player._prime_combo(e, "ice")
					_player._gain_rage(10.0)

	func _physics_process(delta: float) -> void:
		_life -= delta
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
		if _life <= 0.0:
			queue_free()

	func on_basic_attack_hit(player: Player, hit_dir: Vector3, basic_damage: float) -> void:
		if _hit_cooldown > 0.0 or is_queued_for_deletion():
			return
		_hit_cooldown = 0.22
		_hits_left -= 1
		var root := CORE.stage_root(player)
		if _hits_left > 0:
			var base_d := Vector3(hit_dir.x, 0.0, hit_dir.z)
			base_d = base_d.normalized() if base_d.length_squared() > 0.01 else player.forward()
			for i in 3:
				var d := base_d.rotated(Vector3.UP, deg_to_rad(-24.0 + i * 24.0)).normalized()
				var proj := ARCANE._ArcaneProjectile.new()
				proj.configure(player, d, 18.0, 7.5, maxf(_damage * 0.7, basic_damage * 0.8), "ice", 0.32, 0.0, false, false, true, "ice/ice-lance", 2.8)
				root.add_child(proj)
				proj.global_position = global_position + Vector3.UP * 0.9 + d * 0.75
			CORE.spawn_pixelfx_burst(root, "ice/snowflake-burst", global_position + Vector3.UP * 0.65, 2.8, 2.2, Color.WHITE, 0.9)
		else:
			CORE.spawn_pixelfx_burst(root, "ice/ice-shatter", global_position + Vector3.UP * 0.06, 4.4, 2.0, Color.WHITE, 1.1, true)
			BattleFX.play_skill_sound(player, "active_ice_2")
			BattleFX.camera_impulse(self, 0.115, 0.125)
			BattleFX.combat_vibration(22)
			for i in 6:
				var ang := TAU * float(i) / 6.0
				var d := Vector3(cos(ang), 0.0, sin(ang))
				var proj := ARCANE._ArcaneProjectile.new()
				proj.configure(player, d, 17.5, 6.5, maxf(_damage * 0.85, basic_damage), "ice", 0.34, 0.0, false, false, true, "ice/ice-lance", 2.9)
				root.add_child(proj)
				proj.global_position = global_position + Vector3.UP * 0.85 + d * 0.7
			queue_free()


# =============================================================================
# LIGHTNING Z: CỘT THU LÔI (PixelFX lightning/tesla-coil + spark-arc + zap-hit)
# =============================================================================
class _LightningVoltaicRod extends Node3D:
	var _player: Player
	var _damage: float
	var _upgraded: bool
	var _life: float
	var _zap_cd := 0.08
	var _amp_cd := 0.0
	var _first_zap := true

	func configure(p: Player, dmg: float, up: bool) -> void:
		_player = p
		_damage = dmg
		_upgraded = up
		_life = 5.5 if up else 4.5
		add_to_group("arcane_lightning_rods")
		var coil := CORE.make_pixelfx_sprite(BattleFX.skill_effect("lightning", "z", "lightning/tesla-coil"), 4.2, 1.4, true, true, Color.WHITE, true)
		if coil != null:
			coil.position.y = 0.06
			add_child(coil)

	func _physics_process(delta: float) -> void:
		_life -= delta
		_zap_cd -= delta
		_amp_cd = maxf(0.0, _amp_cd - delta)
		if _zap_cd <= 0.0 and is_instance_valid(_player):
			_zap_cd = 1.0
			var root := CORE.stage_root(_player)
			var zapped := 0
			for node: Node in get_tree().get_nodes_in_group("enemies"):
				if zapped >= 3:
					break
				var e := node as EnemyCharacter
				if e == null or e.health <= 0.0:
					continue
				if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() <= 4.5:
					CORE.spawn_bolt_line(root, global_position + Vector3.UP * 1.45, e.global_position + Vector3.UP * 0.85, CORE.ACCENTS["lightning"], 0.11, 0.24)
					CORE.spawn_pixelfx_burst(root, "lightning/zap-hit", e.global_position + Vector3.UP * 0.85, 2.2, 1.8, Color.WHITE, 0.55)
					var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt != null:
						var before := e.health
						hurt.take_damage((e.global_position - global_position).normalized(), _damage * 0.55, _player, false, "lightning")
						if _first_zap and e.health < before:
							_first_zap = false
							BattleFX.camera_impulse(e, 0.095, 0.105)
							BattleFX.hold_impact_pose(e, 0.035)
						_player._prime_combo(e, "lightning")
						e.apply_skill_stun(0.25)
						BattleFX.enemy_status(e, "electrified", 0.35)
						_player._gain_rage(6.0)
					zapped += 1
			if _upgraded:
				for other_node: Node in get_tree().get_nodes_in_group("arcane_lightning_rods"):
					var other := other_node as Node3D
					if other == self or not is_instance_valid(other) or other.get_instance_id() < get_instance_id():
						continue
					if other.global_position.distance_to(global_position) <= 8.5:
						CORE.spawn_bolt_line(root, global_position + Vector3.UP * 1.3, other.global_position + Vector3.UP * 1.3, CORE.ACCENTS["lightning"], 0.16, 0.38)
						for e_n: Node in get_tree().get_nodes_in_group("enemies"):
							var e := e_n as EnemyCharacter
							if e != null and e.health > 0.0 and CORE.dist_to_segment_xz(e.global_position, global_position, other.global_position) <= 0.9:
								var hurt := e.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
								if hurt != null:
									hurt.take_damage(Vector3.UP, _damage * 0.65, _player, false, "lightning")
									e.apply_skill_stun(0.3)
		if _life <= 0.0:
			queue_free()

	func on_amplified_hit(player: Player, source_enemy: EnemyCharacter, chain_dmg: float) -> void:
		if _amp_cd > 0.0 or not is_instance_valid(player):
			return
		_amp_cd = 0.28
		var root := CORE.stage_root(player)
		CORE.spawn_bolt_line(root, global_position + Vector3.UP * 1.45, source_enemy.global_position + Vector3.UP * 0.85, CORE.ACCENTS["lightning"], 0.1, 0.22)
		var chained := 0
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if chained >= 2:
				break
			var other := node as EnemyCharacter
			if other == null or other == source_enemy or other.health <= 0.0:
				continue
			if other.global_position.distance_to(global_position) <= 4.8:
				CORE.spawn_bolt_line(root, global_position + Vector3.UP * 1.45, other.global_position + Vector3.UP * 0.85, CORE.COLORS["lightning"], 0.1, 0.22)
				var hurt := other.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
				if hurt != null:
					hurt.take_damage((other.global_position - global_position).normalized(), chain_dmg, player, false, "lightning")
				chained += 1
