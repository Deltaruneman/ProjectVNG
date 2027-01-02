extends "void_art.gd"
## Same 480 × 160 stage and sound cues as ChapterFilm.
const PEN := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-SemiBold.ttf")


func _draw() -> void:
	var t := smoothstep(0, 2.4, elapsed)
	var scene := shot.trim_prefix("knock_")
	match scene:
		"bridge", "release":
			_minute()
		"open_hand", "promise":
			_sanctum()
		"table":
			_place_settings()
		"starport":
			draw_texture_rect_region(_illustration(SKY_PATH), Rect2(0, 0, 480, 160), Rect2(0, 0, 1536, 510))
			_shade(0.43)
			_hero(104)
			for i in 2:
				var center := Vector2(230 + i * 135, 80)
				draw_circle(center, 43, DUSK)
				for j in 3:
					draw_arc(center, 43 + j * 3, clock + j * 2, clock + j * 2 + 4, 42, CYAN, 2)
				_ring(center, fmod(clock, 1.7), CYAN)
			_book(230 + t * 135, 80 - sin(PI * t) * 50)
		"guardian", "god", "seal":
			_background(_illustration(SUMMIT_PATH if scene == "god" else GARDEN_PATH))
			_shade(0.65)
			var center := Vector2(240, 79)
			var r := 55.0 * (1 - t if shot == "seal" else 1.0)
			draw_circle(center, r, DUSK)
			for i in 4:
				var at: Vector2 = center + DIRECTIONS[i].rotated(clock * 0.5) * r
				draw_line(center, at, HUES[i], 1.5)
				if r > 1:
					_mark(at, i, minf(11, r))
			if shot == "seal":
				_hero(110)
				_book(357, 68)
			else:
				_hero(240, 0, 1, 129 + 3 * sin(clock * 3))
				if scene == "guardian":
					_book(132, 85)
				else:
					draw_rect(Rect2(108, 124, 264, 33), Color("100b23ef"))
					draw_rect(Rect2(115, 145, 250, 7), Color("41203f"))
					draw_rect(Rect2(115, 145, 250 * t, 7), Color("d93963"))
					draw_string(PEN, Vector2(110, 140), "THE UNKNOWN   ·   Nữ thần Vĩnh Cửu", HORIZONTAL_ALIGNMENT_CENTER, 260, 12, GOLD)
		"escape", "tear", "again", "friends":
			_background(FOREST)
			_draw_sign()
			if shot == "tear":
				_shade(0.48 * t)
				_crack(t)
			else:
				var moving := scene != "again"
				var x := 111.0 + (t * 243 if moving else 0.0)
				if shot == "knock_escape":
					x = 354 + t * 190
				_hero(x, 2 + int(clock * 9) % 6 if moving and t < 1 else 0)
				if shot == "friends":
					_book(x - 57, 71)
				if scene == "again":
					draw_circle(Vector2(240, 80), 63, Color(DUSK, 0.7 * (1 - t)))
					draw_line(Vector2(240, 80), Vector2(240, 80) + Vector2.UP.rotated(-TAU * t * 2) * 59, Color(GOLD, 1 - t), 3)
		"ashes":
			_background(_illustration(GARDEN_PATH))
			draw_rect(Rect2(0, 0, 480, 160), Color("600722a6"))
			_crack(t)
			for i in 100:
				var y := fmod(i * 71 + clock * (25 + i % 44), 145)
				var p := Vector2(i * 97 % 480 + 5 * sin(clock + i), 160 - y)
				draw_rect(Rect2(p, Vector2(4, 12) * (1 - y / 155)), GOLD if i % 2 else Color("fc6434"))
			_hero(213)
		"knock", "answer", "drawing", "signature":
			_background(FOREST)
			_shade(0.52)
			draw_texture_rect(_illustration(FOLIO_PATH), Rect2(29, -6, 422, 187), false)
			if shot == "signature" or shot == "answer":
				draw_string(PEN, Vector2(98, 83), "An", HORIZONTAL_ALIGNMENT_CENTER, 106, 23, Color(INK, t if shot == "signature" else 1.0))
			if shot == "drawing":
				_breakfast()
			elif shot != "signature":
				for at in (TAPS if shot == "answer" else [0.4, 0.82, 1.74]):
					_ring(Vector2(337 if at < 1.9 else 151, 82), elapsed - at, INK)
		_:
			super()


func _breakfast() -> void:
	# The last page is the girl's own drawing. The four empty places now have guests.
	var green := Color("647944")
	var red := Color("ab5041")
	draw_circle(Vector2(92, 47), 12, Color("e0a237"), false, 2)
	for i in 8:
		var direction := Vector2.from_angle(i * PI / 4)
		draw_line(Vector2(92,47) + direction * 15, Vector2(92,47) + direction * 19, Color("e0a237"), 2)
	draw_rect(Rect2(112, 77, 63, 36), INK, false, 2)
	draw_rect(Rect2(135, 91, 15, 22), INK, false, 2)
	draw_polyline(PackedVector2Array([Vector2(101,79), Vector2(143,44), Vector2(186,79), Vector2(101,79)]), red, 2)
	for x in [90,196]:
		draw_line(Vector2(x, 88), Vector2(x, 114), INK, 3)
		draw_circle(Vector2(x, 89), 12, green, false, 3)
	draw_line(Vector2(73,115), Vector2(211,115), green, 2)
	draw_rect(Rect2(273,68,124,32), INK, false, 2)
	for i in 6:
		var side := 1 if i < 3 else -1
		var p := Vector2(295 + 40 * (i % 3), 84 - side * 34)
		draw_circle(p, 9, INK, false, 1.5)
		for dx in [-3,3]:
			draw_circle(p + Vector2(dx,-1), 1, INK)
		draw_arc(p, 5, 0.52, 2.62, 8, INK, 1)
		draw_line(p + Vector2(0, 9 * side), p + Vector2(0, 17 * side), INK, 2)
		draw_line(p + Vector2(-12, 17 * side), p + Vector2(12, 17 * side), INK, 2)
		draw_circle(p + Vector2(0, 26 * side), 5, red, false, 1.5)
		if i == 4:
			draw_polyline(PackedVector2Array([p + Vector2(-13,-7), p + Vector2(2,-22), p + Vector2(11,-7), p + Vector2(-13,-7)]), Color("415678"), 2)
		elif i == 5:
			draw_polyline(PackedVector2Array([p + Vector2(10,-10), p + Vector2(18,-7), p + Vector2(26,-10), p + Vector2(26,2), p + Vector2(18,5), p + Vector2(10,2), p + Vector2(10,-10)]), red, 1.5)


func _crack(t: float) -> void:
	var p := Vector2(295, 0)
	for i in 14:
		var q := p + Vector2(13 * sin(i * 13.7), 8)
		var tip := p.lerp(q, clampf(14 * t - i, 0, 1))
		draw_line(p, tip, Color("8825de"), 10)
		draw_line(p, tip, LILAC, 3)
		p = q
		if t * 14 < i + 1:
			break
