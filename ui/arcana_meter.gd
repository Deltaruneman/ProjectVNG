extends Control
## The existing Range owns values, animation and input. Draw within its exact bounds.
const GOLD := Color("d5a756")
const INK := Color("130f1b")
var rage := false
var charged := false:
	set(value):
		charged = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bar := get_parent() as Range
	bar.value_changed.connect(func(_amount: float): queue_redraw())
	bar.changed.connect(queue_redraw)

func _octagon(w: float, h: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(cut,0),Vector2(w-cut,0),Vector2(w,cut),Vector2(w,h-cut),
		Vector2(w-cut,h),Vector2(cut,h),Vector2(0,h-cut),Vector2(0,cut)])

func _draw() -> void:
	var w := size.x
	var h := size.y
	var mid := h * 0.5
	var rim := Color("ffda7a") if charged else GOLD
	draw_colored_polygon(_octagon(w,h,5), rim)
	draw_set_transform(Vector2.ONE)
	draw_colored_polygon(_octagon(w-2,h-2,4.5), INK)
	draw_set_transform(Vector2.ZERO)
	var top := Color("ff6876") if not rage else (Color("ffd479") if charged else Color("bd82ff"))
	var bottom := Color("711e39") if not rage else (Color("674124") if charged else Color("432362"))
	var length := (w - 6) * (get_parent() as Range).ratio
	if length > 0.01:
		var end := 3 + length
		var cut := minf(3, length * 0.45)
		var tail := clampf(end - (w - 6), 0, cut)
		var points := PackedVector2Array([Vector2(3+cut,3),Vector2(end-tail,3),Vector2(end,6),
			Vector2(end,h-6),Vector2(end-tail,h-3),Vector2(3+cut,h-3),Vector2(3,h-6),Vector2(3,6)])
		var shade := top.lerp(bottom,0.42)
		draw_polygon(points, PackedColorArray([shade,shade,shade,bottom,bottom,bottom,bottom,shade]))
		draw_line(points[0], points[1], top, 1.0)
	for x in [5.0,w-5]:
		draw_colored_polygon(PackedVector2Array([Vector2(x-3,mid),Vector2(x,mid-3),Vector2(x+3,mid),Vector2(x,mid+3)]),rim)
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(2)
	plate.bg_color = Color("140d19",0.78)
	draw_style_box(plate, Rect2(29,mid-6,95 if charged else 49,12))
	draw_style_box(plate, Rect2(w-66,mid-6,56,12))
	if rage:
		var bolt := PackedVector2Array([Vector2(19,mid-7),Vector2(25,mid-7),Vector2(21,mid-1),Vector2(25,mid-1),Vector2(14,mid+8),Vector2(17,mid+1),Vector2(12,mid+1)])
		draw_colored_polygon(bolt,Color("ffe3ac") if charged else Color("e5c3ff"))
		bolt.append(bolt[0])
		draw_polyline(bolt,INK,0.8,true)
