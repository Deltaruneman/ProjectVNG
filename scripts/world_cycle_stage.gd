extends Node
## Shared natural illumination. Phase advances live; existing encounter profiles stay stable.
signal daylight_changed(tint: Color, darkness: float)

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
var scenery_tint := Color.WHITE
var darkness := 0.0
var _sun_position := Vector2.ZERO
var _transition_start := Vector2.ZERO
var _day_ambient := Color(0.84, 0.83, 0.86)
var _night_ambient := Color(0.62, 0.66, 0.78)
var _ambient_energy := Vector2(0.36, 0.24)
var _sun_multiplier := Vector2(2.0, 0.44)
var _day_sun := Color.WHITE
var _night_sun := Color("92b4ee")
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
	_configure_lighting(stage.scene_file_path.get_file())
	_build_hud()
	_refresh()
	var shadow := SHADOW.new()
	shadow.name = "ContactShadow"
	shadow.target = stage.player
	add_child(shadow)
	if not stage.scene_file_path.ends_with("garden.tscn"):
		var actor_light := ACTOR_LIGHTING.new()
		actor_light.name = "ActorLighting"
		bind_daylight(actor_light.set_daylight)
		add_child(actor_light)
	GameManager.world_cycle_changed.connect(_refresh)
	get_viewport().size_changed.connect(_layout_hud)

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
	for node in get_tree().get_nodes_in_group(&"world_cycle_rooms"):
		if node._locked_in and not node.is_cleared and stage.is_ancestor_of(node):
			var trigger := node.get_node_or_null("Trigger") as Area3D
			if trigger != null and trigger.get_overlapping_bodies().has(stage.player) and node.night_at_entry != bool(data.night):
				detail = "Trận này giữ pha " + ("đêm" if node.night_at_entry else "ngày")
	_indicator.tooltip_text = "%s · %02d:%02d\n%s\nChu kỳ 5 phút: 150 giây ngày + 150 giây đêm. Tạm dừng khi mở menu/hội thoại.\nTrận và rương giữ pha lúc vào phòng. Nghỉ tại Garden để chờ pha kế tiếp." % [phase, seconds / 60, seconds % 60, detail]

func _refresh() -> void:
	var data := GameManager.cycle_state()
	var night := bool(data.night)
	_refresh_indicator(data)
	if _initialized and night == _last_night:
		_update_lighting(data.elapsed)
		return
	_transition_start = _sun_position
	_morph_from = _morph
	_morph_target = 1.0 if night else 0.0
	_morph_age = 0.0
	if not _initialized:
		_set_morph(_morph_target)
		_morph_age = TRANSITION_SECONDS
	_update_lighting(data.elapsed)
	_last_night = night
	_initialized = true

func bind_daylight(callback: Callable) -> void:
	daylight_changed.connect(callback)
	callback.call(scenery_tint, darkness)

func _configure_lighting(file: String) -> void:
	if file == "garden.tscn":
		_day_ambient = Color(0.96, 0.94, 0.90)
		_night_ambient = Color(0.60, 0.72, 0.94)
		_ambient_energy = Vector2(0.56, 0.30)
		_sun_multiplier = Vector2(1.0, 0.22)
	elif file in ["basement_1.tscn", "basement_2.tscn", "basement_3.tscn"]:
		# Lift unlit passages without changing the torch pools or the outdoor defaults.
		_ambient_energy = Vector2(0.46, 0.33)
	elif file in ["castle.tscn", "castle_b2.tscn", "castle_summit.tscn"]:
		_day_ambient = Color(0.62, 0.60, 0.72)
		_night_ambient = Color(0.46, 0.48, 0.62)
		_ambient_energy = Vector2(0.38, 0.30)
		_sun_multiplier = Vector2(0.36, 0.22)
		_day_sun = Color(0.80, 0.76, 0.86)
		_night_sun = Color(0.58, 0.66, 0.86)
	elif file in ["space_castle.tscn", "space_archive.tscn", "space_bastion.tscn", "space_throne.tscn"]:
		_day_ambient = Color(0.50, 0.52, 0.72)
		_night_ambient = Color(0.40, 0.44, 0.64)
		_ambient_energy = Vector2(0.27, 0.21)
		_sun_multiplier = Vector2(0.34, 0.20)
		_day_sun = Color(0.70, 0.74, 0.92)
		_night_sun = Color(0.54, 0.64, 0.88)
	if _environment != null:
		_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

func _update_lighting(elapsed: float) -> void:
	# Horizontal position distinguishes dawn from dusk. Height controls intensity.
	# Blend clock jumps (Garden rest) using the same active seconds as the icon.
	var target := Vector2.from_angle(TAU * elapsed / GameManager.WORLD_CYCLE.CYCLE_SECONDS)
	var sun := _transition_start.lerp(target, smoothstep(0.0, TRANSITION_SECONDS, _morph_age))
	if _initialized and sun.is_equal_approx(_sun_position):
		return
	_sun_position = sun
	darkness = 0.5 - 0.5 * sun.y
	var twilight := pow(absf(sun.x), 6.0)
	var warmth := Color("ffcfaa") if sun.x > 0.0 else Color("ff9068")
	scenery_tint = Color.WHITE.lerp(Color("859fd6"), darkness).lerp(warmth, twilight * 0.64)
	if _environment != null:
		var ambient := _day_ambient.lerp(_night_ambient, darkness)
		_environment.ambient_light_color = ambient.lerp(ambient * warmth, twilight * 0.82)
		_environment.ambient_light_energy = lerpf(_ambient_energy.x, _ambient_energy.y, darkness)
	if _sky != null:
		for property in _day_sky_colors:
			var day: Color = _day_sky_colors[property]
			var night := Color("101b31") if property == "sky_top_color" else Color("34445c")
			_sky.set(property, day.lerp(night, darkness).lerp(warmth, twilight * 0.6))
	var energy := lerpf(_sun_multiplier.x, _sun_multiplier.y, darkness)
	var tint := _day_sun.lerp(_night_sun, darkness).lerp(warmth, twilight)
	for i in _sunlights.size():
		_sunlights[i].light_energy = _sun_energy[i] * energy
		_sunlights[i].light_color = tint
	daylight_changed.emit(scenery_tint, darkness)

func _process(delta: float) -> void:
	if _morph_age < TRANSITION_SECONDS and GameManager._world_clock_active():
		_morph_age = minf(_morph_age + delta, TRANSITION_SECONDS)
		_set_morph(lerpf(_morph_from, _morph_target, _morph_age / TRANSITION_SECONDS))
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		var data := GameManager.cycle_state()
		_refresh_indicator(data)
		_update_lighting(data.elapsed)
	var hud := stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud == null:
		hud = stage.get_node_or_null("Hud") as PlayerHUD
	if hud != null:
		_indicator.visible = not hud._skill_tree_is_open
