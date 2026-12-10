extends Node3D
## One animated sword sweep lying flat in the real melee box's X/Z plane.
## Inheriting the shape transform keeps weapon width, reach and facing in sync.
const RANGE_SHADER := preload("res://scenes/player/melee_range.gdshader")
# Visible blade bounds in the bundled 136x104 sheet; discard transparent padding
# in UVs only, preserving the original bitmap and frame timing resources.
const BLADE_REGION := Rect2(22.0, 16.0, 88.0, 78.0)
# Per-frame visible blade rows (+2px breathing room). Texture Y maps to
# world-space width, so transparent padding no longer shrinks the cut.
const BLADE_ROWS := [Vector2(16, 78), Vector2(36, 40), Vector2(35, 52), Vector2(32, 60), Vector2(29, 65), Vector2(26, 67), Vector2(22, 58), Vector2(19, 60), Vector2(16, 62), Vector2(13, 65), Vector2(10, 68), Vector2(7, 57)]
# The blade's opaque X span also changes. Texture X maps to world reach;
# a fixed22..110 crop used to leave17–38% of the active damage depth invisible.
const BLADE_COLUMNS := [Vector2(22,88),Vector2(22,70),Vector2(22,71),Vector2(22,74),Vector2(22,77),Vector2(24,78),Vector2(45,59),Vector2(45,62),Vector2(45,65),Vector2(45,67),Vector2(45,69),Vector2(45,72)]
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _frames: SpriteFrames
var _duration := 0.0

static func color_for_element(element: String) -> Color:
	match element:
		"wind": return Color("62eacb")
		"fire": return Color("ff6b32")
		"ice": return Color("75cfff")
		"lightning": return Color("ffe04a")
	return Color("c7e7ff")

func configure(shape: CollisionShape3D, frames: SpriteFrames, tint: Color) -> void:
	hide()
	_frames = null
	if not shape.shape is BoxShape3D or frames == null:
		return
	_frames = frames
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.name = "RangeSlash"
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh.mesh = PlaneMesh.new()
		_material = ShaderMaterial.new()
		_material.shader = RANGE_SHADER
		_mesh.material_override = _material
		add_child(_mesh)
	var size := (shape.shape as BoxShape3D).size
	(_mesh.mesh as PlaneMesh).size = Vector2(size.x, size.z)
	# Draw at the hitbox center (native waist height), clear of floor textures.
	# Only the visual rises; inherited X/Z reach and the damage box stay unchanged.
	position = Vector3.ZERO
	_material.set_shader_parameter("range_tint", tint)
	_duration = 0.0
	for frame in _frames.get_frame_count("default"):
		_duration += _frames.get_frame_duration("default", frame) / _frames.get_animation_speed("default")
	_set_frame(_duration * 0.04)

func advance_swing(progress: float, active: bool, reverse: bool) -> void:
	if _frames == null or progress < 0.18 or progress >= 0.86:
		hide()
		return
	show()
	var sweep := clampf((progress - 0.18) / 0.64, 0.0, 1.0)
	# Animate the moving crescent, then fade it rather than displaying the
	# source's long empty particle tail. Impact hold/pause freeze this timeline.
	_set_frame(_duration * (0.04 + sweep * 0.38))
	var fade_in := clampf((progress - 0.18) / 0.12, 0.0, 1.0)
	var fade_out := clampf((0.86 - progress) / 0.2, 0.0, 1.0)
	_material.set_shader_parameter("strength", 1.0 if active else 0.7 * fade_in * fade_out)
	_material.set_shader_parameter("reverse_sweep", reverse)

func cancel() -> void:
	hide()

func _set_frame(time: float) -> void:
	var elapsed := 0.0
	var count := _frames.get_frame_count("default")
	for index in count:
		elapsed += _frames.get_frame_duration("default", index) / _frames.get_animation_speed("default")
		if elapsed >= time or index == count - 1:
			var texture := _frames.get_frame_texture("default", index) as AtlasTexture
			if texture == null or texture.atlas == null:
				return
			var size := texture.atlas.get_size()
			var crop := BLADE_REGION
			if index < BLADE_COLUMNS.size():
				crop.position.x = BLADE_COLUMNS[index].x
				crop.size.x = BLADE_COLUMNS[index].y
			if index < BLADE_ROWS.size():
				crop.position.y = BLADE_ROWS[index].x
				crop.size.y = BLADE_ROWS[index].y
			var region := Rect2(texture.region.position + crop.position, crop.size)
			_material.set_shader_parameter("slash_sheet", texture.atlas)
			_material.set_shader_parameter("frame_rect", Vector4(region.position.x / size.x, region.position.y / size.y, region.size.x / size.x, region.size.y / size.y))
			return
