extends "res://levels/objects/tile_art/floor_hazard.gd"

const RISE_SECONDS := 0.10
const RETRACT_SECONDS := 0.32
const CLOSED_HEIGHT := -0.49
const OPEN_HEIGHT := 0.035
const DAMAGE_INTERVAL := 1.0
const PUSH_CLEARANCE := 0.18

enum Phase { CRACKED, EXPOSED, RETRACTING }

@export_range(3.0, 4.0, 0.1) var exposed_seconds := 3.5

@onready var _spikes: MultiMeshInstance3D = $Spikes
@onready var _cover: MeshInstance3D = $CrackedCover

var _phase := Phase.CRACKED
var _phase_left := 0.0
var _damage_left := 0.0
var _standing := false
var _motion: Tween


func _ready() -> void:
	super._ready()
	var pointed_mesh := CylinderMesh.new()
	pointed_mesh.top_radius = 0.0
	pointed_mesh.bottom_radius = 0.115
	pointed_mesh.height = 0.46
	pointed_mesh.radial_segments = 5
	pointed_mesh.rings = 0
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("b2b7bd")
	metal.metallic = 0.3
	metal.roughness = 0.48
	pointed_mesh.material = metal
	var spike_array := MultiMesh.new()
	spike_array.transform_format = MultiMesh.TRANSFORM_3D
	spike_array.mesh = pointed_mesh
	spike_array.instance_count = 16
	for index in 16:
		var column := index % 4
		var row := floori(index / 4.0)
		var height := 0.84 if (column + row) % 2 == 0 else 1.0
		var position := Vector3((column - 1.5) * 0.43, 0.23 * height, (row - 1.5) * 0.42)
		var shape := Basis(Vector3.UP, (index % 3) * 0.5).scaled(Vector3(1.0, height, 1.0))
		spike_array.set_instance_transform(index, Transform3D(shape, position))
	_spikes.multimesh = spike_array


func _physics_process(delta: float) -> void:
	var near_tile := _player_near_tile()
	_phase_left = maxf(0.0, _phase_left - delta)
	_damage_left = maxf(0.0, _damage_left - delta)
	if near_tile and _phase != Phase.EXPOSED:
		_expose()
	elif _phase_left <= 0.0:
		if _phase == Phase.EXPOSED:
			_retract()
		elif _phase == Phase.RETRACTING:
			_spikes.hide()
			_phase = Phase.CRACKED
		elif not is_instance_valid(_player):
			set_physics_process(false)

	_standing = _surface_contact(_standing)
	if _phase != Phase.EXPOSED or _damage_left > 0.0 or not (_standing or _dash_crossed_surface()):
		return
	var before := _player.health
	if _damage_player(true):
		_damage_left = DAMAGE_INTERVAL
		if _player.health < before:
			_push_to_clearance()


func _dash_crossed_surface() -> bool:
	if not _can_sense_player() or _player.fsm.current_state != _player.fsm.states.dash:
		return false
	var feet := to_local(_player.global_position)
	var previous_feet := to_local(_player.global_position - _player.get_position_delta())
	var surface := AABB(Vector3(-_half.x, -0.30, -_half.z), Vector3(_half.x * 2, 0.60, _half.z * 2))
	return surface.intersects_segment(previous_feet, feet) != null


func _push_to_clearance() -> void:
	if _player.fsm._next_state != _player.fsm.states.hurt or not is_player_in_danger(_player):
		return
	var feet := to_local(_player.global_position)
	var exits := [
		Vector3(_half.x + PUSH_CLEARANCE - feet.x, 0, 0),
		Vector3(-_half.x - PUSH_CLEARANCE - feet.x, 0, 0),
		Vector3(0, 0, _half.z + PUSH_CLEARANCE - feet.z),
		Vector3(0, 0, -_half.z - PUSH_CLEARANCE - feet.z),
	]
	exits.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.length_squared() < b.length_squared())
	for offset: Vector3 in exits:
		if offset.length_squared() < 0.005 or offset.length_squared() > 1.21:
			continue
		var motion := global_basis * offset
		if _safe_push(motion):
			_player.fsm.states.hurt.queue_short_push(motion)
			return


func _safe_push(motion: Vector3) -> bool:
	if _player.test_move(_player.global_transform, motion):
		return false
	var start := _player.global_position
	var landing := start + motion
	var ray := PhysicsRayQueryParameters3D.create(landing + Vector3.UP * 0.3, landing - Vector3.UP * 0.35, _player.collision_mask, [_player.get_rid()])
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or (floor_hit.normal as Vector3).y < 0.65:
		return false
	for tile: Node3D in get_tree().get_nodes_in_group(HAZARDS):
		if tile == self or not tile.is_visible_in_tree() or tile.global_position.distance_squared_to(landing) > 12.0:
			continue
		var from_tile := tile.to_local(start)
		var to_tile := tile.to_local(landing)
		var pad := Vector3(0.16, 0.32, 0.16)
		var half: Vector3 = tile._damage_half() + pad
		if AABB(-half, half * 2.0).intersects_segment(from_tile, to_tile) != null:
			return false
	return true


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
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_spikes, "position:y", spikes_height, seconds)
	_motion.tween_property(_cover, "position:y", cover_height, seconds)
