extends Node3D
## Held or floating arcane implement. Retained filename preserves existing scene UIDs.
## Staves/wands align diagonally from the caster's hand; floating implements (lantern, grimoire,
## astrolabe orb, harp) levitate upright beside the caster with a gentle bob.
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
var _bob_time := 0.0
var _floating := false
var _recoil := 0.0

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

func _process(delta: float) -> void:
	_bob_time += delta
	$Sprite3D.position = Vector3.ZERO
	if _has_attack_pose:
		position = _attack_position
		rotation = _attack_rotation
	elif _has_temporary_position:
		position = _temporary_position
	else:
		update_held_pose()


func set_cast_recoil(amount: float) -> void:
	_recoil = amount


func cast_point() -> Vector3:
	# Refresh after a turn in this physics tick, before the next rendered pose.
	if not _has_attack_pose and not _has_temporary_position:
		update_held_pose()
	var sprite := $Sprite3D as Sprite3D
	if sprite.texture == null or _floating:
		return sprite.global_position
	# Wand art runs from bottom right to top left. The crystal sits a quarter
	# of the texture from its corner. Sprite3D.offset is already mirrored.
	var crystal := sprite.texture.get_size() * Vector2(0.24 if sprite.flip_h else -0.24, 0.24)
	var tip := (sprite.offset + crystal) * sprite.pixel_size
	return sprite.to_global(Vector3(tip.x, tip.y, 0.0))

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
	sprite.position = Vector3.ZERO
	var body := player.get_node("Sprite3D") as Sprite3D
	var definition: Dictionary = GameManager.inventory.definition_for_slot("main")
	_floating = bool(definition.get("floating_implement", false))

	var hand_x := 8.5 if facing in ["down", "right"] else -8.5
	var hand_y := body.texture.get_height() / float(body.vframes) * 0.5 + body.offset.y - 46.0
	# Rows 4/31/32 are the high half of the idle loop, 5/33/34 the low half.
	var idle: bool = player.anim_player != null and player.anim_player.current_animation.begins_with("idle_")
	if idle and body.frame_coords.y in [5, 33, 34]:
		hand_y -= 1.0
	if _floating:
		hand_x *= 1.45
		hand_y += 6.0 + (0.0 if idle else sin(_bob_time * 4.2) * 2.4)
	hand_x -= signf(hand_x) * _recoil
	hand_y += _recoil * 0.45
	if _guarding:
		hand_x = lerpf(hand_x, signf(hand_x) * (3.0 + 5.0 * _guard_deflection), _guard_amount)
		hand_y += (5.0 + 2.0 * _guard_deflection) * _guard_amount
	global_position = body.global_position + (camera.global_basis.x * hand_x + camera.global_basis.y * hand_y) * body.pixel_size

	if _floating:
		sprite.flip_h = false
		sprite.scale = Vector3.ONE * 0.92
		sprite.offset = Vector2.ZERO
		global_basis = camera.global_basis * Basis(Vector3.BACK, sin(_bob_time * 2.6) * 0.06)
	else:
		sprite.flip_h = facing in ["down", "right"]
		var tip_angle := deg_to_rad(-signf(hand_x) * 28.0)
		if facing == "right":
			tip_angle = deg_to_rad(305.0)
		elif facing == "left":
			tip_angle = deg_to_rad(25.0)
		if _guarding:
			var side := 1.0 if facing in ["left", "up"] else -1.0
			tip_angle = lerp_angle(tip_angle, -side * 0.7 + side * 0.9 * _guard_deflection, _guard_amount)
		var tip := Vector2.DOWN.rotated(tip_angle)
		if sprite.texture != null:
			var size := sprite.texture.get_size()
			sprite.scale = Vector3.ONE
			var source_tip := 3.0 * PI / 4.0
			if sprite.flip_h:
				source_tip = PI - source_tip
			global_basis = camera.global_basis * Basis(Vector3.BACK, tip.angle() - source_tip)
			sprite.offset = Vector2(-size.x * 0.22, size.y * 0.22)
			if sprite.flip_h:
				sprite.offset.x = -sprite.offset.x
	player.place_weapon_below_body(sprite)
