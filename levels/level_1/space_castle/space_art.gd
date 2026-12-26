extends RefCounted
const SHEET := preload("space.png")
const ATLAS := preload("res://assets/map/arcana_25d/atlas.gd")
const TIME_ART := preload("res://assets/map/arcana_25d/time_castle.gd")
const CASTLE_LIGHTS := preload("res://assets/map/arcana_25d/castle_lights.gd")
const CUTS := {
	"spire": Rect2(85, 323, 142, 293), "arch": Rect2(323, 323, 293, 292),
	"crystal": Rect2(686, 323, 192, 293), "banner": Rect2(1011, 323, 168, 293),
	"blue": Rect2(39, 636, 235, 293), "pink": Rect2(352, 636, 235, 293),
	"orb": Rect2(636, 637, 293, 290), "star": Rect2(954, 636, 283, 293),
	"seal": Rect2(10, 949, 292, 293), "isle": Rect2(355, 949, 228, 293),
	"planet": Rect2(636, 1012, 293, 167)
}
const RUIN_RIM_INDICES := [5, 6, 8, 9, 13]
static var _shadow_tex: GradientTexture2D
static var _glow_tex: GradientTexture2D
static var _pool_tex: GradientTexture2D


static func _ensure_gradients() -> void:
	if _shadow_tex != null:
		return
	_shadow_tex = GradientTexture2D.new()
	_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
	_shadow_tex.fill_from = Vector2(0.5, 0.5)
	_shadow_tex.fill_to = Vector2(1.0, 0.5)
	_shadow_tex.gradient = Gradient.new()
	_shadow_tex.gradient.colors = PackedColorArray([Color(0.02, 0.015, 0.045, 0.84), Color(0.02, 0.015, 0.045, 0.0)])

	_glow_tex = GradientTexture2D.new()
	_glow_tex.width = 64
	_glow_tex.height = 64
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.gradient = Gradient.new()
	_glow_tex.gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	_glow_tex.gradient.colors = PackedColorArray([
		Color(0.95, 0.98, 1.0, 0.92), Color(0.56, 0.84, 0.96, 0.50),
		Color(0.28, 0.52, 0.72, 0.16), Color(0.18, 0.34, 0.55, 0.0)
	])

	_pool_tex = GradientTexture2D.new()
	_pool_tex.width = 64
	_pool_tex.height = 64
	_pool_tex.fill = GradientTexture2D.FILL_RADIAL
	_pool_tex.fill_from = Vector2(0.5, 0.5)
	_pool_tex.fill_to = Vector2(1.0, 0.5)
	_pool_tex.gradient = Gradient.new()
	_pool_tex.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	_pool_tex.gradient.colors = PackedColorArray([
		Color(0.75, 0.92, 1.0, 0.30), Color(0.45, 0.70, 0.88, 0.12), Color(0.25, 0.45, 0.65, 0.0)
	])


static func _make_glow(tex: Texture2D, world_size: float, tint_color: Color, flat := false) -> Sprite3D:
	var glow := Sprite3D.new()
	glow.texture = tex
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	glow.pixel_size = world_size / float(tex.get_width())
	glow.billboard = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	if flat:
		glow.axis = Vector3.AXIS_Y
	glow.shaded = false
	glow.render_priority = 2 if not flat else 1
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = tex
	mat.albedo_color = tint_color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.material_override = mat
	return glow


static func frames(sheet: Texture2D, cuts: Array) -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []
	for cut: Rect2 in cuts:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = cut
		frame.filter_clip = true
		result.append(frame)
	return result


# Round shared edges so a non-divisible sheet size never samples adjacent cells.
static func animation_frames(sheet: Texture2D, rows: int) -> Array[AtlasTexture]:
	var cuts: Array[Rect2] = []
	var cell := sheet.get_size() / Vector2(4, rows)
	for row in rows:
		for col in 4:
			var corner := Vector2(col,row) * cell
			cuts.append(Rect2(corner.round(), (corner + cell).round() - corner.round()))
	return frames(sheet, cuts)


static func paint(sprite: Sprite3D, key: String, width: float) -> void:
	var tex := AtlasTexture.new()
	tex.atlas = SHEET
	tex.region = CUTS[key]
	tex.filter_clip = true
	sprite.texture = tex
	sprite.pixel_size = width / tex.get_width()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func prop(parent: Node3D, key: String, at: Vector3, width: float) -> Sprite3D:
	_ensure_gradients()
	var sprite := Sprite3D.new()
	paint(sprite, key, width)
	sprite.name = key.capitalize()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.offset.y = sprite.texture.get_height() * 0.5
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	if key in ["planet", "isle"]:
		sprite.modulate = Color(0.56, 0.54, 0.68)
	else:
		sprite.modulate = Color(0.76, 0.74, 0.84)
	sprite.position = at
	parent.add_child(sprite)
	if key in ["spire", "arch", "crystal", "banner"]:
		var shadow := Sprite3D.new()
		shadow.texture = _shadow_tex
		shadow.axis = Vector3.AXIS_Y
		shadow.pixel_size = width * 1.18 / float(_shadow_tex.get_width())
		shadow.scale.z = 0.54
		shadow.position.y = 0.025
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.add_child(shadow)
	if key == "crystal":
		var crystal_light := OmniLight3D.new()
		crystal_light.name = "CrystalLight"
		crystal_light.light_color = Color(0.42, 0.74, 0.92)
		crystal_light.light_energy = 2.6
		crystal_light.omni_range = 8.2
		crystal_light.omni_attenuation = 1.45
		crystal_light.shadow_enabled = false
		crystal_light.set_meta("light_boosted", true)
		crystal_light.position = Vector3(0.0, 1.35, 0.25)
		sprite.add_child(crystal_light)
	return sprite


static func fixture(parent: Node3D, key: String, at: Vector3, width := -1.0) -> Sprite3D:
	_ensure_gradients()
	var cfg: Array = CASTLE_LIGHTS.CONFIG.get(key, CASTLE_LIGHTS.CONFIG["astral_brazier"])
	var w: float = float(cfg[8]) if width <= 0.0 else width
	var sprite := Sprite3D.new()
	sprite.name = key.to_pascal_case()
	sprite.texture = CASTLE_LIGHTS.texture(key) if CASTLE_LIGHTS.has(key) else TIME_ART.texture("cyan")
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = w / float(sprite.texture.get_width())
	sprite.offset.y = sprite.texture.get_height() * 0.5
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	sprite.modulate = Color(0.98, 0.96, 1.0)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = at
	parent.add_child(sprite)

	var shadow := Sprite3D.new()
	shadow.texture = _shadow_tex
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = w * 1.18 / float(_shadow_tex.get_width())
	shadow.scale.z = 0.54
	shadow.position.y = 0.025
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(shadow)

	var color: Color = cfg[0]
	var base_energy: float = float(cfg[1])
	var omni_range: float = float(cfg[2])
	var height := sprite.texture.get_height() * sprite.pixel_size
	var flame_x := w * float(cfg[4])
	var flame_y := height * float(cfg[3])
	var halo := _make_glow(_glow_tex, float(cfg[5]), Color(color.r, color.g, color.b, 0.88), false)
	halo.offset = Vector2(flame_x / halo.pixel_size, flame_y / halo.pixel_size)
	halo.position = Vector3(0.0, 0.0, 0.02)
	sprite.add_child(halo)

	var pool := _make_glow(_pool_tex, float(cfg[6]), Color(color.r, color.g, color.b, 0.72), true)
	pool.position = Vector3(flame_x, 0.04, 0.0)
	sprite.add_child(pool)

	var light := OmniLight3D.new()
	light.name = "AstralFixtureLight"
	light.light_color = color
	light.light_energy = base_energy
	light.omni_range = omni_range
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.set_meta("light_boosted", true)
	light.position = Vector3(flame_x, maxf(1.25, flame_y * 0.8), 0.32)
	sprite.add_child(light)

	var amp: float = float(cfg[7])
	var pulse := sprite.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(light, "light_energy", base_energy * (1.0 + amp), 0.68)
	pulse.tween_property(light, "light_energy", base_energy * (1.0 - amp * 0.75), 0.84)
	return sprite


static func lantern(parent: Node3D, at: Vector3, warm := false, width := 0.80) -> Sprite3D:
	return fixture(parent, "eclipse_brazier" if warm else "star_candelabra", at, width if width > 0.9 else -1.0)


static func ruin_rim(parent: Node3D, at: Vector3, width: float, seed_idx: int) -> Sprite3D:
	var idx: int = RUIN_RIM_INDICES[absi(seed_idx) % RUIN_RIM_INDICES.size()]
	var sprite := Sprite3D.new()
	sprite.name = "AstralRuin"
	sprite.texture = ATLAS.region(ATLAS.RIM, ATLAS.BANK[idx])
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = width / float(sprite.texture.get_width())
	sprite.offset.y = sprite.texture.get_height() * 0.5
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	sprite.flip_h = (seed_idx % 2) == 1
	sprite.modulate = Color(0.56, 0.56, 0.68)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = at + Vector3.UP * 0.04
	parent.add_child(sprite)
	return sprite


static func portal(parent: Node3D, at: Vector3, pink: bool, width := 2.15, lit := false) -> Sprite3D:
	_ensure_gradients()
	var ring := prop(parent, "pink" if pink else "blue", at, width)
	if lit:
		var color := Color(0.84, 0.34, 0.62) if pink else Color(0.32, 0.82, 0.94)
		var pool := _make_glow(_pool_tex, width * 1.85, Color(color.r, color.g, color.b, 0.55), true)
		pool.position = Vector3(0.0, 0.035, 0.0)
		ring.add_child(pool)
		var light := OmniLight3D.new()
		light.name = "PortalLight"
		light.light_color = color
		light.light_energy = 3.2
		light.omni_range = 8.4
		light.omni_attenuation = 1.45
		light.shadow_enabled = false
		light.set_meta("light_boosted", true)
		light.position = Vector3(0.0, 1.35, 0.25)
		ring.add_child(light)
	var pulse := ring.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(ring, "modulate", Color(1.18, 1.12, 1.24), 0.68)
	pulse.tween_property(ring, "modulate", Color(0.82, 0.80, 0.90), 0.68)
	return ring


static func mark(parent: Node3D, at: Vector3, size: Vector2, round_mark: bool, angle := 0.0) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	var shape := 0 if round_mark else (4 if size.y < 0.5 else 3)
	tile.mesh = preload("res://scenes/enemies/castle/boss_telegraph.gd").surface(size,shape,Color("ff4157"))
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tile)
	tile.position = at + Vector3.UP * 0.055
	tile.rotation.y = angle
	return tile
