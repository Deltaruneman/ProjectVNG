extends InteractiveArea3D

## Explicit interaction for the legacy ranked Basement checkpoints, unified with
## the old rune-stone monolith visual, persistent saved glow, and Ori save VFX.
@export var id := ""

const PROPS_SHEET := preload("res://assets/map/arcana_25d/props.png")
const CHECKPOINT_REGION := Rect2(32, 344, 249, 264)
const SAVE_VFX_SCRIPT := preload("res://levels/objects/checkpoint/checkpoint_save_vfx.gd")
const MONOLITH_WIDTH := 2.15
const INACTIVE_TINT := Color(0.56, 0.58, 0.70)
const SAVED_TINT := Color(1.02, 1.06, 1.15)
const PULSE_TINT := Color(1.36, 1.44, 1.56)
const RUNE_CORE_COLOR := Color(0.52, 0.94, 1.0)
const HALO_COLOR := Color(0.46, 0.88, 1.0)
const LIGHT_COLOR := Color(0.56, 0.88, 1.0)

var _feedback_seconds := 0.0
var _activated_this_visit := false
var _pulse_mix := 0.0
var _glow_clock := 0.0
var _pulse_tween: Tween
var _monolith: Sprite3D
var _rune_core_material: StandardMaterial3D
var _halo_material: StandardMaterial3D
var _light: OmniLight3D
var _save_vfx: SAVE_VFX_SCRIPT

@onready var _sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var _feedback: Label3D = $ActivationFeedback


func _ready() -> void:
	add_to_group("spawn_points")
	add_to_group("checkpoints")
	super._ready()
	set_process_unhandled_input(false)
	_prompt.visible = false
	if is_instance_valid(_sprite):
		_sprite.visible = false
	_build_monolith_visual()
	_refresh_marker()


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

	var core_tex := GradientTexture2D.new()
	core_tex.width = 64
	core_tex.height = 64
	core_tex.fill = GradientTexture2D.FILL_RADIAL
	core_tex.fill_from = Vector2(0.5, 0.5)
	core_tex.fill_to = Vector2(1.0, 0.5)
	core_tex.gradient = Gradient.new()
	core_tex.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	core_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.95),
		Color(0.56, 0.94, 1.0, 0.58),
		Color(0.20, 0.64, 1.0, 0.0),
	])
	var rune_core := Sprite3D.new()
	rune_core.name = "RuneCoreGlow"
	rune_core.texture = core_tex
	rune_core.pixel_size = 1.05 / float(core_tex.get_width())
	rune_core.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rune_core.shaded = false
	rune_core.render_priority = 2
	rune_core.offset = Vector2(0.0, rune_y / rune_core.pixel_size)
	rune_core.position = Vector3(0.0, 0.0, 0.03)
	_rune_core_material = StandardMaterial3D.new()
	_rune_core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rune_core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rune_core_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_rune_core_material.albedo_texture = core_tex
	_rune_core_material.albedo_color = Color(RUNE_CORE_COLOR.r, RUNE_CORE_COLOR.g, RUNE_CORE_COLOR.b, 0.0)
	_rune_core_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_rune_core_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rune_core_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	rune_core.material_override = _rune_core_material
	_monolith.add_child(rune_core)

	var halo := Sprite3D.new()
	halo.name = "ActiveHalo"
	halo.texture = core_tex
	halo.pixel_size = 2.55 / float(core_tex.get_width())
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.render_priority = 1
	halo.offset = Vector2(0.0, rune_y / halo.pixel_size)
	halo.position = Vector3(0.0, 0.0, 0.02)
	_halo_material = _rune_core_material.duplicate() as StandardMaterial3D
	_halo_material.albedo_color = Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, 0.0)
	halo.material_override = _halo_material
	_monolith.add_child(halo)

	_light = OmniLight3D.new()
	_light.name = "CheckpointGlowLight"
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 6.2
	_light.omni_attenuation = 1.45
	_light.light_energy = 0.28
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, rune_y, 0.3)
	add_child(_light)

	_save_vfx = SAVE_VFX_SCRIPT.new()
	_save_vfx.name = "CheckpointSaveVFX"
	_save_vfx.rune_height = rune_y
	add_child(_save_vfx)


func _on_body_entered(_body: Node3D) -> void:
	set_process_unhandled_input(false)
	_prompt.visible = false
	interaction_available.emit()


func _on_body_exited(_body: Node3D) -> void:
	set_process_unhandled_input(false)
	_prompt.visible = false
	interaction_unavailable.emit()


func _process(delta: float) -> void:
	_glow_clock += delta
	set_process_unhandled_input(false)
	_prompt.visible = false
	var eligible := _someone_can_interact()
	if not eligible:
		_activated_this_visit = false
	elif not _activated_this_visit:
		_activated_this_visit = true
		_activate()
		interacted.emit()
	_feedback_seconds = maxf(0.0, _feedback_seconds - delta)
	_feedback.visible = _feedback_seconds > 0.0 and _is_current()
	_refresh_marker()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _someone_can_interact() -> bool:
	if not owner is Stage or GameManager.current_stage != owner or GameManager.is_changing():
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.current_timeline != null:
		return false
	for body: Node3D in get_overlapping_bodies():
		if body is Player and body == owner.player and body.health > 0:
			return true
	return false


func _activate() -> void:
	# Recheck eligibility at dispatch; do not rely on the helper's can_interact fallback.
	if not _someone_can_interact():
		return
	var result := GameManager.activate_basement_checkpoint(owner.scene_file_path, id)
	if result == "accepted":
		_feedback.text = "Đã lưu · Hồi đầy máu"
		_feedback_seconds = 2.2
		_feedback.visible = true
		_play_activation_pulse()
		_refresh_marker()
	else:
		_feedback_seconds = 0.0
		_feedback.visible = false


func _play_activation_pulse() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
	_pulse_mix = 1.0
	_pulse_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(self, "_pulse_mix", 0.0, 1.05)
	if is_instance_valid(_save_vfx):
		var actor: Node3D = owner.player if owner is Stage and is_instance_valid(owner.player) else null
		_save_vfx.play_save_burst(actor)


func _is_current() -> bool:
	return owner is Stage and GameManager.checkpoint_matches(owner.scene_file_path, id)


func _is_saved() -> bool:
	return owner is Stage and GameManager.is_checkpoint_saved(owner.scene_file_path, id)


func _refresh_marker() -> void:
	var lit := _is_saved()
	var saved_mix := 1.0 if lit else 0.0
	var breathe := 0.5 + 0.5 * sin(_glow_clock * 2.4)
	if is_instance_valid(_monolith):
		_monolith.modulate = INACTIVE_TINT.lerp(SAVED_TINT, saved_mix).lerp(PULSE_TINT, _pulse_mix)
	if is_instance_valid(_rune_core_material):
		_rune_core_material.albedo_color = Color(RUNE_CORE_COLOR.r, RUNE_CORE_COLOR.g, RUNE_CORE_COLOR.b, clampf(saved_mix * (0.68 + 0.22 * breathe) + 0.65 * _pulse_mix, 0.0, 1.0))
	if is_instance_valid(_halo_material):
		_halo_material.albedo_color = Color(HALO_COLOR.r, HALO_COLOR.g, HALO_COLOR.b, clampf(0.04 + saved_mix * (0.44 + 0.16 * breathe) + 0.55 * _pulse_mix, 0.0, 1.0))
	if is_instance_valid(_light):
		_light.light_energy = 0.28 + saved_mix * (1.55 + 0.20 * breathe) + 3.6 * _pulse_mix
		_light.omni_range = 6.2 + 4.0 * _pulse_mix
	if is_instance_valid(_save_vfx):
		_save_vfx.saved_lit = lit
