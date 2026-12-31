class_name BattleVFX
extends RefCounted

const SLASH: PackedScene = preload("res://assets/vendor/BattleFXFree/BattleFXFree/assets/BinbunVFX_Vol2/BattleFX/effects/slash/vfx_blank_slash.tscn")
const SHIELD: PackedScene = preload("res://assets/vendor/BattleFXFree/BattleFXFree/assets/BinbunVFX_Vol2/BattleFX/effects/shield/vfx_blank_shield_01.tscn")
const EMBER_SLASH: PackedScene = preload("res://assets/effects/emberline/effects/slash_arc.tscn")
const EMBER_RING: PackedScene = preload("res://assets/effects/emberline/effects/impact_ring.tscn")
const PIXELFX_ROOT := "res://assets/effects/pixelfx/"
const PVFX_ROOT := "res://assets/vendor/pvfx-foundry-thirteen-spritesheets/effects/"
const WORLD_VFX_ANCHOR = preload("res://scenes/player/world_vfx_anchor.gd")
const POOL := preload("res://scripts/scene_node_pool.gd")
const ATTACK_FX_AXIS_OFFSET := -PI / 2.0
const SKILL_VFX_SPEED_SCALE := 1.2
const SOUND_ROOT := "res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/"
## Cộng thêm cho mọi hiệu ứng combat: slider SFX tối đa là 100% nên phải tăng ở đây.
const SFX_BOOST_DB := 6.0
static var _pixel_frames_cache: Dictionary = {}
static var _pvfx_frames_cache: Dictionary = {}
static var _sound_cache: Dictionary = {}
static var _sfx_rng := RandomNumberGenerator.new()
static var _sfx_rng_ready := false
static var _last_exp_burst_msec := 0
static var _last_gold_burst_msec := 0


## Loading uses the same caches as live combat; no temporary gameplay actors.
static func prepare_frames(source: String, effect_id: String) -> SpriteFrames:
	return _load_status_frames(source, effect_id)


static func prepare_sound(relative_path: String) -> AudioStream:
	if _sound_cache.has(relative_path):
		return _sound_cache[relative_path] as AudioStream
	var path := SOUND_ROOT + relative_path
	if not ResourceLoader.exists(path, "AudioStream"):
		return null
	var stream := load(path) as AudioStream
	if stream != null:
		_sound_cache[relative_path] = stream
	return stream


static func slash(parent: Node3D, position: Vector3, form: String, direction: Vector3, scale: float = 0.42) -> Node3D:
	return _spawn(SLASH, parent, position, form, direction, scale, true, 0.42, ATTACK_FX_AXIS_OFFSET)


static func skill_hit(parent: Node3D, at: Vector3, form: String, direction: Vector3) -> void:
	match form:
		"wind": _spawn_pixelfx(parent, "nature/leaf-storm", at, form, Vector3.ZERO, 1.05, 0.18)
		"fire": _burst(parent, "fire/fire-ring", at, 1.1, 5.0)
		"ice": _burst(parent, "ice/snowflake-burst", at, 1.25, 4.5)
		"lightning": _spawn_pixelfx(parent, "lightning/zap-hit", at, form, direction, 1.25)
		_: impact(parent, at, form, direction)


static func _burst(parent: Node3D, id: String, at: Vector3, radius: float, speed: float, tint := Color.WHITE, start_time := 0.0) -> void:
	if id == "ice/frost-nova":
		_spawn_ground_pixelfx(parent, id, at, radius, speed, tint, start_time)
		return
	var effect := _spawn_pixelfx(parent, id, at, "", Vector3.ZERO, radius)
	if effect:
		var sprite := effect.get_child(0) as AnimatedSprite2D
		sprite.speed_scale = speed
		sprite.modulate = tint
		if start_time > 0.0:
			sprite.frame = int(start_time * sprite.sprite_frames.get_animation_speed("default"))


static func _spawn_ground_pixelfx(parent: Node3D, id: String, at: Vector3, radius: float, speed: float = SKILL_VFX_SPEED_SCALE, tint := Color.WHITE, start_time := 0.0) -> AnimatedSprite3D:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var stage := parent.get_tree().current_scene as Node3D
	var host: Node3D = stage if stage != null else parent
	var frames := _load_pixelfx_frames(id)
	if frames == null:
		return null
	var meta: Dictionary = _pixel_frames_cache.get(id + ":metadata", {}) as Dictionary
	var frame_size: Array = meta.get("frameSize", [288, 288])
	var pivot: Array = meta.get("pivot", [float(frame_size[0]) * 0.5, float(frame_size[1]) * 0.5])
	var ground_pos := Vector3(at.x, at.y + 0.09, at.z)
	var floor_normal := Vector3.UP
	var world := parent.get_world_3d()
	if world != null and world.direct_space_state != null:
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.65, at + Vector3.DOWN * 2.5, 1)
		ray.collide_with_areas = false
		var hit := world.direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit.get("position", at)
			var hit_n: Vector3 = hit.get("normal", Vector3.UP)
			if hit_n.y > 0.65:
				floor_normal = hit_n.normalized()
				ground_pos = hit_pos + floor_normal * 0.09
	var sprite := AnimatedSprite3D.new()
	sprite.name = "GroundPixelFX_" + id.replace("/", "_")
	sprite.sprite_frames = frames
	sprite.animation = "default"
	sprite.pixel_size = (radius * 2.0) / maxf(1.0, float(frame_size[0]) * 0.78)
	sprite.centered = true
	sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.double_sided = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.render_priority = 1
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = tint
	sprite.speed_scale = speed
	sprite.top_level = true
	host.add_child(sprite)
	sprite.global_position = ground_pos
	var basis_x := Vector3.FORWARD.cross(floor_normal)
	if basis_x.length_squared() < 0.001:
		basis_x = Vector3.RIGHT
	else:
		basis_x = basis_x.normalized()
	var basis_y := floor_normal.cross(basis_x).normalized()
	sprite.global_basis = Basis(basis_x, basis_y, floor_normal)
	if start_time > 0.0:
		sprite.frame = int(start_time * frames.get_animation_speed("default"))
	if not frames.get_animation_loop("default"):
		sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.play("default")
	return sprite


static func skill_effect(form: String, slot: String, base_effect: String) -> String:
	var skill_id := "active_%s_%d" % [form, 1 if slot == "z" else 2]
	var tier := GameManager.skill_visual_tier(skill_id)
	return "%s/%s%d" % [form, slot, tier] if tier > 1 else base_effect


static func cast_aura(player: Node3D, form: String, duration: float, ultimate := false) -> void:
	# Attach to the caster so movement during the buff or fuse keeps the pivot aligned.
	var fire := form == "fire"
	var id := "arcane/spell-charge" if fire else "nature/leaf-storm"
	if not ultimate:
		id = skill_effect(form, "x", id)
	var tag := "FireFuse" if fire else ("WindVortex" if ultimate else "WindHaste")
	var size := 0.6 if ultimate else 0.4
	var aura := _attach_status_fx(player, tag, "pixelfx", id, duration, size, 0.9 if fire else 0.72, Vector3.UP * (0.45 if fire else 0.0))
	if aura:
		var meta: Dictionary = _pixel_frames_cache[id + ":metadata"]
		aura.offset = Vector2(meta.frameSize[0] * 0.5 - meta.pivot[0], meta.pivot[1] - meta.frameSize[1] * 0.5)
		if id in ["arcane/spell-charge", "nature/leaf-storm"]:
			aura.modulate = Color(Color("ff862c") if fire else Color("81ffdc"), aura.modulate.a)
		aura.speed_scale = 1.6 if ultimate else 1.0


static func frost_cone(parent: Node3D, origin: Vector3, aim: Vector3, reach: float) -> void:
	# Frost breath starts near the left edge. Fan out along the cone instead of centering on the caster.
	var id := skill_effect("ice", "x", "ice/frost-breath")
	for angle in [-19.0, 0.0, 19.0]:
		var ray := aim.rotated(Vector3.UP, deg_to_rad(angle))
		var effect := _spawn_pixelfx(parent, id, origin, "ice", ray, reach * 0.55, 0.42)
		if effect:
			effect.modulate.a = 0.88 if angle == 0.0 else 0.55
			effect.call("fit_segment", origin + ray * reach, 166.0)


static func lightning_beam(parent: Node3D, origin: Vector3, target: Vector3) -> void:
	var direction := target - origin
	if direction.length_squared() < 0.001:
		return
	var effect := _spawn_pixelfx(parent, skill_effect("lightning", "x", "lightning/zap-hit"), target, "lightning", direction, 1.7)
	if effect:
		# The arc begins 66 pixels behind the contact pivot in zap-hit.
		effect.call("fit_segment", origin, 66.0)


static func storm_bolt(parent: Node3D, at: Vector3) -> void:
	# Skip the long warning on this instant hit and begin with the descending bolt.
	_burst(parent, "lightning/lightning-strike", at, 2.6, 2.5, Color.WHITE, 0.66)


static func fire_eruption(player: Node3D, at: Vector3, radius: float, ultimate := false) -> void:
	# Let the inner flash die away before the outer flames crest.
	if ultimate:
		_burst(player, "fire/fire-ring", at, radius * 0.55, 5.2, Color("ffb57680"))
	_burst(player, "fire/fire-ring", at, radius * 1.14, 2.8, Color("ffffffbb"))


static func elemental_wave(player: Node3D, at: Vector3, form: String, radius: float) -> void:
	match form:
		"ice": _burst(player, "ice/frost-nova", at, radius, 2.1)
		"wind": _burst(player, "arcane/mana-burst", at, radius, 2.6, Color("67ffcf"))
		"lightning": _burst(player, "lightning/thunderclap", at, radius, 2.6, Color("ffdf72"))


static func elemental_orb(projectile: Node3D, form: String, _direction: Vector3) -> AnimatedSprite3D:
	var palette := form if form in ["fire", "ice", "lightning"] else "white"
	var effect_id := "projectiles/orb-" + palette
	var frames := _load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var metadata: Dictionary = _pixel_frames_cache[effect_id + ":metadata"]
	var frame_size: Array = metadata["frameSize"]
	var pivot: Array = metadata["pivot"]
	var sprite := AnimatedSprite3D.new()
	sprite.name = "OrbVisual"
	sprite.sprite_frames = frames
	sprite.pixel_size = 3.6 / float(frame_size[0])
	sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.top_level = true
	sprite.speed_scale = SKILL_VFX_SPEED_SCALE
	projectile.add_child(sprite)
	sprite.global_position = projectile.global_position
	sprite.play("default")
	return sprite


static func upgrade_cast(parent: Node3D, at: Vector3, form: String, aim: Vector3) -> void:
	var ids := {"wind": "wind/upgrade-gust", "fire": "fire/fire-god-impact", "ice": "ice/upgrade-shatter", "lightning": "lightning/upgrade-zap"}
	_spawn_pixelfx(parent, str(ids.get(form, "wind/upgrade-gust")), at, form, aim, 0.7, 0.65)


static func claw(parent: Node3D, position: Vector3, form: String, direction: Vector3, scale: float = 0.6) -> Node2D:
	var effect_id := "ice/ice-shatter" if form == "ice" else "melee/claw-swipe"
	return _spawn_pixelfx(parent, effect_id, position, form, direction, scale)


static func impact(parent: Node3D, position: Vector3, form: String, direction: Vector3, scale: float = 0.28, process_while_paused: bool = false) -> Node2D:
	return _spawn_pixelfx(parent, "impacts/hit-spark", position, form, direction, scale, 0.0, process_while_paused)


static func camera_impulse(source: Node3D, strength: float, duration: float) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree():
		return
	var camera := source.get_viewport().get_camera_3d()
	if camera == null or not camera.get_parent() is CameraRig:
		return
	if not camera.is_position_in_frustum(source.global_position + Vector3.UP * 0.7):
		return
	(camera.get_parent() as CameraRig).add_screen_shake(strength, duration)


static func camera_kick(source: Node3D, world_direction: Vector3, strength: float, duration: float = 0.12) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree():
		return
	var camera := source.get_viewport().get_camera_3d()
	if camera == null or not camera.get_parent() is CameraRig:
		return
	if not camera.is_position_in_frustum(source.global_position + Vector3.UP * 0.7):
		return
	(camera.get_parent() as CameraRig).add_directional_kick(world_direction, strength, duration)


static func combat_vibration(milliseconds: int) -> void:
	if GameSettings.values.get("combat_vibration", false) and (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")):
		Input.vibrate_handheld(milliseconds)


static func cast_recoil(player: Node3D, direction: Vector3, beat: int) -> void:
	camera_kick(player, -direction, [0.040, 0.060, 0.100][beat], [0.085, 0.10, 0.135][beat])


static func skill_release(player: Node3D, direction: Vector3, skill_id: String) -> void:
	# Delayed spells get their main impulse from the eruption or the first arc.
	var delayed := skill_id in ["active_fire_1", "active_fire_2", "active_lightning_1"]
	camera_kick(player, -direction, 0.05 if delayed else 0.085, 0.13)
	if delayed:
		return
	if skill_id.begins_with("active_wind"):
		camera_impulse(player, 0.046, 0.13)
	elif skill_id.begins_with("active_ice"):
		camera_impulse(player, 0.078, 0.115)
	elif skill_id.begins_with("active_lightning"):
		camera_impulse(player, 0.095, 0.105)
	else:
		camera_impulse(player, 0.085, 0.16)


## Hold only the cosmetic squash at its peak. Never pause the actor, its
## AnimationPlayer (which can drive damage), or the simulation. A later hit
## can kill and replace the tween before the hold expires.
static func hold_impact_pose(actor: Node3D, seconds: float) -> void:
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite == null or not sprite.has_meta(&"vfx_squash_tween"):
		return
	var squash := sprite.get_meta(&"vfx_squash_tween") as Tween
	if squash == null or not squash.is_valid() or not squash.is_running():
		return
	squash.pause()
	var hold := sprite.create_tween()
	hold.tween_interval(seconds)
	hold.tween_callback(func() -> void:
		if squash.is_valid():
			squash.play())


static func hit_flash_and_squash(actor: Node3D, _impact_dir: Vector3 = Vector3.ZERO, heavy: bool = false, mild: bool = false, apply_squash: bool = true) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var sprite := actor.get_node_or_null("Sprite3D") as Sprite3D
	if sprite == null:
		return
	var had_flash := false
	if sprite.has_meta(&"vfx_hit_flash_tween"):
		var flash_tween_prev: Variant = sprite.get_meta(&"vfx_hit_flash_tween")
		if flash_tween_prev is Tween and is_instance_valid(flash_tween_prev):
			flash_tween_prev.kill()
			had_flash = true
	if not had_flash:
		sprite.set_meta(&"vfx_base_modulate", sprite.modulate)
	var base_mod: Color = sprite.get_meta(&"vfx_base_modulate", Color.WHITE)
	var peak := Color(1.6, 1.35, 1.25, base_mod.a) if mild else (Color(2.4, 2.25, 2.0, base_mod.a) if heavy else Color(2.05, 1.9, 1.75, base_mod.a))
	sprite.modulate = peak
	var flash_tween := sprite.create_tween()
	flash_tween.tween_interval(0.05 if mild else (0.085 if heavy else 0.06))
	flash_tween.tween_property(sprite, "modulate", base_mod, 0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_callback(func() -> void:
		if is_instance_valid(sprite) and sprite.has_meta(&"vfx_hit_flash_tween"):
			sprite.remove_meta(&"vfx_hit_flash_tween"))
	sprite.set_meta(&"vfx_hit_flash_tween", flash_tween)
	if mild or not apply_squash:
		return
	var had_squash := false
	if sprite.has_meta(&"vfx_squash_tween"):
		var scale_tween_prev: Variant = sprite.get_meta(&"vfx_squash_tween")
		if scale_tween_prev is Tween and is_instance_valid(scale_tween_prev):
			scale_tween_prev.kill()
			had_squash = true
	if not had_squash:
		sprite.set_meta(&"vfx_base_scale", sprite.scale)
	var base_scale: Vector3 = sprite.get_meta(&"vfx_base_scale", sprite.scale)
	var stretch := Vector3(1.15, 0.87, 1.0) if heavy else Vector3(1.09, 0.92, 1.0)
	sprite.scale = Vector3(base_scale.x * stretch.x, base_scale.y * stretch.y, base_scale.z)
	var scale_tween := sprite.create_tween()
	scale_tween.tween_property(sprite, "scale", base_scale, 0.12 if heavy else 0.095).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale_tween.tween_callback(func() -> void:
		if is_instance_valid(sprite) and sprite.has_meta(&"vfx_squash_tween"):
			sprite.remove_meta(&"vfx_squash_tween"))
	sprite.set_meta(&"vfx_squash_tween", scale_tween)


static func footstep(player: Node3D, dust: bool = false, move_dir: Vector3 = Vector3.ZERO) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var stage := player.get_tree().current_scene
	var path := stage.scene_file_path if stage != null else ""
	var kind := "footstep_dirt" if "garden" in path.to_lower() else "footstep_stone"
	preload("res://ui/ui_feedback.gd").play(player, kind, 1.0, -13.0, "SFX")
	if dust:
		_spawn_footstep_dust(player, move_dir)


static func _spawn_footstep_dust(player: Node3D, direction: Vector3) -> void:
	var stage := player.get_tree().current_scene as Node3D
	if stage == null:
		return
	var frames := _load_pvfx_frames("smoke/dash-dust")
	if frames == null:
		return
	var dust := POOL.take(stage, &"dust") as AnimatedSprite3D
	if dust == null:
		dust = _make_status_sprite("FootstepDust", frames, 0.16, 0.55, Vector3.ZERO)
	dust.stop()
	dust.rotation = Vector3.ZERO
	dust.top_level = true
	stage.add_child(dust)
	dust.global_position = player.global_position + Vector3.UP * 0.05
	var camera := player.get_viewport().get_camera_3d()
	if camera != null and direction.length_squared() > 0.001:
		var screen_start := camera.unproject_position(dust.global_position)
		var screen_direction := camera.unproject_position(dust.global_position + direction.normalized()) - screen_start
		if screen_direction.length_squared() > 0.001:
			dust.rotation.z = screen_direction.angle()
	dust.speed_scale = 1.35
	dust.animation_finished.connect(POOL.recycle.bind(dust, &"dust", 8), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	dust.play("default")


static func exp_pickup(player: Node3D) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if now - _last_exp_burst_msec < 130:
		return
	_last_exp_burst_msec = now
	var fx := _spawn_pixelfx(player, "pickups/collect-burst", player.global_position + Vector3.UP * 0.85, "", Vector3.ZERO, 0.62)
	if fx != null:
		fx.name = "ExpPickupBurst"
		var sprite := fx.get_child(0) as AnimatedSprite2D
		sprite.modulate = Color("8ef8ff")
		sprite.speed_scale = 3.0


static func gold_pickup(player: Node3D) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if now - _last_gold_burst_msec < 110:
		return
	_last_gold_burst_msec = now
	var fx := _spawn_pixelfx(player, "pickups/gold-burst", player.global_position + Vector3.UP * 0.85, "", Vector3.ZERO, 0.72)
	if fx != null:
		fx.name = "GoldPickupBurst"
		var sprite := fx.get_child(0) as AnimatedSprite2D
		sprite.modulate = Color("ffe680")
		sprite.speed_scale = 1.35


static func enemy_cleave(parent: Node3D, at: Vector3, direction: Vector3, world_width: float = 3.4, tint: Color = Color.WHITE, reusable := true) -> AnimatedSprite3D:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var frames := _load_pixelfx_frames("melee/enemy-cleave")
	if frames == null:
		return null
	var meta: Dictionary = _pixel_frames_cache.get("melee/enemy-cleave:metadata", {})
	var frame_size: Array = meta.get("frameSize", [160, 128])
	var pivot: Array = meta.get("pivot", [62, 64])
	var stage := parent.get_tree().current_scene as Node3D
	var host: Node3D = stage if stage != null else parent
	var slash_sprite := POOL.take(host, &"cleave") as AnimatedSprite3D if reusable else null
	if slash_sprite == null:
		slash_sprite = AnimatedSprite3D.new()
	slash_sprite.stop()
	slash_sprite.name = "EnemyCleaveFX"
	slash_sprite.sprite_frames = frames
	slash_sprite.pixel_size = world_width / maxf(1.0, float(frame_size[0]))
	slash_sprite.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	slash_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	slash_sprite.shaded = false
	slash_sprite.double_sided = true
	slash_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slash_sprite.modulate = tint
	slash_sprite.top_level = true
	host.add_child(slash_sprite)
	var flat_dir := Vector3(direction.x, 0.0, direction.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.RIGHT
	else:
		flat_dir = flat_dir.normalized()
	slash_sprite.global_position = at + flat_dir * 0.45
	# Lay the wide cleave slightly tilted along the swing plane so it reads vividly in 2.5D top-down perspective.
	var yaw := atan2(-flat_dir.z, flat_dir.x)
	slash_sprite.rotation = Vector3(-deg_to_rad(72.0), yaw, 0.0)
	if reusable:
		slash_sprite.animation_finished.connect(POOL.recycle.bind(slash_sprite, &"cleave", 12), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	else:
		slash_sprite.animation_finished.connect(slash_sprite.queue_free, CONNECT_ONE_SHOT)
	slash_sprite.play("default")
	return slash_sprite


static func boss_fx(parent: Node3D, effect_id: String, at: Vector3, world_width: float, tint: Color = Color.WHITE, flat_ground: bool = false, speed: float = 1.0) -> AnimatedSprite3D:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var frames := _load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var meta: Dictionary = _pixel_frames_cache.get(effect_id + ":metadata", {})
	var frame_size: Array = meta.get("frameSize", [128, 128])
	var pivot: Array = meta.get("pivot", [64, 64])
	var stage := parent.get_tree().current_scene as Node3D
	var host: Node3D = stage if stage != null else parent
	var fx := AnimatedSprite3D.new()
	fx.name = "BossFX_" + effect_id.get_file()
	fx.sprite_frames = frames
	fx.pixel_size = world_width / maxf(1.0, float(frame_size[0]))
	fx.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fx.shaded = false
	fx.double_sided = true
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.modulate = tint
	fx.speed_scale = speed
	fx.billboard = BaseMaterial3D.BILLBOARD_DISABLED if flat_ground else BaseMaterial3D.BILLBOARD_ENABLED
	fx.top_level = true
	host.add_child(fx)
	fx.global_position = at
	if flat_ground:
		fx.rotation_degrees.x = -90.0
	if not frames.get_animation_loop("default"):
		fx.animation_finished.connect(fx.queue_free, CONNECT_ONE_SHOT)
	fx.play("default")
	return fx


static func attach_pixelfx_sprite(host: Node3D, effect_id: String, world_width: float, offset_y: float = 0.0, tint: Color = Color.WHITE, billboard: bool = true) -> AnimatedSprite3D:
	if not is_instance_valid(host):
		return null
	var frames := _load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var meta: Dictionary = _pixel_frames_cache.get(effect_id + ":metadata", {})
	var frame_size: Array = meta.get("frameSize", [64, 64])
	var pivot: Array = meta.get("pivot", [32, 32])
	var spr := AnimatedSprite3D.new()
	spr.name = "PixelFXSprite_" + effect_id.get_file()
	spr.sprite_frames = frames
	spr.pixel_size = world_width / maxf(1.0, float(frame_size[0]))
	spr.offset = Vector2(float(frame_size[0]) * 0.5 - float(pivot[0]), float(pivot[1]) - float(frame_size[1]) * 0.5)
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.shaded = false
	spr.double_sided = true
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	spr.modulate = tint
	spr.position.y = offset_y
	host.add_child(spr)
	spr.play("default")
	return spr


static func level_up(player: Node3D) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	_burst(player, "arcane/mana-burst", player.global_position + Vector3.UP * 0.45, 1.8, 2.2, Color("84ffdf"))
	var ring := _spawn_pixelfx(player, "pickups/collect-burst", player.global_position + Vector3.UP * 0.9, "", Vector3.ZERO, 1.55)
	if ring != null:
		ring.name = "LevelUpBurst"
		var sprite := ring.get_child(0) as AnimatedSprite2D
		sprite.modulate = Color("ffe699")
		sprite.speed_scale = 2.0
	camera_impulse(player, 0.085, 0.18)


static func potion_burst(player: Node3D, definition: String) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var tint := Color("72ffa8")
	match definition:
		"protection_potion": tint = Color("66e0ff")
		"strength_potion": tint = Color("ff9d4c")
	var fx := _spawn_pixelfx(player, "pickups/collect-burst", player.global_position + Vector3.UP * 0.85, "", Vector3.ZERO, 1.15)
	if fx != null:
		fx.name = "PotionBurst_" + definition
		var sprite := fx.get_child(0) as AnimatedSprite2D
		sprite.modulate = tint
		sprite.speed_scale = 2.4


static func melee_contact(player: Node3D, position: Vector3, form: String, direction: Vector3, strong: bool) -> Node2D:
	var effect := impact(player, position, form, direction, 0.8 if strong else 0.55)
	if effect != null:
		effect.name = "MeleeContactSpark"
		effect.set_meta("melee_contact_feedback", true)
		var sprite := effect.get_child(0) as AnimatedSprite2D
		sprite.offset.y += 20.0 # Stock spark is authored 20px above its ground pivot.
		sprite.speed_scale = 1.8
	return effect


static func critical_hit(player: Node3D, at: Vector3) -> void:
	var fx := _spawn_pixelfx(player, "impacts/parry", at, "", Vector3.ZERO, 1.65)
	if fx:
		fx.name = "CriticalFlash"
		var star := fx.get_child(0) as AnimatedSprite2D
		star.offset.y += 32.0
		star.speed_scale = 3.0


static func combo_burst(player: Node3D, at: Vector3, form: String) -> void:
	var fx := _spawn_pixelfx(player, "pickups/collect-burst", at, form, Vector3.ZERO, 1.35)
	if fx:
		fx.name = "ComboBurst"
		var ring := fx.get_child(0) as AnimatedSprite2D
		ring.modulate = {"wind": Color("66ffcc"), "ice": Color("77ceff"), "fire": Color("ff904c"), "lightning": Color("fff56c")}.get(form, Color.WHITE)
		ring.speed_scale = 3.5


static func enemy_death(enemy: Node3D) -> Node2D:
	# Overlay owns this world anchor, so an enemy's queue_free never cuts it off.
	var magical := "arcane/" in enemy.scene_file_path or "mage" in enemy.scene_file_path
	var effect_id := "spawn/soul-rise" if magical else "spawn/poof"
	var effect := _spawn_pixelfx(enemy, effect_id, enemy.global_position + Vector3.UP * 0.15, "", Vector3.ZERO, 1.35 if magical else 1.15)
	if effect != null:
		effect.name = "EnemyDeathPoof"
		effect.set_meta("enemy_death_feedback", true)
		(effect.get_child(0) as AnimatedSprite2D).speed_scale = 1.8 if magical else 2.2
	if preload("res://scripts/boss_catalog.gd").is_boss(enemy):
		camera_impulse(enemy, 0.18, 0.30)
		if effect != null:
			(effect.get_child(0) as AnimatedSprite2D).speed_scale = 1.1
	else:
		camera_impulse(enemy, 0.055, 0.14)
	return effect


static func ultimate_impact_frame(parent: Node3D, position: Vector3, form: String) -> Node2D:
	return _spawn_pixelfx(parent, "impacts/impact-frame", position, form, Vector3.ZERO, 10.5, 0.0, true)


static func player_spawn(player: Node3D) -> Node2D:
	return _player_respawn_beam(player, "PlayerSpawnBeam", "player_spawn")


static func brimstone_resurrection(player: Node3D) -> Node2D:
	return _player_respawn_beam(player, "BrimstoneResurrection", "brimstone_resurrection")


static func _player_respawn_beam(player: Node3D, effect_name: String, tag: String) -> Node2D:
	var effect := _spawn_pixelfx(player, "spawn/respawn-beam", player.global_position, "", Vector3.ZERO, 2.8)
	if effect != null:
		effect.name = effect_name
		effect.set_meta(tag, true)
		(effect.get_child(0) as AnimatedSprite2D).speed_scale = 1.15
		var slam := Timer.new()
		slam.one_shot = true
		slam.wait_time = 0.32 / 1.15
		effect.add_child(slam)
		slam.timeout.connect(func() -> void:
			if is_instance_valid(player):
				camera_impulse(player, 0.09, 0.2))
		slam.start()
	return effect


static func book_open(player: Node3D) -> Node2D:
	var effect := _spawn_pixelfx(player, "explosions/plasma-explosion", player.global_position + Vector3.UP * 1.1, "", Vector3.ZERO, 3.0, 0.0, true)
	if effect != null:
		effect.name = "BookOpeningBurst"
		(effect.get_child(0) as AnimatedSprite2D).speed_scale = 2.0
	return effect

static func arcana_reward(player: Node3D) -> Node2D:
	return _spawn_pixelfx(player, "pickups/collect-burst", player.global_position + Vector3.UP, "", Vector3.ZERO, 1.4)


static func parry_success(player: Node3D, attacker: Node3D = null) -> Node2D:
	var direction_node := player.get_node("Direction") as Node3D
	var contact_direction := direction_node.global_basis.z
	if is_instance_valid(attacker):
		contact_direction = attacker.global_position - player.global_position
	contact_direction.y = 0.0
	if contact_direction.length_squared() < 0.001:
		contact_direction = direction_node.global_basis.z
	contact_direction = contact_direction.normalized()
	var contact := player.global_position + Vector3.UP * 0.9 + contact_direction * 0.65
	# Keep the spark fan upright: the source draws contact 30 pixels above its ground pivot.
	var effect := _spawn_pixelfx(player, "impacts/parry", contact, "", Vector3.ZERO, 2.4)
	if effect != null:
		var sprite := effect.get_child(0) as AnimatedSprite2D
		sprite.position.y = 30.0
		sprite.speed_scale = 1.5
	play_skill_sound(player, "parry_success")
	return effect


static func defend_perfect_wave(player: Node3D) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var stage := player.get_tree().current_scene as Node3D
	if stage == null:
		return
	var frames := _load_pixelfx_frames("arcane/rune-shield-perfect")
	if frames == null:
		return
	var meta: Dictionary = _pixel_frames_cache.get("arcane/rune-shield-perfect:metadata", {}) as Dictionary
	var frame_size: Array = meta.get("frameSize", [160, 160])
	var frame_w := maxf(1.0, float(frame_size[0]))
	# Flat ground expanding golden ancient-rune shockwave ring.
	var ground_wave := AnimatedSprite3D.new()
	ground_wave.name = "DefendPerfectGroundWave"
	ground_wave.sprite_frames = frames
	ground_wave.pixel_size = 5.6 / frame_w
	ground_wave.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ground_wave.shaded = false
	ground_wave.no_depth_test = false
	ground_wave.double_sided = true
	ground_wave.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	ground_wave.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ground_wave.render_priority = 4
	ground_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_wave.speed_scale = 1.35
	stage.add_child(ground_wave)
	ground_wave.global_position = player.global_position + Vector3.UP * 0.14
	ground_wave.animation_finished.connect(ground_wave.queue_free, CONNECT_ONE_SHOT)
	ground_wave.play("default")
	# Upright circular golden-rune flash around the caster.
	var aura_wave := AnimatedSprite3D.new()
	aura_wave.name = "DefendPerfectAuraWave"
	aura_wave.sprite_frames = frames
	aura_wave.pixel_size = 3.8 / frame_w
	aura_wave.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	aura_wave.shaded = false
	aura_wave.no_depth_test = false
	aura_wave.double_sided = true
	aura_wave.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	aura_wave.render_priority = 5
	aura_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_wave.speed_scale = 1.45
	stage.add_child(aura_wave)
	aura_wave.global_position = player.global_position + Vector3.UP * 0.95
	aura_wave.animation_finished.connect(aura_wave.queue_free, CONNECT_ONE_SHOT)
	aura_wave.play("default")


static func defend_block_impact(player: Node3D, attacker: Node3D = null) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var contact_dir := player.get_node("Direction").global_basis.z as Vector3
	if is_instance_valid(attacker):
		contact_dir = attacker.global_position - player.global_position
	contact_dir.y = 0.0
	if contact_dir.length_squared() < 0.001:
		contact_dir = Vector3.MODEL_FRONT
	contact_dir = contact_dir.normalized()
	var contact := player.global_position + Vector3.UP * 0.95 + contact_dir * 0.85
	var fx := _spawn_pixelfx(player, "impacts/hit-spark", contact, "ice", contact_dir, 0.72)
	if fx != null:
		fx.name = "DefendBlockSpark"
		var sp := fx.get_child(0) as AnimatedSprite2D
		sp.modulate = Color("86ebff")
		sp.speed_scale = 1.8
	play_skill_sound(player, "defend_block")


static func defend_shield_break(player: Node3D) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	play_skill_sound(player, "defend_break")
	var stage := player.get_tree().current_scene as Node3D
	if stage == null:
		return
	var frames := _load_pixelfx_frames("arcane/rune-shield-break")
	if frames == null:
		return
	var meta: Dictionary = _pixel_frames_cache.get("arcane/rune-shield-break:metadata", {}) as Dictionary
	var frame_size: Array = meta.get("frameSize", [128, 128])
	var shatter := AnimatedSprite3D.new()
	shatter.name = "DefendShieldBreakFX"
	shatter.sprite_frames = frames
	shatter.pixel_size = 3.0 / maxf(1.0, float(frame_size[0]))
	shatter.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shatter.shaded = false
	shatter.no_depth_test = false
	shatter.double_sided = true
	shatter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shatter.render_priority = 5
	shatter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shatter.speed_scale = 1.25
	stage.add_child(shatter)
	shatter.global_position = player.global_position + Vector3.UP * 0.95
	shatter.animation_finished.connect(shatter.queue_free, CONNECT_ONE_SHOT)
	shatter.play("default")


static func play_pvfx(parent: Node3D, effect_id: String, position: Vector3, world_half_extent: float, tint: Color = Color.WHITE, direction: Vector3 = Vector3.ZERO, loop_duration: float = 0.0) -> Node2D:
	return _spawn_pvfx(parent, effect_id, position, world_half_extent, tint, direction, loop_duration)


static func ultimate_impact(parent: Node3D, effect_id: String, position: Vector3, world_half_extent: float, tint: Color = Color.WHITE, direction: Vector3 = Vector3.ZERO, loop_duration: float = 0.0) -> Node2D:
	return play_pvfx(parent, effect_id, position, world_half_extent, tint, direction, loop_duration)


static func charge(parent: Node3D, position: Vector3, form: String, scale: float = 0.9) -> Node2D:
	return _spawn_pixelfx(parent, "arcane/spell-charge", position, form, Vector3.FORWARD, scale, 1.6)


static func circle_burst(parent: Node3D, position: Vector3, form: String, radius: float) -> Node2D:
	if form == "ice":
		_spawn_ground_pixelfx(parent, "ice/frost-nova", position, radius, SKILL_VFX_SPEED_SCALE)
		return null
	var effect_id := "nature/leaf-storm"
	var duration := 2.4
	match form:
		"fire": effect_id = "fire/fire-ring"
		"lightning": effect_id = "lightning/thunderclap"
		_: duration = clampf(0.8 + radius * 0.08, 1.0, 2.4)
	return _spawn_pixelfx(parent, effect_id, position, form, Vector3.ZERO, radius, duration)


static func tornado(parent: Node3D, position: Vector3, radius: float, duration: float = 2.0) -> Node2D:
	return _spawn_pixelfx(parent, "nature/leaf-storm", position, "wind", Vector3.ZERO, radius, duration)


static func meteor(parent: Node3D, position: Vector3, direction: Vector3, radius: float) -> Node2D:
	charge(parent, position + Vector3.UP * 1.5, "fire", 1.4)
	return play_pvfx(parent, "fire/meteor-strike", position, radius, Color("fff4e4"), direction)


static func lightning_strike(parent: Node3D, position: Vector3, scale: float = 2.0) -> Node2D:
	return _spawn_pixelfx(parent, "lightning/thunderclap", position, "lightning", Vector3.ZERO, scale, 0.9)


static func enemy_status(target: Node3D, status_id: String, duration: float) -> void:
	if not is_instance_valid(target) or (target is EnemyCharacter and target.status_effects_immune):
		return
	match status_id:
		"burning":
			_attach_status_fx(target, "BattleStatusBurning", "pvfx", "status/burning-aura", duration, 0.48, 0.76, Vector3.UP * 0.9)
		"slowed":
			_attach_status_fx(target, "BattleStatusIceSlow", "pvfx", "status/frozen-chill", duration, 0.52, 0.76, Vector3.UP * 0.9)
			var icon_position := Vector3.UP * 3.4
			if target is BaseCharacter:
				icon_position = target.to_local(target.sprite.to_global(Vector3(0.0, target.sprite.get_aabb().end.y + 1.45, 0.0)))
			var view_camera := target.get_viewport().get_camera_3d()
			if view_camera != null:
				icon_position += target.global_basis.inverse() * view_camera.global_basis.x * 1.6
			_attach_status_fx(target, "BattleStatusSlowClock", "pixelfx", "status/slowed", duration, 0.2, 0.96, icon_position)
		"frozen":
			if target is EnemyCharacter and target.is_freeze_immune():
				return
			_attach_status_one_shot(target, "BattleStatusFreezeHit", "ice/freeze-encase", 0.48, Vector3.UP * 0.9)
		"electrified":
			# The Pixelfx character pivot is near its feet; lift its centered frame to align that pivot with the enemy origin.
			_attach_status_fx(target, "BattleStatusElectrified", "pixelfx", "lightning/electrified", duration, 0.4, 0.92, Vector3.UP * 0.75)


static func dash_trail_start(player: Node3D, direction: Vector3) -> void:
	if not is_instance_valid(player):
		return
	dash_trail_afterimage(player, direction)
	_spawn_dash_dust(player, direction)


static func dash_trail_afterimage(player: Node3D, direction: Vector3) -> void:
	if not is_instance_valid(player):
		return
	var source := player.get_node_or_null("Sprite3D") as Sprite3D
	var stage := player.get_tree().current_scene as Node3D
	if source == null or stage == null:
		return
	var afterimage := source.duplicate() as Sprite3D
	if afterimage == null:
		return
	afterimage.name = "DashAfterimage"
	afterimage.top_level = true
	afterimage.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	afterimage.modulate = Color(0.55, 0.84, 1.0, 0.62)
	stage.add_child(afterimage)
	afterimage.global_transform = source.global_transform
	if direction.length_squared() > 0.001:
		afterimage.global_position -= direction.normalized() * 0.06
	var fade := afterimage.create_tween()
	fade.tween_property(afterimage, "modulate", Color(0.55, 0.84, 1.0, 0.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(afterimage.queue_free)


static func _spawn_dash_dust(player: Node3D, direction: Vector3) -> void:
	var stage := player.get_tree().current_scene as Node3D
	if stage == null:
		return
	var frames := _load_pvfx_frames("smoke/dash-dust")
	if frames == null:
		return
	var dust := _make_status_sprite("DashDust", frames, 0.3, 0.9, Vector3.ZERO)
	dust.top_level = true
	stage.add_child(dust)
	dust.global_position = player.global_position + Vector3.UP * 0.08
	var camera := player.get_viewport().get_camera_3d()
	if camera != null and direction.length_squared() > 0.001:
		var screen_start := camera.unproject_position(dust.global_position)
		var screen_direction := camera.unproject_position(dust.global_position + direction.normalized()) - screen_start
		if screen_direction.length_squared() > 0.001:
			dust.rotation.z = screen_direction.angle()
	dust.animation_finished.connect(dust.queue_free, CONNECT_ONE_SHOT)
	dust.play("default")


static func emberline_slash(parent: Node3D, position: Vector3, form: String, direction: Vector3, half_extent: float = 1.15) -> Node2D:
	return _spawn_emberline(EMBER_SLASH, parent, position, form, direction, half_extent)


static func emberline_ring(parent: Node3D, position: Vector3, form: String, direction: Vector3, half_extent: float = 1.2) -> Node2D:
	return _spawn_emberline(EMBER_RING, parent, position, form, direction, half_extent)


static func _pick_variant(paths: Array) -> String:
	if not _sfx_rng_ready:
		_sfx_rng.randomize()
		_sfx_rng_ready = true
	return str(paths[_sfx_rng.randi() % paths.size()])


static func play_skill_sound(parent: Node3D, skill_id: String, pitch_offset: float = 0.0) -> void:
	if not _sfx_rng_ready:
		_sfx_rng.randomize()
		_sfx_rng_ready = true
	var relative_path := ""
	var pitch_scale := 1.0
	var volume_db := -5.0
	var pitch_jitter := 0.065
	match skill_id:
		"orb_white": relative_path = _pick_variant(["Spells/Spell Impact 1.ogg", "Spells/Spell Impact 2.ogg"])
		"heavy_contact":
			relative_path = "Spells/Spell Impact 2.ogg"
			pitch_scale = 0.73
			volume_db = -12.0
		"weapon_attack":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"])
			volume_db = -8.0
		"weapon_attack_sword":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"])
			volume_db = -8.0
		"weapon_attack_axe":
			relative_path = _pick_variant(["Chopping and Mining/chop 1.ogg", "Chopping and Mining/chop 2.ogg", "Chopping and Mining/chop 3.ogg", "Chopping and Mining/chop 4.ogg"])
			volume_db = -9.0
		"weapon_attack_spear":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg"])
			pitch_scale = 0.84
			volume_db = -8.0
		"weapon_attack_dagger":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"])
			pitch_scale = 1.18
			volume_db = -8.0
		"weapon_throw":
			relative_path = "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"
			pitch_scale = 1.15
			volume_db = -6.0
		"player_hit":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg"])
			volume_db = -6.5
		"enemy_attack":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"])
			volume_db = -9.0
		"enemy_hit":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 3.ogg"])
			volume_db = -7.5
		"parry_success", "defend_perfect":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Parry 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Parry 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Parry 3.ogg"])
			volume_db = -1.5
		"defend_raise":
			relative_path = "Spells/Ice Wall 1.ogg"
			pitch_scale = 1.38
			volume_db = -9.5
		"defend_block":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Blocked 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Blocked 2.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Blocked 3.ogg"])
			volume_db = -3.0
		"defend_break":
			relative_path = "Spells/Ice Freeze 1.ogg"
			pitch_scale = 0.78
			volume_db = -2.5
		"dash":
			relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Unsheath 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Unsheath 2.ogg"])
			pitch_scale = 1.1
			volume_db = -2.5
		"active_wind_4":
			relative_path = "Spells/Wave Attack 1.ogg"
			volume_db = -4.0
		"active_fire_4":
			relative_path = "Spells/Rock Meteor Swarm 1.ogg"
			volume_db = -3.0
		"active_ice_4":
			relative_path = "Spells/Ice Barrage 1.ogg"
			volume_db = -4.0
		"", "dagger", "active_wind_1": relative_path = "Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.ogg"
		"active_wind_2": relative_path = "Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.ogg"
		"active_wind_3", "ultimate_wind_1", "ultimate_wind_2": relative_path = "Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg"
		"active_fire_1", "active_fire_2": relative_path = _pick_variant(["Spells/Fireball 1.ogg", "Spells/Fireball 2.ogg"])
		"active_fire_3", "ultimate_fire_1": relative_path = "Spells/Firespray 1.ogg"
		"ultimate_fire_2", "fire_impact": relative_path = "Spells/Fireball 3.ogg"
		"fire_hit": relative_path = _pick_variant(["Spells/Spell Impact 1.ogg", "Spells/Spell Impact 2.ogg"])
		"active_ice_1": relative_path = _pick_variant(["Spells/Ice Throw 1.ogg", "Spells/Ice Throw 2.ogg"])
		"active_ice_2", "ultimate_ice_2": relative_path = "Spells/Ice Freeze 1.ogg"
		"active_ice_3", "ultimate_ice_1": relative_path = "Spells/Ice Wall 1.ogg"
		"ice_hit": relative_path = _pick_variant(["Spells/Spell Impact 2.ogg", "Spells/Spell Impact 3.ogg"])
		"active_lightning_1":
			relative_path = "Spells/Spell Impact 3.ogg"
			pitch_scale = 1.32
			volume_db = -4.0
		"active_lightning_2":
			relative_path = "Spells/Spell Impact 2.ogg"
			pitch_scale = 0.92
			volume_db = -4.5
		"active_lightning_3":
			relative_path = "Spells/Spell Impact 1.ogg"
			pitch_scale = 1.16
			volume_db = -3.5
		"active_lightning_4":
			relative_path = "Spells/Spell Impact 3.ogg"
			pitch_scale = 0.72
			volume_db = -3.0
		"ultimate_lightning_1":
			relative_path = "Spells/Spell Impact 2.ogg"
			pitch_scale = 0.68
			volume_db = -1.5
		"ultimate_lightning_2":
			relative_path = "Spells/Spell Impact 1.ogg"
			pitch_scale = 0.78
			volume_db = -0.5
		"lightning_hit":
			relative_path = "Spells/Spell Impact 3.ogg"
			pitch_scale = 1.55
			volume_db = -8.0
		"wind_hit": relative_path = _pick_variant(["Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 1.ogg", "Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 2.ogg"])
		_: return
	# Exported audio uses imported-resource remaps; the original OGG may be absent.
	var stream := prepare_sound(relative_path)
	if stream == null:
		return
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.volume_db = volume_db + SFX_BOOST_DB
	audio.pitch_scale = clampf((pitch_scale + pitch_offset) * _sfx_rng.randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter), 0.5, 2.2)
	audio.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	parent.add_child(audio)
	audio.finished.connect(audio.queue_free, CONNECT_ONE_SHOT)
	audio.play()


static func shield(parent: Node3D, position: Vector3, form: String, duration: float = 8.0, scale: float = 1.0) -> Node3D:
	return _spawn(SHIELD, parent, position, form, Vector3.FORWARD, scale, true, duration, 0.0)


static func _spawn_pixelfx(parent: Node3D, effect_id: String, position: Vector3, form: String, direction: Vector3, world_half_extent: float, loop_duration: float = 0.0, process_while_paused: bool = false) -> Node2D:
	if not is_instance_valid(parent):
		return null
	var camera := parent.get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(position):
		return null
	var stage := parent.get_tree().current_scene
	if stage == null:
		return null
	var frames := _load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var metadata: Dictionary = _pixel_frames_cache[effect_id + ":metadata"]
	var frame_size: Array = metadata.get("frameSize", [128, 128])
	var frame_width := maxf(float(frame_size[0]), 1.0)
	var pivot: Array = metadata.get("pivot", [frame_width * 0.5, float(frame_size[1]) * 0.5])
	var overlay: CanvasLayer
	if process_while_paused:
		overlay = CanvasLayer.new()
		overlay.name = "PausedPixelFXOverlay"
		overlay.layer = 21
		overlay.process_mode = Node.PROCESS_MODE_ALWAYS
		stage.add_child(overlay)
	else:
		overlay = stage.get_node_or_null("PixelFXOverlay") as CanvasLayer
		if overlay == null:
			overlay = CanvasLayer.new()
			overlay.name = "PixelFXOverlay"
			overlay.layer = 0
			stage.add_child(overlay)
	var screen_position: Vector2 = camera.unproject_position(position)
	var projected_half_width := (camera.unproject_position(position + camera.global_transform.basis.x * world_half_extent) - screen_position).length()
	var effect: Node2D = Node2D.new() if process_while_paused else WORLD_VFX_ANCHOR.new()
	effect.name = effect_id.replace("/", "_")
	if process_while_paused:
		effect.process_mode = Node.PROCESS_MODE_ALWAYS
	effect.position = screen_position
	effect.scale = Vector2.ONE * maxf(projected_half_width / (frame_width * 0.5), 0.01)
	effect.z_index = 10
	overlay.add_child(effect)
	var sprite := AnimatedSprite2D.new()
	if process_while_paused:
		sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	sprite.sprite_frames = frames
	sprite.speed_scale = SKILL_VFX_SPEED_SCALE
	sprite.centered = false
	sprite.offset = -Vector2(float(pivot[0]), float(pivot[1]))
	sprite.animation = "default"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = _pixelfx_tint(effect_id, form)
	if direction.length_squared() > 0.001:
		var screen_direction := camera.unproject_position(position + direction.normalized()) - screen_position
		if screen_direction.length_squared() > 0.001:
			sprite.rotation = screen_direction.angle()
	effect.add_child(sprite)
	if not process_while_paused:
		effect.call("configure", camera, position, direction, world_half_extent, frame_width * 0.5, sprite)
	if process_while_paused:
		effect.tree_exited.connect(overlay.queue_free, CONNECT_ONE_SHOT)
	if frames.get_animation_loop("default"):
		var lifetime := loop_duration if loop_duration > 0.0 else 2.4
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = lifetime
		effect.add_child(timer)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(effect):
				var fade := effect.create_tween()
				fade.tween_property(effect, "modulate:a", 0.0, 0.15)
				fade.tween_callback(effect.queue_free))
		timer.start()
	else:
		sprite.animation_finished.connect(effect.queue_free, CONNECT_ONE_SHOT)
	sprite.play()
	return effect


static func weapon_attack_effect(parent: Node3D, effect_id: String, position: Vector3, form: String, direction: Vector3, world_half_extent: float) -> AnimatedSprite3D:
	# Weapon hits use a depth-tested world sprite so the Player billboard can cover it.
	# Spell and skill VFX keep using _spawn_pixelfx's existing CanvasLayer path.
	if not is_instance_valid(parent):
		return null
	var camera := parent.get_viewport().get_camera_3d()
	var stage := parent.get_tree().current_scene as Node3D
	if camera == null or camera.is_position_behind(position) or stage == null:
		return null
	var frames := _load_pixelfx_frames(effect_id)
	if frames == null:
		return null
	var metadata: Dictionary = _pixel_frames_cache[effect_id + ":metadata"]
	var frame_size: Array = metadata.get("frameSize", [128, 128])
	var frame_width := maxf(float(frame_size[0]), 1.0)
	var pivot: Array = metadata.get("pivot", [frame_width * 0.5, float(frame_size[1]) * 0.5])
	var sprite := AnimatedSprite3D.new()
	sprite.name = "WeaponAttackFX_" + effect_id.replace("/", "_")
	sprite.sprite_frames = frames
	sprite.animation = "default"
	sprite.speed_scale = SKILL_VFX_SPEED_SCALE
	sprite.centered = false
	sprite.offset = -Vector2(float(pivot[0]), float(pivot[1]))
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Explicit camera-facing basis below; billboard roll overrides its weapon angle.
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.pixel_size = world_half_extent * 2.0 / frame_width
	sprite.modulate = _pixelfx_tint(effect_id, form)
	sprite.set_meta("world_direction", direction)
	stage.add_child(sprite)
	sprite.global_position = position
	if direction.length_squared() > 0.001:
		var screen_start := camera.unproject_position(position)
		var screen_direction := camera.unproject_position(position + direction.normalized()) - screen_start
		if screen_direction.length_squared() > 0.001:
			sprite.global_basis = camera.global_basis * Basis(Vector3.BACK, -screen_direction.angle())
	if parent.has_method("place_weapon_fx_behind_body"):
		parent.call("place_weapon_fx_behind_body", sprite)
	if frames.get_animation_loop("default"):
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = 0.8
		timer.timeout.connect(sprite.queue_free, CONNECT_ONE_SHOT)
		sprite.add_child(timer)
		timer.start()
	else:
		sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.play()
	return sprite


static func _spawn_pvfx(parent: Node3D, effect_id: String, position: Vector3, world_half_extent: float, tint: Color, direction: Vector3 = Vector3.ZERO, loop_duration: float = 0.0) -> Node2D:
	if not is_instance_valid(parent):
		return null
	var camera := parent.get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(position):
		return null
	var stage := parent.get_tree().current_scene
	if stage == null:
		return null
	var frames := _load_pvfx_frames(effect_id)
	if frames == null:
		return null
	var cache_key := "pvfx:" + effect_id
	var metadata: Dictionary = _pvfx_frames_cache.get(cache_key + ":metadata", {})
	var frame_size: Array = metadata.get("source_size", [96, 96])
	var frame_width := maxf(float(frame_size[0]), 1.0)
	var pivot: Array = metadata.get("pivot", [frame_width * 0.5, float(frame_size[1]) * 0.5])
	var overlay := stage.get_node_or_null("PixelFXOverlay") as CanvasLayer
	if overlay == null:
		overlay = CanvasLayer.new()
		overlay.name = "PixelFXOverlay"
		overlay.layer = 0
		stage.add_child(overlay)
	var screen_position: Vector2 = camera.unproject_position(position)
	var projected_half_width := (camera.unproject_position(position + camera.global_transform.basis.x * world_half_extent) - screen_position).length()
	var effect: Node2D = WORLD_VFX_ANCHOR.new()
	effect.name = effect_id.replace("/", "_")
	effect.position = screen_position
	effect.scale = Vector2.ONE * maxf(projected_half_width / (frame_width * 0.5), 0.01)
	effect.z_index = 12
	overlay.add_child(effect)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.speed_scale = SKILL_VFX_SPEED_SCALE
	sprite.centered = false
	sprite.offset = -Vector2(float(pivot[0]), float(pivot[1]))
	sprite.animation = "default"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = tint
	if direction.length_squared() > 0.001:
		var screen_direction := camera.unproject_position(position + direction.normalized()) - screen_position
		if screen_direction.length_squared() > 0.001:
			sprite.rotation = screen_direction.angle()
	effect.add_child(sprite)
	effect.call("configure", camera, position, direction, world_half_extent, frame_width * 0.5, sprite)
	if frames.get_animation_loop("default"):
		var lifetime := loop_duration if loop_duration > 0.0 else 2.4
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = lifetime
		effect.add_child(timer)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(effect):
				var fade := effect.create_tween()
				fade.tween_property(effect, "modulate:a", 0.0, 0.15)
				fade.tween_callback(effect.queue_free))
		timer.start()
	else:
		sprite.animation_finished.connect(effect.queue_free, CONNECT_ONE_SHOT)
	sprite.play()
	return effect


static func _load_pixelfx_frames(effect_id: String) -> SpriteFrames:
	if _pixel_frames_cache.has(effect_id):
		return _pixel_frames_cache[effect_id] as SpriteFrames
	var effect_name := effect_id.get_slice("/", 1)
	var root := PIXELFX_ROOT + effect_id + "/" + effect_name
	var sheet: Texture2D = null
	if ResourceLoader.exists(root + ".png"):
		sheet = ResourceLoader.load(root + ".png") as Texture2D
	if sheet == null:
		var abs_png := ProjectSettings.globalize_path(root + ".png")
		if FileAccess.file_exists(abs_png):
			var img := Image.load_from_file(abs_png)
			if img != null and not img.is_empty():
				sheet = ImageTexture.create_from_image(img)
	var json_file := FileAccess.open(root + ".json", FileAccess.READ)
	if sheet == null or json_file == null:
		push_warning("PixelFX: missing exported sheet or metadata for %s" % effect_id)
		return null
	var document: Variant = JSON.parse_string(json_file.get_as_text())
	if not document is Dictionary or not document.has("frames") or not document.has("meta"):
		push_warning("PixelFX: invalid metadata for %s" % effect_id)
		return null
	var meta: Dictionary = document.meta.get("pixelfx", {})
	var fps := maxf(float(meta.get("fps", 30)), 1.0)
	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.clear("default")
	else:
		sprite_frames.add_animation("default")
	sprite_frames.set_animation_speed("default", fps)
	sprite_frames.set_animation_loop("default", bool(meta.get("loop", false)))
	for frame_data: Dictionary in document.frames:
		var rect: Dictionary = frame_data.get("frame", {})
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(float(rect.get("x", 0)), float(rect.get("y", 0)), float(rect.get("w", 1)), float(rect.get("h", 1)))
		var frame_duration := maxf(float(frame_data.get("duration", 1000.0 / fps)), 1.0)
		sprite_frames.add_frame("default", atlas, frame_duration / (1000.0 / fps))
	_pixel_frames_cache[effect_id] = sprite_frames
	_pixel_frames_cache[effect_id + ":metadata"] = meta
	return sprite_frames


static func _attach_status_fx(target: Node3D, node_name: String, source: String, effect_id: String, duration: float, effect_scale: float, alpha: float, local_position: Vector3) -> AnimatedSprite3D:
	if duration <= 0.0:
		return null
	var existing := target.get_node_or_null(node_name) as AnimatedSprite3D
	if existing != null:
		var existing_timer := existing.get_node_or_null("Duration") as Timer
		if existing_timer != null:
			existing_timer.start(duration)
		return existing
	var frames := _load_status_frames(source, effect_id)
	if frames == null:
		return null
	var sprite := _make_status_sprite(node_name, frames, effect_scale, alpha, local_position)
	target.add_child(sprite)
	sprite.play("default")
	var timer := Timer.new()
	timer.name = "Duration"
	timer.one_shot = true
	timer.wait_time = duration
	timer.timeout.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.add_child(timer)
	timer.start()
	return sprite


static func _attach_status_one_shot(target: Node3D, node_name: String, effect_id: String, effect_scale: float, local_position: Vector3) -> AnimatedSprite3D:
	var existing := target.get_node_or_null(node_name) as AnimatedSprite3D
	if existing != null:
		existing.stop()
		existing.frame = 0
		existing.play("default")
		return existing
	var frames := _load_pvfx_frames(effect_id)
	if frames == null:
		return null
	var sprite := _make_status_sprite(node_name, frames, effect_scale, 0.9, local_position)
	target.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.play("default")
	return sprite


static func _make_status_sprite(node_name: String, frames: SpriteFrames, effect_scale: float, alpha: float, local_position: Vector3) -> AnimatedSprite3D:
	var sprite := AnimatedSprite3D.new()
	sprite.name = node_name
	sprite.sprite_frames = frames
	sprite.animation = "default"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = 0.0625
	sprite.scale = Vector3.ONE * effect_scale
	sprite.position = local_position + Vector3(0.0, 0.0, 0.04)
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
	sprite.centered = true
	sprite.render_priority = 1
	return sprite


static func _load_status_frames(source: String, effect_id: String) -> SpriteFrames:
	if source == "pixelfx":
		return _load_pixelfx_frames(effect_id)
	return _load_pvfx_frames(effect_id)


static func _load_pvfx_frames(effect_id: String) -> SpriteFrames:
	var cache_key := "pvfx:" + effect_id
	if _pvfx_frames_cache.has(cache_key):
		return _pvfx_frames_cache[cache_key] as SpriteFrames
	var root := PVFX_ROOT + effect_id + "/lit/grid/"
	var sheet := load(root + "sprite-sheet.png") as Texture2D
	var manifest_file := FileAccess.open(root + "manifest.json", FileAccess.READ)
	if sheet == null or manifest_file == null:
		push_warning("PVFX: missing sheet or manifest for %s" % effect_id)
		return null
	var document: Variant = JSON.parse_string(manifest_file.get_as_text())
	if not document is Dictionary or not document.has("frames"):
		push_warning("PVFX: invalid manifest for %s" % effect_id)
		return null
	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.clear("default")
	else:
		sprite_frames.add_animation("default")
	var fps := 30.0
	sprite_frames.set_animation_speed("default", fps)
	sprite_frames.set_animation_loop("default", str(document.get("loop_mode", "none")) == "loop")
	for frame_data: Dictionary in document.frames:
		var rect: Dictionary = frame_data.get("sheet", {})
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(float(rect.get("x", 0)), float(rect.get("y", 0)), float(rect.get("width", 1)), float(rect.get("height", 1)))
		var timing: Dictionary = frame_data.get("duration", {})
		var denominator := maxf(float(timing.get("denominator", 1.0)), 0.001)
		var duration_seconds := maxf(float(timing.get("numerator_ms", 100.0)) / denominator / 1000.0, 0.001)
		sprite_frames.add_frame("default", atlas, duration_seconds * fps)
	_pvfx_frames_cache[cache_key] = sprite_frames
	_pvfx_frames_cache[cache_key + ":metadata"] = document
	return sprite_frames


static func _pixelfx_tint(effect_id: String, form: String) -> Color:
	if effect_id == "impacts/hit-spark":
		match form:
			"wind": return Color("9dfff2")
			"ice": return Color("b5eaff")
			"fire": return Color("ffd080")
			"lightning": return Color("fff39a")
	if effect_id == "nature/leaf-storm" and form == "wind":
		return Color("a7fff0")
	return Color.WHITE


static func _spawn(scene: PackedScene, parent: Node3D, position: Vector3, form: String, direction: Vector3, effect_scale: float, emitter: bool, duration: float, axis_offset: float) -> Node3D:
	if not is_instance_valid(parent):
		return null
	var effect := scene.instantiate() as Node3D
	if effect == null:
		return null
	_make_materials_local(effect)
	parent.add_child(effect)
	effect.global_position = position
	if direction.length_squared() > 0.001:
		# The attack assets are authored facing local +X, while gameplay uses +Z as forward/down.
		effect.global_rotation.y = atan2(direction.x, direction.z) + axis_offset
	effect.scale = Vector3.ONE * effect_scale
	_apply_palette(effect, form)
	if emitter:
		effect.set("emitting", true)
		_fade_emitter(effect, duration)
	else:
		effect.set("one_shot", true)
		effect.connect("finished", Callable(effect, "queue_free"), CONNECT_ONE_SHOT)
		effect.call_deferred("play")
		_free_after(effect, duration + 0.2)
	return effect


static func _spawn_emberline(scene: PackedScene, parent: Node3D, position: Vector3, form: String, direction: Vector3, world_half_extent: float) -> Node2D:
	if not is_instance_valid(parent):
		return null
	var camera := parent.get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(position):
		return null
	var stage := parent.get_tree().current_scene
	if stage == null:
		return null
	var overlay := stage.get_node_or_null("EmberlineVFXOverlay") as CanvasLayer
	if overlay == null:
		overlay = CanvasLayer.new()
		overlay.name = "EmberlineVFXOverlay"
		overlay.layer = 0
		stage.add_child(overlay)
	var screen_position: Vector2 = camera.unproject_position(position)
	var screen_right: Vector2 = camera.unproject_position(position + camera.global_transform.basis.x * world_half_extent) - screen_position
	var projected_extent := screen_right.length()
	var effect_scale := clampf(projected_extent / 128.0, 0.12, 2.5)
	var screen_direction := camera.unproject_position(position + direction.normalized()) - screen_position
	if direction.length_squared() < 0.001 or screen_direction.length_squared() < 0.001:
		screen_direction = Vector2.RIGHT
	var tint := Color("65dfff")
	var accent := Color("f4ffff")
	match form:
		"fire":
			tint = Color("ff7138")
			accent = Color("ffe77b")
		"ice":
			tint = Color("71cfff")
			accent = Color("efffff")
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return null
	effect.set("autoplay", false)
	effect.set("tint", tint)
	effect.set("accent", accent)
	effect.set("effect_scale", effect_scale)
	overlay.add_child(effect)
	effect.global_position = screen_position
	effect.global_rotation = screen_direction.angle()
	effect.call_deferred("play")
	return effect


static func _make_materials_local(effect: Node3D) -> void:
	for child in effect.get_children():
		if child is MeshInstance3D and child.material_override != null:
			child.material_override = child.material_override.duplicate()
		elif child is GPUParticles3D and child.material_override != null:
			child.material_override = child.material_override.duplicate()


static func _apply_palette(effect: Node3D, form: String) -> void:
	var primary := Color("55e8dd")
	var secondary := Color("198ba7")
	var tertiary := Color("073c61")
	match form:
		"fire":
			primary = Color("fff07a")
			secondary = Color("ff6a24")
			tertiary = Color("a52023")
		"ice":
			primary = Color("e4ffff")
			secondary = Color("67ceff")
			tertiary = Color("2853b9")
		"lightning":
			primary = Color("fff6a6")
			secondary = Color("f4c832")
			tertiary = Color("8f5fc7")
	effect.set("primary_color", primary)
	effect.set("secondary_color", secondary)
	effect.set("tertiary_color", tertiary)
	effect.set("emission", 2.6)


static func _fade_emitter(effect: Node3D, duration: float) -> void:
	var tween: Tween = effect.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(Callable(effect, "set").bind("emitting", false))
	tween.tween_interval(0.65)
	tween.tween_callback(Callable(effect, "queue_free"))


static func _free_after(effect: Node3D, duration: float) -> void:
	var tween: Tween = effect.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void:
		if is_instance_valid(effect):
			effect.queue_free())
