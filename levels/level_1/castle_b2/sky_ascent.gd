extends Node3D
## Cosmetic sky/drift only; all geometry and cloud cells are saved/editable in the scene.
@export var drift_layers: Array[Node3D] = []
@export var sky_color := Color(0.055,0.06,0.11)
@export var drift_amount := 0.45
@export var reflection_probe: ReflectionProbe
@export var reflection_sky: Sky
var _age := 0.0
var _blend := 0.0
var _starts: Array[Vector3] = []
var _base_color: Color
var _stage: Stage
var _base_background_mode := 1
var _base_sky: Sky
var _base_reflection_source := 0
var _reflection_active := false
func _ready() -> void:
	_stage = get_parent() as Stage
	_base_color = _stage.get_node("WorldEnvironment").environment.background_color
	_base_background_mode = _stage.get_node("WorldEnvironment").environment.background_mode
	_base_sky = _stage.get_node("WorldEnvironment").environment.sky
	_base_reflection_source = _stage.get_node("WorldEnvironment").environment.reflected_light_source
	if is_instance_valid(reflection_probe): reflection_probe.hide()
	for layer in drift_layers: _starts.append(layer.position)
func _process(delta: float) -> void:
	_age += delta
	for i in drift_layers.size():
		drift_layers[i].position = _starts[i]+Vector3(sin(_age*0.13+i*1.6)*drift_amount,0,cos(_age*0.09+i)*drift_amount*0.35)
	if not is_instance_valid(_stage.player): return
	var at := _stage.player.global_position
	var in_tower: bool = at.x > 26 and at.x < 86 and at.z < 3
	var target := clampf((-at.z-1.0)/18.0,0,1) if in_tower else 0.0
	_blend = move_toward(_blend,target,delta*0.8)
	var environment: Environment = _stage.get_node("WorldEnvironment").environment
	environment.background_color = _base_color.lerp(sky_color,_blend)
	if _blend > 0.15 and reflection_sky != null:
		environment.sky = reflection_sky
		environment.background_mode = Environment.BG_CANVAS if _stage.has_node("GameplayBackdrop") else Environment.BG_SKY
		environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if _blend > 0.85 and not _reflection_active and is_instance_valid(reflection_probe):
		_reflection_active = true
		_capture_reflection()
	elif _blend < 0.1:
		environment.sky = _base_sky
		environment.background_mode = Environment.BG_CANVAS if _stage.has_node("GameplayBackdrop") else _base_background_mode
		environment.reflected_light_source = _base_reflection_source
		if is_instance_valid(reflection_probe): reflection_probe.hide()
		_reflection_active = false

func _capture_reflection() -> void:
	reflection_probe.show()
	reflection_probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
	await RenderingServer.frame_post_draw
	if is_instance_valid(reflection_probe): reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
