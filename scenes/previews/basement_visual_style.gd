extends Node
## Opt-in adapter for a disposable B1 instance. Never writes shared resources.
const SHADOW := preload("res://scenes/previews/contact_shadow.gd")
const GOLD := Color("b9a16f")
const INK := Color("1b172b")
var stage: Node3D
var hud: PlayerHUD
var enabled := false
var shadow: Node3D
var _world: WorldEnvironment
var _original_environment: Environment
var _trial_environment: Environment
var _floor: GridMap
var _original_library: MeshLibrary
var _trial_library: MeshLibrary
var _body: Sprite3D
var _body_tint: Color
var _lights: Array[OmniLight3D] = []
var _light_colors: Array[Color] = []
var _accent_lights: Node3D
var _panels: Array[PanelContainer] = []
var _panel_styles: Array[StyleBoxFlat] = []
var _panel_original: Array[StyleBoxFlat] = []
var _bars: Array[ProgressBar] = []
var _bar_originals: Array[Array] = []
var _health: TextureProgressBar
var _health_textures: Array[Texture2D] = []
var _health_under: ImageTexture
var _health_fill: ImageTexture
var _placeholder_colors: Array[Color] = []
var _key_colors: Array[Color] = []
var _encounter: Label
var _encounter_font := 12
var _backpack: Button
var _backpack_original: StyleBox
var _backpack_trial: StyleBoxFlat
var _settings: Dictionary = {}
var _flame_nodes: Array[MeshInstance3D] = []
var _flame_original: Array[Material] = []
var _flame_trial: Array[BaseMaterial3D] = []

func configure(source: Node3D, settings: Dictionary = {}) -> void:
	_settings = settings
	stage = source
	process_priority = 100 # Run after PlayerHUD refreshes dynamic state colors.
	hud = stage.get_node("Hud") as PlayerHUD
	_world = stage.get_node("WorldEnvironment") as WorldEnvironment
	_original_environment = _world.environment
	_trial_environment = _original_environment.duplicate() as Environment
	_trial_environment.ambient_light_color = _settings.get("ambient", Color("8992ba"))
	_trial_environment.ambient_light_energy = float(_settings.get("ambient_energy", 0.43))
	_floor = stage.get_node(str(_settings.get("root", "B1")) + "/World/Floor") as GridMap
	_original_library = _floor.mesh_library
	_trial_library = _quiet_floor(_original_library)
	_body = stage.get_node("Player/Sprite3D") as Sprite3D
	_body_tint = _body.modulate
	for node in stage.get_node(str(_settings.get("torch_root", "B1/Room2/Torches"))).find_children("*", "OmniLight3D", true, false):
		if node is OmniLight3D:
			_lights.append(node)
			_light_colors.append(node.light_color)
			var flame := node.get_node_or_null("Flame") as MeshInstance3D
			if flame != null and _settings.has("torch"):
				var flame_material := flame.mesh.surface_get_material(0) as BaseMaterial3D
				if flame_material != null:
					_flame_nodes.append(flame)
					_flame_original.append(flame.material_override)
					var tinted := flame_material.duplicate() as BaseMaterial3D
					tinted.albedo_color = _settings.torch
					tinted.emission = _settings.torch
					_flame_trial.append(tinted)
	_accent_lights = Node3D.new()
	_accent_lights.name = "TrialFillLights"
	stage.add_child(_accent_lights)
	var centers: Array = _settings.get("centers", [Vector3(66, 0, 44)])
	for value in centers:
		var center: Vector3 = value
		_add_light(center + Vector3(0, 5.5, 0), _settings.get("fill", Color("a2b4eb")), 0.48, 21.0)
		_add_light(center + Vector3(0, 4.0, -10), _settings.get("accent", Color("b193da")), 0.25, 14.0)
	shadow = SHADOW.new()
	shadow.name = "TrialContactShadow"
	shadow.target = stage.get_node("Player")
	stage.add_child(shadow)
	_collect_panels(hud)
	for label in hud._skill_slot_placeholders:
		_placeholder_colors.append(label.get_theme_color("font_color"))
	for label in hud._input_key_labels:
		_key_colors.append(label.get_theme_color("font_color"))
	_encounter = Label.new() # Inscription system was removed from campaign stages.
	stage.add_child(_encounter)
	_encounter.hide()
	_encounter_font = _encounter.get_theme_font_size("font_size")
	_backpack = hud._menu_shortcuts.get_node("BackpackShortcut") as Button
	_backpack_original = _backpack.get_theme_stylebox("normal")
	_backpack_trial = _backpack_original.duplicate() as StyleBoxFlat
	_backpack_trial.bg_color = Color("292038")
	_backpack_trial.border_color = GOLD
	_backpack_trial.set_corner_radius_all(2)
	for bar in [hud._rage_bar, hud._experience_bar, hud._stamina_bar]:
		if bar is ProgressBar:
			_bars.append(bar)
			_bar_originals.append([bar.get_theme_stylebox("background"), bar.get_theme_stylebox("fill")])
	_health = hud._bar as TextureProgressBar
	if _health != null:
		_health_textures = [_health.texture_under, _health.texture_progress, _health.texture_over]
		_health_under = _health_texture(false)
		_health_fill = _health_texture(true)
	set_enabled(true)

func _quiet_floor(source: MeshLibrary) -> MeshLibrary:
	var library := source.duplicate() as MeshLibrary
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D stone_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 stone_color : source_color = vec4(1.0);
uniform bool textured = false;
uniform vec4 floor_tint = vec4(0.78, 0.82, 1.0, 1.0);
void fragment() {
	vec3 stone = stone_color.rgb;
	if (textured) { stone *= texture(stone_texture, UV).rgb; }
	float value = dot(stone, vec3(0.2126, 0.7152, 0.0722));
	vec3 quiet = mix(vec3(value), stone, 0.32);
	quiet = (quiet - vec3(0.25)) * 0.58 + vec3(0.25);
	ALBEDO = quiet * floor_tint.rgb;
	ROUGHNESS = 1.0;
}
"""
	for id in source.get_item_list():
		var original_mesh := source.get_item_mesh(id)
		if original_mesh == null:
			continue
		var mesh := original_mesh.duplicate() as Mesh
		for surface in mesh.get_surface_count():
			var original := original_mesh.surface_get_material(surface) as BaseMaterial3D
			if original == null:
				continue
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("floor_tint", _settings.get("floor_tint", Color(0.78, 0.82, 1.0, 1.0)))
			material.set_shader_parameter("stone_color", original.albedo_color)
			material.set_shader_parameter("textured", original.albedo_texture != null)
			if original.albedo_texture != null:
				material.set_shader_parameter("stone_texture", original.albedo_texture)
			mesh.surface_set_material(surface, material)
		library.set_item_mesh(id, mesh)
	return library

func _add_light(at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	_accent_lights.add_child(light)

func _collect_panels(root: Node) -> void:
	if root is CanvasLayer and root != hud:
		return # Menus, mobile controls and their hit targets stay native.
	if root is PanelContainer:
		var style := root.get_theme_stylebox("panel") as StyleBoxFlat
		if style != null:
			_panels.append(root)
			_panel_styles.append(style)
			_panel_original.append(style.duplicate() as StyleBoxFlat)
	for child in root.get_children():
		_collect_panels(child)

func _health_texture(fill: bool) -> ImageTexture:
	var image := Image.create(194, 18, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	if fill:
		image.fill_rect(Rect2i(2, 2, 190, 14), Color("bb4c68"))
		image.fill_rect(Rect2i(2, 2, 190, 2), Color("e18191"))
		for i in 4:
			image.fill_rect(Rect2i(40 + i * 38, 2, 1, 14), Color("662f4c"))
	else:
		image.fill_rect(Rect2i(0, 0, 194, 18), GOLD)
		image.fill_rect(Rect2i(1, 1, 192, 16), Color("32263e"))
	return ImageTexture.create_from_image(image)

func set_enabled(value: bool) -> void:
	enabled = value
	_encounter.add_theme_font_size_override("font_size", 9 if value else _encounter_font)
	_encounter.add_theme_constant_override("outline_size", 1 if value else 3)
	_backpack.add_theme_stylebox_override("normal", _backpack_trial if value else _backpack_original)
	_world.environment = _trial_environment if value else _original_environment
	_floor.mesh_library = _trial_library if value else _original_library
	_body.modulate = Color("e6e0f0") if value else _body_tint
	_accent_lights.visible = value
	shadow.visible = value
	for i in _lights.size():
		_lights[i].light_color = _settings.get("torch", Color("ffb45e")) if value else _light_colors[i]
	for i in _flame_nodes.size():
		_flame_nodes[i].material_override = _flame_trial[i] if value else _flame_original[i]
	if _health != null:
		_health.texture_under = _health_under if value else _health_textures[0]
		_health.texture_progress = _health_fill if value else _health_textures[1]
		_health.texture_over = null if value else _health_textures[2]
	for i in _bars.size():
		var bar := _bars[i]
		if value:
			var track := StyleBoxFlat.new()
			track.bg_color = INK
			track.border_color = GOLD.darkened(0.25)
			track.set_border_width_all(1)
			track.set_corner_radius_all(2)
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color("aa80d3") if i == 0 else Color("7ab9b5")
			fill.set_corner_radius_all(1)
			bar.add_theme_stylebox_override("background", track)
			bar.add_theme_stylebox_override("fill", fill)
		else:
			bar.add_theme_stylebox_override("background", _bar_originals[i][0])
			bar.add_theme_stylebox_override("fill", _bar_originals[i][1])
	if not value:
		for i in _panel_styles.size():
			_copy_style(_panel_original[i], _panel_styles[i])
		for i in hud._skill_slot_placeholders.size():
			hud._skill_slot_placeholders[i].add_theme_color_override("font_color", _placeholder_colors[i])
		for i in hud._input_key_labels.size():
			hud._input_key_labels[i].add_theme_color_override("font_color", _key_colors[i])
		hud._refresh_skill_bar()
	else:
		_process(0.0)

func _copy_style(source: StyleBoxFlat, dest: StyleBoxFlat) -> void:
	for property in ["bg_color", "border_color", "border_width_left", "border_width_right", "border_width_top", "border_width_bottom", "corner_radius_top_left", "corner_radius_top_right", "corner_radius_bottom_left", "corner_radius_bottom_right"]:
		dest.set(property, source.get(property))

func _process(_delta: float) -> void:
	if not enabled or not is_instance_valid(hud):
		return
	for i in _panel_styles.size():
		var style := _panel_styles[i]
		# Keep live pressed/selected/ready colors and all cooldown overlays.
		if not hud._skill_slot_styles.has(style):
			style.bg_color = INK
			style.border_color = GOLD.darkened(0.30)
		style.set_corner_radius_all(2)
	for i in hud._skill_slot_styles.size():
		var style := hud._skill_slot_styles[i]
		var empty := hud._skill_slot_icons[i].texture == null
		if style.bg_color.is_equal_approx(Color("17232c")):
			style.bg_color = Color("181522") if empty else Color("292038")
		elif style.bg_color.is_equal_approx(Color("2a4246")):
			style.bg_color = Color("51405c")
		if style.border_color.is_equal_approx(Color("687780")):
			style.border_color = Color("51455e") if empty else GOLD
		hud._skill_slot_placeholders[i].add_theme_color_override("font_color", Color("796786"))
		hud._input_key_labels[i].add_theme_color_override("font_color", Color("ddceb3"))
