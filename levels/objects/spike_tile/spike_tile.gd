extends Area3D

const KAYKIT: MeshLibrary = preload("res://assets/meshes/KKD_library.tres")
const SPIKE_ITEM := 101 # KayKit item "spikes", separate from its original floor.
const RISE_SECONDS := 0.14
const RETRACT_SECONDS := 0.32
const CLOSED_HEIGHT := -0.49
const OPEN_HEIGHT := 0.035
const DAMAGE_INTERVAL := 1.0
const DAMAGE := 0.5

enum Phase { CRACKED, EXPOSED, RETRACTING }

@export_range(3.0, 4.0, 0.1) var exposed_seconds := 3.5

@onready var _spikes: MeshInstance3D = $Spikes
@onready var _cover: MeshInstance3D = $CrackedCover
@onready var _step_shape: BoxShape3D = $StepArea.shape

var _player: Player
var _phase := Phase.CRACKED
var _phase_left := 0.0
var _damage_elapsed := 0.0
var _standing := false


func _ready() -> void:
	_spikes.mesh = KAYKIT.get_item_mesh(SPIKE_ITEM)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player = body
		set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_player = null
		_standing = false
		_damage_elapsed = 0.0


func _physics_process(delta: float) -> void:
	_standing = _has_player_contact()
	if not _standing:
		_damage_elapsed = 0.0

	match _phase:
		Phase.CRACKED:
			if _standing:
				_expose()
			elif not is_instance_valid(_player):
				set_physics_process(false)
		Phase.EXPOSED:
			var exposed_delta := minf(delta, _phase_left)
			_phase_left -= delta
			if _standing:
				_damage_elapsed += exposed_delta
				if _damage_elapsed >= DAMAGE_INTERVAL - 0.00001:
					_damage_elapsed = maxf(0.0, _damage_elapsed - DAMAGE_INTERVAL)
					var hurt_area := _player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
					if hurt_area != null:
						hurt_area.take_damage(Vector3.ZERO, DAMAGE)
			if _phase_left <= 0.00001:
				_retract()
		Phase.RETRACTING:
			_phase_left -= delta
			if _phase_left <= 0.00001:
				_spikes.hide()
				_phase = Phase.CRACKED


func _has_player_contact() -> bool:
	if not is_instance_valid(_player) or _player.health <= 0 or GameManager.is_changing():
		return false
	if not is_visible_in_tree():
		return false
	var feet := to_local(_player.global_position)
	var half_size := _step_shape.size * 0.5
	if absf(feet.x) > half_size.x or absf(feet.z) > half_size.z:
		return false
	if _player.is_on_floor():
		return absf(feet.y) <= 0.3
	# A normal hit briefly hops in place. This must not reset the damage clock.
	return _standing and absf(feet.y) <= 0.6 and _player.fsm.current_state == _player.fsm.states.hurt


func _expose() -> void:
	_phase = Phase.EXPOSED
	_phase_left = exposed_seconds
	_spikes.show()
	_move_parts(OPEN_HEIGHT, -0.04, RISE_SECONDS)


func _retract() -> void:
	_phase = Phase.RETRACTING
	_phase_left = RETRACT_SECONDS
	_move_parts(CLOSED_HEIGHT, 0.0, RETRACT_SECONDS)


func _move_parts(spikes_height: float, cover_height: float, seconds: float) -> void:
	var motion := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	motion.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(_spikes, "position:y", spikes_height, seconds)
	motion.tween_property(_cover, "position:y", cover_height, seconds)
