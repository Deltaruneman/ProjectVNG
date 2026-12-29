extends Node
## Cosmetic only. Follows CameraRig's ascent blend; never owns input, time scale or traversal.
var rig
var _age := 0.0
var _was_active := false
var _world: Node3D
var _wind: AnimatedSprite3D
var _runes: AnimatedSprite3D
var _motes: MultiMeshInstance3D
var _layer: CanvasLayer
var _frame: AscentFrame
var _grade: ColorRect
var _material: ShaderMaterial
var _title: Label

class AscentFrame extends Control:
	var strength := 0.0
	var age := 0.0
	func _draw() -> void:
		var s := size
		var bar := floorf(s.y * 0.032 * strength)
		draw_rect(Rect2(0, 0, s.x, bar), Color(0.015, 0.025, 0.023, strength))
		draw_rect(Rect2(0, s.y-bar, s.x, bar), Color(0.015, 0.025, 0.023, strength))
		# Keep the character and central stair silhouette clear; streaks live at the edges.
		for i in 18:
			var phase := fposmod(age * (0.18 + float(i%4)*0.035) + float(i)*0.137, 1.0)
			var side := -1.0 if i%2 == 0 else 1.0
			var start := Vector2(s.x * (0.5 + side * (0.31 + phase * 0.25)), s.y * (0.13 + fposmod(float(i)*0.173, 0.72)))
			var alpha := sin(phase * PI) * strength * 0.24
			draw_line(start, start + Vector2(-side * s.x * 0.06, s.y * 0.012), Color(0.65, 1.0, 0.78, alpha), 1.0)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 110
	_world = Node3D.new()
	_world.name = "AscentAura"
	add_child(_world)
	_wind = _sprite("cinematic/ascent-wind", Vector2(112, 104), Vector2(56, 84), 0.035)
	_runes = _sprite("cinematic/ascent-runes", Vector2(136, 100), Vector2(68, 80), 0.022)
	_runes.position.y = 0.1
	_motes = MultiMeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.025, 0.085)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = false
	mesh.material = material
	_motes.multimesh = MultiMesh.new()
	_motes.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_motes.multimesh.use_colors = true
	_motes.multimesh.mesh = mesh
	_motes.multimesh.instance_count = 42
	_world.add_child(_motes)
	_layer = CanvasLayer.new()
	_layer.layer = 29
	add_child(_layer)
	_grade = ColorRect.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0;
void fragment() {
	vec3 scene = texture(screen_texture, SCREEN_UV).rgb;
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.35, 1.3, length(p * vec2(0.8, 1.0)));
	vec3 tinted = scene * vec3(0.86, 1.025, 0.93) + vec3(0.0, 0.016, 0.008);
	tinted *= 1.0 - edge * 0.28;
	COLOR = vec4(mix(scene, tinted, strength), 1.0);
}
"""
	_material = ShaderMaterial.new()
	_material.shader = shader
	_grade.material = _material
	_layer.add_child(_grade)
	_frame = AscentFrame.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_frame)
	_title = Label.new()
	_title.text = "BƯỚC QUA GIỚI HẠN"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_color", Color("d2ffb9"))
	_title.add_theme_color_override("font_outline_color", Color("061e1b"))
	_title.add_theme_constant_override("outline_size", 3)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_title)
	_layer.hide()
	_world.hide()

func _sprite(id: String, frame_size: Vector2, pivot: Vector2, pixel_size: float) -> AnimatedSprite3D:
	var sprite := AnimatedSprite3D.new()
	sprite.sprite_frames = BattleVFX.prepare_frames("pixelfx", id)
	sprite.pixel_size = pixel_size
	sprite.offset = Vector2(frame_size.x * 0.5 - pivot.x, pivot.y - frame_size.y * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.no_depth_test = false
	_world.add_child(sprite)
	return sprite

func _process(delta: float) -> void:
	if not is_instance_valid(rig) or not is_instance_valid(rig.target):
		_layer.hide()
		_world.hide()
		return
	var strength: float = rig._stair_shot_blend
	var active: bool = strength > 0.001 and rig.camera.is_current() and rig.is_processing()
	_layer.visible = active
	_world.visible = active
	if not active:
		_wind.stop()
		_runes.stop()
		_age = 0.0
		_was_active = false
		return
	_age += delta
	if not _was_active:
		_wind.play("default")
		_runes.play("default")
		rig.add_screen_shake(0.035, 0.22)
	_was_active = true
	_world.global_position = rig.target.get_global_transform_interpolated().origin
	_wind.modulate.a = strength * 0.6
	_runes.modulate.a = strength * 0.85
	# SpriteFrames retains exported per-frame durations; this pausable subtree freezes both loops.
	for i in 42:
		var phase := fposmod(_age * (0.3 + float(i%5)*0.025) + float(i)*0.073, 1.0)
		var angle := float(i)*2.39996 + _age*0.7
		var radius := 0.65 + float(i%4)*0.19
		var at := Vector3(cos(angle)*radius, phase*3.0, sin(angle)*radius)
		var basis: Basis = rig.camera.global_basis.scaled(Vector3.ONE * (0.5 + float(i%3)*0.35))
		_motes.multimesh.set_instance_transform(i, Transform3D(basis, at))
		_motes.multimesh.set_instance_color(i, Color(0.65, 1.0, 0.72, sin(phase*PI)*strength*0.8))
	_material.set_shader_parameter("strength", strength)
	_frame.strength = strength
	_frame.age = _age
	_frame.size = get_viewport().get_visible_rect().size
	_grade.size = _frame.size
	_title.position = Vector2(0, _frame.size.y * 0.14)
	_title.size.x = _frame.size.x
	_title.modulate.a = strength * (1.0 - smoothstep(1.4, 3.0, _age))
	_frame.queue_redraw()