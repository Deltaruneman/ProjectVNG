extends InteractiveArea3D

## This checkpoint's name - unique within its stage. The save file stores
## this, not coordinates.
@export var id := ""

const PROPS_SHEET := preload("res://assets/map/arcana_25d/props.png")
const CHECKPOINT_REGION := Rect2(32, 344, 249, 264)
const SAVE_VFX_SCRIPT := preload("res://levels/objects/checkpoint/checkpoint_save_vfx.gd")
const MONOLITH_WIDTH := 2.15
const APPROACH_RADIUS := 4.8
const INACTIVE_TINT := Color(0.56, 0.58, 0.70)
const SAVED_TINT := Color(1.02, 1.06, 1.15)
const PULSE_TINT := Color(1.36, 1.44, 1.56)
const RUNE_CORE_COLOR := Color(0.52, 0.94, 1.0)
const HALO_COLOR := Color(0.46, 0.88, 1.0)
const LIGHT_COLOR := Color(0.56, 0.88, 1.0)

@onready var _pillar_visual: MeshInstance3D = $PillarVisual
@onready var _rune_material: ShaderMaterial = $PillarVisual/Runes.material_override
@onready var _activated_label: Label3D = $ActivatedLabel

var _shown_saved := false
var _rune_tween: Tween
var _pulse_tween: Tween
var _stage: Stage
var _feedback: Label3D
var _feedback_seconds := 0.0
var _monolith: Sprite3D
var _rune_core: Sprite3D
var _rune_core_material: StandardMaterial3D
var _halo: Sprite3D
var _halo_material: StandardMaterial3D
var _light: OmniLight3D
var _save_vfx: SAVE_VFX_SCRIPT
var _readability_alpha := 1.0
var _pulse_mix := 0.0
var _approach_mix := 0.0
var _glow_clock := 0.0
var _activated_this_visit := false
var _spawn_guard_seconds := 0.25


func _ready() -> void:
	add_to_group("spawn_points")
	add_to_group("checkpoints")
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage:
		ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
	super._ready()
	set_process_unhandled_input(false)
	_prompt.visible = false
	_prompt.position.y = 3.15
	_activated_label.position.y = 3.15
	_feedback = _create_prompt()
	_feedback.name = "ActivationFeedback"
	_feedback.position.y = 3.15
	_feedback.font_size = 32
	add_child(_feedback)
	_pillar_visual.visible = false
	_build_monolith_visual()
	_refresh_marker(false)
	var readability := preload("res://levels/objects/checkpoint/checkpoint_readability.gd").new()
	readability.name = "CheckpointReadability"
	add_child(readability)


func _build_monolith_visual() -> void:
	var monolith_tex := AtlasTexture.new()
	monolith_tex.atlas = PROPS_SHEET
	monolith_tex.region = CHECKPOINT_REGION
	monolith_tex.filter_clip = true
	_monolith = Sprite3D.new()
	_monolith.name = "MonolithVisual"
	_monolith.texture = monolith_tex
	_monolith.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_monolith.pixel_size = MONOLITH_WIDTH / maxf(float(monolith_tex.get_width()), 1.0)
	_monolith.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_monolith.shaded = false
	_monolith.offset.y = float(monolith_tex.get_height()) * 0.5
	_monolith.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_monolith.alpha_scissor_threshold = 0.5
	_monolith.modulate = INACTIVE_TINT
	add_child(_monolith)

	var height := float(monolith_tex.get_height()) * _monolith.pixel_size
	var rune_y := height * 0.56

	var shadow_tex := GradientTexture2D.new()
	shadow_tex.width = 64
	shadow_tex.height = 64
	shadow_tex.fill = GradientTexture2D.FILL_RADIAL
	shadow_tex.fill_from = Vector2(0.5, 0.5)
	shadow_tex.fill_to = Vector2(1.0, 0.5)
	shadow_tex.gradient = Gradient.new()
	shadow_tex.gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.055, 0.78), Color(0.03, 0.02, 0.055, 0.0)])
	var shadow := Sprite3D.new()
	shadow.name = "GroundShadow"
	shadow.texture = shadow_tex
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = MONOLITH_WIDTH * 1.08 / float(shadow_tex.get_width())
	shadow.scale.z = 0.58
	shadow.position.y = 0.025
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_monolith.add_child(shadow)

	# Focused additive glow locked onto the stone monolith's carved diamond rune.
	var core_tex := GradientTexture2D.new()
	core_tex.width = 64
	core_tex.height = 64
	core_tex.fill = GradientTexture2D.FILL_RADIAL
	core_tex.fill_from = Vector2(0.5, 0.5)
	core_tex.fill_to = Vector2(1.0, 0.5)
	core_tex.gradient = Gradient.new()
	core_tex.gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	core_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.96),
		Color(0.62, 0.96, 1.0, 0.65),
		Color(0.24, 0.76, 1.0, 0.22),
		Color(0.18, 0.58, 1.0, 0.0),
	])
	_rune_core = Sprite3D.new()
	_rune_core.name = "RuneCoreGlow"
	_rune_core.texture = core_tex
	_rune_core.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_rune_core.pixel_size = 1.05 / float(core_tex.get_width())
	_rune_core.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rune_core.shaded = false
	_rune_core.render_priority = 2
	_rune_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rune_core.offset = Vector2(0.0, rune_y / _rune_core.pixel_size)
	_rune_core.position = Vector3(0.0, 0.0, 0.03)
	_rune_core_material = StandardMaterial3D.new()
	_rune_core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rune_core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rune_core_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_rune_core_material.albedo_texture = core_tex
	_rune_core_material.albedo_color = Color(RUNE_CORE_COLOR.r, RUNE_CORE_COLOR.g, RUNE_CORE_COLOR.b, 0.0)
	_rune_core_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_rune_core_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rune_core_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rune_core.material_override = _rune_core_material
	_monolith.add_child(_rune_core)

	# Broad ethereal aura that stays luminous on every saved checkpoint.
	var halo_tex := GradientTexture2D.new()
	halo_tex.width = 64
	halo_tex.height = 64
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(1.0, 0.5)
	halo_tex.gradient = Gradient.new()
	halo_tex.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	halo_tex.gradient.colors = PackedColorArray([
		Color(0.84, 0.98, 1.0, 0.72),
		Color(0.42, 0.84, 1.0, 0.30),
		Color(0.24, 0.58, 0.96, 0.0),
	])
	_halo = Sprite3D.new()
	_halo.name = "ActiveHalo"
	_halo.texture = halo_tex
	_halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_halo.pixel_size = 2.65 / float(halo_tex.get_width())
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.shaded = false
	_halo.render_priority = 1
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.offset = Vector2(0.0, rune_y / _halo.pixel_size)
	_halo.position = Vector3(0.0, 0.0, 0.02)
	_halo_material = StandardMaterial3D.new()
	_halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_material.albedo_texture = halo_tex
	_halo_material.albedo_color = Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, 0.0)
	_halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_halo_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_halo.material_override = _halo_material
	_monolith.add_child(_halo)

	_light = OmniLight3D.new()
	_light.name = "CheckpointGlowLight"
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 6.4
	_light.omni_attenuation = 1.45
	_light.light_energy = 0.28
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, rune_y, 0.32)
	add_child(_light)

	_save_vfx = SAVE_VFX_SCRIPT.new()
	_save_vfx.name = "CheckpointSaveVFX"
	_save_vfx.rune_height = rune_y
	add_child(_save_vfx)


func _on_body_entered(_body: Node3D) -> void:
	# Proximity auto-activation handles saving without showing a manual interact prompt.
	set_process_unhandled_input(false)
	_prompt.visible = false
	interaction_available.emit()


func _on_body_exited(_body: Node3D) -> void:
	set_process_unhandled_input(false)
	_prompt.visible = false
	interaction_unavailable.emit()


func _someone_can_interact() -> bool:
	return is_instance_valid(_stage) and GameManager.current_stage == _stage \
		and not GameManager.is_changing() and _stage.player.can_interact() \
		and overlaps_body(_stage.player)


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _activate() -> void:
	if not _someone_can_interact() or id.is_empty():
		return
	var accepted := GameManager.set_checkpoint(_stage.scene_file_path, id)
	_feedback.text = "Đã lưu · Hồi đầy máu" if accepted else "Điểm hồi sinh không đổi"
	_feedback_seconds = 2.2
	_refresh_marker(true)
	if accepted:
		_play_activation_pulse()


func _play_activation_pulse() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
	_pulse_mix = 1.0
	_pulse_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(self, "_pulse_mix", 0.0, 1.05)
	if is_instance_valid(_save_vfx):
		var actor: Node3D = _stage.player if is_instance_valid(_stage) and is_instance_valid(_stage.player) else null
		_save_vfx.play_save_burst(actor)


func set_readability_alpha(alpha: float) -> void:
	_readability_alpha = clampf(alpha, 0.0, 1.0)
	if is_instance_valid(_save_vfx):
		_save_vfx.readability_alpha = _readability_alpha
	_apply_monolith_visual()


func _process(delta: float) -> void:
	_glow_clock += delta
	set_process_unhandled_input(false)
	_prompt.visible = false
	_spawn_guard_seconds = maxf(0.0, _spawn_guard_seconds - delta)
	var overlapping := is_instance_valid(_stage) and is_instance_valid(_stage.player) and overlaps_body(_stage.player)
	var target_approach := 0.0
	if is_instance_valid(_stage) and is_instance_valid(_stage.player) and _stage.player.health > 0.0:
		var dist := global_position.distance_to(_stage.player.global_position)
		target_approach = clampf(1.0 - (dist - 1.6) / maxf(APPROACH_RADIUS - 1.6, 0.1), 0.0, 1.0)
	_approach_mix = move_toward(_approach_mix, target_approach, delta * 2.8)
	if not overlapping:
		_activated_this_visit = false
	else:
		var eligible := _someone_can_interact()
		if eligible and not _activated_this_visit:
			if _spawn_guard_seconds > 0.0 and _is_current():
				_activated_this_visit = true
			else:
				_activated_this_visit = true
				_activate()
				interacted.emit()
	_feedback_seconds = maxf(0.0, _feedback_seconds - delta)
	_feedback.visible = _feedback_seconds > 0.0
	_refresh_marker()
	_activated_label.visible = _is_current() and not _feedback.visible
	_apply_monolith_visual()


func _refresh_marker(animate := true) -> void:
	var lit := _is_saved()
	if _shown_saved == lit:
		return
	_shown_saved = lit
	if _rune_tween != null:
		_rune_tween.kill()
	if lit and animate:
		_rune_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_rune_tween.tween_property(_rune_material, "shader_parameter/active_mix", 1.0, 0.42)
	else:
		_rune_material.set_shader_parameter("active_mix", 1.0 if lit else 0.0)


func _apply_monolith_visual() -> void:
	if not is_instance_valid(_monolith):
		return
	var saved_mix := float(_rune_material.get_shader_parameter("active_mix"))
	var current_bonus := 1.0 if _is_current() else 0.78
	var breathe := 0.5 + 0.5 * sin(_glow_clock * 2.4)
	var lit_mix := clampf(maxf(saved_mix, _approach_mix * 0.34), 0.0, 1.0)
	var base := INACTIVE_TINT.lerp(SAVED_TINT, lit_mix).lerp(PULSE_TINT, _pulse_mix)
	var faded := _readability_alpha < 0.99
	_monolith.modulate = Color(base.r, base.g, base.b, _readability_alpha)
	var want_cut := SpriteBase3D.ALPHA_CUT_DISABLED if faded else SpriteBase3D.ALPHA_CUT_DISCARD
	if _monolith.alpha_cut != want_cut:
		_monolith.alpha_cut = want_cut
	if is_instance_valid(_rune_core_material):
		var core_alpha := (saved_mix * (0.68 + 0.22 * breathe) * current_bonus + _approach_mix * (1.0 - saved_mix) * 0.35 + 0.65 * _pulse_mix) * _readability_alpha
		_rune_core_material.albedo_color = Color(RUNE_CORE_COLOR.r, RUNE_CORE_COLOR.g, RUNE_CORE_COLOR.b, clampf(core_alpha, 0.0, 1.0))
	if is_instance_valid(_halo_material):
		var halo_alpha := (0.04 + saved_mix * (0.44 + 0.16 * breathe) * current_bonus + _approach_mix * (1.0 - saved_mix) * 0.22 + 0.55 * _pulse_mix) * _readability_alpha
		_halo_material.albedo_color = Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, clampf(halo_alpha, 0.0, 1.0))
	if is_instance_valid(_light):
		var steady_energy := 0.28 + saved_mix * (1.58 * current_bonus + 0.20 * breathe) + _approach_mix * (1.0 - saved_mix) * 0.55
		_light.light_energy = steady_energy + 3.6 * _pulse_mix
		_light.omni_range = 6.4 + 4.1 * _pulse_mix
	if is_instance_valid(_save_vfx):
		_save_vfx.saved_lit = saved_mix > 0.35
		_save_vfx.approach_mix = _approach_mix


func _is_saved() -> bool:
	if _is_current():
		return true
	if not is_instance_valid(_stage) or id.is_empty():
		return false
	return GameManager.is_checkpoint_saved(_stage.scene_file_path, id)


## `owner` is the root of the scene this checkpoint was saved in - the stage.
func _is_current() -> bool:
	if not is_instance_valid(_stage) or GameManager.checkpoint_id != id:
		return false
	if GameManager.checkpoint_stage == _stage.scene_file_path:
		return true
	return GameManager.is_basement_reference(GameManager.checkpoint_stage) \
		and GameManager.LEGACY_BASEMENT_CHECKPOINTS.get(_stage.scene_file_path, "") == id
