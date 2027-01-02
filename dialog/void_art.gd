extends "chapter_art.gd"
## The tag and the three knocks pass from the guest's plate to his gauntlet.
const KNIGHT_PATH := "res://dialog/vn/void_knight.png"
const SCRIBE_PATH := "res://dialog/vn/pact_scribe.png"
const FOLIO_PATH := "res://dialog/vn/pact_folio.png"
# Each side of a pose has different padding. Anchor the faces and the hem.
const WRITER_CELLS := [
	Rect2(42, 35, 554, 570), Rect2(638, 35, 554, 570),
	Rect2(21, 635, 602, 570), Rect2(627, 635, 602, 570)
]
const TAPS := [0.24, 0.58, 1.13, 1.92, 2.26, 2.81]
const DUSK := Color("100b23")
const LILAC := Color("d8aaff")
const INK := Color("6c281e")
const PAPER := Color("f3d8a3")
const HUES := [GOLD, CYAN, Color("ff8ba0"), LILAC]
const DIRECTIONS := [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]
const COMBAT := preload("res://levels/level_1/basement_expansion/void_combat.png")
const SLIME := preload("res://assets/monsters/boss_demon_slime_FREE_v1.0/individual sprites/01_demon_idle/demon_idle_1.png")


func _draw() -> void:
	match shot:
		"fourth_plate":
			_place_settings()
			_tag(Vector2(399, 105), 1.5, false)
			_ring(Vector2(399, 100), fmod(clock, 2.0), GOLD)
		"threshold", "landing", "confess", "vow", "snap", "absorb", "scribe":
			_garden_night()
		"echo", "snatch":
			_entrance()
		"roll", "register", "blank_tag", "cut", "stamp", "stairs", "masks", "empty_armor", "lost_name", "answer", "fourth_seal", "ruin":
			_depths()
		"forest_call":
			_background(FOREST)
			_draw_sign()
			_shade(0.39)
			var t := smoothstep(0, 4.6, elapsed)
			_hero(80 + t * 242, 2 + int(clock * 9) % 6 if t < 1 else 0, 1, 135 + pow(smoothstep(4.8, 5.6, elapsed), 2) * 110)
			for i in 4:
				_ring(Vector2(327, 153), elapsed - i * 0.9, CYAN)
			draw_rect(Rect2(252, 144, 139, 16), DUSK)
		"reverse", "folio", "palm":
			_page()
		"blackout":
			draw_rect(Rect2(0, 0, 480, 160), Color.BLACK)
			_ring(Vector2(240, 80), elapsed - 0.55, Color("6b5f88"))
	if shot != "blackout":
		for i in 41:
			var p := Vector2(fposmod(i * 79.4 + 6 * sin(i + clock), 480), fposmod(51 * i - clock * (3 + i % 7), 160))
			draw_rect(Rect2(p.floor(), Vector2.ONE * (i % 2 + 1)), Color(GOLD, 0.27 + sin(i + clock) * 0.24))


func _shade(alpha: float) -> void:
	draw_rect(Rect2(0, 0, 480, 160), Color(DUSK, alpha))


func _tag(at: Vector2, scale_factor: float, marked: bool) -> void:
	draw_set_transform(at.round(), 0, Vector2.ONE * scale_factor)
	draw_rect(Rect2(-8, -11, 16, 23), Color("562844"))
	draw_rect(Rect2(-7, -10, 14, 20), GOLD)
	draw_rect(Rect2(-5, -8, 10, 16), Color("bc6543"))
	draw_circle(Vector2(0, -7), 1.5, DUSK)
	if marked:
		for j in 3:
			draw_rect(Rect2(-3, -3 + j * 3, 6 - j, 1), PAPER)
	draw_set_transform(Vector2.ZERO, 0)


func _entrance() -> void:
	_sealed_door()
	_shade(0.17)
	var dash := shot == "snatch"
	var move := smoothstep(0.0, 0.72, elapsed) if dash else 0.0
	var drag := smoothstep(0.72, 1.35, elapsed) if dash else 0.0
	var hero_x := 226 + 65 * drag
	_hero(hero_x, 10 if drag > 0 else 0, 0 if dash else 1, 141 + 108 * drag * drag)
	_book(159 + 106 * drag, 66 + 157 * drag)
	var seal := Vector2(342, 76)
	for i in 3:
		var pos: Vector2 = seal + DIRECTIONS[i] * 31.0
		_mark(pos, i, 8)
	if not dash:
		_ring(seal, fmod(elapsed, 1.6), LILAC)
		return
	var at := Vector2(511, 122).lerp(Vector2(260, 85), move) + Vector2.DOWN * (140 * drag)
	for i in 18:
		var spark := at + Vector2(i * 8, 25 * sin(i + clock * 4))
		draw_line(spark, spark + Vector2(48, 0), Color(LILAC, 0.4), 1.5)
	draw_texture_rect_region(_illustration(KNIGHT_PATH), Rect2(at - Vector2(100, 61), Vector2(200, 122)), Rect2(538, 90, 690, 424))
	_shade(smoothstep(0.83, 1.4, elapsed))


func _depths() -> void:
	var hall := shot in ["roll", "register", "blank_tag"]
	var source := Rect2(0, 423, 1254, 402) if hall else Rect2(0, 834, 1254, 419)
	draw_texture_rect_region(_illustration(HALLS_PATH), Rect2(0, 0, 480, 160), source)
	_shade(0.26 if hall else 0.36)
	var center := Vector2(320, 81)
	var walking := shot == "stairs"
	if walking:
		for i in 12:
			draw_rect(Rect2(83 + i * 25, 140 - i * 9, 25, 128), Color("402c61"))
			draw_rect(Rect2(83 + i * 25, 140 - i * 9, 25, 3), LILAC)
		for i in 9:
			draw_circle(Vector2(376, 22), 97 - i * 10, Color(CYAN, 0.12))
		var d := smoothstep(0, 2.7, elapsed)
		_hero(97 + d * 247, 2 + int(clock * 9) % 6, 1, 140 - d * 90)
		_book(60 + d * 245, 80 - d * 54)
		return
	if shot == "ruin":
		var fall := smoothstep(0.1, 3.7, elapsed)
		for i in 32:
			var block := Vector2(i * 73 % 480, fposmod(i * 41 + elapsed * (79 + i * 3), 208) - 42)
			draw_rect(Rect2(block, Vector2(12 + i % 18, 6 + i % 13)), Color("50365e"))
		draw_circle(Vector2(183, 132), 85 * fall, Color("24adbf"))
		_ring(Vector2(183, 132), fmod(clock, 1.0), CYAN)
		var drop := 120 * pow(smoothstep(2.65, 3.75, elapsed), 2)
		_hero(141 + fall * 35, 10, 1, 133 + drop)
		_book(217, 76 + drop)
		_shade(smoothstep(3.6, 4.1, elapsed))
		return
	_hero(101)
	if shot in ["cut", "stamp"]:
		for i in 12:
			var a := Vector2(264, 133) + Vector2(111 * cos(i * PI / 6), 17 * sin(i * PI / 6))
			draw_line(a, Vector2(264, 133), Color("c483d7"), 1)
		_sheet(GUARD, 5, 1, int(clock * 6) % 5, center + Vector2(8 * sin(clock * 2), 3 * sin(clock * 5)), 180, true)
		if shot == "cut":
			var cut := fmod(clock, 2.15)
			_book(170, 62)
			if cut < 0.66:
				draw_line(Vector2(341, -8), Vector2(120, 151), Color("fb90ef"), 9 * (1 - cut))
				draw_line(Vector2(341, -8), Vector2(120, 151), Color.WHITE, 2)
		else:
			var t := smoothstep(0.14, 0.74, elapsed)
			_book(179 + 74 * t, 53 + 72 * t)
			_ring(Vector2(252, 128), elapsed - 0.74, GOLD)
		return
	if shot == "masks":
		var progress := fmod(elapsed, 2.2)
		var point := Vector2(309 + 77 * sin(floor(elapsed / 2.2) * 5), 77)
		_shade(0.65)
		var region := Rect2(850, 836, 398, 376)
		if progress >= 0.56:
			region = Rect2(416, 836, 398, 376)
		if progress >= 0.88:
			region = Rect2(4, 410, 381, 376)
		if progress >= 1.6:
			region = Rect2(386, 405, 457, 376)
		var dims := (region.size * 0.36).round()
		draw_texture_rect_region(COMBAT, Rect2((point - dims / 2).round(), dims), region)
		_ring(point, progress - 0.85, LILAC)
		_book(163, 52)
		return
	if shot in ["roll", "register"]:
		var lower := smoothstep(3.6, 5.0, elapsed) if shot == "register" else 0.0
		for i in 6:
			draw_circle(center, 66 - i * 8, Color(LILAC, 0.07))
		_sheet(SLIME, 1, 1, 0, center + Vector2(4 * sin(clock * 2), 28 * lower - 4 + 3 * sin(clock * 5)), 285, true)
		_tag(Vector2(278, 89 + lower * 33), 2, true)
	else:
		var fade := smoothstep(0, 1.8, elapsed) if shot == "fourth_seal" else 0.0
		var pose := 0 if shot == "blank_tag" or (shot == "empty_armor" and elapsed < 1.85) else 2
		if shot == "fourth_seal" or (shot == "answer" and elapsed >= 1.88):
			pose = 3
		var rect := Rect2(320, 81, 0, 0)
		var source_pose := Rect2(112, 38, 425, 565)
		if pose == 0:
			rect = Rect2(277, 12, 100, 133)
		else:
			source_pose = Rect2(18, 648, 593, 570) if pose == 2 else Rect2(636, 648, 593, 570)
			rect = Rect2(257, 19, 134, 129)
		rect.position.y += roundf(1.4 * sin(clock * 2))
		draw_texture_rect_region(_illustration(KNIGHT_PATH), rect, source_pose, Color(1, 1, 1, 1 - fade))
		if shot in ["blank_tag", "lost_name"]:
			_shade(0.45)
			var tag := Vector2(239, 77 + 2 * sin(clock * 3))
			draw_line(Vector2(227, 0), tag, GOLD, 2)
			draw_line(Vector2(252, 0), tag, GOLD, 2)
			_tag(tag, 3.6, false)
		if shot == "fourth_seal":
			_mark(center.lerp(Vector2(171, 72), fade), 3, 14)
	_book(171, 72, 73)
	if shot == "answer":
		for i in TAPS.size():
			_ring(Vector2(171, 72) if i < 3 else Vector2(316, 98), elapsed - TAPS[i], CYAN if i < 3 else GOLD)


func _mark(at: Vector2, index: int, radius: float) -> void:
	var hue: Color = HUES[index]
	draw_circle(at, radius + 3, Color("391c35"))
	draw_circle(at, radius + 1, hue)
	draw_circle(at, radius - 1, DUSK)
	match index:
		0:
			draw_polyline(PackedVector2Array([at + Vector2.UP * radius * 0.76, at, at + Vector2(0.51, 0.21) * radius]), hue, 2)
		1:
			for side in [-1, 1]:
				draw_circle(at + Vector2(side * radius * 0.32, 0), radius * 0.39, hue, false, 1.5)
		2:
			for i in 2:
				var p := at + Vector2.DOWN * (i * 5 - 4)
				draw_polyline(PackedVector2Array([p + Vector2(-5, -1), p + Vector2(0, 3), p + Vector2(5, -1)]), hue, 2)
		3:
			draw_circle(at, radius * 0.63, hue)
			draw_circle(at + Vector2(2, -2), radius * 0.58, DUSK)


func _page() -> void:
	_background(_illustration(GARDEN_PATH) if shot != "reverse" else CRYPT)
	_shade(0.68)
	draw_texture_rect(_illustration(FOLIO_PATH), Rect2(29, -6, 422, 187), false)
	var center := Vector2(148, 76)
	for r in [38, 44, 48]:
		draw_arc(center, r, 0, TAU, 48, Color("b1794c"), 1)
	for i in 4:
		var pos: Vector2 = center + DIRECTIONS[i] * 44.0
		draw_line(center, pos, Color("ba855a"), 1)
		if i < 3 or shot != "reverse":
			_mark(pos, i, 12)
			_ring(pos, elapsed - 0.24 * i, INK)
	if shot == "reverse":
		var route := [Vector2(274, 53), Vector2(309, 53), Vector2(309, 97), Vector2(368, 97), Vector2(368, 43), Vector2(396, 43)]
		for i in range(1, route.size()):
			var p: Vector2 = route[i - 1]
			var q := p.lerp(route[i], smoothstep(0.4 * i, 0.4 * i + 0.5, elapsed))
			draw_line(p, q, INK, 3)
			draw_circle(p, 4, INK)
		draw_circle(Vector2(372, 86), 12, Color("ab2947a3"))
		draw_arc(Vector2(367, 87), 31, 0, TAU * smoothstep(2, 4, elapsed), 42, Color("50517b"), 2)
		return
	draw_string(FONT, Vector2(259, 48), "THẦN LỰC", HORIZONTAL_ALIGNMENT_CENTER, 154, 13, INK)
	for i in 5:
		draw_line(Vector2(273, 63 + i * 14), Vector2(399, 63 + i * 14), Color("ac755b71"))
	if shot == "palm":
		var a := smoothstep(0, 0.94, elapsed)
		var ink := Color(INK, a)
		draw_circle(center + Vector2.DOWN * 6, 12, ink)
		for i in 4:
			var p := center + Vector2(6 * i - 9, 1)
			draw_line(p, p + Vector2(i * 1.2 - 1.8, -23 + 3 * absi(i - 1)), ink, 4)
		draw_line(center + Vector2(8, 7), center + Vector2(19, -6), ink, 5)
		var reveal := Color(INK, smoothstep(0.7, 1.45, elapsed))
		draw_string(FONT, Vector2(257, 88), "Linh hồn con người", HORIZONTAL_ALIGNMENT_CENTER, 158, 13, reveal)
		draw_string(FONT, Vector2(257, 114), "The Unknown", HORIZONTAL_ALIGNMENT_CENTER, 158, 12, reveal)


func _garden_night() -> void:
	_background(_illustration(GARDEN_PATH))
	var late := shot in ["snap", "absorb", "scribe"]
	_shade(0.74 if late else 0.36)
	var t := smoothstep(0, 0.77, elapsed)
	if shot == "threshold":
		_icon(GREENS, 105, 132, 57)
		var gate := Vector2(337, 84)
		draw_circle(gate, 62, DUSK)
		for i in 3:
			draw_arc(gate, 53 + i * 5, clock * (i + 1), clock * (i + 1) + 4.5, 47, LILAC, 2)
			_mark(gate + DIRECTIONS[i] * 53, i, 8)
		_ring(gate, fmod(elapsed, 1.3), LILAC)
		_hero(148)
		_book(225, 67)
		return
	_icon(GREENS, 62, 136, 51)
	_shovel(423, 113, 80)
	if shot == "landing":
		_hero(129, 10 if t < 1 else 0, 1, 137 - 160 * (1 - t * t))
		_book(264, 66 - 145 * (1 - t))
		_ring(Vector2(132, 132), elapsed - 0.77, CYAN)
		return
	_hero(117 - 13 * t if late else 117, 0)
	if not late:
		var tremble := 2 * sin(21 * clock) if shot == "vow" else 0.0
		_book(272 + tremble, 84 + 11 * sin(0.88 * elapsed), 112)
		var p := Vector2(272, 88 + 11 * sin(0.88 * elapsed))
		draw_line(p, p + Vector2(6, 10), DUSK, 2)
		draw_line(p + Vector2(6, 10), p + Vector2(-3, 17), DUSK, 2)
		return
	var center := Vector2(302, 78)
	var rise := smoothstep(1.95, 3.6, elapsed) if shot == "absorb" else (1.0 if shot == "scribe" else 0.0)
	if shot == "snap":
		_book(272 + 30 * t, 84 - 6 * t, 112 - 50 * t)
		_ring(center, elapsed - 0.72, GOLD)
	elif rise < 0.99:
		_book(302, 78, 62 * (1 - rise))
	for i in 4:
		var pull := smoothstep(0.45 + i * 0.48, 1.45 + i * 0.48, elapsed)
		if shot == "snap":
			pull = 1 - smoothstep(0.68, 1.4, elapsed)
		if shot == "scribe":
			pull = 1
		if pull < 1:
			var axis: Vector2 = DIRECTIONS[i].rotated(PI * 2 * pull)
			var p := center + axis * 61 * (1 - pull)
			draw_line(center, p, Color(HUES[i], 0.6), 2)
			_mark(p, i, 10)
		if shot == "absorb":
			_ring(center, elapsed - 1.45 - 0.48 * i, HUES[i])
	if rise > 0:
		_writer(center, rise)


func _writer(at: Vector2, rise: float) -> void:
	# Gold bindings become the collar and the four clasps of the pact.
	draw_set_transform(at + Vector2(0, 78 * (1 - rise) + roundf(sin(clock * 2) * 2)), 0, Vector2.ONE)
	for i in 3:
		draw_arc(Vector2.ZERO, 61 + i * 7, clock * 0.5 + i * 2, clock * 0.5 + i * 2 + 1.84, 32, GOLD, 2)
	for i in 28:
		var p := Vector2.UP.rotated(i * TAU / 28 + clock * 0.32)
		draw_line(p * 62, p * (69 if i % 2 else 73), LILAC, 2)
	var frame := 0
	if rise > 0.38:
		frame = 1
	if rise >= 0.92:
		frame = 2 + int(elapsed * 2.0) % 2
	var cell: Rect2 = WRITER_CELLS[frame]
	var dims := (cell.size * 0.25).round()
	var center := Vector2(1, 1) if frame == 0 else Vector2(0, 0)
	draw_texture_rect_region(_illustration(SCRIBE_PATH), Rect2(center - (dims / 2).round(), dims), cell, Color(1, 1, 1, smoothstep(0, 0.42, rise)))
	for i in 4:
		var p: Vector2 = Vector2.UP.rotated(clock * 0.6 + i * PI / 2) * Vector2(88, 56)
		draw_circle(p, 4, DUSK)
		draw_circle(p, 2.5, HUES[i])
	draw_set_transform(Vector2.ZERO, 0)
