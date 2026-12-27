extends RefCounted
## Shared visual, telegraph, prop, and bounded pull/push helpers for Tower of Gravity.

const TELEGRAPH := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const SPELL_FX := preload("res://scenes/enemies/spell_fx.gd")
const RELICS_SHEET := preload("res://levels/level_1/orbit_art/relics.png")
const METEOR_SHEET := preload("res://levels/level_1/orbit_art/gravity_meteors.png")
const VORTEX_SHEET := preload("res://assets/effects/pixelfx/wind/wind-vortex/wind-vortex.png")
const SLAM_SHEET := preload("res://assets/effects/pixelfx/impacts/ground-slam/ground-slam.png")

enum Relic { ARCH, ORRERY, FLOWERS, LAMP }

const PULL_COLOR := Color("d45eff")
const PUSH_COLOR := Color("54dbfa")
const DANGER_COLOR := Color("ff4478")
const GOLD_COLOR := Color("ffbe55")

static var _meteor_cache: Array[AtlasTexture] = []
static var _vortex_frames: SpriteFrames
static var _slam_frames: SpriteFrames


static func animation_frames(sheet: Texture2D, cols: int, rows: int) -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []
	var cell := sheet.get_size() / Vector2(cols, rows)
	for row in rows:
		for col in cols:
			var corner := Vector2(col, row) * cell
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(corner.round(), (corner + cell).round() - corner.round())
			tex.filter_clip = true
			result.append(tex)
	return result


static func relic(parent: Node3D, kind: int, at: Vector3, width: float, lit := false) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = RELICS_SHEET
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.frame = clampi(kind, 0, 3)
	var pixels := float(sprite.texture.get_width()) / 2.0
	sprite.pixel_size = width / pixels
	sprite.offset.y = pixels * (0.42 if kind == Relic.FLOWERS else 0.46)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = at
	parent.add_child(sprite)
	if lit or kind == Relic.LAMP or kind == Relic.ORRERY:
		var light := OmniLight3D.new()
		light.name = "GravityRelicLight"
		light.light_color = Color("c56bff") if kind == Relic.ORRERY else Color("6be6ff")
		light.light_energy = 2.6 if kind == Relic.ORRERY else 2.2
		light.omni_range = 9.0 if kind == Relic.ORRERY else 7.2
		light.omni_attenuation = 1.45
		light.shadow_enabled = false
		light.set_meta("light_boosted", true)
		light.position = Vector3(0.0, 1.5, 0.25)
		sprite.add_child(light)
	return sprite


static func meteor_frames() -> Array[AtlasTexture]:
	if _meteor_cache.is_empty():
		_meteor_cache = animation_frames(METEOR_SHEET, 4, 1)
	return _meteor_cache


static func meteor_sprite(parent: Node3D, index: int, at: Vector3, width: float) -> Sprite3D:
	var frames := meteor_frames()
	var tex: AtlasTexture = frames[clampi(index, 0, frames.size() - 1)]
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = width / float(tex.get_width())
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.shaded = false
	parent.add_child(s)
	s.global_position = at
	return s


static func mark(parent: Node3D, at: Vector3, size: Vector2, round_mark: bool, tint := DANGER_COLOR, angle := 0.0) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	var shape := 0 if round_mark else (4 if size.y < 0.5 else 3)
	tile.mesh = TELEGRAPH.surface(size, shape, tint)
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tile)
	tile.global_position = at + Vector3.UP * 0.055
	tile.rotation.y = angle
	return tile


static func _build_grid_frames(sheet: Texture2D, cols: int, rows: int, count: int, fps: float, loop: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", fps)
	frames.set_animation_loop(&"default", loop)
	var cell := sheet.get_size() / Vector2(cols, rows)
	for i in count:
		var tex := AtlasTexture.new()
		tex.atlas = sheet
		var col := i % cols
		var row := int(floor(float(i) / float(cols)))
		tex.region = Rect2(Vector2(col, row) * cell, cell)
		tex.filter_clip = true
		frames.add_frame(&"default", tex)
	return frames


static func vortex(parent: Node3D, at: Vector3, width: float, tint := PULL_COLOR, duration := 1.1, flat := true) -> AnimatedSprite3D:
	if _vortex_frames == null:
		_vortex_frames = _build_grid_frames(VORTEX_SHEET, 8, 8, 60, 30.0, true)
	var fx := AnimatedSprite3D.new()
	fx.sprite_frames = _vortex_frames
	fx.pixel_size = width / 196.0
	fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.shaded = false
	fx.modulate = Color(tint.r * 1.45, tint.g * 1.35, tint.b * 1.5, 0.92)
	if flat:
		fx.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		fx.rotation.x = -PI * 0.5
	else:
		fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(fx)
	fx.global_position = at + Vector3.UP * (0.09 if flat else 0.9)
	fx.play(&"default")
	if duration > 0.0:
		var tw := fx.create_tween()
		tw.tween_interval(duration * 0.78)
		tw.tween_property(fx, "modulate:a", 0.0, duration * 0.22)
		tw.tween_callback(fx.queue_free)
	return fx


static func slam(parent: Node3D, at: Vector3, width: float, tint := PULL_COLOR, duration := 0.68) -> AnimatedSprite3D:
	if _slam_frames == null:
		_slam_frames = _build_grid_frames(SLAM_SHEET, 9, 11, 97, 30.0, false)
	var fx := AnimatedSprite3D.new()
	fx.sprite_frames = _slam_frames
	fx.pixel_size = width / 288.0
	fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.shaded = false
	fx.modulate = Color(tint.r * 1.45, tint.g * 1.35, tint.b * 1.55, 0.95)
	fx.speed_scale = 97.0 / (30.0 * maxf(0.25, duration))
	parent.add_child(fx)
	fx.global_position = at + Vector3.UP * 0.65
	fx.animation_finished.connect(fx.queue_free)
	fx.play(&"default")
	return fx


static func burst(parent: Node3D, at: Vector3, width: float, tint := PULL_COLOR) -> void:
	SPELL_FX.burst(parent, at + Vector3.UP * 0.45, width, tint)


static func charge(parent: Node3D, at: Vector3, width: float, tint := PULL_COLOR, duration := 0.9) -> AnimatedSprite3D:
	return SPELL_FX.play(parent, SPELL_FX.CHARGE, at, width, tint, duration)


static func spawn_flash(parent: Node3D, at: Vector3, tint := PULL_COLOR) -> void:
	vortex(parent, at, 3.6, tint, 0.6, true)
	burst(parent, at, 4.2, tint)


static func apply_gravity_shift(hero: Player, delta_xz: Vector3, bounds: Rect2) -> void:
	if not is_instance_valid(hero) or hero.health <= 0.0 or hero.is_talking:
		return
	if hero.invincible or hero.time_core.active or not hero.movement_enabled:
		return
	var safe_rect := bounds.grow(-1.15)
	if safe_rect.size.x <= 0.5 or safe_rect.size.y <= 0.5:
		safe_rect = bounds
	var next_pos := hero.global_position + Vector3(delta_xz.x, 0.0, delta_xz.z)
	next_pos.x = clampf(next_pos.x, safe_rect.position.x, safe_rect.end.x)
	next_pos.z = clampf(next_pos.z, safe_rect.position.y, safe_rect.end.y)
	hero.global_position = next_pos


static func apply_gravity_shift_circle(hero: Player, delta_xz: Vector3, center: Vector3, max_radius: float) -> void:
	if not is_instance_valid(hero) or hero.health <= 0.0 or hero.is_talking:
		return
	if hero.invincible or hero.time_core.active or not hero.movement_enabled:
		return
	var next_pos := hero.global_position + Vector3(delta_xz.x, 0.0, delta_xz.z)
	var offset := Vector2(next_pos.x - center.x, next_pos.z - center.z)
	if offset.length() > max_radius:
		offset = offset.normalized() * max_radius
		next_pos.x = center.x + offset.x
		next_pos.z = center.z + offset.y
	hero.global_position = next_pos
