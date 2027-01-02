extends Node
## Curated runtime combat assets, not the vendor libraries or every level.
signal progressed(completed: int, total: int)
const FX := preload("res://scenes/player/battle_vfx.gd")
const PIXEL_EFFECTS := [
	"pickups/exp-orb", "pickups/gold-coin", "pickups/gold-burst", "melee/enemy-cleave",
	"ui/skill-select", "ui/skill-upgrade", "explosions/plasma-explosion",
	"melee/sword-slash", "melee/spear-sweep",
	"nature/leaf-storm", "fire/fire-ring", "arcane/mana-burst",
	"ice/frost-breath", "ice/snowflake-burst",
	"lightning/zap-hit", "lightning/lightning-strike", "lightning/thunderclap",
	"impacts/hit-spark", "impacts/impact-frame", "impacts/parry",
	"spawn/poof", "spawn/soul-rise", "spawn/respawn-beam", "pickups/collect-burst",
	"arcane/spell-charge", "arcane/rune-shield", "arcane/rune-ground", "arcane/rune-shield-perfect", "arcane/rune-shield-break",
	"ice/frost-nova", "lightning/electrified", "status/slowed",
	"projectiles/orb-white", "projectiles/orb-fire", "projectiles/orb-ice", "projectiles/orb-lightning",
]
const PVFX_EFFECTS := [
	"smoke/dash-dust", "status/burning-aura", "status/frozen-chill", "ice/freeze-encase",
	"wind/wind-blade", "wind/whirlwind", "wind/wind-gust", "explosions/fire-nova",
	"fire/lava-burst", "fire/fire-pillar", "fire/meteor-strike",
	"ice/ice-spike", "lightning/static-burst",
	"lightning/lightning-strike", "impacts/shockwave-ring",
]
const SOUNDS := [
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 3.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Parry 1.ogg",
	"Attacks/Sword Attacks Hits and Blocks/Sword Blocked 1.ogg",
	"Chopping and Mining/chop 1.ogg",
	"Spells/Spell Impact 1.ogg", "Spells/Spell Impact 2.ogg", "Spells/Spell Impact 3.ogg",
	"Spells/Fireball 1.ogg", "Spells/Fireball 3.ogg", "Spells/Firespray 1.ogg",
	"Spells/Ice Throw 1.ogg", "Spells/Ice Freeze 1.ogg", "Spells/Ice Wall 1.ogg",
	# Còn lại các SFX mà BattleFX.play_skill_sound gọi: nạp sẵn để lần dùng đầu
	# (lướt, tuyệt kỹ gió/lửa/băng) không phải giải mã OGG giữa trận.
	"Attacks/Sword Attacks Hits and Blocks/Sword Unsheath 2.ogg",
	"Spells/Wave Attack 1.ogg", "Spells/Rock Meteor Swarm 1.ogg", "Spells/Ice Barrage 1.ogg",
]
# Compile the real combat shaders too; a generic sprite draw cannot cover them.
const CUSTOM_SHADERS := [
	preload("res://scenes/player/melee_range.gdshader"),
	preload("res://scenes/player/ultimate_neon.gdshader"),
	preload("res://scenes/player/ultimate_screen_glow.gdshader"),
]
const VISUAL_SCENES := [FX.SLASH, FX.SHIELD, FX.EMBER_SLASH, FX.EMBER_RING]
const TELEGRAPH := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const TRAIL := preload("res://ui/navigation_trail.gd")
const SHADER_STEPS := 8 # Three custom shaders, one dash warning and four visual scenes.
# Keys match the attack pattern in ItemCatalog and the skill IDs returned by GameManager.
const LOADOUT_EFFECTS := {
	"charge_orb": ["fire/fireball", "explosions/small-explosion", "fire/magma-sigil"],
	"meteor_rune": ["fire/fire-charge", "fire/magma-sigil", "fire/meteor"],
	"laser_beam": ["ice/cryo-beam", "ice/ice-shatter"],
	"frost_fan": ["ice/ice-lance"],
	"chain_arc": ["lightning/spark-arc"],
	"summon_swords": ["projectiles/lightning-sword"],
	"boomerang_chakram": ["wind/wind-chakram", "wind/upgrade-gust"],
	"homing_wave": ["wind/sound-wave", "wind/upgrade-gust"],
	"active_fire_1": ["fire/magma-sigil", "fire/flame-pillar"],
	"active_ice_1": ["ice/ice-crystal", "ice/ice-lance", "ice/ice-shatter"],
	"active_wind_1": ["wind/wind-vortex", "wind/upgrade-gust"],
	"active_lightning_1": ["lightning/tesla-coil", "lightning/spark-arc"],
	"ultimate_fire_2": ["fire/fire-god-impact"],
}
const WAVE_EFFECTS := {
	"demon_slime.tscn": ["bosses/slime-magma-wave", "fire/fireball"],
	"undead_executioner.tscn": ["bosses/reaper-scythe-wave", "bosses/reaper-void-spikes"],
	"necromancer.tscn": ["bosses/necro-skull-bolt", "bosses/necro-soul-nova"],
}
var prepared := false
# Keep both rendered materials across attacks. The renderer can discard the
# generated StandardMaterial3D programs when the last warning disappears.
var _warning_material: StandardMaterial3D
var _warning_halo: StandardMaterial3D
var _prompt_label: Label3D
var _overlay_sprite: Sprite3D
var _scoped_draws: Dictionary = {}
var _owned: Dictionary = {}

func stage_effects(stage: Stage) -> Array:
	var selected := {}
	var equipment: Dictionary = GameManager.inventory.definition_for_slot("main")
	var keys := GameManager.active_skill_loadout()
	keys.append(str(equipment.get("attack_pattern", "")))
	keys.append(GameManager.selected_ultimate_skill)
	for key in keys:
		for id in LOADOUT_EFFECTS.get(key, []):
			selected[id] = true
	# Inspect wave resources only. Instantiating actors here could run gameplay code.
	for spawner: RoomWaveSpawner in stage.find_children("*", "RoomWaveSpawner", true, false):
		if spawner.config == null:
			continue
		for wave in spawner.config.waves:
			if wave == null:
				continue
			for entry in wave.entries:
				if entry != null and entry.enemy_scene != null and entry.count > 0:
					for id in WAVE_EFFECTS.get(entry.enemy_scene.resource_path.get_file(), []):
						selected[id] = true
	if stage.scene_file_path.get_file() in ["castle.tscn", "castle_b2.tscn"]:
		selected["cinematic/ascent-wind"] = true
		selected["cinematic/ascent-runes"] = true
	return selected.keys()

func prepare(stage: Stage) -> void:
	var wanted := stage_effects(stage)
	# Only retire cache entries created here, after the previous stage has exited.
	# Live sprites retain their own references. Leave gameplay-loaded entries alone.
	for id in _scoped_draws.keys():
		if id in wanted:
			continue
		if _owned.has(id) and FX._pixel_frames_cache.get(id) == _scoped_draws[id]:
			FX._pixel_frames_cache.erase(id)
			FX._pixel_frames_cache.erase(id + ":metadata")
		_owned.erase(id)
		_scoped_draws.erase(id)
	var pending: Array = [] if prepared else PIXEL_EFFECTS.duplicate()
	for id in wanted:
		if not _scoped_draws.has(id) or _scoped_draws[id] != FX._pixel_frames_cache.get(id):
			pending.append(id)
	if prepared and pending.is_empty():
		return
	var total := pending.size()
	if not prepared:
		total += PVFX_EFFECTS.size() + SOUNDS.size() + SHADER_STEPS
	var completed := 0
	var succeeded := true
	var viewport := SubViewport.new()
	viewport.size = Vector2i(32, 32)
	viewport.world_3d = World3D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 3, 4)
	camera.rotation_degrees.x = -36.87
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.0
	viewport.add_child(camera)
	var flat := Sprite2D.new()
	flat.position = Vector2(16, 16)
	flat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(flat)
	var world := AnimatedSprite3D.new()
	world.shaded = false
	world.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	viewport.add_child(world)
	for source: String in ["pixelfx", "pvfx"]:
		if prepared and source == "pvfx":
			break
		var effects: Array = pending if source == "pixelfx" else PVFX_EFFECTS
		for effect_id: String in effects:
			# One sheet/manifest per frame also works without Web thread support.
			await get_tree().process_frame
			var scoped := source == "pixelfx" and effect_id in wanted
			var already_cached := scoped and FX._pixel_frames_cache.has(effect_id)
			var frames := FX.prepare_frames(source, effect_id)
			if frames == null:
				# Missing scoped entries are retried independently on the next visit.
				if not scoped:
					succeeded = false
			else:
				flat.texture = frames.get_frame_texture("default", 0)
				flat.scale = Vector2.ONE * 24.0 / maxf(flat.texture.get_width(), 1.0)
				world.sprite_frames = frames
				world.frame = 0
				world.pixel_size = 2.0 / maxf(flat.texture.get_width(), 1.0)
				# Loading alone cannot force the first GPU upload/2D shader draw.
				await RenderingServer.frame_post_draw
				if scoped:
					_scoped_draws[effect_id] = frames
					if not already_cached:
						_owned[effect_id] = true
			completed += 1
			progressed.emit(completed, total)
	if prepared:
		viewport.queue_free()
		return
	flat.hide()
	world.hide()
	# Use the same outline, halo, floor shader and rune as an actual melee dash.
	# Never share live tint/progress between simultaneous warnings.
	var warning := TELEGRAPH.new()
	warning.setup_rectangle(1.25, 2.0, Color(1.0, 0.36, 0.14))
	warning.add_charge(2.0, false)
	# Draw with the real viewport's lighting variants under the opaque loading
	# cover. Parent outside Stage to avoid fog, actor and room registration.
	var trail_warmup := TRAIL.create_warmup_instance()
	if _prompt_label == null:
		_prompt_label = Label3D.new()
		_prompt_label.name = "WarmupPromptLabel"
		_prompt_label.font = preload("res://ui/pixel_theme.gd").font()
		_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prompt_label.no_depth_test = true
		_prompt_label.font_size = 32
		_prompt_label.outline_size = 8
		_prompt_label.text = "F"
		_prompt_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_prompt_label, false, Node.INTERNAL_MODE_BACK)
	if _overlay_sprite == null:
		# Matches MentorGuide/FlyingBook (unshaded nearest billboard with no_depth_test).
		_overlay_sprite = Sprite3D.new()
		_overlay_sprite.name = "WarmupOverlaySprite"
		_overlay_sprite.texture = TRAIL.SHEET
		_overlay_sprite.pixel_size = 0.005
		_overlay_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_overlay_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_overlay_sprite.shaded = false
		_overlay_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_overlay_sprite.no_depth_test = true
		_overlay_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_overlay_sprite, false, Node.INTERNAL_MODE_BACK)
	var main_camera := get_viewport().get_camera_3d()
	if main_camera != null and get_tree().paused:
		var focus_pos := main_camera.project_position(get_viewport().get_visible_rect().get_center(), 5.0)
		add_child(warning)
		warning.global_position = focus_pos
		add_child(trail_warmup)
		trail_warmup.global_position = focus_pos
		_prompt_label.global_position = focus_pos
		_overlay_sprite.global_position = focus_pos
	else:
		viewport.add_child(warning)
		viewport.add_child(trail_warmup)
		_prompt_label.global_position = Vector3.ZERO
		_overlay_sprite.global_position = Vector3.ZERO
	_prompt_label.visible = true
	_overlay_sprite.visible = true
	await RenderingServer.frame_post_draw
	_warning_material = warning.material_override as StandardMaterial3D
	_warning_halo = warning._glow.material_override as StandardMaterial3D
	# Keep both warmed overlay nodes hidden in tree so their generated
	# StandardMaterial3D keys stay referenced and WebGL never recompiles them on arrival.
	_prompt_label.visible = false
	_overlay_sprite.visible = false
	warning.queue_free()
	trail_warmup.queue_free()
	completed += 1
	progressed.emit(completed, total)
	# Use the already-cached combat atlas; no additional large sheet is pinned.
	var slash_frames := FX.prepare_frames("pixelfx", "melee/sword-slash")
	var slash_texture: Texture2D = slash_frames.get_frame_texture("default", 0) if slash_frames != null else null
	for shader: Shader in CUSTOM_SHADERS:
		var material := ShaderMaterial.new()
		material.shader = shader
		var visual: Node
		if shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			var quad := ColorRect.new()
			quad.size = Vector2(32, 32)
			quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			quad.material = material
			material.set_shader_parameter("strength", 0.5)
			visual = quad
		else:
			var quad := MeshInstance3D.new()
			quad.mesh = QuadMesh.new()
			quad.material_override = material
			var atlas := slash_texture as AtlasTexture
			var sheet: Texture2D = atlas.atlas if atlas != null else slash_texture
			material.set_shader_parameter("slash_sheet" if shader == CUSTOM_SHADERS[0] else "sprite_texture", sheet)
			material.set_shader_parameter("strength" if shader == CUSTOM_SHADERS[0] else "intensity", 1.0)
			visual = quad
		viewport.add_child(visual)
		await RenderingServer.frame_post_draw
		visual.queue_free()
		completed += 1
		progressed.emit(completed, total)
	for scene: PackedScene in VISUAL_SCENES:
		var original := scene.instantiate()
		var visual: Node
		if original is Node3D:
			# Copy only render nodes, without vendor scripts, audio or animations.
			visual = _copy_render_nodes(original)
			original.free()
		else:
			# Ember is a procedural visual-only Node2D; freeze a visible frame.
			visual = original
			visual.set("autoplay", false)
			visual.set("free_on_finish", false)
			visual.position = Vector2(16, 16)
			visual.scale = Vector2.ONE * 0.08
		viewport.add_child(visual)
		if visual is Node2D:
			visual.call("play")
			visual.call("advance", 0.15)
			visual.set_process(false)
		# Give particle simulation a process frame before submitting its draw.
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		visual.queue_free()
		completed += 1
		progressed.emit(completed, total)
	for sound: String in SOUNDS:
		await get_tree().process_frame
		if FX.prepare_sound(sound) == null:
			succeeded = false
			push_warning("Combat warmup: missing sound " + sound)
		completed += 1
		progressed.emit(completed, total)
	viewport.queue_free()
	prepared = succeeded

func _copy_render_nodes(source: Node3D) -> Node3D:
	var copy: Node3D
	if source is MeshInstance3D:
		var mesh := MeshInstance3D.new()
		mesh.mesh = source.mesh
		mesh.material_override = source.material_override
		copy = mesh
	elif source is GPUParticles3D:
		var particles := GPUParticles3D.new()
		particles.material_override = source.material_override
		particles.process_material = source.process_material
		particles.amount = source.amount
		particles.lifetime = source.lifetime
		particles.local_coords = source.local_coords
		particles.transform_align = source.transform_align
		particles.draw_passes = source.draw_passes
		for index in source.draw_passes:
			particles.set_draw_pass_mesh(index, source.get_draw_pass_mesh(index))
		particles.preprocess = 0.2
		particles.emitting = true
		copy = particles
	else:
		copy = Node3D.new()
	copy.transform = source.transform
	for child in source.get_children():
		if child is Node3D and not child is AudioStreamPlayer3D:
			copy.add_child(_copy_render_nodes(child))
	return copy
