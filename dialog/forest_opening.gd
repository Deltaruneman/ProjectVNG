extends Control

const FOREST := preload("res://dialog/vn/forest_path.png")
const Visuals := preload("res://ui/the_unknow_visuals.gd")
const FONT := preload("res://assets/fonts/VT323/VT323-Regular.ttf")
const STOPS := [Vector2(80, 115), Vector2(117, 115), Vector2(329, 145), Vector2(361, 116), Vector2(361, 116)]
const DURATIONS := [0.8, 0.45, 1.6, 0.35, 0.85]

var beat := 0
var elapsed := 0.0
@onready var hero_sheet: Texture2D = Visuals.current_sheet()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # B1 is paused during Dialogic.
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func show_beat(index: int) -> void:
	beat = index
	elapsed = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()
	if elapsed >= DURATIONS[beat]:
		set_process(false)

func _draw() -> void:
	var zoom := minf(size.x / 480.0, size.y / 160.0)
	draw_set_transform(Vector2((size.x - 480 * zoom) / 2, 0), 0, Vector2.ONE * zoom)
	draw_texture_rect(FOREST, Rect2(0, 0, 480, 160), false)
	_draw_sign()
	var t := minf(1.0, elapsed / DURATIONS[beat])
	var start: Vector2 = STOPS[beat - 1] if beat else Vector2(48, 115)
	var feet := start.lerp(STOPS[beat], t)
	var row := 0
	var facing := 1
	if beat == 2:
		feet.y = lerpf(115, 152, minf(1, t * 4)) - 7 * t
	if beat == 3:
		facing = 0
		draw_polyline(PackedVector2Array([Vector2(306, 132), Vector2(325, 119), Vector2(322, 114), Vector2(365, 111), Vector2(380, 124), Vector2(407, 117), Vector2(426, 127)]), Color("502827"), 3)
	if beat == 4:
		_draw_hole(t)
		facing = 0
		row = 10 if t < 0.5 else 25
		feet.y += 52 * t * t
	else:
		draw_set_transform(Vector2((size.x - 480 * zoom) / 2, 0) + feet * zoom, 0, Vector2(1, 0.2) * zoom)
		draw_circle(Vector2.ZERO, 32, Color("52272488"))
		draw_set_transform(Vector2((size.x - 480 * zoom) / 2, 0), 0, Vector2.ONE * zoom)
		if t < 1:
			row = 2 + int(elapsed * 10) % 6
	# The neutral sheet's boots rest on pixel 54. Clip below the front rim.
	var height := minf(64, 54 + (137 - feet.y) / 3) if beat == 4 else 64.0
	draw_texture_rect_region(hero_sheet, Rect2(feet.round() - Vector2(96, 162), Vector2(192, height * 3)), Rect2(facing * 64, row * 64, 64, height))

func _draw_sign() -> void:
	var ink := Color("3a1c23")
	draw_rect(Rect2(216, 52, 16, 59), ink)
	draw_rect(Rect2(219, 57, 9, 51), Color("96512c"))
	for i in 2:
		var y := 22 + 29 * i
		draw_rect(Rect2(161, y, 126, 32), ink)
		draw_rect(Rect2(164, y + 3, 120, 26), Color("d88941"))
		draw_rect(Rect2(164, y + 3, 120, 3), Color("ffce73"))
		draw_rect(Rect2(164, y + 26, 120, 3), Color("a6532c"))
		for x in [168, 276]:
			draw_rect(Rect2(x, y + 14, 4, 4), ink)
		draw_string(FONT, Vector2(164, y + 22), ["ĐỪNG", "BƯỚC QUA"][i], HORIZONTAL_ALIGNMENT_CENTER, 120, 17, ink)

func _draw_hole(t: float) -> void:
	var rim := PackedVector2Array([Vector2(279, 112), Vector2(293, 99), Vector2(322, 98), Vector2(344, 89), Vector2(369, 94), Vector2(410, 93), Vector2(443, 107), Vector2(435, 119), Vector2(449, 126), Vector2(408, 137), Vector2(356, 141), Vector2(318, 137), Vector2(295, 127)])
	draw_colored_polygon(rim, Color("57282a"))
	for i in rim.size():
		rim[i] = rim[i].lerp(Vector2(361, 126), 0.12)
	draw_colored_polygon(rim, Color("190f22"))
	for i in 12:
		var side := 1 if i % 2 else -1
		var x := 361 + side * (46 + i * 2 + 36 * t)
		var y := 114 - (32 + i * 4) * sin(t * 2.7)
		draw_rect(Rect2(x, y, 7, 6), Color("602e29"))
		draw_rect(Rect2(x, y, 6, 3), Color("e69144"))
