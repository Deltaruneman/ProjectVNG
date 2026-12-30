extends Node
## Blends Player, enemies, and NPCs into 3D environment lighting, adds a moderately
## wide Player light source, and projects dynamic directional enemy shadows driven by
## the Player's light and nearby torches/braziers. Pure presentation: no gameplay or
## collision changes.

const PLAYER_LIGHT_RANGE := 10.2
const PLAYER_LIGHT_DAY_ENERGY := 3.5
const PLAYER_LIGHT_NIGHT_ENERGY := 4.7
const ENEMY_LIGHT_SCALE := 0.26
const ENEMY_LIGHT_RANGE := 3.8
const ENEMY_POOL_ALPHA := 0.42
const PLAYER_LIGHT_COLOR := Color(1.0, 0.86, 0.68)
const SPACE_PLAYER_LIGHT_COLOR := Color(0.84, 0.90, 1.0)
const NO_PLAYER_GLOW_STAGES: Array[String] = []
const SHADOW_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float opacity = 0.55;
uniform float stretch = 0.0;
void fragment() {
	// Contact core anchored near UV (0.5, 0.25) plus directional cast lobe toward +Y.
	vec2 core_uv = vec2((UV.x - 0.5) * 2.15, (UV.y - 0.25) * 3.8);
	float core = 1.0 - smoothstep(0.18, 1.0, length(core_uv));
	float along = clamp((UV.y - 0.22) / 0.76, 0.0, 1.0);
	float half_w = mix(0.36, 0.17, along);
	float side = abs(UV.x - 0.5) / max(half_w, 0.001);
	float tail = (1.0 - smoothstep(0.15, 1.0, side)) * smoothstep(0.0, 0.14, along) * (1.0 - smoothstep(0.55, 1.0, along));
	float mask = max(core * 0.95, tail * stretch * 0.92);
	ALBEDO = vec3(0.015, 0.012, 0.032);
	ALPHA = clamp(mask * opacity, 0.0, 0.86);
}
"""

var stage: Stage
var player_light: OmniLight3D
var _player_pool: Sprite3D
var _enemy_pool_material: StandardMaterial3D
var _shadow_shader: Shader
var _shadow_mesh: PlaneMesh
var _enemies: Dictionary = {} # Actor -> shadow data and optional aura
var _env_lights: Array[OmniLight3D] = []
var _time := 0.0
var _darkness := 0.0


func set_daylight(_tint: Color, darkness: float) -> void:
	_darkness = darkness


func _ready() -> void:
	stage = get_parent().get_parent() as Stage
	if stage == null:
		stage = get_parent() as Stage
	if stage == null or not is_instance_valid(stage.player):
		set_physics_process(false)
		return
	_shadow_shader = Shader.new()
	_shadow_shader.code = SHADOW_SHADER_CODE
	_shadow_mesh = PlaneMesh.new()
	_shadow_mesh.size = Vector2(1.0, 1.0)
	_setup_player_lighting()
	_scan_stage_actors()
	_refresh_env_lights.call_deferred()
	get_tree().node_added.connect(_on_node_added)


var _player_light_tint := PLAYER_LIGHT_COLOR


func _has_player_glow() -> bool:
	if not is_instance_valid(stage):
		return false
	return stage.scene_file_path.get_file() not in NO_PLAYER_GLOW_STAGES


func _resolve_player_light_color() -> Color:
	if is_instance_valid(stage) and stage.scene_file_path.get_file().begins_with("space_"):
		return SPACE_PLAYER_LIGHT_COLOR
	return PLAYER_LIGHT_COLOR


func _setup_player_lighting() -> void:
	var player := stage.player
	if is_instance_valid(player.sprite):
		player.sprite.shaded = true
		player.sprite.double_sided = true
	var blade_sprite := player.get_node_or_null("Direction/Blade/Sprite3D") as Sprite3D
	if blade_sprite != null:
		blade_sprite.shaded = true
		blade_sprite.double_sided = true
	if not _has_player_glow():
		return
	_player_light_tint = _resolve_player_light_color()
	player_light = OmniLight3D.new()
	player_light.name = "PlayerAuraLight"
	player_light.position = Vector3(0.0, 2.25, 0.55)
	player_light.light_color = _player_light_tint
	player_light.omni_range = PLAYER_LIGHT_RANGE
	player_light.omni_attenuation = 1.45
	player_light.shadow_enabled = false
	player_light.set_meta("light_boosted", true)
	player_light.light_energy = lerpf(PLAYER_LIGHT_DAY_ENERGY, PLAYER_LIGHT_NIGHT_ENERGY, _darkness)
	player.add_child(player_light)

	var grad := GradientTexture2D.new()
	grad.width = 64
	grad.height = 64
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	grad.gradient = Gradient.new()
	grad.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.gradient.colors = PackedColorArray([
		Color(_player_light_tint.r, _player_light_tint.g, _player_light_tint.b, 0.24),
		Color(_player_light_tint.r, _player_light_tint.g * 0.88, _player_light_tint.b * 0.72, 0.09),
		Color(_player_light_tint.r, _player_light_tint.g * 0.78, _player_light_tint.b * 0.54, 0.0),
	])
	_player_pool = Sprite3D.new()
	_player_pool.name = "PlayerLightPool"
	_player_pool.texture = grad
	_player_pool.axis = Vector3.AXIS_Y
	_player_pool.pixel_size = 4.2 / 64.0
	_player_pool.position = Vector3(0.0, 0.04, 0.0)
	_player_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = grad
	mat.albedo_color = Color(_player_light_tint, lerpf(0.56, 0.78, _darkness))
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_player_pool.material_override = mat
	player.add_child(_player_pool)
	_enemy_pool_material = mat.duplicate()
	_enemy_pool_material.albedo_color = Color(_player_light_tint, mat.albedo_color.a * ENEMY_POOL_ALPHA)


func _attach_enemy_glow(enemy: EnemyCharacter) -> void:
	# Use the same tint and radial texture as the player, with a smaller footprint.
	var light := OmniLight3D.new()
	light.name = "EnemyAuraLight"
	light.add_to_group(&"enemy_aura")
	light.position = Vector3(0.0, 1.65, 0.45)
	light.light_color = _player_light_tint
	light.light_energy = player_light.light_energy * ENEMY_LIGHT_SCALE
	light.omni_range = ENEMY_LIGHT_RANGE
	light.omni_attenuation = player_light.omni_attenuation
	light.shadow_enabled = false
	var pool := _player_pool.duplicate() as Sprite3D
	pool.name = "EnemyLightPool"
	pool.position -= light.position
	pool.pixel_size *= 0.65
	pool.material_override = _enemy_pool_material
	light.add_child(pool)
	enemy.add_child(light)
	_enemies[enemy].aura = light


func _boost_stage_light(light: OmniLight3D) -> void:
	if not is_instance_valid(light) or light == player_light or bool(light.get_meta("light_boosted", false)):
		return
	light.set_meta("light_boosted", true)
	light.light_energy *= 2.0
	light.omni_range = maxf(light.omni_range * 1.2, 8.0)


func _refresh_env_lights() -> void:
	_env_lights.clear()
	if not is_instance_valid(stage):
		return
	for node in stage.find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		if light != null and light != player_light and not light.is_in_group(&"enemy_aura"):
			_track_light(light)


func _track_light(light: OmniLight3D) -> void:
	if _env_lights.has(light):
		return
	_boost_stage_light(light)
	_env_lights.append(light)
	var forget := _forget_light.bind(light)
	if not light.tree_exiting.is_connected(forget):
		light.tree_exiting.connect(forget, CONNECT_ONE_SHOT)


func _forget_light(light: OmniLight3D) -> void:
	_env_lights.erase(light)


func _scan_stage_actors() -> void:
	for node in stage.find_children("*", "Node3D", true, false):
		_register_node(node)


func _on_node_added(node: Node) -> void:
	if not is_instance_valid(stage) or not stage.is_ancestor_of(node):
		return
	if node is EnemyCharacter or node is OmniLight3D or node.name in [&"FloorMerchant", &"TrainingDummy", &"SeedMerchant"]:
		_register_deferred.call_deferred(node.get_instance_id())


func _register_deferred(id: int) -> void:
	var node := instance_from_id(id) as Node
	if not is_instance_valid(node) or not node.is_inside_tree() or not stage.is_ancestor_of(node):
		return
	if node is OmniLight3D and node != player_light and not node.is_in_group(&"enemy_aura"):
		_track_light(node as OmniLight3D)
		return
	_register_node(node)


func _register_node(node: Node) -> void:
	if node is EnemyCharacter:
		_register_enemy(node as EnemyCharacter)
	elif node is Node3D and (
		node.name in [&"TrainingDummy", &"FloorMerchant", &"SeedMerchant", &"MushroomNPC"]
		or node.scene_file_path.ends_with("floor_merchant.tscn")
		or node.scene_file_path.ends_with("basement_side_npc.tscn")
		or node.scene_file_path.ends_with("mushroom.tscn")
	):
		_shade_actor_sprites(node)
		if node.name == &"TrainingDummy" and not _enemies.has(node):
			_attach_shadow(node as Node3D, 1.35, true)


func _shade_actor_sprites(root: Node) -> void:
	var body_sprite := root.get_node_or_null("Sprite3D") as Sprite3D
	if body_sprite != null and body_sprite.material_override == null:
		body_sprite.shaded = true
		body_sprite.double_sided = true
	for child in root.get_children():
		if child is Sprite3D and child != body_sprite and child.material_override == null:
			if child.name in [&"Sprite", &"Body", &"MerchantSprite", &"NPCSprite"]:
				child.shaded = true
				child.double_sided = true


func _estimate_enemy_width(actor: Node3D) -> float:
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite != null and sprite.texture != null:
		var frame_w := float(sprite.region_rect.size.x) if sprite.region_enabled and sprite.region_rect.size.x > 0.0 else float(sprite.texture.get_width()) / float(maxi(1, sprite.hframes))
		var world_w := frame_w * sprite.pixel_size * absf(sprite.scale.x) * absf(actor.scale.x)
		return clampf(world_w * 0.62, 1.05, 3.2)
	return 1.45


func _register_enemy(enemy: EnemyCharacter) -> void:
	if _enemies.has(enemy):
		return
	_shade_actor_sprites(enemy)
	_attach_shadow(enemy, _estimate_enemy_width(enemy), false)
	if is_instance_valid(player_light) and not enemy.scene_file_path.ends_with("training_dummy.tscn"):
		_attach_enemy_glow(enemy)


func _attach_shadow(actor: Node3D, base_width: float, is_dummy: bool) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "EnemyDynamicShadow"
	mesh_inst.mesh = _shadow_mesh
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _shadow_shader
	mat.set_shader_parameter("opacity", 0.42)
	mat.set_shader_parameter("stretch", 0.35)
	mesh_inst.material_override = mat
	actor.add_child(mesh_inst)
	mesh_inst.position = Vector3(0.0, 0.025, 0.0)
	_enemies[actor] = {
		"mesh": mesh_inst,
		"mat": mat,
		"width": base_width,
		"is_dummy": is_dummy,
	}
	actor.tree_exiting.connect(_unregister_enemy.bind(actor), CONNECT_ONE_SHOT)


func _unregister_enemy(actor: Node3D) -> void:
	_enemies.erase(actor)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(stage) or not is_instance_valid(stage.player):
		return
	_time += delta

	var player := stage.player
	if is_instance_valid(player_light):
		var base_e := lerpf(PLAYER_LIGHT_DAY_ENERGY, PLAYER_LIGHT_NIGHT_ENERGY, _darkness)
		var breath := 1.0 + 0.04 * sin(_time * 2.6)
		player_light.light_energy = base_e * breath
	if is_instance_valid(_player_pool):
		var pmat := _player_pool.material_override as StandardMaterial3D
		if pmat != null:
			pmat.albedo_color = Color(_player_light_tint, lerpf(0.56, 0.78, _darkness) * (1.0 + 0.05 * sin(_time * 2.6)))
			_enemy_pool_material.albedo_color = Color(_player_light_tint, pmat.albedo_color.a * ENEMY_POOL_ALPHA)

	var has_player_light := is_instance_valid(player_light)
	var player_pos := player.global_position
	var light_pos := player_light.global_position if has_player_light else (player_pos + Vector3(0.0, 2.25, 0.55))

	for actor in _enemies.keys():
		if not is_instance_valid(actor) or not actor.is_inside_tree():
			_enemies.erase(actor)
			continue
		var entry: Dictionary = _enemies[actor]
		var shadow := entry.mesh as MeshInstance3D
		if not is_instance_valid(shadow):
			_enemies.erase(actor)
			continue
		var alive := true
		if not bool(entry.is_dummy) and actor is EnemyCharacter:
			alive = (actor as EnemyCharacter).health > 0.0
		var aura := entry.get("aura") as OmniLight3D
		if is_instance_valid(aura):
			aura.visible = alive and actor.sprite.visible and has_player_light
			if aura.is_visible_in_tree():
				aura.light_energy = player_light.light_energy * ENEMY_LIGHT_SCALE
		if not actor.is_visible_in_tree() or not alive:
			shadow.hide()
			continue
		shadow.show()

		var pos: Vector3 = actor.global_position
		var from_player := Vector2(pos.x - light_pos.x, pos.z - light_pos.z)
		var dist_p := from_player.length()
		var player_w := 0.0
		if has_player_light:
			player_w = clampf(1.0 - dist_p / (PLAYER_LIGHT_RANGE + 1.0), 0.0, 1.0)
			player_w = player_w * player_w * lerpf(1.15, 1.35, _darkness)
		var accum_dir := Vector2.ZERO
		var total_w := 0.0
		if player_w > 0.005 and dist_p > 0.05:
			accum_dir += (from_player / dist_p) * player_w * 1.6
			total_w += player_w * 1.6

		var best_torch_w := 0.0
		var best_torch_dir := Vector2.ZERO
		for light in _env_lights:
			if not is_instance_valid(light) or not light.is_visible_in_tree() or light.light_cull_mask == 0:
				continue
			var lp := light.global_position
			if absf(lp.y - pos.y) > 4.2:
				continue
			var v := Vector2(pos.x - lp.x, pos.z - lp.z)
			var d := v.length()
			var r := maxf(light.omni_range, 4.0)
			if d >= r or d < 0.08:
				continue
			var w := pow(1.0 - d / r, 2.0) * clampf(light.light_energy / 2.2, 0.3, 1.4)
			if w > best_torch_w:
				best_torch_w = w
				best_torch_dir = v / d
		if best_torch_w > 0.01:
			accum_dir += best_torch_dir * best_torch_w
			total_w += best_torch_w

		var width: float = float(entry.width)
		var mat := entry.mat as ShaderMaterial
		if total_w > 0.02 and accum_dir.length_squared() > 0.0001:
			var cast_dir := accum_dir.normalized()
			var strength := clampf(total_w, 0.0, 1.35)
			var side_factor := clampf((dist_p - 0.50) / 3.0, 0.22, 1.0) if player_w >= best_torch_w else 0.78
			var stretch := clampf(strength * side_factor, 0.0, 1.0)
			var shadow_len := width * (1.35 + stretch * 1.75)
			var offset_dist := width * (0.18 + stretch * 0.55)
			shadow.global_position = Vector3(pos.x + cast_dir.x * offset_dist, pos.y + 0.028, pos.z + cast_dir.y * offset_dist)
			shadow.global_basis = Basis(Vector3.UP, atan2(cast_dir.x, cast_dir.y))
			shadow.scale = Vector3(width * 1.18, 1.0, shadow_len)
			mat.set_shader_parameter("stretch", stretch)
			mat.set_shader_parameter("opacity", clampf(0.36 + strength * 0.46, 0.34, 0.84))
		else:
			shadow.global_position = Vector3(pos.x, pos.y + 0.028, pos.z)
			shadow.global_basis = Basis.IDENTITY
			shadow.scale = Vector3(width * 1.08, 1.0, width * 0.92)
			mat.set_shader_parameter("stretch", 0.0)
			mat.set_shader_parameter("opacity", lerpf(0.34, 0.28, _darkness))
