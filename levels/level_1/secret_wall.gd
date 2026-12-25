extends Node3D
## The authored GridMap remains the solid wall until repeated player hits break it.
signal wall_broken
const OPEN_FLAG := "b1_secret_wall_broken"
const SECRET_CUE := preload("res://levels/objects/secret_room_cue.gd")
@export var hits_required := 5
var hits := 0
var _cooldown := 0.0
var _broken := false
@onready var _hurt: HurtArea3D = $HurtArea3D
var _leak_light: OmniLight3D
var _fissures: Node3D
var _first_hit: MeshInstance3D
var _second_hit: MeshInstance3D
var _secret_cue: SECRET_CUE

const SEAM := [
	Vector2(-0.7, 3.15), Vector2(-0.22, 3.44), Vector2(0.05, 3.92),
	Vector2(0.48, 4.22), Vector2(0.63, 4.91),
]
const FIRST_BRANCHES := [
	[Vector2(0.05, 3.92), Vector2(-0.47, 4.07), Vector2(-0.96, 4.55), Vector2(-1.32, 4.70)],
	[Vector2(-0.22, 3.44), Vector2(0.17, 3.03), Vector2(0.04, 2.63), Vector2(0.4, 2.13)],
]
const SECOND_BRANCHES := [
	[Vector2(0.48, 4.22), Vector2(1.18, 4.03), Vector2(1.61, 4.48), Vector2(2.18, 4.72)],
	[Vector2(-0.47, 4.07), Vector2(-1.31, 3.83), Vector2(-1.92, 4.12), Vector2(-2.45, 3.85)],
	[Vector2(0.17, 3.03), Vector2(0.86, 2.86), Vector2(1.26, 3.17), Vector2(1.83, 3.11)],
	[Vector2(-0.70, 3.15), Vector2(-1.18, 2.96), Vector2(-1.37, 2.49), Vector2(-2.13, 2.21)],
]
const CAP_SEAM := [
	[Vector2(0.63, -0.50), Vector2(0.44, -0.24), Vector2(0.7, 0.02),
		Vector2(0.55, 0.27), Vector2(0.78, 0.45)],
]
const CAP_FIRST_BRANCHES := [
	[Vector2(0.44, -0.24), Vector2(-0.02, -0.12), Vector2(-0.40, -0.36),
		Vector2(-0.94, -0.12), Vector2(-1.53, -0.41)],
]
const CAP_SECOND_BRANCHES := [
	[Vector2(0.7, 0.02), Vector2(1.10, 0.24), Vector2(1.54, 0.12),
		Vector2(2.02, 0.40), Vector2(2.37, 0.15)],
	[Vector2(-0.40, -0.36), Vector2(-1.12, -0.47), Vector2(-1.82, -0.24),
		Vector2(-2.28, -0.42)],
]

func _ready() -> void:
	_hurt.hurt.connect(_on_hurt)
	_build_fissures()
	_leak_light = OmniLight3D.new()
	_leak_light.name = "SecretLightLeak"
	_leak_light.light_color = Color(1.0, 0.62, 0.28)
	_leak_light.light_energy = 0.75
	_leak_light.omni_range = 3.8
	_leak_light.position = _hurt.position + Vector3(-0.8, 1.15, 0)
	add_child(_leak_light)
	_secret_cue = SECRET_CUE.attach(self, Vector3(_hurt.position.x - 1.25, 1.06, _hurt.position.z), 3.8, 2.5, PI * 0.5, Color(1.0, 0.90, 0.62), Color(0.72, 0.96, 1.0))
	if GameManager.flags.get(OPEN_FLAG, false):
		_break_wall(false)

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)

func _on_hurt(_direction: Vector3, damage: float) -> void:
	if _broken or _cooldown > 0.0 or damage <= 0 or not _hurt.attacker is Player:
		return
	_cooldown = 0.18
	hits += 1
	if hits >= hits_required:
		GameManager.flags[OPEN_FLAG] = true
		GameManager.save_game()
		_break_wall.call_deferred()
	else:
		_first_hit.show()
		_second_hit.visible = hits >= hits_required - 1
		_leak_light.light_energy = 0.75 + hits * 0.55
		var wall := get_node_or_null("B1_5Side") as Node3D
		if wall != null:
			var tween := create_tween()
			tween.tween_property(wall, "position:x", 0.06, 0.05)
			tween.tween_property(wall, "position:x", 0.0, 0.08)

func _break_wall(animated := true) -> void:
	if _broken:
		return
	_broken = true
	_fissures.hide()
	var wall := get_node_or_null("B1_5Side") as GridMap
	if wall != null:
		# Clear actual cells, keeping the referenced GridMap valid for existing pathfinders.
		wall.clear()
	_hurt.set_deferred("collision_layer", 0)
	if is_instance_valid(_leak_light):
		_leak_light.queue_free()
	if is_instance_valid(_secret_cue):
		_secret_cue.play_discovered_and_hide(animated)
	wall_broken.emit()
	for finder: Node in get_tree().get_nodes_in_group("pathfinder"):
		if get_parent().get_parent().is_ancestor_of(finder):
			finder._astar.clear()
			finder._ids.clear()
			finder._built = false


func _build_fissures() -> void:
	_fissures = Node3D.new()
	_fissures.name = "Fissures"
	add_child(_fissures)
	_make_fissure([SEAM], CAP_SEAM, 0.13)
	_first_hit = _make_fissure(FIRST_BRANCHES, CAP_FIRST_BRANCHES, 0.18)
	_second_hit = _make_fissure(SECOND_BRANCHES, CAP_SECOND_BRANCHES, 0.22)
	_first_hit.hide()
	_second_hit.hide()


func _make_fissure(paths: Array, cap_paths: Array, width: float) -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	var shadow := StandardMaterial3D.new()
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.cull_mode = BaseMaterial3D.CULL_DISABLED
	shadow.albedo_color = Color("#322016")
	var light := shadow.duplicate() as StandardMaterial3D
	light.albedo_color = Color("#e8a456")
	# Lay the same branching cracks across the gap at the player's feet.
	var cap := Vector3(_hurt.position.x, 1.095, _hurt.position.z)
	var face := cap - Vector3.RIGHT * 2.8
	_draw_fissures(mesh, paths, shadow, face, Vector3.RIGHT * 0.56, width)
	_draw_fissures(mesh, paths, light, face + Vector3.UP * 0.008, Vector3.RIGHT * 0.56, width * 0.45)
	_draw_fissures(mesh, cap_paths, shadow, cap, Vector3.RIGHT, width)
	_draw_fissures(mesh, cap_paths, light, cap + Vector3.UP * 0.008, Vector3.RIGHT, width * 0.31)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fissures.add_child(visual)
	return visual


func _draw_fissures(mesh: ImmediateMesh, paths: Array, material: Material, origin: Vector3, axis: Vector3, width: float) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for path: Array in paths:
		for i in path.size() - 1:
			var start: Vector2 = path[i]
			var end: Vector2 = path[i + 1]
			var edge := (end - start).normalized().orthogonal() * width * 0.5
			for vertex: Vector2 in [start - edge, end - edge, end + edge, start - edge, end + edge, start + edge]:
				mesh.surface_add_vertex(origin + Vector3.BACK * vertex.x + axis * vertex.y)
	mesh.surface_end()
