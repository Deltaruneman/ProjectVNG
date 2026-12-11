extends "res://levels/objects/tile_art/floor_hazard.gd"

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const SPARK_REACH := Vector3(0.27, 0.85, 0.27)
const HOT_EDGE := Vector3(0.14, 0, 0.14)

@export_range(3.0, 5.0, 0.25) var cooldown_seconds := 4.0
@export_range(0.1, 5.0, 0.1) var first_damage_seconds := 1.0
@export_range(0.1, 10.0, 0.1) var damage_interval := 2.0

@onready var _molten_material: StandardMaterial3D = $DangerFootprint.material_override
@onready var _crust: Node3D = $Crust
@onready var _sparks: CPUParticles3D = $Sparks

var _burn_anchor: Node3D
var _rim: MeshInstance3D
var _active := false
var _cooldown_left := 0.0
var _damage_left := 0.0


func _ready() -> void:
	super._ready()
	var outer := _damage_half()
	var inner := outer - Vector3(0.055, 0, 0.055)
	var rim_mesh := ImmediateMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.albedo_color = Color("ff8239")
	rim_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, glow)
	var corners := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	for index in corners.size():
		var a: Vector3 = corners[index]
		var b: Vector3 = corners[(index + 1) % corners.size()]
		for point in [a * outer, b * outer, b * inner, a * outer, b * inner, a * inner]:
			rim_mesh.surface_add_vertex(point)
	rim_mesh.surface_end()
	_rim = MeshInstance3D.new()
	_rim.name = "HotDamageRim"
	_rim.position.y = 0.054
	_rim.mesh = rim_mesh
	_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rim.hide()
	add_child(_rim)


func _damage_half() -> Vector3:
	return _half + HOT_EDGE


func _exit_tree() -> void:
	_stop_burning()


func _physics_process(delta: float) -> void:
	if _player_near_tile():
		_cooldown_left = cooldown_seconds
		if not _active:
			_set_molten_visual(true)
	elif _active:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)
		if _cooldown_left <= 0.0:
			_set_molten_visual(false)

	if _active and _can_sense_player():
		var feet := to_local(_player.global_position)
		if absf(feet.y) <= SPARK_REACH.y and _within(feet, _half + SPARK_REACH):
			_player.show_lava_sparks()

	if _active and _surface_contact(is_instance_valid(_burn_anchor)):
		_update_burning(delta)
	else:
		_stop_burning()
		if not _active and not is_instance_valid(_player):
			set_physics_process(false)


func _start_burning() -> void:
	_damage_left = first_damage_seconds
	# These flames are visual. Only contact with the hot footprint advances its damage clock.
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
	_damage_player()


func _set_molten_visual(hot: bool) -> void:
	_active = hot
	_crust.visible = not hot
	_rim.visible = hot
	_sparks.emitting = hot
	_molten_material.albedo_color = Color(0.92, 0.30, 0.05) if hot else Color(0.39, 0.15, 0.07)
	_molten_material.emission_energy_multiplier = 1.1 if hot else 0.12
