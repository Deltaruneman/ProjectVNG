extends Control
## Ink ornaments sit under the controls, in the same coordinates as the page art.

const INK := Color("673516a3")
const GILT := Color("ffdf8b")
const PAPER := preload("res://ui/codex_paper.gdshader")

var stacked := false:
	set(value):
		if stacked != value:
			stacked = value
			queue_redraw()


static func paper(portrait := false, turning := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PAPER
	material.set_shader_parameter("portrait", portrait)
	material.set_shader_parameter("turning", turning)
	return material


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if stacked:
		_border(Rect2(331, 205, 426, 994))
		_rule(Vector2(544, 726), 188)
		return
	_border(Rect2(88, 374, 416, 616))
	_border(Rect2(564, 374, 436, 616))
	for x in [296, 782]:
		_rule(Vector2(x, 374), 72)
		_rule(Vector2(x, 990), 52)
	# Waxed thread and a silk register tucked into the binding.
	for y in [479, 498, 656, 675, 833, 852, 948]:
		for x in [536, 551]:
			draw_circle(Vector2(x, y), 3.5, Color("471e18bc"))
		draw_line(Vector2(536, y), Vector2(551, y), Color("713b22"), 4)
		draw_line(Vector2(537, y - 1), Vector2(550, y - 1), Color("dfa866"), 1.6)
	var ribbon := PackedVector2Array([Vector2(531, 365), Vector2(555, 365), Vector2(555, 455),
		Vector2(543, 443), Vector2(531, 455)])
	draw_colored_polygon(ribbon, Color("781f20"))
	for x in [534, 552]:
		draw_line(Vector2(x, 366), Vector2(x, 446), Color("cb873e"), 1.5)
	_star(Vector2(543, 423), 7, GILT)


func _border(rect: Rect2) -> void:
	draw_rect(rect, Color("74390f72"), false, 1)
	draw_rect(rect.grow(3), Color("74390f39"), false, 1)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var inward := Vector2(x, y)
			var corner := rect.get_center() - inward * rect.size * 0.5
			_star(corner + inward * 5, 6, INK)
			for axis in [Vector2(x, 0), Vector2(0, y)]:
				var start := corner + inward * 4
				draw_line(start + axis * 7, start + axis * 42, INK, 1.4, true)
				_star(start + axis * 46, 3, INK)
				draw_line(corner + axis * 23, corner + axis * 50, INK, 2.5)
				draw_circle(corner + axis * 56, 1.7, INK)


func _rule(center: Vector2, length: float) -> void:
	for dir in [Vector2.LEFT, Vector2.RIGHT]:
		draw_line(center + dir * 18, center + dir * length, INK, 1.5)
		_star(center + dir * 12, 3.5, INK)
	_star(center, 7, INK)


func _star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(center + Vector2.from_angle(i * TAU / 8) * radius * (1.0 if i % 2 == 0 else 0.38))
	draw_colored_polygon(points, color)
