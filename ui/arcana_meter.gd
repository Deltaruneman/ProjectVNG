extends Control
## The existing Range owns values, animation and input. Draw within its exact bounds.
const GOLD := Color("d5a756")
const INK := Color("130f1b")
var rage := false
var charged := false:
	set(value):
		charged = value
		queue_redraw()
var _trail_ratio := -1.0
var _trail_hold := 0.0
var _flash_alpha := 0.0
var _flash_color := Color.WHITE
var _clock := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bar := get_parent() as Range
	_trail_ratio = bar.ratio
	bar.value_changed.connect(_on_value_changed)
	bar.changed.connect(queue_redraw)

func _on_value_changed(_amount: float) -> void:
	var bar := get_parent() as Range
	var current := bar.ratio
	if _trail_ratio < 0.0 or current >= _trail_ratio:
		_trail_ratio = current
		_trail_hold = 0.0
	else:
		_trail_hold = 0.18
	queue_redraw()

func flash(color: Color, strength := 0.75) -> void:
	_flash_color = color
	_flash_alpha = maxf(_flash_alpha, strength)
	queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	var bar := get_parent() as Range
	if bar != null and _trail_ratio > bar.ratio + 0.001:
		if _trail_hold > 0.0:
			_trail_hold = maxf(0.0, _trail_hold - delta)
		else:
			_trail_ratio = lerpf(_trail_ratio, bar.ratio, minf(1.0, delta * 5.2))
			if _trail_ratio - bar.ratio < 0.002:
				_trail_ratio = bar.ratio
		dirty = true
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 3.2)
		dirty = true
	if rage and charged:
		_clock += delta
		dirty = true
	if dirty:
		queue_redraw()

func _octagon(w: float, h: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(cut,0),Vector2(w-cut,0),Vector2(w,cut),Vector2(w,h-cut),
		Vector2(w-cut,h),Vector2(cut,h),Vector2(0,h-cut),Vector2(0,cut)])

func _draw() -> void:
	var w := size.x
	var h := size.y
	var mid := h * 0.5
	var pulse := (0.5 + 0.5 * sin(_clock * 5.2)) if (rage and charged) else 0.0
	var rim := Color("ffda7a").lerp(Color("fff6d2"), pulse * 0.65) if charged else GOLD
	if _flash_alpha > 0.0:
		rim = rim.lerp(_flash_color, _flash_alpha * 0.85)
	draw_colored_polygon(_octagon(w,h,5), rim)
	draw_set_transform(Vector2.ONE)
	draw_colored_polygon(_octagon(w-2,h-2,4.5), INK)
	draw_set_transform(Vector2.ZERO)
	var bar := get_parent() as Range
	var current_ratio := bar.ratio if bar != null else 0.0
	if not rage and _trail_ratio > current_ratio + 0.002:
		var trail_len := (w - 6) * clampf(_trail_ratio, 0.0, 1.0)
		if trail_len > 0.01:
			var t_end := 3 + trail_len
			var t_cut := minf(3, trail_len * 0.45)
			var t_tail := clampf(t_end - (w - 6), 0, t_cut)
			var trail_pts := PackedVector2Array([Vector2(3+t_cut,3),Vector2(t_end-t_tail,3),Vector2(t_end,6),
				Vector2(t_end,h-6),Vector2(t_end-t_tail,h-3),Vector2(3+t_cut,h-3),Vector2(3,h-6),Vector2(3,6)])
			draw_colored_polygon(trail_pts, Color("ffe8b8", 0.88))
	var top := Color("ff6876") if not rage else (Color("ffd479").lerp(Color("fff4c4"), pulse * 0.45) if charged else Color("bd82ff"))
	var bottom := Color("711e39") if not rage else (Color("674124") if charged else Color("432362"))
	var length := (w - 6) * current_ratio
	if length > 0.01:
		var end := 3 + length
		var cut := minf(3, length * 0.45)
		var tail := clampf(end - (w - 6), 0, cut)
		var points := PackedVector2Array([Vector2(3+cut,3),Vector2(end-tail,3),Vector2(end,6),
			Vector2(end,h-6),Vector2(end-tail,h-3),Vector2(3+cut,h-3),Vector2(3,h-6),Vector2(3,6)])
		var shade := top.lerp(bottom,0.42)
		if _flash_alpha > 0.0:
			shade = shade.lerp(_flash_color, _flash_alpha * 0.55)
		draw_polygon(points, PackedColorArray([shade,shade,shade,bottom,bottom,bottom,bottom,shade]))
		draw_line(points[0], points[1], top, 1.0)
	if rage:
		var bolt := PackedVector2Array([Vector2(19,mid-7),Vector2(25,mid-7),Vector2(21,mid-1),Vector2(25,mid-1),Vector2(14,mid+8),Vector2(17,mid+1),Vector2(12,mid+1)])
		draw_colored_polygon(bolt,Color("ffe3ac").lerp(Color.WHITE, pulse * 0.4) if charged else Color("e5c3ff"))
		bolt.append(bolt[0])
		draw_polyline(bolt,INK,0.8,true)
