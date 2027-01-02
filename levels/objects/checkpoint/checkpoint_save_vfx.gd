extends Node3D
## Ori and the Will of the Wisps inspired Spirit-Well arrival & save VFX for unified checkpoints.

const FEEDBACK := preload("res://ui/ui_feedback.gd")
const BATTLE_VFX := preload("res://scenes/player/battle_vfx.gd")
const AMBIENT_MOTE_COUNT := 6

const RING_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform vec4 core_color : source_color = vec4(0.92, 0.99, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.36, 0.86, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dist = length(p);
	float radius = mix(0.06, 0.94, progress);
	float width = mix(0.16, 0.06, progress);
	float band = exp(-pow((dist - radius) / max(width, 0.01), 2.0));
	float trail = smoothstep(radius - width * 2.8, radius, dist) * (1.0 - smoothstep(radius, radius + width * 0.45, dist));
	float fade = sin(clamp(progress, 0.0, 1.0) * 3.14159265);
	fade = pow(max(fade, 0.0), 0.72) * (1.0 - smoothstep(0.74, 1.0, progress));
	float mask = clamp(band * 1.15 + trail * 0.42, 0.0, 1.0) * fade * (1.0 - smoothstep(0.92, 1.0, dist));
	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(band * 0.88, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(mask * alpha_scale, 0.0, 1.0);
}
"""

const PILLAR_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform vec4 core_color : source_color = vec4(0.94, 0.99, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(0.42, 0.88, 1.0, 1.0);

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = 1.0 - UV.y;
	float width = mix(0.46, 0.14, progress);
	float beam = exp(-pow(x / max(width, 0.04), 2.0));
	float core = exp(-pow(x / max(width * 0.34, 0.02), 2.0));
	float rise = smoothstep(0.0, 0.16, y) * (1.0 - smoothstep(0.32, 1.0, y));
	float sweep = 0.78 + 0.22 * sin(y * 14.0 - progress * 16.0);
	float env = smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.38, 1.0, progress));
	float intensity = (beam * 0.62 + core * 0.85) * rise * sweep * env;
	ALBEDO = mix(glow_color.rgb, core_color.rgb, clamp(core, 0.0, 1.0));
	ALPHA = clamp(intensity * alpha_scale, 0.0, 1.0);
}
"""

static var _ring_shader: Shader
static var _pillar_shader: Shader
static var _orb_texture: GradientTexture2D
static var _ring_quad: QuadMesh
static var _pillar_quad: QuadMesh

var saved_lit := false
var approach_mix := 0.0
var readability_alpha := 1.0
var rune_height := 1.28

var _rng := RandomNumberGenerator.new()
var _ambient_motes: Array[Dictionary] = []
var _burst_container: Node3D
var _clock := 0.0


static func _ensure_shared_resources() -> void:
	if _ring_shader == null:
		_ring_shader = Shader.new()
		_ring_shader.code = RING_SHADER_CODE
	if _pillar_shader == null:
		_pillar_shader = Shader.new()
		_pillar_shader.code = PILLAR_SHADER_CODE
	if _orb_texture == null:
		_orb_texture = GradientTexture2D.new()
		_orb_texture.width = 32
		_orb_texture.height = 32
		_orb_texture.fill = GradientTexture2D.FILL_RADIAL
		_orb_texture.fill_from = Vector2(0.5, 0.5)
		_orb_texture.fill_to = Vector2(1.0, 0.5)
		_orb_texture.gradient = Gradient.new()
		_orb_texture.gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.68, 1.0])
		_orb_texture.gradient.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(0.74, 0.96, 1.0, 0.78),
			Color(0.36, 0.82, 1.0, 0.24),
			Color(0.28, 0.72, 1.0, 0.0),
		])
	if _ring_quad == null:
		_ring_quad = QuadMesh.new()
		_ring_quad.size = Vector2(1.0, 1.0)
		_ring_quad.orientation = PlaneMesh.FACE_Y
	if _pillar_quad == null:
		_pillar_quad = QuadMesh.new()
		_pillar_quad.size = Vector2(2.6, 5.8)


static func warm_up(stage: Stage) -> void:
	# Compile the two transparent passes without firing checkpoint logic or sound.
	_ensure_shared_resources()
	for shader in [_ring_shader, _pillar_shader]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("alpha_scale", 0.0)
		stage.warm_up_mesh(_ring_quad if shader == _ring_shader else _pillar_quad, mat)


func _ready() -> void:
	_ensure_shared_resources()
	_rng.randomize()
	_burst_container = Node3D.new()
	_burst_container.name = "SaveBurstEffects"
	add_child(_burst_container)
	_build_ambient_motes()


func _build_ambient_motes() -> void:
	for i in AMBIENT_MOTE_COUNT:
		var sprite := _make_wisp_sprite(0.26 if i % 2 == 0 else 0.19)
		sprite.name = "AmbientSpiritMote_%d" % i
		sprite.visible = false
		add_child(sprite)
		_ambient_motes.append({
			"node": sprite,
			"phase": float(i) / float(AMBIENT_MOTE_COUNT) + _rng.randf_range(0.0, 0.15),
			"speed": _rng.randf_range(0.28, 0.42),
			"radius": _rng.randf_range(0.42, 0.96),
			"angle": float(i) * TAU / float(AMBIENT_MOTE_COUNT),
			"spin": _rng.randf_range(0.7, 1.35) * (1.0 if i % 2 == 0 else -1.0),
			"warm": i % 3 == 0,
		})


func _make_wisp_sprite(world_size: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = _orb_texture
	sprite.pixel_size = world_size / float(_orb_texture.get_width())
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.render_priority = 3
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _orb_texture
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sprite.material_override = mat
	return sprite


func _process(delta: float) -> void:
	_clock += delta
	var ambient_strength := 1.0 if saved_lit else (approach_mix * 0.55)
	for entry: Dictionary in _ambient_motes:
		var sprite := entry["node"] as Sprite3D
		if not is_instance_valid(sprite):
			continue
		if ambient_strength <= 0.02:
			sprite.visible = false
			continue
		sprite.visible = true
		var t := fmod(float(entry["phase"]) + _clock * float(entry["speed"]), 1.0)
		var angle := float(entry["angle"]) + _clock * float(entry["spin"])
		var r := float(entry["radius"]) * (0.72 + 0.38 * sin(t * PI))
		var y := 0.28 + t * 2.55
		sprite.position = Vector3(cos(angle) * r, y, sin(angle) * r * 0.72)
		var env := sin(t * PI)
		var twinkle := 0.72 + 0.28 * sin(_clock * 6.5 + float(entry["angle"]) * 3.0)
		var mat := sprite.material_override as StandardMaterial3D
		if mat != null:
			var tint := Color(0.95, 0.96, 0.78) if bool(entry["warm"]) else Color(0.56, 0.92, 1.0)
			mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(env * twinkle * 0.85 * ambient_strength * readability_alpha, 0.0, 1.0))


func play_save_burst(player: Node3D = null) -> void:
	if not is_inside_tree():
		return
	_ensure_shared_resources()
	# 1. Ethereal Ori Spirit-Well harmonic chime.
	FEEDBACK.play(self, "checkpoint_save", 1.0, -3.5, "SFX")
	# 2. Dual expanding luminous floor spirit-ripple shockwaves.
	_spawn_floor_ring(0.0, 0.88, 11.4, Color(0.95, 0.99, 1.0), Color(0.38, 0.88, 1.0), 0.92)
	_spawn_floor_ring(0.14, 0.82, 7.8, Color(1.0, 0.97, 0.86), Color(0.54, 0.94, 1.0), 0.76)
	# 3. Soft translucent rising Ori Spirit-Well light column (feathery shader, no hard tube borders).
	_spawn_light_column()
	# 4. Crisp pixelfx rune flash burst centered on the monolith diamond rune.
	_spawn_pixelfx_3d("arcane/mana-burst", Vector3(0.0, rune_height, 0.08), 3.2, Color(0.66, 0.96, 1.0, 0.95), 1.50)
	_spawn_pixelfx_3d("pickups/collect-burst", Vector3(0.0, rune_height, 0.10), 2.5, Color(0.92, 0.98, 1.0, 0.92), 1.35)
	# 5. Rising swirling Ori spirit light wisps.
	_spawn_burst_wisps()
	# 6. Delicate spirit-light tether curving into the player as they heal.
	if is_instance_valid(player):
		_spawn_player_tether(player)
		BATTLE_VFX.camera_impulse(player, 0.055, 0.22)


func _spawn_floor_ring(delay: float, duration: float, max_diameter: float, core: Color, edge: Color, peak_alpha: float) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "OriSpiritRipple"
	mesh_node.mesh = _ring_quad
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_node.position = Vector3(0.0, 0.075, 0.0)
	mesh_node.scale = Vector3(max_diameter, 1.0, max_diameter)
	var mat := ShaderMaterial.new()
	mat.shader = _ring_shader
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("alpha_scale", peak_alpha)
	mat.set_shader_parameter("core_color", core)
	mat.set_shader_parameter("edge_color", edge)
	mesh_node.material_override = mat
	_burst_container.add_child(mesh_node)
	var tween := create_tween()
	if delay > 0.0:
		mesh_node.visible = false
		tween.tween_interval(delay)
		tween.tween_callback(func() -> void:
			if is_instance_valid(mesh_node):
				mesh_node.visible = true)
	tween.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("progress", v),
		0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(mesh_node):
			mesh_node.queue_free())


func _spawn_light_column() -> void:
	var col := MeshInstance3D.new()
	col.name = "OriSpiritPillar"
	col.mesh = _pillar_quad
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.position = Vector3(0.0, 2.75, 0.06)
	var mat := ShaderMaterial.new()
	mat.shader = _pillar_shader
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("alpha_scale", 0.88)
	col.material_override = mat
	_burst_container.add_child(col)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		if is_instance_valid(mat):
			mat.set_shader_parameter("progress", v)
			mat.set_shader_parameter("alpha_scale", 0.88 * readability_alpha)
		if is_instance_valid(col):
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				var look := cam.global_position
				look.y = col.global_position.y
				if col.global_position.distance_squared_to(look) > 0.001:
					col.look_at(look, Vector3.UP),
		0.0, 1.0, 1.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(col):
			col.queue_free())


func _spawn_pixelfx_3d(effect_id: String, local_pos: Vector3, world_width: float, tint: Color, speed: float) -> void:
	var frames := BATTLE_VFX._load_pixelfx_frames(effect_id)
	if frames == null:
		return
	var meta: Dictionary = BATTLE_VFX._pixel_frames_cache.get(effect_id + ":metadata", {})
	var frame_size: Array = meta.get("frameSize", [128, 128])
	var pivot: Array = meta.get("pivot", [float(frame_size[0]) * 0.5, float(frame_size[1]) * 0.5])
	var sprite := AnimatedSprite3D.new()
	sprite.name = "OriPixelFX_" + effect_id.get_file()
	sprite.sprite_frames = frames
	sprite.pixel_size = world_width / maxf(float(frame_size[0]), 1.0)
	sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.render_priority = 4
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = tint
	sprite.speed_scale = speed
	sprite.position = local_pos
	_burst_container.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.play("default")


func _spawn_burst_wisps() -> void:
	for i in 20:
		var warm := i % 4 == 0
		var wisp := _make_wisp_sprite(_rng.randf_range(0.18, 0.36))
		wisp.name = "OriSpiritWisp_%d" % i
		var angle := float(i) * TAU / 20.0 + _rng.randf_range(-0.18, 0.18)
		var start_r := _rng.randf_range(0.12, 0.52)
		var end_r := _rng.randf_range(0.95, 2.55)
		var start_pos := Vector3(cos(angle) * start_r, rune_height + _rng.randf_range(-0.35, 0.35), sin(angle) * start_r)
		var rise_h := _rng.randf_range(2.2, 4.4)
		var swirl := _rng.randf_range(-1.6, 1.6)
		var duration := _rng.randf_range(0.85, 1.42)
		var delay := _rng.randf_range(0.0, 0.14)
		var tint := Color(1.0, 0.96, 0.78) if warm else Color(0.58, 0.95, 1.0)
		wisp.position = start_pos
		var mat := wisp.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.0)
		_burst_container.add_child(wisp)
		var tween := create_tween()
		if delay > 0.0:
			tween.tween_interval(delay)
		tween.tween_method(func(t: float) -> void:
			if not is_instance_valid(wisp):
				return
			var ease_t := 1.0 - pow(1.0 - t, 2.2)
			var cur_r := lerpf(start_r, end_r, ease_t)
			var cur_a := angle + swirl * ease_t
			wisp.position = Vector3(
				cos(cur_a) * cur_r,
				start_pos.y + rise_h * ease_t + sin(t * TAU * 1.5) * 0.12,
				sin(cur_a) * cur_r * 0.78
			)
			var env := smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.52, 1.0, t))
			wisp.scale = Vector3.ONE * (0.55 + 0.65 * sin(t * PI))
			if is_instance_valid(mat):
				mat.albedo_color = Color(tint.r, tint.g, tint.b, clampf(env * 0.95, 0.0, 1.0)),
			0.0, 1.0, duration)
		tween.tween_callback(func() -> void:
			if is_instance_valid(wisp):
				wisp.queue_free())


func _spawn_player_tether(player: Node3D) -> void:
	var origin := Vector3(0.0, rune_height, 0.0)
	for i in 6:
		var mote := _make_wisp_sprite(0.24)
		mote.name = "OriHealTether_%d" % i
		var side := (float(i) - 2.5) * 0.42
		var arc_h := 0.85 + float(i % 3) * 0.35
		var duration := 0.38 + float(i) * 0.045
		var delay := float(i) * 0.035
		var mat := mote.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.84, 0.98, 1.0, 0.0)
		_burst_container.add_child(mote)
		var tween := create_tween()
		if delay > 0.0:
			tween.tween_interval(delay)
		tween.tween_method(func(t: float) -> void:
			if not is_instance_valid(mote):
				return
			var target := Vector3(0.0, 1.0, 1.5)
			if is_instance_valid(player):
				target = to_local(player.global_position + Vector3(0.0, 1.05, 0.0))
			var mid := origin.lerp(target, 0.5) + Vector3(side, arc_h, side * 0.35)
			var a := origin.lerp(mid, t)
			var b := mid.lerp(target, t)
			mote.position = a.lerp(b, t)
			var env := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.75, 1.0, t))
			if is_instance_valid(mat):
				mat.albedo_color = Color(0.84, 0.98, 1.0, clampf(env * 0.96, 0.0, 1.0)),
			0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_callback(func() -> void:
			if is_instance_valid(mote):
				mote.queue_free())
