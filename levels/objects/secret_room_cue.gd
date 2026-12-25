extends Node3D
## Otherworld Legends inspired secret-room signifier: subtle shimmering wall/floor
## distortion glint, delicate hairline shimmer seam, twinkling 4-point pixel stars,
## and a sparkle pop when discovered.

const BATTLE_VFX := preload("res://scenes/player/battle_vfx.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")

const WALL_SHIMMER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float time_sec = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 primary_color : source_color = vec4(1.0, 0.93, 0.72, 1.0);
uniform vec4 shimmer_color : source_color = vec4(0.68, 0.94, 1.0, 1.0);

void fragment() {
	vec2 uv = UV;
	float edge_x = smoothstep(0.0, 0.22, uv.x) * (1.0 - smoothstep(0.78, 1.0, uv.x));
	float edge_y = smoothstep(0.0, 0.14, uv.y) * (1.0 - smoothstep(0.82, 1.0, uv.y));
	float mask = edge_x * edge_y;

	// Subtle jagged vertical hairline shimmer seam reminiscent of Otherworld Legends hidden walls.
	float jag = sin(uv.y * 19.0) * 0.022 + sin(uv.y * 41.0 + 1.3) * 0.011;
	float seam_dist = abs((uv.x - 0.5) + jag);
	float seam = exp(-pow(seam_dist / 0.024, 2.0));
	float branch_dist = abs((uv.x - 0.5 - (uv.y - 0.45) * 0.36) + sin(uv.y * 28.0) * 0.012);
	float branch = exp(-pow(branch_dist / 0.018, 2.0)) * smoothstep(0.28, 0.46, uv.y) * (1.0 - smoothstep(0.64, 0.78, uv.y));

	// Periodic diagonal shimmer wave sweeping across the concealed wall face.
	float cycle = fract(time_sec * 0.40);
	float sweep_pos = cycle * 2.2 - 0.55;
	float diag = uv.x * 0.78 + (1.0 - uv.y) * 0.28;
	float wave = exp(-pow((diag - sweep_pos) / 0.11, 2.0)) * smoothstep(0.0, 0.15, cycle) * (1.0 - smoothstep(0.62, 0.85, cycle));
	float wave_core = exp(-pow((diag - sweep_pos) / 0.036, 2.0)) * smoothstep(0.0, 0.15, cycle) * (1.0 - smoothstep(0.62, 0.85, cycle));

	float breathe = 0.62 + 0.38 * sin(time_sec * 2.35);
	float energy = ((seam * 0.58 + branch * 0.38) * breathe + wave * 0.42 + wave_core * 0.62) * mask * intensity;
	vec3 col = mix(primary_color.rgb, shimmer_color.rgb, clamp(wave * 0.72 + 0.22 * sin(time_sec * 1.9 + uv.y * 6.0), 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(energy * 0.72, 0.0, 0.88);
}
"""

const FLOOR_SHIMMER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float time_sec = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform vec4 primary_color : source_color = vec4(1.0, 0.92, 0.68, 1.0);
uniform vec4 shimmer_color : source_color = vec4(0.66, 0.95, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Soft luminous threshold glow + periodic wave right in front of the hidden wall.
	float band = exp(-pow(p.y / 0.46, 2.0)) * (1.0 - smoothstep(0.55, 1.0, abs(p.x)));
	float seam = exp(-pow((p.y + sin(p.x * 9.0) * 0.08) / 0.11, 2.0)) * (1.0 - smoothstep(0.45, 0.92, abs(p.x)));
	float cycle = fract(time_sec * 0.40 + 0.08);
	float sweep = exp(-pow((UV.x - (cycle * 1.9 - 0.4)) / 0.14, 2.0)) * (1.0 - smoothstep(0.65, 0.9, cycle));
	float breathe = 0.60 + 0.40 * sin(time_sec * 2.5);
	float energy = (band * 0.24 * breathe + seam * 0.56 * breathe + sweep * band * 0.72) * intensity;
	ALBEDO = mix(primary_color.rgb, shimmer_color.rgb, clamp(sweep * 0.75 + 0.2, 0.0, 1.0));
	ALPHA = clamp(energy * 0.78, 0.0, 0.9);
}
"""

static var _wall_shader: Shader
static var _floor_shader: Shader
static var _star_texture: ImageTexture
static var _mote_texture: GradientTexture2D

var wall_width := 3.6
var wall_height := 2.4
var base_tint := Color(1.0, 0.93, 0.72)
var accent_tint := Color(0.66, 0.95, 1.0)

var _ready_boost := false
var _discovered := false
var _clock := 0.0
var _wall_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _stars: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _visual_root: Node3D


static func attach(host: Node3D, local_pos: Vector3, width := 3.6, height := 2.4, yaw := 0.0, warm := Color(1.0, 0.93, 0.72), cool := Color(0.66, 0.95, 1.0)) -> Node3D:
	var cue := new()
	cue.name = "SecretRoomCue"
	cue.position = local_pos
	cue.rotation.y = yaw
	cue.wall_width = width
	cue.wall_height = height
	cue.base_tint = warm
	cue.accent_tint = cool
	host.add_child(cue)
	return cue


static func _ensure_resources() -> void:
	if _wall_shader == null:
		_wall_shader = Shader.new()
		_wall_shader.code = WALL_SHIMMER_SHADER
	if _floor_shader == null:
		_floor_shader = Shader.new()
		_floor_shader.code = FLOOR_SHIMMER_SHADER
	if _star_texture == null:
		# Crisp 15x15 pixel-art 4-point star sparkle (Otherworld Legends secret glimmer).
		var img := Image.create(15, 15, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c := 7
		for y in 15:
			for x in 15:
				var dx := absi(x - c)
				var dy := absi(y - c)
				var alpha := 0.0
				var white_mix := 0.0
				if dx == 0 and dy == 0:
					alpha = 1.0
					white_mix = 1.0
				elif dx == 0 and dy <= 6:
					alpha = clampf(1.0 - float(dy) / 7.2, 0.0, 1.0)
					white_mix = 1.0 if dy <= 2 else 0.45
				elif dy == 0 and dx <= 6:
					alpha = clampf(1.0 - float(dx) / 7.2, 0.0, 1.0)
					white_mix = 1.0 if dx <= 2 else 0.45
				elif dx == 1 and dy == 1:
					alpha = 0.85
					white_mix = 0.75
				elif dx + dy == 3:
					alpha = 0.28
					white_mix = 0.35
				if alpha > 0.0:
					var col := Color(0.88, 0.96, 1.0, alpha).lerp(Color(1.0, 1.0, 1.0, alpha), white_mix)
					img.set_pixel(x, y, col)
		_star_texture = ImageTexture.create_from_image(img)
	if _mote_texture == null:
		_mote_texture = GradientTexture2D.new()
		_mote_texture.width = 24
		_mote_texture.height = 24
		_mote_texture.fill = GradientTexture2D.FILL_RADIAL
		_mote_texture.fill_from = Vector2(0.5, 0.5)
		_mote_texture.fill_to = Vector2(1.0, 0.5)
		_mote_texture.gradient = Gradient.new()
		_mote_texture.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_mote_texture.gradient.colors = PackedColorArray([
			Color(1.0, 0.98, 0.88, 0.95),
			Color(0.74, 0.95, 1.0, 0.42),
			Color(0.55, 0.88, 1.0, 0.0),
		])


func _ready() -> void:
	_ensure_resources()
	_visual_root = Node3D.new()
	_visual_root.name = "CueVisuals"
	add_child(_visual_root)
	_build_shimmer_planes()
	_build_twinkle_stars()
	_build_rising_motes()


func set_ready_highlight(ready_state: bool) -> void:
	_ready_boost = ready_state


func play_discovered_and_hide(animated := true) -> void:
	if _discovered:
		return
	_discovered = true
	if is_instance_valid(_visual_root):
		_visual_root.visible = false
	if not animated or not is_inside_tree():
		return
	FEEDBACK.play(self, "pickup", 1.18, -4.5, "SFX")
	var frames := BATTLE_VFX._load_pixelfx_frames("pickups/collect-burst")
	if frames != null:
		var sprite := AnimatedSprite3D.new()
		sprite.name = "SecretDiscoveryBurst"
		sprite.sprite_frames = frames
		sprite.pixel_size = 0.022
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.shaded = false
		sprite.render_priority = 4
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate = Color(1.0, 0.95, 0.72, 0.95)
		sprite.position = Vector3(0.0, wall_height * 0.42, 0.0)
		sprite.speed_scale = 1.45
		add_child(sprite)
		sprite.animation_finished.connect(func() -> void:
			if is_instance_valid(sprite):
				sprite.queue_free(), CONNECT_ONE_SHOT)
		sprite.play("default")


func _build_shimmer_planes() -> void:
	_wall_mat = ShaderMaterial.new()
	_wall_mat.shader = _wall_shader
	_wall_mat.set_shader_parameter("primary_color", base_tint)
	_wall_mat.set_shader_parameter("shimmer_color", accent_tint)
	_wall_mat.set_shader_parameter("intensity", 1.0)

	# Dual offset wall planes ensure crisp visibility from either side of a concealed doorway.
	var wall_quad := QuadMesh.new()
	wall_quad.size = Vector2(wall_width * 0.86, wall_height)
	for side in [-0.42, 0.42]:
		var wall_mesh := MeshInstance3D.new()
		wall_mesh.name = "WallShimmer_%s" % ("Front" if side > 0.0 else "Back")
		wall_mesh.mesh = wall_quad
		wall_mesh.material_override = _wall_mat
		wall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall_mesh.position = Vector3(0.0, wall_height * 0.5, side)
		_visual_root.add_child(wall_mesh)

	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = _floor_shader
	_floor_mat.set_shader_parameter("primary_color", base_tint)
	_floor_mat.set_shader_parameter("shimmer_color", accent_tint)
	_floor_mat.set_shader_parameter("intensity", 1.0)

	var floor_quad := QuadMesh.new()
	floor_quad.size = Vector2(wall_width * 0.92, 1.85)
	floor_quad.orientation = PlaneMesh.FACE_Y
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "FloorShimmerSeam"
	floor_mesh.mesh = floor_quad
	floor_mesh.material_override = _floor_mat
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.position = Vector3(0.0, 0.06, 0.0)
	_visual_root.add_child(floor_mesh)


func _build_twinkle_stars() -> void:
	# Fixed curated layout across the hidden wall & floor seam so every secret reads unmistakably.
	var layout := [
		Vector3(-0.34, 0.24, 0.56),
		Vector3(0.04, 0.58, 0.58),
		Vector3(0.32, 0.34, 0.54),
		Vector3(-0.18, 0.76, -0.52),
		Vector3(0.22, 0.72, 0.52),
		Vector3(-0.08, 0.14, -0.58),
		Vector3(0.14, 0.46, -0.56),
	]
	for i in layout.size():
		var slot: Vector3 = layout[i]
		var star := Sprite3D.new()
		star.name = "SecretSparkleStar_%d" % i
		star.texture = _star_texture
		star.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		star.pixel_size = (0.42 if i % 2 == 0 else 0.34) / 15.0
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.shaded = false
		star.render_priority = 4
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = _star_texture
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		star.material_override = mat
		var base_pos := Vector3(slot.x * wall_width, 0.15 + slot.y * wall_height, slot.z)
		star.position = base_pos
		_visual_root.add_child(star)
		_stars.append({
			"node": star,
			"mat": mat,
			"base_pos": base_pos,
			"phase": float(i) * 0.31,
			"period": 1.65 + float(i % 3) * 0.38,
			"cool": i % 2 == 1,
		})


func _build_rising_motes() -> void:
	for i in 4:
		var mote := Sprite3D.new()
		mote.name = "SecretShimmerMote_%d" % i
		mote.texture = _mote_texture
		mote.pixel_size = 0.20 / float(_mote_texture.get_width())
		mote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mote.shaded = false
		mote.render_priority = 3
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = _mote_texture
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mote.material_override = mat
		_visual_root.add_child(mote)
		_motes.append({
			"node": mote,
			"mat": mat,
			"x_ratio": -0.30 + float(i) * 0.20,
			"z_offset": 0.56 if i % 2 == 0 else -0.56,
			"phase": float(i) * 0.27,
			"speed": 0.26 + float(i % 2) * 0.08,
		})


func _process(delta: float) -> void:
	if _discovered or not is_instance_valid(_visual_root) or not _visual_root.visible:
		return
	_clock += delta
	var boost := 1.28 if _ready_boost else 1.0
	if is_instance_valid(_wall_mat):
		_wall_mat.set_shader_parameter("time_sec", _clock)
		_wall_mat.set_shader_parameter("intensity", boost)
	if is_instance_valid(_floor_mat):
		_floor_mat.set_shader_parameter("time_sec", _clock)
		_floor_mat.set_shader_parameter("intensity", boost)
	for entry: Dictionary in _stars:
		var star := entry["node"] as Sprite3D
		var mat := entry["mat"] as StandardMaterial3D
		if not is_instance_valid(star) or not is_instance_valid(mat):
			continue
		var t := fmod(_clock / float(entry["period"]) + float(entry["phase"]), 1.0)
		# Crisp blink-in / hold / fade-out twinkle pulse (active ~42% of cycle, staggered).
		var blink := 0.0
		if t < 0.44:
			var local_t := t / 0.44
			blink = sin(local_t * PI)
			blink = pow(blink, 0.72)
		var base_pos: Vector3 = entry["base_pos"]
		star.position = base_pos + Vector3(0.0, sin(_clock * 1.8 + float(entry["phase"]) * TAU) * 0.06, 0.0)
		star.scale = Vector3.ONE * (0.45 + 0.78 * blink) * (1.12 if _ready_boost else 1.0)
		var col := accent_tint if bool(entry["cool"]) else base_tint
		mat.albedo_color = Color(col.r, col.g, col.b, clampf(blink * 0.96 * boost, 0.0, 1.0))
	for entry: Dictionary in _motes:
		var mote := entry["node"] as Sprite3D
		var mat := entry["mat"] as StandardMaterial3D
		if not is_instance_valid(mote) or not is_instance_valid(mat):
			continue
		var t := fmod(_clock * float(entry["speed"]) + float(entry["phase"]), 1.0)
		var sway := sin(t * TAU + float(entry["phase"]) * 8.0) * 0.16
		mote.position = Vector3(float(entry["x_ratio"]) * wall_width + sway, 0.12 + t * wall_height * 0.95, float(entry["z_offset"]))
		var env := sin(t * PI)
		mat.albedo_color = Color(base_tint.r, base_tint.g, base_tint.b, clampf(env * 0.72 * boost, 0.0, 1.0))
