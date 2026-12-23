extends CanvasLayer
## Cosmetic screen effects draw beneath the HUD and reuse the stage-local layer.
var _material := ShaderMaterial.new()
var _clock := 0.0
var _duration := 0.4
var _glass := false

static func play(source: Node3D, power := 0.7, glass := false) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree(): return
	var stage := source.get_tree().current_scene
	if not stage is Stage: return
	var name := "TimeGlass" if glass else "CombatImpactScreen"
	var layer := stage.get_node_or_null(name)
	if not layer:
		layer=load("res://scenes/player/combat_screen.gd").new()
		layer.name=name
		layer._glass=glass
		stage.add_child(layer)
	layer._clock=0.0
	layer._duration=0.72 if glass else 0.34
	layer._material.set_shader_parameter("strength",clampf(power,0.0,1.0))
	if stage.camera_rig:
		stage.camera_rig.add_screen_shake(0.18*power,0.3)
	var camera := source.get_viewport().get_camera_3d()
	if camera:
		layer._material.set_shader_parameter("origin",camera.unproject_position(source.global_position+Vector3.UP)/source.get_viewport().get_visible_rect().size)

func _ready() -> void:
	layer=0
	_material.shader=preload("time_glass.gdshader") if _glass else preload("combat_impact.gdshader")
	var rect := ColorRect.new()
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect.material=_material
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_clock+=delta
	_material.set_shader_parameter("elapsed",_clock)
	if _clock>=_duration:
		queue_free()
