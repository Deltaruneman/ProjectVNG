extends EnemyCharacter
## Tower of Gravity enemies built around gravitational Pull, Push, and Orbital Meteor drops.

signal defeated

const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const SHEETS := [
	preload("res://levels/level_1/orbit_art/grav_puller.png"),
	preload("res://levels/level_1/orbit_art/grav_pusher.png"),
	preload("res://levels/level_1/orbit_art/grav_meteor.png"),
]

enum Kind { PULLER, PUSHER, METEOR }

@export_enum("Vortex Core", "Repulsor Golem", "Meteor Acolyte") var kind := 0
@export var territory := Rect2(42, 34, 40, 32)
@export var deck_y := 10.0
@export var blink_a := Vector3(52, 10, 44)
@export var blink_b := Vector3(72, 10, 56)
@export_range(0.75, 1.8) var cast_seconds := 1.15

const PULL_OUTER_RADIUS := 4.9
const PULL_INNER_RADIUS := 2.35
const PUSH_RING_RADIUS := 3.45
const PUSH_LANE_LENGTH := 5.8
const PUSH_LANE_WIDTH := 2.15
const METEOR_RADIUS := 2.2

var _frames: Array[AtlasTexture] = []
var _elapsed := 0.0
var _rest := 0.75
var cast_offset := 0.0
var _cast := 0.0
var _casting := false
var _flash := 0.0
var _target := Vector3.ZERO
var _axis := Vector3.FORWARD
var _hero: Player
var _fx_nodes: Array[Node] = []
var _marks: Array[MeshInstance3D] = []
var _meteor_visual: Sprite3D
var _push_vel := Vector3.ZERO
var _push_time := 0.0


func _ready() -> void:
	damage_stagger_enabled = false
	_frames = GVFX.animation_frames(SHEETS[clampi(kind, 0, 2)], 4, 3)
	set_meta("health_bar_top", [2.15, 2.28, 2.22][clampi(kind, 0, 2)])
	super._ready()
	var visual_width: float = [2.75, 2.95, 2.85][clampi(kind, 0, 2)]
	sprite.pixel_size = visual_width / float(_frames[0].get_width())
	sprite.texture = _frames[0]
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.shaded = false
	var parent_stage := get_parent()
	if parent_stage != null and "player" in parent_stage:
		_hero = parent_stage.player


func _physics_process(delta: float) -> void:
	if _push_time > 0.0 and is_instance_valid(_hero):
		_push_time = maxf(0.0, _push_time - delta)
		GVFX.apply_gravity_shift(_hero, _push_vel * delta, territory)
		_push_vel = _push_vel.lerp(Vector3.ZERO, minf(1.0, delta * 7.5))

	if health <= 0.0:
		_elapsed += delta
		sprite.texture = _frames[8 + mini(3, int(_elapsed * 5.2))]
		if _elapsed >= 0.82:
			queue_free()
		return
	if is_skill_frozen() or _skill_stun_running:
		return
	if not is_instance_valid(_hero):
		return
	if _hero.time_core.active:
		return

	_elapsed += delta
	_flash = maxf(0.0, _flash - delta)
	var hit_tint := Color("ff78b8") if kind != Kind.PUSHER else Color("9ef5ff")
	sprite.modulate = hit_tint if _flash > 0.0 else Color.WHITE
	sprite.position.y = 1.34 + 0.10 * sin(_elapsed * 3.8 + cast_offset)

	var p := _hero.global_position
	var on_deck := territory.has_point(Vector2(p.x, p.z)) and absf(p.y - deck_y) <= 4.5
	if _hero.health <= 0.0 or _hero.is_talking or not on_deck:
		_clear_cast()
		_rest = 0.75 + cast_offset
		found_player = null
		sprite.texture = _frames[[0, 1, 2, 3, 2, 1][int(_elapsed * 6.5) % 6]]
		return

	found_player = _hero
	if _casting:
		_update_cast(delta, p)
		return

	sprite.texture = _frames[[0, 1, 2, 3, 2, 1][int(_elapsed * 7.5) % 6]]
	var before := _rest
	_rest -= delta
	if before >= 1.15 and _rest < 1.15:
		var pad := blink_a if position.distance_to(blink_a) > position.distance_to(blink_b) else blink_b
		if p.distance_to(pad) > 2.2:
			GVFX.burst(get_parent(), global_position + Vector3.UP * 0.5, 3.2, GVFX.PUSH_COLOR if kind == Kind.PUSHER else GVFX.PULL_COLOR)
			position = Vector3(pad.x, deck_y, pad.z)
	if _rest <= 0.0:
		_begin_cast(p)


func _begin_cast(p: Vector3) -> void:
	_clear_cast()
	_casting = true
	_cast = 0.0
	var container := get_parent() as Node3D
	match kind:
		Kind.PULLER:
			_target = Vector3(global_position.x, deck_y, global_position.z)
			_marks.append(GVFX.mark(container, _target, Vector2.ONE * PULL_OUTER_RADIUS * 2.0, true, GVFX.PULL_COLOR))
			_marks.append(GVFX.mark(container, _target, Vector2.ONE * PULL_INNER_RADIUS * 2.0, true, GVFX.DANGER_COLOR))
			_fx_nodes.append(GVFX.vortex(container, _target, PULL_OUTER_RADIUS * 2.1, GVFX.PULL_COLOR, cast_seconds + 0.2, true))
			GVFX.charge(self, global_position + Vector3.UP * 1.4, 2.8, GVFX.PULL_COLOR, cast_seconds)
		Kind.PUSHER:
			_target = Vector3(global_position.x, deck_y, global_position.z)
			_axis = (p - global_position).slide(Vector3.UP).normalized()
			if _axis.is_zero_approx():
				_axis = Vector3.FORWARD
			_marks.append(GVFX.mark(container, _target, Vector2.ONE * PUSH_RING_RADIUS * 2.0, true, GVFX.PUSH_COLOR))
			var lane_center := _target + _axis * (PUSH_LANE_LENGTH * 0.5)
			_marks.append(GVFX.mark(container, lane_center, Vector2(PUSH_LANE_LENGTH, PUSH_LANE_WIDTH), false, GVFX.PUSH_COLOR, atan2(-_axis.z, _axis.x)))
			GVFX.charge(self, global_position + Vector3.UP * 1.4, 3.0, GVFX.PUSH_COLOR, cast_seconds)
		Kind.METEOR:
			var clamped := Vector2(
				clampf(p.x, territory.position.x + 1.8, territory.end.x - 1.8),
				clampf(p.z, territory.position.y + 1.8, territory.end.y - 1.8)
			)
			_target = Vector3(clamped.x, deck_y, clamped.y)
			_marks.append(GVFX.mark(container, _target, Vector2.ONE * METEOR_RADIUS * 2.0, true, GVFX.DANGER_COLOR))
			_meteor_visual = GVFX.meteor_sprite(container, 2, _target + Vector3(1.6, 8.8, -1.2), 2.8)
			_fx_nodes.append(_meteor_visual)
			GVFX.charge(self, global_position + Vector3.UP * 1.5, 2.8, GVFX.PULL_COLOR, cast_seconds)


func _update_cast(delta: float, p: Vector3) -> void:
	_cast += delta
	var t := clampf(_cast / cast_seconds, 0.0, 1.0)
	sprite.texture = _frames[4 + mini(3, int(t * 4.0))]
	for m in _marks:
		if is_instance_valid(m):
			m.mesh.material.set_shader_parameter("progress", t)

	match kind:
		Kind.PULLER:
			var to_center := (_target - p).slide(Vector3.UP)
			var dist := to_center.length()
			if dist > 0.75 and dist <= PULL_OUTER_RADIUS:
				var pull_dir := to_center / dist
				GVFX.apply_gravity_shift(_hero, pull_dir * 3.15 * delta, territory)
		Kind.METEOR:
			var to_drop := (_target - p).slide(Vector3.UP)
			var dist := to_drop.length()
			if dist > 0.6 and dist <= METEOR_RADIUS * 1.75:
				GVFX.apply_gravity_shift(_hero, (to_drop / dist) * 1.65 * delta, territory)
			if is_instance_valid(_meteor_visual):
				var drop_t := pow(t, 1.8)
				_meteor_visual.global_position = (_target + Vector3(1.6, 8.8, -1.2)).lerp(_target + Vector3.UP * 0.75, drop_t)

	if _cast < cast_seconds:
		return

	_resolve_cast(p)
	_clear_cast()
	_rest = 1.75


func _resolve_cast(p: Vector3) -> void:
	var container := get_parent() as Node3D
	var airborne := p.y > deck_y + 2.5
	match kind:
		Kind.PULLER:
			GVFX.slam(container, _target, 5.2, GVFX.PULL_COLOR, 0.58)
			GVFX.burst(container, _target, 5.6, GVFX.PULL_COLOR)
			if not airborne and Vector2(p.x - _target.x, p.z - _target.z).length() <= PULL_INNER_RADIUS:
				_deal_damage(p, _target)
		Kind.PUSHER:
			GVFX.slam(container, _target, 6.2, GVFX.PUSH_COLOR, 0.55)
			GVFX.burst(container, _target + _axis * 2.2, 5.4, GVFX.PUSH_COLOR)
			var offset := (p - _target).slide(Vector3.UP)
			var in_ring := offset.length() <= PUSH_RING_RADIUS
			var along := offset.dot(_axis)
			var across := absf(offset.dot(_axis.cross(Vector3.UP)))
			var in_lane := along >= -0.4 and along <= PUSH_LANE_LENGTH and across <= PUSH_LANE_WIDTH * 0.5
			if not airborne and (in_ring or in_lane):
				var push_dir := offset.normalized() if in_ring and not offset.is_zero_approx() else _axis
				_push_vel = push_dir * 12.0
				_push_time = 0.28
				_deal_damage(p, _target)
		Kind.METEOR:
			GVFX.slam(container, _target, 5.5, GVFX.PULL_COLOR, 0.62)
			GVFX.burst(container, _target, 5.8, GVFX.GOLD_COLOR)
			var offset := (p - _target).slide(Vector3.UP)
			if not airborne and offset.length() <= METEOR_RADIUS:
				var push_dir := offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
				_push_vel = push_dir * 7.2
				_push_time = 0.20
				_deal_damage(p, _target)


func _deal_damage(p: Vector3, source: Vector3) -> void:
	var dir := (p - source).slide(Vector3.UP).normalized()
	if dir.is_zero_approx():
		dir = Vector3.BACK
	var hurt := _hero.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt != null:
		hurt.take_damage(dir, attack_damage, self)


func _clear_cast() -> void:
	_casting = false
	for m in _marks:
		if is_instance_valid(m):
			m.queue_free()
	_marks.clear()
	for fx in _fx_nodes:
		if is_instance_valid(fx):
			fx.queue_free()
	_fx_nodes.clear()
	_meteor_visual = null


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func take_damage(damage: float) -> void:
	if health <= 0.0 or invincible:
		return
	super.take_damage(damage)
	_flash = 0.13
	if health <= 0.0:
		_clear_cast()
		_elapsed = 0.0
		$CollisionShape3D.set_deferred("disabled", true)
		$Direction/HurtArea3D.set_deferred("collision_layer", 0)
		defeated.emit()


func _exit_tree() -> void:
	_clear_cast()
