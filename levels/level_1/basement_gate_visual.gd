@tool
extends Node3D
## Most passages have 8 m between wall centres, minus ~1.6 m per lip.
## The narrower archive passages use fewer courses with the same size piers.
const COURSE := 0.7
const POST := 1.4
const DROP := 4.55
const INK := Color("160f19")
const IRON := Color("50434a")
const BRONZE := Color("985023")
const GOLD := Color("ffb749")
const STONE := [Color("50404a"), Color("413440"), Color("59464a"), Color("473844")]

# One batch for masonry and one for the moving leaf. The side view needs
# a second facing for the seal so it reads even along the camera axis.
static var _frames := {}
static var _leaf_meshes := {}
var opening: float
var _bars: MeshInstance3D
var _travel: Tween
var _surface: SurfaceTool


func build(side_view: bool, courses: int) -> void:
	opening = courses * COURSE
	if not _frames.has(courses):
		_begin()
		_frame(courses)
		_frames[courses] = _finish()
	var key := Vector2i(courses, int(side_view))
	if not _leaf_meshes.has(key):
		_begin()
		_leaf(side_view)
		_leaf_meshes[key] = _finish()
	_instance("StonePiers", _frames[courses])
	_bars = _instance("IronBars", _leaf_meshes[key])


func _instance(label: String, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.set_meta("basement_threshold", true)
	add_child(part)
	return part


func set_barred(barred: bool, animated: bool) -> void:
	if _travel:
		_travel.kill()
	var target := 0.0 if barred else -DROP
	_bars.visible = true
	if not animated or is_equal_approx(_bars.position.y, target):
		_bars.position.y = target
		_bars.visible = barred
		return
	_travel = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_travel.tween_property(_bars, "position:y", target, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not barred:
		_travel.tween_callback(_bars.hide)


func _frame(courses: int) -> void:
	# Slim inset sill, flush with the floor. No collider across the open passage.
	_block(Vector3(0, 0.025, 0), Vector3(opening, 0.05, 0.58), INK)
	_block(Vector3(0, 0.052, 0), Vector3(opening, 0.02, 0.43), IRON)
	for i in courses:
		_block(Vector3((i + 0.5) * COURSE - opening / 2, 0.07, 0), Vector3(0.09, 0.035, 0.09), BRONZE)
	for sign_x in [-1.0, 1.0]:
		var x: float = sign_x * (opening + POST) / 2
		_course(x, 0.19, POST, 0.38, STONE[1])
		_course(x, 1.9, 1.08, 3.12, INK)
		for i in 7:
			var y := 0.82 + i * 0.33
			var split := 0.18 if i % 2 else -0.18
			for side in [-1, 1]:
				var width: float = 0.54 - side * split
				var center: float = x + split + side * (width + 0.02) / 2
				_block(Vector3(center, y, 0), Vector3(width, 0.302, 1.13), STONE[(i + side + 1) % 4])
			for side in [-1, 1]:
				_block(Vector3(x + side * 0.56, y, 0), Vector3(0.04, 0.302, 1.12), STONE[(i + 1) % 4])
		for y in [0.51, 3.14]:
			_course(x, y, 1.25, 0.36, INK)
			_course(x, y, 1.27, 0.255, BRONZE)
			for side in [-1, 1]:
				for dx in [-0.33, 0.33]:
					_stud(Vector3(x + dx, y, side * 0.65))
					_stud(Vector3(x + side * 0.65, y, dx))
		_course(x, 3.39, 1.24, 0.14, STONE[2])
		_course(x, 3.55, POST, 0.22, Color("865137"))
		# Split capstones with a dark mortar cross and worn honey-coloured tops.
		for i in 4:
			var offset := Vector3(0.34 if i % 2 else -0.34, 3.68, 0.34 if i < 2 else -0.34)
			_block(Vector3.RIGHT * x + offset, Vector3(0.65, 0.075, 0.65), Color("c18a52").darkened(0.045 * i))


func _course(x: float, y: float, width: float, height: float, color: Color) -> void:
	_block(Vector3(x, y, 0), Vector3(width, height, width), color)


func _leaf(side_view: bool) -> void:
	var count := 1 if opening < 3.5 else 2
	var spacing := (opening / 2 - 0.55) / count
	for i in range(-count, count + 1):
		var x := i * spacing
		var w := 0.32 if i == 0 else 0.19
		_block(Vector3(x, 1.62, 0), Vector3(w, 3.24, w), INK)
		_block(Vector3(x, 1.62, 0), Vector3(w * 0.65, 3.24, w + 0.015), BRONZE if i == 0 else IRON)
		_spike(x)
	for y in [0.29, 2.75]:
		_block(Vector3(0, y, 0), Vector3(opening + 0.32, 0.29, 0.38), INK)
		_block(Vector3(0, y, 0), Vector3(opening + 0.32, 0.17, 0.41), IRON)
		_block(Vector3(0, y, 0), Vector3(0.4, 0.4, 0.45), BRONZE)
		for i in range(-count, count + 1):
			for side in [-1, 1]:
				_stud(Vector3(i * spacing, y, side * 0.235))
	for side in [-1, 1]:
		for end in [-1, 1]:
			_chain(end, side)
	_seal(side_view)


func _spike(x: float) -> void:
	var base := Vector3(x, 3.12, 0)
	var tip := base + Vector3.UP * 0.47
	var colors := [Color("94745a"), Color("d7b585"), IRON, Color("796052")]
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 2) * 0.235
		var b := a.rotated(Vector3.UP, PI / 2)
		_face([base + a, base + b, tip], colors[i])


func _chain(end: int, side: int) -> void:
	var anchor := opening / 2 + 0.12
	var links := roundi((anchor - 0.35) / 0.2)
	_block(Vector3(end * anchor, 1.82, side * 0.6), Vector3(0.3, 0.33, 0.19), BRONZE)
	for i in links + 1:
		var t := float(i) / links
		var p := Vector3(end * lerpf(0.35, anchor, t), 1.82 - 1.46 * t * (1 - t), side * lerpf(0.32, 0.72, t))
		var angle := atan2(end * 1.46 * (2 * t - 1), anchor - 0.35)
		_block(p, Vector3(0.28, 0.13 if i % 2 else 0.09, 0.105), Color("78604d") if i % 2 else INK, Basis(Vector3.BACK, angle))


func _seal(side_view: bool) -> void:
	# Mount the side-facing plate against the centre stile, below the spear tips.
	var facing := Basis(Vector3.UP, -PI / 3 if side_view else 0.0) * Basis(Vector3.RIGHT, -0.53)
	var center := Vector3.UP * 1.77 + facing.z * 0.44
	if side_view:
		center = Vector3(0, 1.77, 0.52)
		_block(Vector3(0, 1.77, 0.26), Vector3(0.28, 0.40, 0.52), BRONZE)
	var diamond := facing * Basis(Vector3.BACK, PI / 4)
	var colors := [INK, BRONZE, GOLD, Color("902216"), Color("ee3b0e00")]
	for i in 5:
		var w := 1.04 - i * 0.096
		_block(center + facing.z * (i * 0.044), Vector3(w, w, 0.1), colors[i], diamond)
	for i in 5:
		var width: float = [0.12, 0.28, 0.23, 0.12, 0.06][i]
		var p := Vector3(0.04 if i == 3 else 0.0, i * 0.095 - 0.18, 0.24)
		_block(center + facing * p, Vector3(width, 0.1, 0.04), Color("ffec7e00"), facing)


func _stud(p: Vector3) -> void:
	_block(p, Vector3.ONE * 0.138, Color("633619"))
	_block(p + Vector3.UP * 0.027, Vector3(0.15, 0.074, 0.15), GOLD)


func _begin() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := ShaderMaterial.new()
	material.shader = preload("res://levels/level_1/basement_gate.gdshader")
	_surface.set_material(material)


func _finish() -> ArrayMesh:
	_surface.index()
	var mesh := _surface.commit()
	_surface = null
	return mesh


# Hand-shaded facets keep the metal readable in the dark and don't add lights.
func _block(p: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var x := basis.x * size.x * 0.5
	var y := basis.y * size.y * 0.5
	var z := basis.z * size.z * 0.5
	for side in [-1, 1]:
		var front: Vector3 = p + side * z
		var edge: Vector3 = p + side * x
		_face([front-x-y, front+x-y, front+x+y, front-x+y], color)
		_face([edge-z-y, edge+z-y, edge+z+y, edge-z+y], color.darkened(0.22))
	_face([p+y-x-z, p+y+x-z, p+y+x+z, p+y-x+z], color * 1.25)


func _face(points: Array, color: Color) -> void:
	_surface.set_color(color)
	var size := Vector2(points[0].distance_to(points[1]), points[1].distance_to(points[2]))
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	_surface.set_uv2(size)
	for i in range(1, points.size() - 1):
		for j in [0, i, i + 1]:
			_surface.set_uv(corners[j])
			_surface.add_vertex(points[j])
