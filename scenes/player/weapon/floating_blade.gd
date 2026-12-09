extends Node3D
## Held equipment. The historical filename is retained to preserve resource UIDs.
## Combat owns attack trajectories; idle/run keep the grip at the visible hand.
var _rest_position := Vector3.ZERO
var _rest_rotation := Vector3.ZERO
var _temporary_position := Vector3.ZERO
var _has_temporary_position := false
var _attack_position := Vector3.ZERO
var _attack_rotation := Vector3.ZERO
var _has_attack_pose := false
var _guarding := false
var _guard_amount := 0.0
var _guard_deflection := 0.0

func set_guarding(value: bool) -> void:
	_guarding = value
	if not value:
		_guard_amount = 0.0
		_guard_deflection = 0.0
	update_held_pose()

func set_guard_pose(amount: float, deflection: float) -> void:
	_guard_amount = clampf(amount, 0.0, 1.0)
	_guard_deflection = clampf(deflection, 0.0, 1.0)
	update_held_pose()

func set_temporary_position(local_position: Vector3) -> void:
	_temporary_position = local_position
	_has_temporary_position = true
	position = local_position

func clear_temporary_position() -> void:
	_has_temporary_position = false
	update_held_pose()

func set_attack_pose(local_position: Vector3, local_rotation: Vector3) -> void:
	_attack_position = local_position
	_attack_rotation = local_rotation
	_has_attack_pose = true

func clear_attack_pose() -> void:
	_has_attack_pose = false

func get_attack_rest_rotation() -> Vector3:
	return _rest_rotation

func _ready() -> void:
	_rest_position = position
	_rest_rotation = rotation
	process_priority = 90
	$Sprite3D.flip_h = true
	update_held_pose()

func _process(_delta: float) -> void:
	$Sprite3D.position = Vector3.ZERO
	if _has_attack_pose:
		position = _attack_position
		rotation = _attack_rotation
	elif _has_temporary_position:
		position = _temporary_position
	else:
		update_held_pose()

func update_held_pose() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	var camera := get_viewport().get_camera_3d()
	var player := get_parent().get_parent()
	if camera == null or not player.has_method("_view_direction"):
		position = _rest_position
		return
	var facing: String = player._view_direction()
	var sprite := $Sprite3D as Sprite3D
	sprite.flip_h = facing in ["down", "right"]
	var body := player.get_node("Sprite3D") as Sprite3D
	# Hand pixels in the existing 64px Foxy frames (right/left hand by facing).
	# Use the billboard plane so the grip remains attached at the elevated angle.
	var hand_x := 7.0 if facing in ["down", "right"] else -7.0
	var hand_y := body.texture.get_height() / float(body.vframes) * 0.5 + body.offset.y - 48.0
	if _guarding:
		hand_x = lerpf(hand_x, signf(hand_x) * (3.0 + 5.0 * _guard_deflection), _guard_amount)
		hand_y += (5.0 + 2.0 * _guard_deflection) * _guard_amount
	global_position = body.global_position + (camera.global_basis.x * hand_x + camera.global_basis.y * hand_y) * body.pixel_size
	var tip_angle := deg_to_rad(-signf(hand_x) * 30.0)
	if facing == "right":
		# Keep side-facing orientation stable while moving the grip, then rotate it clockwise.
		tip_angle = deg_to_rad(300.0)
	elif facing == "left":
		# Camera-plane -90° projects as a clockwise quarter-turn on screen.
		tip_angle = deg_to_rad(30.0)
	if _guarding:
		# Raise across the chest, then sweep outward on a confirmed deflection.
		var side := 1.0 if facing in ["left", "up"] else -1.0
		tip_angle = lerp_angle(tip_angle, -side * 0.7 + side * 0.9 * _guard_deflection, _guard_amount)
	var tip := Vector2.DOWN.rotated(tip_angle)
	if sprite.texture != null:
		var size := sprite.texture.get_size()
		var definition: Dictionary = GameManager.inventory.definition_for_slot("main")
		var legacy: bool = definition.get("legacy", false)
		sprite.scale = Vector3.ONE * (0.82 if legacy else 1.0)
		var source_tip := PI / 2.0 if legacy else 3.0 * PI / 4.0
		if sprite.flip_h:
			source_tip = PI - source_tip
		global_basis = camera.global_basis * Basis(Vector3.BACK, tip.angle() - source_tip)
		sprite.offset = Vector2(0.0, size.y * 0.3) if legacy else Vector2(-size.x * 0.25, size.y * 0.25)
		if sprite.flip_h:
			sprite.offset.x = -sprite.offset.x
	player.place_weapon_below_body(sprite)
