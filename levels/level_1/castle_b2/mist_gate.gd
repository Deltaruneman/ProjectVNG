extends Area3D
const Conversation := preload("res://scripts/conversation.gd")
@export_file("*.tscn") var target_stage := "res://levels/level_1/castle_summit.tscn"
@export var target_door := "summit_from_b2"
@export_file("*.dtl") var question_timeline := "res://dialog/timelines/sky_mist_gate.dtl"
@export var veil: MeshInstance3D
var _armed := true
var _active := false
var _accepted := false
var _phase := 0.0
var _stage: Stage
func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage: ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
	body_entered.connect(_entered)
	body_exited.connect(_exited)
func _process(delta: float) -> void:
	_phase += delta
	if is_instance_valid(veil): veil.material_override.set_shader_parameter("phase",_phase)
func _entered(actor: Node3D) -> void:
	if actor is Player: _ask.call_deferred(actor)
func _exited(actor: Node3D) -> void:
	if actor is Player: _armed = true
func _ask(actor: Player) -> void:
	if not _armed or _active or not is_instance_valid(actor) or actor.health <= 0 or not actor.can_interact() or actor.is_climbing_stairs() or not overlaps_body(actor) or GameManager.is_changing() or GameManager.current_stage != _stage or Dialogic.current_timeline != null: return
	_armed = false
	_active = true
	_accepted = false
	Dialogic.signal_event.connect(_choice)
	await Conversation.play(question_timeline,actor)
	if Dialogic.signal_event.is_connected(_choice): Dialogic.signal_event.disconnect(_choice)
	_active = false
	if not is_inside_tree() or not is_instance_valid(actor) or actor.health <= 0 or GameManager.current_stage != _stage or GameManager.is_changing(): return
	if _accepted: GameManager.change_stage(target_stage,target_door)
func _choice(argument: Variant) -> void:
	if _active and str(argument) == "sky_mist_confirm": _accepted = true
func _exit_tree() -> void:
	if Dialogic.signal_event.is_connected(_choice): Dialogic.signal_event.disconnect(_choice)
