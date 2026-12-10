extends Node
## Stock checkpoint-local readability. Never changes Player/wall depth or save state.
const FADED_ALPHA := 0.28
const FOOT_SIZE := Vector3(2.15, 1.2, 2.05)
const TRIGGER_SIZE := Vector3(3.2, 2.0, 3.2)
var _point: Node3D
var _stage: Stage
var _stone: MeshInstance3D
var _runes: ShaderMaterial
var _original: Material
var _faded: StandardMaterial3D
var _alpha := 1.0
var _labels: Dictionary = {}

func _ready() -> void:
	_point = get_parent() as Node3D
	_stone = _point.get_node("PillarVisual") as MeshInstance3D
	_runes = _point.get_node("PillarVisual/Runes").material_override as ShaderMaterial
	for child in _point.get_children():
		if child is Label3D: _labels[child] = child.position
	_original = _stone.material_override
	_faded = (_original as StandardMaterial3D).duplicate() as StandardMaterial3D
	_faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ancestor := _point.get_parent()
	while ancestor != null and not ancestor is Stage:
		ancestor = ancestor.get_parent()
	_stage = ancestor as Stage
	var body := _point.get_node("SolidBody") as StaticBody3D
	if not body.has_node("FootClearance"):
		var clearance := CollisionShape3D.new()
		clearance.name = "FootClearance"
		var box := BoxShape3D.new()
		box.size = FOOT_SIZE
		clearance.shape = box
		clearance.position.y = FOOT_SIZE.y * 0.5
		body.add_child(clearance)
	# Clone the trigger: all checkpoint instances keep independent resources.
	var trigger := _point.get_node("CollisionShape3D") as CollisionShape3D
	var area_shape := (trigger.shape as BoxShape3D).duplicate() as BoxShape3D
	area_shape.size = TRIGGER_SIZE
	trigger.set_deferred("shape", area_shape)

func _process(delta: float) -> void:
	var wanted := _occludes_player()
	_alpha = move_toward(_alpha, FADED_ALPHA if wanted else 1.0, delta * (5.0 if wanted else 3.0))
	_apply_alpha()

func _occludes_player() -> bool:
	if not is_instance_valid(_stage) or not is_instance_valid(_stage.player) or not _point.is_visible_in_tree() or not _stone.is_visible_in_tree():
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null or _stage.player.health <= 0.0 or (_stone.layers & camera.cull_mask) == 0:
		return false
	var rig := camera.get_parent() as CameraRig
	if rig != null and rig.target != _stage.player:
		return false
	var inverse := _stone.global_transform.affine_inverse()
	var origin := inverse * camera.global_position
	var bounds := _stone.mesh.get_aabb().grow(0.04)
	var actor := _stage.player.global_position
	var right := camera.global_basis.x * 0.25
	var anchors: Array[Vector3] = [actor + Vector3.UP * 0.35, actor + Vector3.UP * 1.1,
		actor + Vector3.UP * 1.8, actor + Vector3.UP * 1.1 + right, actor + Vector3.UP * 1.1 - right]
	for point in anchors:
		if bounds.intersects_segment(origin, inverse * point) != null:
			return true
	return false

func _apply_alpha() -> void:
	if not is_instance_valid(_stone): return
	if _alpha >= 1.0:
		_stone.material_override = _original
	else:
		var color := _faded.albedo_color
		color.a = _alpha
		_faded.albedo_color = color
		_stone.material_override = _faded
	_runes.set_shader_parameter("visibility_alpha", _alpha)
	for label: Label3D in _labels:
		if is_instance_valid(label):
			label.position = _labels[label] + Vector3.UP * (2.0 if _alpha < 1.0 else 0.0)

func _exit_tree() -> void:
	_alpha = 1.0
	_apply_alpha()
