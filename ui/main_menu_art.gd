extends Control
## Static pixel artwork for the title page. Only the small ornaments redraw in motion.

const PAGE_SIZE := Vector2(282, 388)
const INK := Color("491e24")
const RED := Color("832526")
const BRASS := Color("99512a")
const GOLD := Color("ffda93")
const PAPER := Color("f9d994")
const PIXEL := preload("res://assets/fonts/VT323/VT323-Regular.ttf")
const LOGO := {
	"A": ["000111000", "001111100", "001101100", "011101110", "011000110", "011000110", "011111110", "111111111", "110000011", "110000011", "110000011"],
	"R": ["111111110", "111111111", "110000011", "110000011", "110000011", "111111110", "111111100", "110001110", "110000111", "110000011", "110000011"],
	"C": ["001111100", "011111110", "111000111", "110000011", "110000000", "110000000", "110000000", "110000011", "111000111", "011111110", "001111100"],
	"N": ["110000011", "111000011", "111100011", "111100011", "110110011", "110111011", "110011011", "110001111", "110001111", "110000111", "110000011"]}


func _ready() -> void:
	size = PAGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal := Seal.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.position = Vector2(140, 42)
	add_child(seal)


func _draw() -> void:
	# Binding, stacked leaves and the folded edge.
	Cursor.steps(self, Rect2(0, 8, 282, 378), Color("462030"), 6)
	Cursor.steps(self, Rect2(2, 10, 278, 373), Color("6d3828"), 4)
	Cursor.steps(self, Rect2(8, 5, 266, 371), Color("aa6138"), 5)
	Cursor.steps(self, Rect2(8, 3, 266, 369), Color("d99f58"), 5)
	Cursor.steps(self, Rect2(9, 0, 264, 368), PAPER, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 543
	for x in [14, 32, 88, 131, 159, 202, 242, 256]:
		draw_rect(Rect2(x, 0, rng.randi_range(3, 8), rng.randi_range(1, 3)), Color("b56d37"))
		draw_rect(Rect2(x, 364, rng.randi_range(3, 7), 4), Color("e2ad60"))
	for i in 950:
		var fleck := Rect2(rng.randi_range(12, 268), rng.randi_range(4, 363), 2, 1)
		draw_rect(fleck, Color("af5a2221") if i % 2 else Color("fffab330"))
	for inset in [0, 3]:
		draw_rect(Rect2(19, 11, 244, 346).grow(-inset), Color("ab642f"), false, 1)
	for x in [25, 257]:
		for y in [17, 350]:
			spark(self, Vector2(x, y), BRASS)
	draw_rect(Rect2(208, 0, 18, 49), RED)
	for i in 9:
		draw_rect(Rect2(208 + i, 49, 1, 9 - i), RED)
		draw_rect(Rect2(225 - i, 49, 1, 9 - i), RED)
	spark(self, Vector2(217, 37), GOLD)
	_draw_logo()
	draw_rect(Rect2(55, 302, 172, 1), BRASS)
	spark(self, Vector2(141, 302), RED)


func _draw_logo() -> void:
	for index in 6:
		var glyph: Array = LOGO["ARCANA"[index]]
		for row in glyph.size():
			var tint := INK.lerp(RED, pow(row / 10.0, 2))
			for column in 9:
				if glyph[row][column] == "0":
					continue
				var cell := Rect2(53 + 30 * index + column * 3, 101 + row * 3, 3, 3)
				draw_rect(Rect2(cell.position + Vector2(0, 3), cell.size), Color("d59a5b"))
				draw_rect(cell, tint)


static func spark(canvas: CanvasItem, p: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(p - Vector2(4, 0), Vector2(9, 1)), color)
	canvas.draw_rect(Rect2(p - Vector2(0, 4), Vector2(1, 9)), color)
	canvas.draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), color)


class Seal extends Control:
	var elapsed := 0.0

	func _process(delta: float) -> void:
		elapsed += delta
		queue_redraw()

	func _draw() -> void:
		for i in 16:
			var ray := Vector2.from_angle(elapsed * 0.17 + i * TAU / 16)
			for distance in range(15, 22 if i % 2 else 25):
				draw_rect(Rect2((ray * distance).round(), Vector2.ONE), BRASS)
		for i in 96:
			draw_rect(Rect2((Vector2.from_angle(i * TAU / 96) * 12).round(), Vector2.ONE), BRASS)
		var color := RED.lerp(BRASS, 0.5 + 0.5 * sin(elapsed * 2.0))
		draw_rect(Rect2(-1, -8, 3, 17), color)
		draw_rect(Rect2(-8, -1, 17, 3), color)
		draw_rect(Rect2(-3, -3, 7, 7), color)


class Cursor extends Control:
	var elapsed := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		show_behind_parent = true
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var button := get_parent() as Button
		button.focus_entered.connect(show)
		button.focus_exited.connect(hide)
		visible = button.has_focus()

	func _process(delta: float) -> void:
		if visible:
			elapsed += delta
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		steps(self, rect, Color("402031"), 5)
		steps(self, rect.grow(-1), Color("c77d48"), 4)
		steps(self, rect.grow_individual(-2, -2, -2, -3), Color("6b3444"), 3)
		draw_rect(Rect2(6, 2, size.x - 12, 1), GOLD)
		var offset := 8 + roundi(2.0 * sin(elapsed * 4.2))
		for i in 5:
			var x := offset + i * 2
			var y := floorf(size.y * 0.5) - 8 + i * 2
			draw_rect(Rect2(x, y, 2, 18 - 4 * i), GOLD)
			draw_rect(Rect2(size.x - x - 2, y, 2, 18 - 4 * i), GOLD)

	static func steps(canvas: CanvasItem, rect: Rect2, color: Color, radius: int) -> void:
		canvas.draw_rect(rect.grow_individual(-radius, 0, -radius, 0), color)
		for i in radius:
			var strip := Rect2(rect.position + Vector2(i, radius - i), Vector2(1, rect.size.y - 2 * (radius - i)))
			canvas.draw_rect(strip, color)
			strip.position.x = rect.end.x - i - 1
			canvas.draw_rect(strip, color)
