extends Area3D
const Conversation := preload("res://scripts/conversation.gd")
@export_file("*.tscn") var target_stage := "res://levels/level_1/castle_summit.tscn"
@export var target_door := "summit_from_b2"
const TIMELINE := "res://dialog/timelines/sky_mist_gate.dtl"
const SEEN_FLAG := "story_castle_b2_mist_seen"
@export var veil: MeshInstance3D
var _crossing_armed := false
var _travelling := false
var _phase := 0.0
var _stage: Stage
func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage: ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
func _process(delta: float) -> void:
	_phase += delta
	if is_instance_valid(veil): veil.material_override.set_shader_parameter("phase",_phase)

func _physics_process(_delta: float) -> void:
	if _travelling or GameManager.current_stage != _stage or GameManager.is_changing():
		return
	var actor := _stage.player as Player
	if not is_instance_valid(actor) or not overlaps_body(actor) or not actor.can_interact() \
			or not actor.is_on_floor() or Dialogic.current_timeline != null \
			or not GameManager.is_door_unlocked("castle_b2_cleared") or not _stage.call("tower_passage_open"):
		_crossing_armed = false
		return
	var feet := to_local(actor.global_position)
	if absf(feet.x) > 2.6:
		_crossing_armed = false
		return
	if feet.z >= 0.8:
		if not GameManager.is_door_unlocked(SEEN_FLAG):
			GameManager.unlock_door(SEEN_FLAG)
			Conversation.play(TIMELINE, actor)
		else:
			_crossing_armed = true
	elif feet.z <= 0.0 and _crossing_armed and actor.velocity.z < 0.0:
		_travelling = true
		GameManager.change_stage.call_deferred(target_stage, target_door)
