class_name DefendShieldVFX
extends Node3D
## Multi-layered 3D circular ancient-rune barrier surrounding the Player while Defending.
## Renders a flat rotating ground rune seal, a volumetric back aura, an enveloping upright
## circular rune barrier, and a soft dynamic shield light, all with nearest-neighbor pixel art.

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const SHIELD_EFFECT_ID := "arcane/rune-shield"
const GROUND_EFFECT_ID := "arcane/rune-ground"
const SHIELD_WORLD_WIDTH := 2.65
const GROUND_WORLD_DIAMETER := 3.05

var _dome_front: AnimatedSprite3D
var _dome_back: AnimatedSprite3D
var _ground_ring: AnimatedSprite3D
var _light: OmniLight3D

var _phase := "perfect_window"
var _mana_ratio := 1.0
var _raised := 0.0
var _block_flash := 0.0
var _elapsed := 0.0
var _active := false


func _ready() -> void:
	name = "DefendShieldVFX"
	_build_layers()
	visible = false


func _build_layers() -> void:
	var shield_frames := BattleFX._load_pixelfx_frames(SHIELD_EFFECT_ID)
	var ground_frames := BattleFX._load_pixelfx_frames(GROUND_EFFECT_ID)

	if ground_frames != null:
		var gmeta: Dictionary = BattleFX._pixel_frames_cache.get(GROUND_EFFECT_ID + ":metadata", {}) as Dictionary
		var gsize: Array = gmeta.get("frameSize", [128, 128])
		_ground_ring = AnimatedSprite3D.new()
		_ground_ring.name = "GroundRuneSeal"
		_ground_ring.sprite_frames = ground_frames
		_ground_ring.pixel_size = GROUND_WORLD_DIAMETER / maxf(1.0, float(gsize[0]))
		_ground_ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_ground_ring.shaded = false
		_ground_ring.no_depth_test = false
		_ground_ring.double_sided = true
		_ground_ring.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_ground_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		_ground_ring.position = Vector3(0.0, 0.07, 0.0)
		_ground_ring.render_priority = 1
		_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ground_ring)

	if shield_frames != null:
		var smeta: Dictionary = BattleFX._pixel_frames_cache.get(SHIELD_EFFECT_ID + ":metadata", {}) as Dictionary
		var ssize: Array = smeta.get("frameSize", [128, 128])
		var px_size := SHIELD_WORLD_WIDTH / maxf(1.0, float(ssize[0]))

		_dome_back = AnimatedSprite3D.new()
		_dome_back.name = "ShieldBackHalo"
		_dome_back.sprite_frames = shield_frames
		_dome_back.pixel_size = px_size * 1.09
		_dome_back.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_dome_back.shaded = false
		_dome_back.no_depth_test = false
		_dome_back.double_sided = true
		_dome_back.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dome_back.position = Vector3(0.0, 0.96, 0.0)
		_dome_back.render_priority = 0
		_dome_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dome_back)

		_dome_front = AnimatedSprite3D.new()
		_dome_front.name = "ShieldRuneCircle"
		_dome_front.sprite_frames = shield_frames
		_dome_front.pixel_size = px_size
		_dome_front.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_dome_front.shaded = false
		_dome_front.no_depth_test = false
		_dome_front.double_sided = true
		_dome_front.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dome_front.position = Vector3(0.0, 0.96, 0.0)
		_dome_front.render_priority = 4
		_dome_front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dome_front)

	_light = OmniLight3D.new()
	_light.name = "ShieldRuneLight"
	_light.position = Vector3(0.0, 1.05, 0.0)
	_light.light_color = Color("6be6ff")
	_light.light_energy = 0.0
	_light.omni_range = 4.4
	_light.shadow_enabled = false
	add_child(_light)


func activate() -> void:
	_active = true
	_elapsed = 0.0
	_block_flash = 0.0
	_phase = "perfect_window"
	visible = true
	if is_instance_valid(_ground_ring):
		_ground_ring.frame = 0
		_ground_ring.play("default")
	if is_instance_valid(_dome_back):
		_dome_back.frame = 16 % maxi(1, _dome_back.sprite_frames.get_frame_count("default"))
		_dome_back.play("default")
	if is_instance_valid(_dome_front):
		_dome_front.frame = 0
		_dome_front.play("default")
	_apply_visuals()


func deactivate() -> void:
	_active = false
	_block_flash = 0.0
	visible = false
	if is_instance_valid(_ground_ring):
		_ground_ring.stop()
	if is_instance_valid(_dome_back):
		_dome_back.stop()
	if is_instance_valid(_dome_front):
		_dome_front.stop()
	if is_instance_valid(_light):
		_light.light_energy = 0.0


func set_state(phase_name: String, mana_ratio: float, raised: float) -> void:
	_phase = phase_name
	_mana_ratio = clampf(mana_ratio, 0.0, 1.0)
	_raised = clampf(raised, 0.0, 1.0)
	if _active:
		_apply_visuals()


func pulse_block_hit() -> void:
	_block_flash = 1.0
	if _active:
		_apply_visuals()


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _block_flash > 0.0:
		_block_flash = maxf(0.0, _block_flash - delta * 4.5)
	_apply_visuals()
	_align_depth_around_body()


func _align_depth_around_body() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var toward_cam := camera.global_basis.z
	var center := Vector3(0.0, 0.96, 0.0)
	var parent_basis_inv := global_basis.inverse()
	var local_cam_z := (parent_basis_inv * toward_cam).normalized()
	if is_instance_valid(_dome_front):
		_dome_front.position = center + local_cam_z * 0.20
	if is_instance_valid(_dome_back):
		_dome_back.position = center - local_cam_z * 0.22


func _apply_visuals() -> void:
	var pop := lerpf(0.52, 1.0, _raised)
	var breathe := 1.0 + sin(_elapsed * 6.5) * 0.025
	var hit_swell := 1.0 + _block_flash * 0.14
	var front_tint := Color(0.90, 0.98, 1.06, 0.92 * _raised)
	var back_tint := Color(0.45, 0.72, 1.05, 0.42 * _raised)
	var ground_tint := Color(0.86, 0.96, 1.05, 0.88 * _raised)
	var speed := 1.0
	var light_col := Color("5cdfff")
	var light_energy := 1.35 * _raised

	match _phase:
		"perfect_window":
			# Bright golden-cyan flare clearly communicates the Perfect Defend window.
			front_tint = Color(1.25, 1.15, 0.78, 0.98 * _raised)
			back_tint = Color(0.95, 0.82, 0.48, 0.50 * _raised)
			ground_tint = Color(1.22, 1.10, 0.72, 0.95 * _raised)
			speed = 1.65
			light_col = Color("ffe084")
			light_energy = 2.15 * _raised
		"perfect_counter":
			front_tint = Color(1.40, 1.28, 0.74, 0.95 * _raised)
			back_tint = Color(1.10, 0.92, 0.50, 0.55 * _raised)
			ground_tint = Color(1.35, 1.20, 0.68, 0.96 * _raised)
			pop *= 1.12
			speed = 2.0
			light_col = Color("fff0a6")
			light_energy = 2.6 * _raised
		"guard":
			if _mana_ratio < 0.25:
				var warn := 0.5 + 0.5 * sin(_elapsed * 22.0)
				front_tint = front_tint.lerp(Color(1.15, 0.62, 0.36, 0.92 * _raised), warn * 0.65)
				ground_tint = ground_tint.lerp(Color(1.15, 0.58, 0.32, 0.90 * _raised), warn * 0.65)
				light_col = light_col.lerp(Color("ff8844"), warn * 0.6)
				speed = 1.35
		"release":
			front_tint.a = 0.80 * _raised
			back_tint.a = 0.30 * _raised
			ground_tint.a = 0.75 * _raised

	if _block_flash > 0.0:
		front_tint = front_tint.lerp(Color(1.5, 1.5, 1.5, 1.0), _block_flash * 0.75)
		ground_tint = ground_tint.lerp(Color(1.4, 1.4, 1.4, 1.0), _block_flash * 0.6)
		light_energy += _block_flash * 1.4

	var dome_scale := Vector3.ONE * (pop * breathe * hit_swell)
	if is_instance_valid(_dome_front):
		_dome_front.scale = dome_scale
		_dome_front.modulate = front_tint
		_dome_front.speed_scale = speed
	if is_instance_valid(_dome_back):
		_dome_back.scale = dome_scale
		_dome_back.modulate = back_tint
		_dome_back.speed_scale = speed * 0.82
	if is_instance_valid(_ground_ring):
		_ground_ring.scale = Vector3.ONE * (pop * (1.0 + _block_flash * 0.08))
		_ground_ring.modulate = ground_tint
		_ground_ring.speed_scale = speed * 1.15
	if is_instance_valid(_light):
		_light.light_color = light_col
		_light.light_energy = light_energy
