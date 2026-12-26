extends Node
## Shared natural illumination. Phase advances live; existing encounter profiles stay stable.
const SHADOW := preload("res://scripts/contact_shadow.gd")
const ACTOR_LIGHTING := preload("res://scripts/actor_lighting.gd")
const TRANSITION_SECONDS := 6.0
const MORPH_FRAMES: Array[Texture2D] = [
	preload("res://assets/ui/day_night_morph_v1/00_sun.png"),
	preload("res://assets/ui/day_night_morph_v1/01_early_dusk.png"),
	preload("res://assets/ui/day_night_morph_v1/02_dusk.png"),
	preload("res://assets/ui/day_night_morph_v1/03_sunset.png"),
	preload("res://assets/ui/day_night_morph_v1/04_twilight.png"),
	preload("res://assets/ui/day_night_morph_v1/05_moonrise.png"),
	preload("res://assets/ui/day_night_morph_v1/06_early_night.png"),
	preload("res://assets/ui/day_night_morph_v1/07_moon.png"),
]
const MORPH_SHADER := """
shader_type canvas_item;
uniform sampler2D next_frame : filter_nearest, repeat_disable;
uniform float blend_factor : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;
void vertex() { vertex_tint = COLOR; }
void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec4 b = texture(next_frame, UV);
	vec4 blended = mix(vec4(a.rgb * a.a, a.a), vec4(b.rgb * b.a, b.a), blend_factor);
	if (blended.a > 0.0) { blended.rgb /= blended.a; }
	COLOR = blended * vertex_tint;
}
"""
var stage: Stage
var _environment: Environment
var _sky: ProceduralSkyMaterial
var _day_sky_colors: Dictionary = {}
var _sunlights: Array[DirectionalLight3D] = []
var _sun_energy: Array[float] = []
var _canvas: CanvasLayer
var _indicator: TextureRect
var _morph_material: ShaderMaterial
var _morph := 0.0
var _morph_from := 0.0
var _morph_target := 0.0
var _morph_age := 0.0
var _tick := 0.0
var _tween: Tween
var _last_night := false
var _initialized := false

func _ready() -> void:
	stage = get_parent() as Stage
	var world := stage.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		_environment = world.environment.duplicate(true) as Environment
		world.environment = _environment
		if _environment.sky != null:
			_sky = _environment.sky.sky_material as ProceduralSkyMaterial
			if _sky != null:
				for property in ["sky_top_color", "sky_horizon_color", "ground_horizon_color"]:
					_day_sky_colors[property] = _sky.get(property)
	for node in stage.find_children("*", "DirectionalLight3D", true, false):
		_sunlights.append(node)
		_sun_energy.append(node.light_energy)
	var shadow := SHADOW.new()
	shadow.name = "ContactShadow"
	shadow.target = stage.player
	add_child(shadow)
	if not stage.scene_file_path.ends_with("garden.tscn"):
		var actor_light := ACTOR_LIGHTING.new()
		actor_light.name = "ActorLighting"
		add_child(actor_light)
	_build_hud()
	GameManager.world_cycle_changed.connect(_refresh)
	get_viewport().size_changed.connect(_layout_hud)
	_refresh()

func _build_hud() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "ClockHUD"
	_canvas.layer = 2
	add_child(_canvas)
	_indicator = TextureRect.new()
	_indicator.name = "DayNightIndicator"
	_indicator.size = Vector2(44, 44)
	_indicator.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_indicator.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_indicator.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_indicator.mouse_filter = Control.MOUSE_FILTER_PASS
	var shader := Shader.new()
	shader.code = MORPH_SHADER
	_morph_material = ShaderMaterial.new()
	_morph_material.shader = shader
	_indicator.material = _morph_material
	_canvas.add_child(_indicator)
	_set_morph(0.0)
	_layout_hud.call_deferred()

func _layout_hud() -> void:
	var hud := stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud == null:
		hud = stage.get_node_or_null("Hud") as PlayerHUD
	if hud == null:
		return
	_indicator.size = Vector2(32, 32) if hud._using_mobile_hud else Vector2(44, 44)
	_canvas.transform = hud.transform
	var bar := hud._bar as Control
	if bar == null:
		return
	var bounds: Rect2 = _canvas.transform.affine_inverse() * get_viewport().get_visible_rect()
	var point := Vector2(bar.position.x + bar.size.x + 8.0, bar.position.y)
	if point.x + _indicator.size.x > bounds.end.x - 8.0:
		point = Vector2(maxf(bounds.position.x + 8.0, bounds.end.x - _indicator.size.x - 8.0), bar.position.y + bar.size.y + 28.0)
	_indicator.position = point

func _set_morph(value: float) -> void:
	_morph = clampf(value, 0.0, 1.0)
	var frame := _morph * (MORPH_FRAMES.size() - 1)
	var lower := mini(int(floor(frame)), MORPH_FRAMES.size() - 1)
	var upper := mini(lower + 1, MORPH_FRAMES.size() - 1)
	_indicator.texture = MORPH_FRAMES[lower]
	_morph_material.set_shader_parameter("next_frame", MORPH_FRAMES[upper])
	_morph_material.set_shader_parameter("blend_factor", frame - lower)

func _refresh_indicator(data: Dictionary) -> void:
	var seconds := ceili(GameManager.WORLD_CYCLE.remaining(data))
	var phase := "ĐÊM" if bool(data.night) else "NGÀY"
	var next := "ngày" if bool(data.night) else "đêm"
	var detail := "Sang %s sau %02d:%02d" % [next, seconds / 60, seconds % 60]
	for node in stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom and node._locked_in and not node.is_cleared:
			var trigger := node.get_node_or_null("Trigger") as Area3D
			if trigger != null and trigger.get_overlapping_bodies().has(stage.player) and node.night_at_entry != bool(data.night):
				detail = "Trận này giữ pha " + ("đêm" if node.night_at_entry else "ngày")
	_indicator.tooltip_text = "%s · %02d:%02d\n%s\nChu kỳ 5 phút: 150 giây ngày + 150 giây đêm. Tạm dừng khi mở menu/hội thoại.\nTrận và rương giữ pha lúc vào phòng. Nghỉ tại Garden để chờ pha kế tiếp." % [phase, seconds / 60, seconds % 60, detail]

func _refresh() -> void:
	var data := GameManager.cycle_state()
	var night := bool(data.night)
	_refresh_indicator(data)
	if _initialized and night == _last_night:
		return
	_morph_from = _morph
	_morph_target = 1.0 if night else 0.0
	_morph_age = 0.0
	if not _initialized:
		_set_morph(_morph_target)
		_morph_age = TRANSITION_SECONDS
	if _tween != null:
		_tween.kill()
	var file := stage.scene_file_path.get_file()
	var outside := file == "garden.tscn"
	var is_time_castle := file in ["castle.tscn", "castle_b2.tscn", "castle_summit.tscn"]
	var is_space_castle := file in ["space_castle.tscn", "space_archive.tscn", "space_bastion.tscn", "space_throne.tscn"]
	var light_color := Color(0.62, 0.66, 0.78) if night else Color(0.84, 0.83, 0.86)
	var energy := 0.24 if night else 0.36
	var sun_mult := 0.44 if night else 2.0
	var sun_tint := Color.WHITE
	if outside:
		light_color = Color(0.76, 0.79, 0.84) if night else Color(0.96, 0.94, 0.90)
		energy = 0.30 if night else 0.56
		sun_mult = 0.22 if night else 1.0
	elif is_time_castle:
		light_color = Color(0.46, 0.48, 0.62) if night else Color(0.62, 0.60, 0.72)
		energy = 0.21 if night else 0.28
		sun_mult = 0.22 if night else 0.36
		sun_tint = Color(0.58, 0.66, 0.86) if night else Color(0.80, 0.76, 0.86)
	elif is_space_castle:
		light_color = Color(0.40, 0.44, 0.64) if night else Color(0.50, 0.52, 0.72)
		energy = 0.21 if night else 0.27
		sun_mult = 0.20 if night else 0.34
		sun_tint = Color(0.54, 0.64, 0.88) if night else Color(0.70, 0.74, 0.92)
	if _initialized:
		_tween = create_tween().set_parallel(true)
	if _environment != null:
		_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_assign(_environment, "ambient_light_color", light_color)
		_assign(_environment, "ambient_light_energy", energy)
	if _sky != null:
		for property in _day_sky_colors:
			var target: Color = _day_sky_colors[property]
			if night:
				target = Color("101b31") if property == "sky_top_color" else Color("34445c")
			_assign(_sky, property, target)
	for i in _sunlights.size():
		_assign(_sunlights[i], "light_energy", _sun_energy[i] * sun_mult)
		if is_time_castle or is_space_castle:
			_assign(_sunlights[i], "light_color", sun_tint)
	_last_night = night
	_initialized = true

func _assign(object: Object, property: String, value: Variant) -> void:
	if _tween == null:
		object.set(property, value)
	else:
		_tween.tween_property(object, property, value, TRANSITION_SECONDS)

func _process(delta: float) -> void:
	if _morph_age < TRANSITION_SECONDS and GameManager._world_clock_active():
		_morph_age = minf(_morph_age + delta, TRANSITION_SECONDS)
		_set_morph(lerpf(_morph_from, _morph_target, _morph_age / TRANSITION_SECONDS))
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_refresh_indicator(GameManager.cycle_state())
	var hud := stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud == null:
		hud = stage.get_node_or_null("Hud") as PlayerHUD
	if hud != null:
		_indicator.visible = not hud._skill_tree_is_open
