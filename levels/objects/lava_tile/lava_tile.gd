extends Area3D

const BattleFX := preload("res://scenes/player/battle_vfx.gd")

@export_range(0.3, 0.5, 0.05) var activation_seconds := 0.4
@export_range(3.0, 5.0, 0.25) var cooldown_seconds := 4.0
@export_range(0.1, 5.0, 0.1) var first_damage_seconds := 1.0
@export_range(0.1, 10.0, 0.1) var damage_interval := 2.0
@export_range(0.5, 10.0, 0.5) var damage_per_tick := 1.0

@onready var _molten_material: StandardMaterial3D = $Pool.material_override
@onready var _crust: Node3D = $Crust
@onready var _step_shape: BoxShape3D = $StepArea.shape

var _player: Player
var _burn_anchor: Node3D
var _active := false
var _activation_elapsed := 0.0
var _cooldown_left := 0.0
var _damage_left := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_physics_process(false)


func _exit_tree() -> void:
	_stop_burning()


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player = body
		set_physics_process(true)


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_player = null
		_activation_elapsed = 0.0
		_stop_burning()


func _physics_process(delta: float) -> void:
	if not _has_player_contact():
		_activation_elapsed = 0.0
		_stop_burning()
		if _active:
			_cooldown_left -= delta
			if _cooldown_left <= 0.00001:
				_active = false
				_set_molten_visual(false)
		if not _active and not is_instance_valid(_player):
			set_physics_process(false)
		return

	if _active:
		_cooldown_left = cooldown_seconds
		_update_burning(delta)
		return

	_activation_elapsed += delta
	if _activation_elapsed >= activation_seconds - 0.00001:
		_active = true
		_cooldown_left = cooldown_seconds
		_set_molten_visual(true)
		_start_burning()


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
	# The normal Hurt state hops in place. Keep the current burn clock through that hop.
	return is_instance_valid(_burn_anchor) and absf(feet.y) <= 0.6 and _player.fsm.current_state == _player.fsm.states.hurt


func _start_burning() -> void:
	_damage_left = first_damage_seconds
	# Own the attachment locally so leaving a tile only removes that tile's effect.
	_burn_anchor = Node3D.new()
	_burn_anchor.name = "LavaBurn"
	_player.add_child(_burn_anchor, true)
	BattleFX.enemy_status(_burn_anchor, "burning", first_damage_seconds + 0.25)


func _stop_burning() -> void:
	if is_instance_valid(_burn_anchor):
		_burn_anchor.hide()
		_burn_anchor.queue_free()
	_burn_anchor = null


func _update_burning(delta: float) -> void:
	if not is_instance_valid(_burn_anchor):
		_start_burning()
		return

	_damage_left -= delta
	if _damage_left > 0.00001:
		return
	_damage_left += damage_interval
	BattleFX.enemy_status(_burn_anchor, "burning", damage_interval + 0.25)
	var hurt_area := _player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt_area != null:
		hurt_area.take_damage(Vector3.ZERO, damage_per_tick)


func _set_molten_visual(hot: bool) -> void:
	_crust.visible = not hot
	_molten_material.albedo_color = Color(0.92, 0.30, 0.05) if hot else Color(0.39, 0.15, 0.07)
	_molten_material.emission_energy_multiplier = 1.1 if hot else 0.12
