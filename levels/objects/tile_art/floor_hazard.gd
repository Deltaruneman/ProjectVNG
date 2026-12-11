extends Area3D
## Shared geometry and damage delivery for the spike and molten floor tiles.

signal damage_landed(player: Player)

const DAMAGE := 0.5 # CombatStats displays each internal HP as 10 HUD HP.
const HIT_FRAME := &"floor_hazard_hit_frame"
const HAZARDS := &"floor_hazards"

@onready var _half: Vector3 = ($DangerFootprint.mesh as BoxMesh).size * 0.5
@onready var _near_half: Vector3 = ($StepArea.shape as BoxShape3D).size * 0.5
var _player: Player


func _ready() -> void:
	add_to_group(HAZARDS)
	body_entered.connect(_on_player_near)
	body_exited.connect(_on_player_left)
	set_physics_process(false)


func _on_player_near(body: Node3D) -> void:
	if body is Player:
		_player = body
		set_physics_process(true)


func _on_player_left(body: Node3D) -> void:
	if body == _player:
		_player = null


func _can_sense_player() -> bool:
	return is_instance_valid(_player) and _player.health > 0 and is_visible_in_tree() and not GameManager.is_changing()


func _player_near_tile() -> bool:
	if not _can_sense_player():
		return false
	var feet := to_local(_player.global_position)
	return absf(feet.y) <= 0.65 and _within(feet, _near_half)


func _within(point: Vector3, half_size: Vector3) -> bool:
	return absf(point.x) <= half_size.x and absf(point.z) <= half_size.z


func is_player_in_danger(player: Player) -> bool:
	var feet := to_local(player.global_position)
	return absf(feet.y) <= 0.6 and _within(feet, _damage_half())


func _damage_half() -> Vector3:
	return _half


func _surface_contact(allow_hurt_hop: bool) -> bool:
	if not _can_sense_player():
		return false
	var feet := to_local(_player.global_position)
	if not _within(feet, _damage_half()):
		return false
	if _player.is_on_floor():
		return absf(feet.y) <= 0.3
	return allow_hurt_hop and absf(feet.y) <= 0.6 and _player.fsm.current_state == _player.fsm.states.hurt


func _damage_player(allow_dash_hit: bool = false) -> bool:
	var player := _player
	var frame := Engine.get_physics_frames()
	if player.get_meta(HIT_FRAME, -1) == frame or player.is_invulnerable:
		return false
	var hurt_area := player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt_area == null:
		return false
	var was_dashing: bool = allow_dash_hit and player.fsm.current_state == player.fsm.states.dash and player.invincible
	if player.invincible and not was_dashing:
		return false
	if was_dashing:
		player.invincible = false
	player.set_meta(HIT_FRAME, frame)
	var before := player.health
	hurt_area.take_damage(Vector3.ZERO, DAMAGE)
	# A successful hit leaves Dash through its ordinary exit. A shielded hit can stay in Dash.
	if was_dashing and player.fsm.current_state == player.fsm.states.dash:
		player.invincible = true
	if player.health < before:
		damage_landed.emit(player)
	return true
