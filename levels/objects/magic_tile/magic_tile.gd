class_name MagicTile
extends Area3D

const STEP_RADIUS := 0.72
const EXIT_RADIUS := 1.0
const STEP_HEIGHT := 0.36
const WORLD_LAYER := 1

## Set the other MagicTile on both instances. Keep them under the same room node.
@export var paired_tile: MagicTile
@export_range(0.1, 3.0, 0.05) var charge_seconds := 0.7
@export_range(0.05, 2.0, 0.05) var arrival_glow_seconds := 0.4

@onready var _rune: ShaderMaterial = $Flagstone.material_override
@onready var _charge_layer: CanvasLayer = $ChargeLayer
@onready var _progress: ProgressBar = $ChargeLayer/Progress

var _player: Player
var _charge_elapsed := 0.0
var _arrival_glow := 0.0
var _requires_exit := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _on_body_entered(body: Node3D) -> void:
	if body is Player and not is_instance_valid(_player):
		_player = body
		set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_release_player()


func _physics_process(delta: float) -> void:
	if _arrival_glow > 0.0:
		_arrival_glow = maxf(0.0, _arrival_glow - delta)
		if _arrival_glow == 0.0:
			_rune.set_shader_parameter("rune_glow", 0.0)
	if not is_instance_valid(_player):
		_release_player()
		return
	if _requires_exit:
		var feet := _player.global_position - global_position
		if Vector2(feet.x, feet.z).length_squared() > EXIT_RADIUS * EXIT_RADIUS:
			_requires_exit = false
		return
	if _arrival_glow > 0.0:
		return
	if not _can_charge():
		if _charge_elapsed > 0.0:
			_reset_charge()
		return
	if _charge_elapsed == 0.0:
		_rune.set_shader_parameter("rune_glow", 1.4)
		_charge_layer.show()
	_charge_elapsed += delta
	_progress.value = minf(1.0, _charge_elapsed / charge_seconds)
	if _charge_elapsed >= charge_seconds:
		_finish_charge()


func _can_charge() -> bool:
	if GameManager.is_changing() or not _player.can_interact() or not _player.is_on_floor():
		return false
	if not is_instance_valid(paired_tile) or paired_tile == self or paired_tile.paired_tile != self:
		return false
	if paired_tile.get_parent() != get_parent() or not is_visible_in_tree() or not paired_tile.is_visible_in_tree():
		return false
	var separation := paired_tile.global_position - global_position
	if Vector2(separation.x, separation.z).length_squared() < 4.0 or absf(separation.y) > STEP_HEIGHT:
		return false
	var feet := _player.global_position - global_position
	return absf(feet.y) <= STEP_HEIGHT and Vector2(feet.x, feet.z).length_squared() <= STEP_RADIUS * STEP_RADIUS


func _finish_charge() -> void:
	var actor := _player
	var destination := paired_tile
	var landing: Variant = destination._find_safe_landing(actor)
	if landing == null:
		_requires_exit = true
		_reset_charge()
		return
	# Suppress the receiving tile before moving: its overlap fires on the next physics step.
	destination._receive_player(actor)
	_release_player()
	actor.global_position = landing
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	var stage := actor.get_parent() as Stage
	if stage != null and stage.camera_rig != null:
		stage.camera_rig.snap_to_target()


func _find_safe_landing(actor: Player) -> Variant:
	var body_shape := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if body_shape == null or body_shape.shape == null:
		return null
	var space := get_world_3d().direct_space_state
	var ground_ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * STEP_HEIGHT, global_position - Vector3.UP * STEP_HEIGHT, WORLD_LAYER)
	var ground := space.intersect_ray(ground_ray)
	if ground.is_empty() or ground.normal.y < 0.7:
		return null
	var landing: Vector3 = ground.position + Vector3.UP * 0.04
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_shape.shape
	query.transform = Transform3D(actor.global_basis, landing) * body_shape.transform
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	query.margin = 0.015
	return landing if space.intersect_shape(query, 1).is_empty() else null


func _receive_player(actor: Player) -> void:
	_player = actor
	_requires_exit = true
	_arrival_glow = arrival_glow_seconds
	_reset_charge()
	set_physics_process(true)


func _release_player() -> void:
	_player = null
	_requires_exit = false
	_reset_charge()
	set_physics_process(_arrival_glow > 0.0)


func _reset_charge() -> void:
	_charge_elapsed = 0.0
	_progress.value = 0.0
	_charge_layer.hide()
	_rune.set_shader_parameter("rune_glow", 1.4 if _arrival_glow > 0.0 else 0.0)
