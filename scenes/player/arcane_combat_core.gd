extends RefCounted
## Shared combat, 3D PixelFX rendering, and geometry helpers for ranged arcane basic attacks and Z skills.

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const COLORS := {
	"lightning": Color("c084fc"),
	"fire": Color("fb923c"),
	"ice": Color("38bdf8"),
	"wind": Color("4ade80"),
	"": Color("93c5fd"),
}
const ACCENTS := {
	"lightning": Color("facc15"),
	"fire": Color("fde047"),
	"ice": Color("e0f2fe"),
	"wind": Color("bbf7d0"),
	"": Color("fef08a"),
}


static func element_color(element: String) -> Color:
	return COLORS.get(element, COLORS[""]) as Color


static func element_accent(element: String) -> Color:
	return ACCENTS.get(element, ACCENTS[""]) as Color


static func stage_root(player: Player) -> Node3D:
	var parent := player.get_parent() as Node3D
	if is_instance_valid(parent):
		return parent
	return player.get_tree().current_scene as Node3D


static func load_pixelfx_frames(effect_id: String) -> SpriteFrames:
	return BattleFX._load_pixelfx_frames(effect_id)


static func get_pixelfx_meta(effect_id: String) -> Dictionary:
	BattleFX._load_pixelfx_frames(effect_id)
	return BattleFX._pixel_frames_cache.get(effect_id + ":metadata", {}) as Dictionary


static func make_pixelfx_sprite(effect_id: String, world_width: float, speed_scale: float = 1.25, force_loop: bool = false, billboard_upright: bool = true, tint: Color = Color.WHITE, ground_anchored: bool = false) -> AnimatedSprite3D:
	var frames := load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var meta := get_pixelfx_meta(effect_id)
	var frame_size: Array = meta.get("frameSize", [64, 64])
	var pivot: Array = meta.get("pivot", [float(frame_size[0]) * 0.5, float(frame_size[1]) * 0.5])
	var sprite := AnimatedSprite3D.new()
	if force_loop and not frames.get_animation_loop("default"):
		var dup := frames.duplicate(false) as SpriteFrames
		dup.set_animation_loop("default", true)
		sprite.sprite_frames = dup
	else:
		sprite.sprite_frames = frames
	sprite.pixel_size = world_width / maxf(1.0, float(frame_size[0]))
	var offset_y := float(frame_size[1]) * 0.5 if ground_anchored else (float(pivot[1]) - float(frame_size[1]) * 0.5)
	sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), offset_y)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.double_sided = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = tint
	sprite.speed_scale = speed_scale
	if billboard_upright:
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.play("default")
	return sprite


static func make_ground_pixelfx_sprite(effect_id: String, world_diameter: float, speed_scale: float = 1.4, force_loop: bool = true, tint: Color = Color.WHITE, aspect_unflatten: float = 1.40) -> AnimatedSprite3D:
	var frames := load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var meta := get_pixelfx_meta(effect_id)
	var frame_size: Array = meta.get("frameSize", [136, 100])
	var pivot: Array = meta.get("pivot", [float(frame_size[0]) * 0.5, float(frame_size[1]) * 0.5])
	var sprite := AnimatedSprite3D.new()
	if force_loop and not frames.get_animation_loop("default"):
		var dup := frames.duplicate(false) as SpriteFrames
		dup.set_animation_loop("default", true)
		sprite.sprite_frames = dup
	else:
		sprite.sprite_frames = frames
	sprite.pixel_size = world_diameter / maxf(1.0, float(frame_size[0]) * 0.82)
	sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.double_sided = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sprite.scale = Vector3(1.0, aspect_unflatten, 1.0)
	sprite.render_priority = 0
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = tint
	sprite.speed_scale = speed_scale
	sprite.play("default")
	return sprite


static func axial_billboard_basis(axis_x: Vector3, world_anchor: Vector3, camera: Camera3D) -> Basis:
	var x := axis_x.normalized() if axis_x.length_squared() > 0.0001 else Vector3.RIGHT
	var to_cam := camera.global_position - world_anchor
	var y := to_cam.cross(x)
	if y.length_squared() < 0.0001:
		y = camera.global_basis.y
		y = (y - x * y.dot(x))
	y = y.normalized() if y.length_squared() > 0.0001 else Vector3.UP
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


static func align_directional_sprite(sprite: AnimatedSprite3D, world_pos: Vector3, direction: Vector3) -> void:
	if not is_instance_valid(sprite) or not sprite.is_inside_tree():
		return
	var vp := sprite.get_viewport()
	if vp == null:
		return
	var camera := vp.get_camera_3d()
	if camera == null:
		return
	var flat_dir := Vector3(direction.x, 0.0, direction.z)
	if flat_dir.length_squared() < 0.0001:
		flat_dir = Vector3.RIGHT
	sprite.global_position = world_pos
	sprite.global_basis = axial_billboard_basis(flat_dir, world_pos, camera)


static func spawn_pixelfx_burst(root: Node3D, effect_id: String, pos: Vector3, world_width: float, speed_scale: float = 1.45, tint: Color = Color.WHITE, max_duration: float = 1.6, ground_anchored: bool = false) -> void:
	if not is_instance_valid(root):
		return
	var burst := _PixelFXBurstNode.new()
	root.add_child(burst)
	burst.global_position = pos
	burst.setup(effect_id, world_width, speed_scale, tint, max_duration, ground_anchored)


static func spawn_ring_burst(root: Node3D, center: Vector3, radius: float, color: Color, _duration: float = 0.28, element: String = "") -> void:
	if not is_instance_valid(root):
		return
	var effect_id := "arcane/mana-burst"
	var speed := 1.8
	var tint := Color.WHITE
	match element:
		"fire":
			effect_id = "fire/fire-ring"
			speed = 2.6
		"ice":
			effect_id = "ice/frost-nova"
			speed = 2.4
		"wind":
			effect_id = "wind/upgrade-gust"
			speed = 1.6
		"lightning":
			effect_id = "lightning/thunderclap"
			speed = 2.2
		_:
			tint = color.lightened(0.35)
	BattleFX._burst(root, effect_id, center, maxf(1.2, radius * 1.05), speed, tint)


static func spawn_bolt_line(root: Node3D, from: Vector3, to: Vector3, color: Color, _width: float = 0.12, duration: float = 0.24) -> void:
	if not is_instance_valid(root):
		return
	var arc := _PixelFXArcNode.new()
	root.add_child(arc)
	arc.setup(from, to, color, duration)


## One instance per release, shared by every projectile, bounce and tick.
## The player may already be casting the next beat when the first hit lands.
class Volley:
	var beat: int
	var confirmed := false
	var charged: bool

	func _init(index: int, is_charge := false) -> void:
		beat = clampi(index, 0, 2)
		charged = is_charge

	func confirm(player: Player, enemy: EnemyCharacter, critical: bool) -> void:
		if confirmed:
			return
		confirmed = true
		var strength: float = [0.038, 0.058, 0.094][beat]
		var duration: float = [0.08, 0.10, 0.15][beat]
		if charged and beat == 2:
			strength = 0.13
			duration = 0.22
		BattleFX.camera_impulse(enemy, maxf(0.105, strength) if critical else strength, maxf(0.16, duration) if critical else duration)
		if beat == 2 or critical:
			BattleFX.hold_impact_pose(enemy, 0.05 if critical else 0.04)
			BattleFX.combat_vibration(24 if critical else 18)
			if not charged:
				BattleFX.play_skill_sound(player, "heavy_contact", -0.10 if critical else 0.0)


static func deliver_basic_hit(player: Player, enemy: EnemyCharacter, base_damage: float, hit_dir: Vector3, element: String, crit_bonus: float = 0.0, big_hit: bool = false, knockback: float = 0.0, volley: Volley = null) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy.health <= 0.0:
		return false
	var hurt_area := enemy.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt_area == null:
		return false

	var near_rod: Node3D = null
	var tree := player.get_tree()
	if tree != null:
		for rod_node: Node in tree.get_nodes_in_group("arcane_lightning_rods"):
			var rod := rod_node as Node3D
			if is_instance_valid(rod) and rod.global_position.distance_to(enemy.global_position) <= 4.8:
				near_rod = rod
				crit_bonus += 0.10
				break

	var is_crit := randf() < minf(0.55, player.melee_crit_chance() + crit_bonus)
	var dmg := base_damage * (2.0 if is_crit else 1.0)
	dmg = player.potion_normal_attack_damage(dmg)
	dmg = float(player._combo_contact_damage(hurt_area, dmg))

	var dir := Vector3(hit_dir.x, 0.0, hit_dir.z)
	if dir.length_squared() < 0.001:
		dir = player.forward()
	dir = dir.normalized()

	var before_hp := enemy.health
	hurt_area.take_damage(dir, dmg, player, is_crit, element)
	if not is_instance_valid(enemy) or enemy.health >= before_hp:
		return false

	if volley != null:
		volley.confirm(player, enemy, is_crit)
	player.basic_attack_landed.emit(enemy)
	player._melee_combo(hurt_area)
	player._try_blood_charm_heal()
	player._gain_rage(Player.NORMAL_HIT_RAGE)
	var normal_el := player.get_normal_attack_element()
	if normal_el != "":
		player.apply_normal_attack_element(enemy, normal_el)
	if is_crit:
		player.on_melee_critical(enemy.global_position + Vector3.UP * 0.85)
	if knockback > 0.0 and is_instance_valid(enemy) and enemy.health > 0.0:
		enemy.velocity.x += dir.x * knockback
		enemy.velocity.z += dir.z * knockback

	BattleFX.melee_contact(player, enemy.global_position + Vector3.UP * 0.8, element, dir, big_hit or is_crit or (volley != null and volley.beat == 2))
	if element == "lightning":
		spawn_pixelfx_burst(stage_root(player), "lightning/zap-hit", enemy.global_position + Vector3.UP * 0.85, 2.2, 1.8, Color.WHITE, 0.55)

	if is_instance_valid(near_rod) and near_rod.has_method("on_amplified_hit"):
		near_rod.call("on_amplified_hit", player, enemy, base_damage * 0.45)

	return true


static func check_ice_pillar_hit(player: Player, point: Vector3, radius: float, hit_dir: Vector3, base_damage: float) -> bool:
	var tree := player.get_tree()
	if tree == null:
		return false
	for node: Node in tree.get_nodes_in_group("arcane_ice_pillars"):
		var pillar := node as Node3D
		if not is_instance_valid(pillar) or pillar.is_queued_for_deletion():
			continue
		var flat := Vector2(pillar.global_position.x - point.x, pillar.global_position.z - point.z)
		if flat.length() <= radius + 0.95 and absf(pillar.global_position.y - point.y) <= 2.2:
			if pillar.has_method("on_basic_attack_hit"):
				pillar.call("on_basic_attack_hit", player, hit_dir, base_damage)
			return true
	return false


static func check_destructible_bodies(player: Player, point: Vector3, radius: float, element: String) -> void:
	var space := player.get_world_3d().direct_space_state
	if space == null:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collision_mask = 32
	for hit: Dictionary in space.intersect_shape(query, 6):
		var body := hit.get("collider") as Node3D
		if is_instance_valid(body) and body.has_method("destroy_by_melee"):
			if body.destroy_by_melee():
				BattleFX.melee_contact(player, point, element, player.forward(), false)


static func dist_to_segment_xz(pt: Vector3, a: Vector3, b: Vector3) -> float:
	var p := Vector2(pt.x, pt.z)
	var v := Vector2(a.x, a.z)
	var w := Vector2(b.x, b.z)
	var seg := w - v
	var len_sq := seg.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(v)
	var t := clampf((p - v).dot(seg) / len_sq, 0.0, 1.0)
	return p.distance_to(v + seg * t)


class _PixelFXBurstNode extends Node3D:
	var _sprite: AnimatedSprite3D
	var _life := 1.0

	func setup(effect_id: String, world_width: float, speed_scale: float, tint: Color, max_duration: float, ground_anchored: bool = false) -> void:
		_life = max_duration
		var frames := BattleFX._load_pixelfx_frames(effect_id)
		if frames == null:
			queue_free()
			return
		var meta: Dictionary = BattleFX._pixel_frames_cache.get(effect_id + ":metadata", {}) as Dictionary
		var frame_size: Array = meta.get("frameSize", [64, 64])
		var pivot: Array = meta.get("pivot", [float(frame_size[0]) * 0.5, float(frame_size[1]) * 0.5])
		var sp := AnimatedSprite3D.new()
		var dup := frames.duplicate(false) as SpriteFrames
		dup.set_animation_loop("default", false)
		sp.sprite_frames = dup
		sp.pixel_size = world_width / maxf(1.0, float(frame_size[0]))
		var offset_y := float(frame_size[1]) * 0.5 if ground_anchored else (float(pivot[1]) - float(frame_size[1]) * 0.5)
		sp.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), offset_y)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.shaded = false
		sp.no_depth_test = false
		sp.double_sided = true
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.modulate = tint
		sp.speed_scale = speed_scale
		add_child(sp)
		_sprite = sp
		sp.animation_finished.connect(queue_free)
		sp.play("default")

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()


class _PixelFXArcNode extends Node3D:
	var _from: Vector3
	var _to: Vector3
	var _life := 0.24
	var _sprite: AnimatedSprite3D
	var _base_span := 2.4

	func setup(from: Vector3, to: Vector3, tint: Color, dur: float) -> void:
		_from = from
		_to = to
		_life = dur
		var frames := BattleFX._load_pixelfx_frames("lightning/spark-arc")
		if frames == null:
			queue_free()
			return
		var meta: Dictionary = BattleFX._pixel_frames_cache.get("lightning/spark-arc:metadata", {}) as Dictionary
		var frame_size: Array = meta.get("frameSize", [124, 120])
		var sp := AnimatedSprite3D.new()
		sp.sprite_frames = frames
		sp.pixel_size = _base_span / maxf(1.0, float(frame_size[0]))
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.shaded = false
		sp.no_depth_test = false
		sp.double_sided = true
		sp.render_priority = 2
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.modulate = tint.lightened(0.25)
		sp.speed_scale = 2.4
		add_child(sp)
		_sprite = sp
		sp.frame = randi() % maxi(1, frames.get_frame_count("default"))
		sp.play("default")
		_sync_arc()

	func _process(delta: float) -> void:
		_life -= delta
		_sync_arc()
		if _life <= 0.0:
			queue_free()

	func _sync_arc() -> void:
		if not is_instance_valid(_sprite) or not is_inside_tree():
			return
		var vp := get_viewport()
		if vp == null:
			return
		var camera := vp.get_camera_3d()
		if camera == null:
			return
		var delta := _to - _from
		var mid := _from.lerp(_to, 0.5)
		var dist := maxf(0.4, delta.length())
		var axis_x := delta.normalized() if delta.length_squared() > 0.0001 else Vector3.RIGHT
		_sprite.global_position = mid
		var to_cam := camera.global_position - mid
		var axis_y := to_cam.cross(axis_x)
		if axis_y.length_squared() < 0.0001:
			axis_y = camera.global_basis.y
			axis_y = (axis_y - axis_x * axis_y.dot(axis_x))
		axis_y = axis_y.normalized() if axis_y.length_squared() > 0.0001 else Vector3.UP
		var axis_z := axis_x.cross(axis_y).normalized()
		_sprite.global_basis = Basis(axis_x, axis_y, axis_z)
		_sprite.scale = Vector3(dist / _base_span * 1.15, 0.72, 1.0)
