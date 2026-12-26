extends Node
## Curated runtime combat assets, not the vendor libraries or every level.
signal progressed(completed: int, total: int)
const FX := preload("res://scenes/player/battle_vfx.gd")
const PIXEL_EFFECTS := [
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
const SHADER_STEPS := 7 # Three custom shaders and four visual scenes.
var prepared := false

func prepare() -> void:
	if prepared:
		return
	var total := PIXEL_EFFECTS.size() + PVFX_EFFECTS.size() + SOUNDS.size() + SHADER_STEPS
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
		var effects: Array = PIXEL_EFFECTS if source == "pixelfx" else PVFX_EFFECTS
		for effect_id: String in effects:
			# One sheet/manifest per frame also works without Web thread support.
			await get_tree().process_frame
			var frames := FX.prepare_frames(source, effect_id)
			if frames == null:
				succeeded = false
			else:
				flat.texture = frames.get_frame_texture("default", 0)
				flat.scale = Vector2.ONE * 24.0 / maxf(flat.texture.get_width(), 1.0)
				world.sprite_frames = frames
				world.frame = 0
				world.pixel_size = 2.0 / maxf(flat.texture.get_width(), 1.0)
				# Loading alone cannot force the first GPU upload/2D shader draw.
				await RenderingServer.frame_post_draw
			completed += 1
			progressed.emit(completed, total)
	flat.hide()
	world.hide()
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
