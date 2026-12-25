extends InteractiveArea3D

## This checkpoint's name - unique within its stage. The save file stores
## this, not coordinates.
@export var id := ""

const SPACE_ART := preload("res://levels/level_1/space_castle/space_art.gd")
const CRYSTAL_WIDTH := 2.3
const INACTIVE_TINT := Color(0.64, 0.62, 0.78)
const ACTIVE_TINT := Color(1.04, 1.0, 1.16)
const PULSE_TINT := Color(1.38, 1.32, 1.55)
const HALO_COLOR := Color(0.56, 0.86, 1.0)
const LIGHT_COLOR := Color(0.64, 0.78, 1.0)

@onready var _pillar_visual: MeshInstance3D = $PillarVisual
@onready var _rune_material: ShaderMaterial = $PillarVisual/Runes.material_override
@onready var _activated_label: Label3D = $ActivatedLabel

var _shown_active := false
var _rune_tween: Tween
var _pulse_tween: Tween
var _stage: Stage
var _feedback: Label3D
var _feedback_seconds := 0.0
var _crystal: Sprite3D
var _halo: Sprite3D
var _halo_material: StandardMaterial3D
var _light: OmniLight3D
var _readability_alpha := 1.0
var _pulse_mix := 0.0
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
	_prompt.position.y = 3.85
	_feedback = _create_prompt()
	_feedback.name = "ActivationFeedback"
	_feedback.position.y = 3.85
	_feedback.font_size = 32
	add_child(_feedback)
	_pillar_visual.visible = false
	_build_crystal_visual()
	_refresh_marker(false)
	var readability := preload("res://levels/objects/checkpoint/checkpoint_readability.gd").new()
	readability.name = "CheckpointReadability"
	add_child(readability)


func _build_crystal_visual() -> void:
	_crystal = Sprite3D.new()
	_crystal.name = "CrystalVisual"
	SPACE_ART.paint(_crystal, "crystal", CRYSTAL_WIDTH)
	_crystal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_crystal.offset.y = _crystal.texture.get_height() * 0.5
	_crystal.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_crystal.alpha_scissor_threshold = 0.5
	_crystal.modulate = INACTIVE_TINT
	add_child(_crystal)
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
	shadow.pixel_size = CRYSTAL_WIDTH * 1.05 / float(shadow_tex.get_width())
	shadow.scale.z = 0.56
	shadow.position.y = 0.025
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystal.add_child(shadow)
	var halo_tex := GradientTexture2D.new()
	halo_tex.width = 64
	halo_tex.height = 64
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(1.0, 0.5)
	halo_tex.gradient = Gradient.new()
	halo_tex.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	halo_tex.gradient.colors = PackedColorArray([
		Color(0.86, 0.96, 1.0, 0.72),
		Color(0.56, 0.76, 1.0, 0.28),
		Color(0.36, 0.48, 0.96, 0.0),
	])
	_halo = Sprite3D.new()
	_halo.name = "ActiveHalo"
	_halo.texture = halo_tex
	_halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_halo.pixel_size = 2.4 / float(halo_tex.get_width())
	_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.shaded = false
	_halo.render_priority = 1
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var height := _crystal.texture.get_height() * _crystal.pixel_size
	_halo.offset = Vector2(0.0, (height * 0.58) / _halo.pixel_size)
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
	_crystal.add_child(_halo)
	_light = OmniLight3D.new()
	_light.name = "CrystalLight"
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 6.2
	_light.omni_attenuation = 1.5
	_light.light_energy = 0.45
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, height * 0.56, 0.25)
	add_child(_light)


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
	_feedback_seconds = 2.0
	_refresh_marker(true)
	if accepted:
		_play_activation_pulse()


func _play_activation_pulse() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
	_pulse_mix = 1.0
	_pulse_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(self, "_pulse_mix", 0.0, 0.65)


func set_readability_alpha(alpha: float) -> void:
	_readability_alpha = clampf(alpha, 0.0, 1.0)
	_apply_crystal_visual()


func _process(delta: float) -> void:
	set_process_unhandled_input(false)
	_prompt.visible = false
	_spawn_guard_seconds = maxf(0.0, _spawn_guard_seconds - delta)
	var overlapping := is_instance_valid(_stage) and is_instance_valid(_stage.player) and overlaps_body(_stage.player)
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
	_activated_label.visible = _shown_active and not _feedback.visible
	_apply_crystal_visual()


func _refresh_marker(animate := true) -> void:
	var active := _is_current()
	if _shown_active == active:
		return
	_shown_active = active
	_activated_label.visible = active
	if _rune_tween != null:
		_rune_tween.kill()
	if active and animate:
		_rune_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_rune_tween.tween_property(_rune_material, "shader_parameter/active_mix", 1.0, 0.35)
	else:
		_rune_material.set_shader_parameter("active_mix", 1.0 if active else 0.0)


func _apply_crystal_visual() -> void:
	if not is_instance_valid(_crystal):
		return
	var active_mix := float(_rune_material.get_shader_parameter("active_mix"))
	var base := INACTIVE_TINT.lerp(ACTIVE_TINT, active_mix).lerp(PULSE_TINT, _pulse_mix)
	var faded := _readability_alpha < 0.99
	_crystal.modulate = Color(base.r, base.g, base.b, _readability_alpha)
	var want_cut := SpriteBase3D.ALPHA_CUT_DISABLED if faded else SpriteBase3D.ALPHA_CUT_DISCARD
	if _crystal.alpha_cut != want_cut:
		_crystal.alpha_cut = want_cut
	if is_instance_valid(_halo_material):
		var halo_alpha := (0.14 + 0.56 * active_mix + 0.45 * _pulse_mix) * _readability_alpha
		_halo_material.albedo_color = Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, clampf(halo_alpha, 0.0, 1.0))
	if is_instance_valid(_light):
		_light.light_energy = 0.45 + 1.55 * active_mix + 1.6 * _pulse_mix


## `owner` is the root of the scene this checkpoint was saved in - the stage.
func _is_current() -> bool:
	if not is_instance_valid(_stage) or GameManager.checkpoint_id != id:
		return false
	if GameManager.checkpoint_stage == _stage.scene_file_path:
		return true
	return GameManager.is_basement_reference(GameManager.checkpoint_stage) \
		and GameManager.LEGACY_BASEMENT_CHECKPOINTS.get(_stage.scene_file_path, "") == id
