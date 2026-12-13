extends Node3D

const QUEST := preload("res://scripts/b3_rescue_quest.gd")
const KIT := preload("res://assets/meshes/KKD_library.tres")
const KEY_MESH := 121
const KEY_ICON := preload("res://assets/npc/expansion_v1/escaped_prisoner/props/prison_key.png")
const INDICATOR := preload("res://ui/chest_offscreen_indicator.gd")

var _ready_to_collect := true
var _origin := Vector3.ZERO
var _indicator: Control
@onready var model: MeshInstance3D = $Model


func _ready() -> void:
	model.mesh = KIT.get_item_mesh(KEY_MESH)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("efbe55")
	gold.metallic = 0.35
	gold.roughness = 0.65
	gold.emission_enabled = true
	gold.emission = Color("805113")
	gold.emission_energy_multiplier = 0.35
	model.material_override = gold
	$Interact.interacted.connect(_collect)
	if QUEST.key_pending():
		var indicator_layer := CanvasLayer.new()
		indicator_layer.layer = 25
		add_child(indicator_layer)
		_indicator = INDICATOR.new()
		_indicator.target = self
		_indicator.marker_icon = KEY_ICON
		_indicator.marker_height = 2.5
		_indicator.show_on_screen = true
		# The earned quest objective should still guide the player after Continue.
		_indicator.require_visible_region = false
		indicator_layer.add_child(_indicator)


func toss_from(origin: Vector3) -> void:
	_ready_to_collect = false
	$Interact.monitoring = false
	$Name.hide()
	_origin = to_local(origin)
	_animate_toss(0.0)
	var flight := create_tween()
	flight.tween_method(_animate_toss, 0.0, 1.0, 0.7)
	await flight.finished
	_ready_to_collect = true
	$Interact.monitoring = true
	$Name.show()


func _animate_toss(progress: float) -> void:
	model.position = _origin.lerp(Vector3.UP * 0.21, progress) + Vector3.UP * sin(PI * progress) * 1.35
	model.rotation = Vector3(progress * TAU, progress * TAU, 0.2 * sin(PI * progress))


func _collect() -> void:
	if _ready_to_collect and not GameManager.is_changing() and QUEST.collect_key():
		if is_instance_valid(_indicator):
			_indicator.active = false
			_indicator.hide()
		queue_free()
