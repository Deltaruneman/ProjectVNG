@tool
extends Node3D
## Visual prototype only. The caller owns encounter, unlock and save state.

signal state_changed(value: String)
signal opened
signal closed

const KAYKIT: MeshLibrary = preload("res://assets/meshes/KKD_library.tres")
const FRAME_ITEM := 198 # wall_doorway_sides, used by Castle/Basement GridMaps
const OPEN_ANGLE := 98.0
const SWING_TIME := 0.78
const CLEAR_ANGLE := 70.0

@export var start_open := false
@export var swing_sign := 1.0 ## Set -1 if the passage needs the leaves on the other side.

var state := "closed"
var _left: Node3D
var _right: Node3D
var _left_body: StaticBody3D
var _right_body: StaticBody3D
var _passage_block: StaticBody3D
var _sweep: Area3D
var _motion: Tween
var _pending_close := false


func _ready() -> void:
	_build()
	set_open_immediate(start_open)


func _physics_process(_delta: float) -> void:
	if state not in ["opening", "closing"]:
		return
	if state == "closing" and _occupied():
		_pending_close = true
		_command(true)
		return
	_set_passage_block(absf(_left.rotation_degrees.y) < CLEAR_ANGLE)


func open() -> void:
	_pending_close = false
	_command(true)


func close() -> void:
	_pending_close = true
	if _occupied():
		return
	_command(false)


func set_open_immediate(value: bool) -> void:
	if is_instance_valid(_motion):
		_motion.kill()
	_pending_close = false
	var angle := deg_to_rad(OPEN_ANGLE) * swing_sign if value else 0.0
	_left.rotation.y = angle
	_right.rotation.y = -angle
	_set_leaf_collision(not value)
	_set_passage_block(not value)
	state = "open" if value else "closed"
	state_changed.emit(state)


func _command(value: bool) -> void:
	if value and (state == "open" or state == "opening"):
		return
	if not value and (state == "closed" or state == "closing"):
		return
	if is_instance_valid(_motion):
		_motion.kill()
	_set_leaf_collision(false) # Never push a body with animated StaticBody3D leaves.
	state = "opening" if value else "closing"
	state_changed.emit(state)
	var target := deg_to_rad(OPEN_ANGLE) * swing_sign if value else 0.0
	var duration := maxf(0.10, SWING_TIME * absf(target - _left.rotation.y) / deg_to_rad(OPEN_ANGLE))
	_motion = create_tween().set_parallel(true)
	_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(_left, "rotation:y", target, duration)
	_motion.tween_property(_right, "rotation:y", -target, duration)
	_motion.chain().tween_callback(_finish.bind(value))


func _finish(value: bool) -> void:
	if not value and _occupied():
		_command(true)
		return
	state = "open" if value else "closed"
	_set_leaf_collision(not value)
	_set_passage_block(not value)
	state_changed.emit(state)
	if value:
		opened.emit()
	else:
		_pending_close = false
		closed.emit()


func _on_sweep_entered(body: Node3D) -> void:
	if body is CharacterBody3D and state == "closing":
		_pending_close = true
		_command(true)


func _on_sweep_exited(body: Node3D) -> void:
	if body is CharacterBody3D and _pending_close and not _occupied():
		_command(false)


func _occupied() -> bool:
	if not is_instance_valid(_sweep) or not _sweep.is_inside_tree():
		return false
	for body in _sweep.get_overlapping_bodies():
		if body is CharacterBody3D:
			return true
	return false


func _set_leaf_collision(enabled: bool) -> void:
	for body in [_left_body, _right_body]:
		body.collision_layer = 1 if enabled else 0
		body.collision_mask = 1 if enabled else 0


func _set_passage_block(enabled: bool) -> void:
	_passage_block.collision_layer = 1 if enabled else 0
	_passage_block.collision_mask = 1 if enabled else 0


func _build() -> void:
	var built := get_node_or_null("PrototypeGeometry")
	if built != null:
		built.free()
	built = Node3D.new()
	built.name = "PrototypeGeometry"
	add_child(built)
	var frame := MeshInstance3D.new()
	frame.name = "KayKitStoneFrame"
	frame.mesh = KAYKIT.get_item_mesh(FRAME_ITEM)
	built.add_child(frame)
	# Fixed frame collision follows the two posts and lintel, leaving the opening clear.
	for side in [-1, 1]:
		_fixed_stone(built, "StonePostCollision", Vector3(2.06 * side, 1.92, 0), Vector3(0.88, 3.84, 3.82))
	_fixed_stone(built, "StoneLintelCollision", Vector3(0, 3.72, 0), Vector3(4.95, 0.56, 3.82))
	var wood := _material(Color("68442e"), 0.94, 0.0)
	var wood_alt := _material(Color("775038"), 0.95, 0.0)
	var iron := _material(Color("303b43"), 0.78, 0.38)
	var stone := _material(Color("777f89"), 0.98, 0.0)
	# A shallow segmented crown reads as an arch while the KayKit stone frame stays fixed.
	for index in 9:
		var theta := PI * float(index + 1) / 10.0
		var block := _box(built, "ArchStone%02d" % index, Vector3(1.67 * cos(theta), 3.05 + 0.90 * sin(theta), 0.0), Vector3(0.65, 0.42, 0.62), stone)
		block.rotation.z = theta - PI / 2.0
	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.name = "LeftHinge" if side < 0 else "RightHinge"
		hinge.position = Vector3(1.56 * side, 0, 0.12)
		built.add_child(hinge)
		var panel := Node3D.new()
		panel.name = "Leaf"
		hinge.add_child(panel)
		var center_x: float = -0.78 * float(side)
		_box(panel, "WoodLeaf", Vector3(center_x, 1.48, 0), Vector3(1.56, 2.96, 0.20), wood)
		for plank in 4:
			_box(panel, "Plank%02d" % plank, Vector3(center_x + (float(plank) - 1.5) * 0.36, 1.48, 0.115), Vector3(0.33, 2.77, 0.035), wood_alt)
		for height in [0.72, 2.26]:
			_box(panel, "IronBand", Vector3(center_x, height, 0.15), Vector3(1.50, 0.15, 0.065), iron)
		_box(panel, "Handle", Vector3(-0.18 * side, 1.56, 0.225), Vector3(0.12, 0.20, 0.10), iron)
		var body := StaticBody3D.new()
		body.name = "LeafCollision"
		panel.add_child(body)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.56, 2.96, 0.20)
		shape.position = Vector3(center_x, 1.48, 0)
		body.add_child(shape)
		if side < 0:
			_left = hinge
			_left_body = body
		else:
			_right = hinge
			_right_body = body
	_sweep = Area3D.new()
	_sweep.name = "SafeClosingArea"
	_sweep.collision_layer = 0
	_sweep.collision_mask = 2 # Player CharacterBody3D is on layer 2 in player.tscn.
	built.add_child(_sweep)
	var sweep_shape := CollisionShape3D.new()
	sweep_shape.shape = BoxShape3D.new()
	sweep_shape.shape.size = Vector3(3.35, 3.0, 2.0)
	sweep_shape.position.y = 1.5
	_sweep.add_child(sweep_shape)
	_sweep.body_entered.connect(_on_sweep_entered)
	_sweep.body_exited.connect(_on_sweep_exited)
	_passage_block = StaticBody3D.new()
	_passage_block.name = "StationaryPassageBlock"
	built.add_child(_passage_block)
	var block_shape := CollisionShape3D.new()
	block_shape.shape = BoxShape3D.new()
	block_shape.shape.size = Vector3(3.12, 2.96, 0.16)
	block_shape.position = Vector3(0, 1.48, 0.12)
	_passage_block.add_child(block_shape)


func _box(parent: Node3D, label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _fixed_stone(parent: Node3D, label: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = label
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = pos
	body.add_child(shape)
