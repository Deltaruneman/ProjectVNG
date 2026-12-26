extends Node3D
## Corner indices run clockwise. Each hop exits at the diagonally opposite gate.
signal solved
signal warp_requested(at: Vector3)
const Art := preload("space_art.gd")
const CORNERS := [Vector3(-1,0,-1), Vector3(1,0,-1), Vector3(1,0,1), Vector3(-1,0,1)]
const NAMES := ["Tây Bắc", "Đông Bắc", "Đông Nam", "Tây Nam"]
enum Rule { MIRROR_X, MIRROR_Z, HALF, RIGHT, LEFT }
const ACTIONS := [
	"đổi Đông ↔ Tây", "đổi Bắc ↔ Nam", "đi chéo qua tâm",
	"xoay 90° thuận kim đồng hồ", "xoay 90° ngược kim đồng hồ"
]
# Initial bearing, then operations relative to the most recent landing.
const ROUTES := [[0, Rule.MIRROR_X], [3, Rule.RIGHT, Rule.RIGHT]]
const THRONE := [3, Rule.RIGHT, Rule.MIRROR_X, Rule.LEFT]
var gates: Array[Sprite3D] = []
var step := 0
var landing := -1
var route: Array
var _error_time := 0.0
var _spacing: Vector3
var _star: Sprite3D


func setup(path: Array, spacing := Vector3(4.0,0,3.4)) -> void:
	route = path
	_spacing = spacing
	for i in 4:
		var portal := Art.portal(self, CORNERS[i] * spacing, i % 2 == 1, 1.85)
		gates.append(portal)
		var tag := Label3D.new()
		tag.text = NAMES[i]
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 32
		tag.pixel_size = 0.012
		tag.outline_size = 9
		tag.modulate = Color("ffe3ac")
		tag.position.y = 2.65
		portal.add_child(tag)
	var seal := Art.prop(self, "seal", Vector3.UP * 0.04, 3.1)
	seal.offset = Vector2.ZERO
	seal.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	seal.axis = Vector3.AXIS_Y
	_star = Art.prop(self, "star", Vector3.UP * 0.65, 0.9)
	_star.offset = Vector2.ZERO
	_star.modulate = Color("ffdc70")
	_star.hide()


func _target() -> int:
	if step == 0:
		return route[0]
	match route[step]:
		Rule.MIRROR_X: return landing ^ 1
		Rule.MIRROR_Z: return 3 - landing
		Rule.HALF: return (landing + 2) % 4
		Rule.RIGHT: return (landing + 1) % 4
		Rule.LEFT: return (landing + 3) % 4
	return -1


func update_player(p: Vector3, delta: float) -> String:
	_error_time = maxf(0.0, _error_time - delta)
	for i in gates.size():
		if p.distance_to(gates[i].global_position) < 1.04:
			_enter(i)
			break
	if step == route.size():
		return "Đã nối chòm sao"
	if _error_time > 0.0:
		return "Lệch quỹ đạo · Thử lại từ " + NAMES[route[0]]
	var clue := "Bước vào cổng " + str(NAMES[route[0]])
	if step > 0:
		clue = "Từ " + NAMES[landing] + "\n" + ACTIONS[route[step]]
	return "%d/%d   %s" % [step+1,route.size(),clue]


func _enter(index: int) -> void:
	if index != _target():
		step = 0
		landing = -1
		_error_time = 1.2
		_star.hide()
		warp_requested.emit(global_position)
		return
	step += 1
	_error_time = 0.0
	if step == route.size():
		warp_requested.emit(global_position + Vector3.BACK * 1.7)
		solved.emit()
		queue_free()
		return
	landing = (index + 2) % 4
	# Land clear of the trigger and leave the star at the bearing used by the next clue.
	_star.show()
	_star.position = CORNERS[landing] * _spacing + Vector3.UP * 1.2 + Vector3.BACK * 0.3
	warp_requested.emit(global_position + CORNERS[landing] * _spacing * 0.46)
