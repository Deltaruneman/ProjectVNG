extends Control
## The existing Range owns values, animation and input. Draw within its exact bounds.
const GOLD := Color("d5a756")
const INK := Color("130f1b")
var rage := false
var mana := false
var exhausted := false:
	set(value):
		if exhausted != value:
			exhausted = value
			queue_redraw()
var regenerating := false:
	set(value):
		if regenerating != value:
			regenerating = value
			queue_redraw()
var charged := false:
	set(value):
		if charged != value:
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
		_trail_hold = 0.14 if mana else 0.18
	queue_redraw()

func flash(color: Color, strength := 0.75) -> void:
	_flash_color = color
	_flash_alpha = maxf(_flash_alpha, strength)
	queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	var bar := get_parent() as Range
	var current_ratio := bar.ratio if bar != null else 0.0
	if bar != null and _trail_ratio > current_ratio + 0.001:
		if _trail_hold > 0.0:
			_trail_hold = maxf(0.0, _trail_hold - delta)
		else:
			var catchup := 6.2 if mana else 5.2
			_trail_ratio = lerpf(_trail_ratio, current_ratio, minf(1.0, delta * catchup))
			if _trail_ratio - current_ratio < 0.002:
				_trail_ratio = current_ratio
		dirty = true
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 3.2)
		dirty = true
	if (rage and charged) or (mana and (current_ratio > 0.01 or exhausted or regenerating)):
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
	var pulse := (0.5 + 0.5 * sin(_clock * (7.5 if exhausted else 5.2))) if ((rage and charged) or (mana and (exhausted or regenerating))) else 0.0
	var rim := GOLD
	if mana and exhausted:
		rim = Color("ff6268").lerp(Color("ffd5c8"), pulse * 0.75)
	elif mana and regenerating:
		rim = GOLD.lerp(Color("8aeaff"), 0.25 + pulse * 0.25)
	elif charged:
		rim = Color("ffda7a").lerp(Color("fff6d2"), pulse * 0.65)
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
			var trail_col := Color("c4f4ff", 0.86) if mana else Color("ffe8b8", 0.88)
			draw_colored_polygon(trail_pts, trail_col)
	var top := Color("ff6876")
	var bottom := Color("711e39")
	if mana:
		if exhausted:
			top = Color("d86b84")
			bottom = Color("4f1e37")
		else:
			top = Color("7ce8ff").lerp(Color("c4f8ff"), pulse * 0.25 if regenerating else 0.0)
			bottom = Color("164082")
	elif rage:
		top = Color("ffd479").lerp(Color("fff4c4"), pulse * 0.45) if charged else Color("bd82ff")
		bottom = Color("674124") if charged else Color("432362")
	var length := (w - 6) * current_ratio
	if length > 0.01:
		var end := 3 + length
		var cut := minf(3, length * 0.45)
		var tail := clampf(end - (w - 6), 0, cut)
		var points := PackedVector2Array([Vector2(3+cut,3),Vector2(end-tail,3),Vector2(end,6),
			Vector2(end,h-6),Vector2(end-tail,h-3),Vector2(3+cut,h-3),Vector2(3,h-6),Vector2(3,6)])
		var shade := top.lerp(bottom, 0.36 if mana else 0.42)
		if _flash_alpha > 0.0:
			shade = shade.lerp(_flash_color, _flash_alpha * 0.55)
		draw_polygon(points, PackedColorArray([shade,shade,shade,bottom,bottom,bottom,bottom,shade]))
		draw_line(points[0], points[1], top, 1.0)
		if mana and not exhausted and length > 8.0:
			var speed := 1.05 if regenerating else 0.52
			var sweep := fmod(_clock * speed, 1.6)
			var band_x := 3.0 + sweep * (w - 6.0) - 18.0
			var x0 := maxf(4.0, band_x)
			var x1 := minf(end - 1.0, band_x + 18.0)
			if x1 > x0 + 1.0:
				var shimmer_alpha := 0.26 if regenerating else 0.16
				var glint := PackedVector2Array([
					Vector2(minf(x0 + 4.0, x1), 4.0), Vector2(x1, 4.0),
					Vector2(maxf(x0, x1 - 4.0), h - 4.0), Vector2(x0, h - 4.0)])
				draw_colored_polygon(glint, Color(0.86, 0.98, 1.0, shimmer_alpha))
			if current_ratio > 0.03 and current_ratio < 0.99:
				var crest_alpha := 0.55 + 0.35 * sin(_clock * 8.0)
				draw_line(Vector2(end - 1.0, 4.5), Vector2(end - 1.0, h - 4.5), Color(0.85, 0.98, 1.0, crest_alpha), 1.4)
	if mana:
		var gem := PackedVector2Array([
			Vector2(18, mid - 6.5), Vector2(23.5, mid), Vector2(18, mid + 6.5), Vector2(12.5, mid)])
		var gem_col := Color("ff8c96").lerp(Color("ffd6da"), pulse * 0.5) if exhausted else Color("7ce8ff").lerp(Color("e8fbff"), 0.25 + 0.25 * (0.5 + 0.5 * sin(_clock * 3.6)))
		if _flash_alpha > 0.0:
			gem_col = gem_col.lerp(_flash_color, _flash_alpha * 0.7)
		draw_colored_polygon(gem, gem_col)
		var facet := PackedVector2Array([
			Vector2(18, mid - 5.2), Vector2(21.2, mid - 0.5), Vector2(18, mid + 0.5), Vector2(14.8, mid - 0.5)])
		draw_colored_polygon(facet, Color(1.0, 1.0, 1.0, 0.52 if not exhausted else 0.25))
		gem.append(gem[0])
		draw_polyline(gem, INK, 0.9, true)
	elif rage:
		var bolt := PackedVector2Array([Vector2(19,mid-7),Vector2(25,mid-7),Vector2(21,mid-1),Vector2(25,mid-1),Vector2(14,mid+8),Vector2(17,mid+1),Vector2(12,mid+1)])
		draw_colored_polygon(bolt,Color("ffe3ac").lerp(Color.WHITE, pulse * 0.4) if charged else Color("e5c3ff"))
		bolt.append(bolt[0])
		draw_polyline(bolt,INK,0.8,true)
