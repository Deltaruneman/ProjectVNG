extends "res://dialog/story_sprites.gd"
## 480 × 160 pixel stage. The film owns both clocks, including across subtitle changes.
const HALLS_PATH := "res://dialog/vn/void_halls.png"
const GUARD := preload("res://assets/monsters/undead/Undead executioner puppet/png/idle.png")
const SCYTHE := preload("res://assets/monsters/Bringer-Of-Death/SpriteSheet/Bringer-of-Death-SpritSheet.png")
const NIGHT := preload("res://assets/monsters/NightBorne/NightBorne.png")
const FALLEN := preload("res://assets/monsters/undead/Undead executioner puppet/png/death.png")
const BONE := preload("res://assets/monsters/skeleton/Fantasy Skeleton Enemies/Skeleton Warrior.png")
const MAGE_PATH := "res://assets/monsters/necromancer/Necromancer_creativekind-Sheet.png"
const SKY_PATH := "res://levels/level_1/space_castle/space_horizons.png"
const ORBIT_PATH := "res://levels/level_1/orbit_art/orbit_boss.png"
const RELICS := preload("res://levels/level_1/orbit_art/relics.png")
const CORE := preload("res://assets/ui/divine_powers/core_of_cronos.png")
const GOLD := Color("ffda84")
const CYAN := Color("94f7ff")
var shot := ""
var clock := 0.0
var speaking := false
var pages := Mentor.frames()


func show_frame(seconds: float, shot_seconds: float) -> void:
	clock = seconds
	elapsed = shot_seconds
	if shot == "first_light":
		# Start after the four-second transfer, even if the reader clicked ahead.
		_released_at = 4.0
		elapsed += _released_at
	queue_redraw()


func _draw() -> void:
	match shot:
		"waking", "first_meeting", "first_magic", "first_light":
			var scene := 6 if shot == "waking" else (7 if shot == "first_meeting" else 8)
			_basement(scene, smoothstep(0.0, 0.7, elapsed))
		"garden_memory":
			_background(_illustration(GARDEN_PATH))
		"guard", "scythe", "night":
			_background(CRYPT if shot == "guard" else _illustration(SUMMIT_PATH))
			_hero(108)
			_book(47, 63)
			var x := 377.0 - 66.0 * smoothstep(0, 1.12, elapsed)
			_shadow(x, 137, 52)
			match shot:
				"guard": _sheet(GUARD, 5, 1, int(clock * 7) % 5, Vector2(x, 68), 181, true)
				"scythe":
					_shovel(397, 95, 86)
					_sheet(SCYTHE, 8, 6, int(clock * 8) % 8, Vector2(x, 74), 240)
				"night": _sheet(NIGHT, 23, 5, int(clock * 8) % 9, Vector2(x, 63), 211, true)
		"knock", "ladder", "brothers", "dodge", "mage", "stone", "web":
			_crypt()
		"fairy", "beam":
			_basement(9 if shot == "fairy" else 11, smoothstep(0, 0.65, elapsed))
		"cabbage", "garden", "bread":
			_garden_scene()
		"table", "still", "watch", "lift":
			_place_settings()
		"pull", "latch":
			_castle(22 if shot == "pull" else 23, smoothstep(0, 1.1 if shot == "pull" else 0.33, elapsed))
		"hinge", "blueprint":
			_castle(26 if shot == "hinge" else 28, smoothstep(0, 1.0, elapsed))
			if shot == "blueprint":
				_ring(Vector2(373, 51), fmod(elapsed, 1.3), GOLD)
		"bridge", "reach", "stop", "release":
			_minute()
		"lever", "loop", "close", "core":
			_memory()
		"chalk", "hold", "tremor", "bell", "open_hand", "relief", "promise", "return":
			_sanctum()
		"bearers":
			_bearers()
		"orbit", "wall":
			_orbit()
	for i in 34:
		var at := Vector2(fposmod(i * 137.1 + clock * (3 + i % 4), 480), 159 - fposmod(i * 49.5 + clock * (3 + i % 6), 160))
		draw_rect(Rect2(at.floor(), Vector2.ONE * (1 + i % 2)), Color(GOLD, 0.32 + sin(clock * 2 + i) * 0.22))


func _book(x: float, y: float, width := 60.0) -> void:
	var pose: int = Mentor.SPEAK[int(clock * 7) % 6] if speaking else Mentor.flight_pose(clock)
	_icon(pages[pose], x, y + Mentor.lift(clock) * 4, width)


func _ring(origin: Vector2, age: float, color: Color) -> void:
	if age < 0 or age > 1:
		return
	draw_arc(origin, 5 + 35 * age, 0, TAU, 40, Color(color, 1 - age), 2)


func _sheet(tex: Texture2D, columns: int, rows: int, index: int, center: Vector2, span: float, flip := false) -> void:
	var cell := tex.get_size() / Vector2(columns, rows)
	var dims := cell * (span / cell.x)
	var src := Rect2(Vector2(index % columns, floori(float(index) / columns)) * cell, cell)
	draw_texture_rect_region(tex, Rect2((center - dims / 2).round(), Vector2(-dims.x if flip else dims.x, dims.y)), src)


func _sealed_door() -> void:
	draw_texture_rect_region(_illustration(HALLS_PATH), Rect2(0, 0, 480, 160), Rect2(0, 0, 1254, 415))


func _crypt() -> void:
	_background(CRYPT)
	var walk := smoothstep(0, 1.65, elapsed)
	var idle := int(clock * 7) % 8
	match shot:
		"knock":
			_hero(112)
			_book(194, 80, 77)
			_sheet(FALLEN, 10, 2, mini(9, int(elapsed * 5)), Vector2(350, 102), 170, true)
			# A gauntlet taps once after the two beats from the book.
			var finger := Vector2(309, 128 - 8 * sin(PI * smoothstep(1.45, 1.74, elapsed)))
			draw_line(Vector2(348, 126), finger, Color("44394f"), 10)
			for i in 3:
				draw_line(finger + Vector2(1, i * 3 - 4), finger + Vector2(14 - i * 2, i * 3 - 5), Color("d3c4ac"), 2)
			for at in [0.4, 0.82]:
				_ring(Vector2(197, 85), elapsed - at, CYAN)
			_ring(Vector2(312, 128), elapsed - 1.74, GOLD)
			if elapsed > 1.72 and elapsed < 2.27:
				_notice(119, 44)
		"ladder":
			for i in 7:
				draw_rect(Rect2(260 + i * 16, 106 + i * 8, 22, 5), GOLD)
				_ring(Vector2(270 + i * 16, 103 + i * 8), elapsed - i * 0.23, GOLD)
			_hero(112 + 138 * walk, 2 + idle % 6 if walk < 1 else 0)
			_book(186 + 126 * walk, 72)
		"brothers":
			_hero(90)
			_sheet(BONE, 13, 5, idle, Vector2(255, 68), 170)
			_sheet(BONE, 13, 5, (idle + 3) % 8, Vector2(325, 68), 170, true)
			var hand := Vector2(274, 95).lerp(Vector2(313, 68), sin(PI * walk))
			draw_line(Vector2(268, 94), hand, Color("ecdbbe"), 4)
			_ring(Vector2(312, 69), elapsed - 0.79, GOLD)
		"dodge", "mage":
			_sheet(_illustration(MAGE_PATH), 17, 7, idle, Vector2(352, 56), 265, true)
			var jump := smoothstep(0.15, 0.78, elapsed) if shot == "dodge" else 1.0
			_hero(215 - jump * 113, 10 if jump < 1 else 0, 1, 137 - 17 * sin(jump * PI))
			_book(164, 54)
			if shot == "dodge":
				var end := Vector2(331, 66).lerp(Vector2(179, 172), smoothstep(0.17, 0.63, elapsed))
				for width in [18, 8, 3]:
					draw_line(Vector2(331, 66), end, Color(Color("ce7eff") if width > 3 else Color.WHITE, (1 - jump * 0.7) * (0.3 if width == 18 else 1.0)), width)
				_ring(Vector2(211, 140), elapsed - 0.55, CYAN)
		"stone", "web":
			_sealed_door()
			var x := 342.0
			if shot == "web":
				var center := Vector2(x, 85)
				for i in 10:
					draw_line(center, center + Vector2.RIGHT.rotated(i * TAU / 10) * 65, Color("b2aacc"), 1)
				for r in [14, 25, 39, 49]:
					draw_arc(center, r, 0, TAU, 11, Color("cbc3ed"), 1)
				_ring(center, fmod(elapsed, 1.4), CYAN)
			_hero(118 + walk * 62, 2 + idle % 6 if walk < 1 else 0)
			_book(229, 54)


func _garden_scene() -> void:
	_background(_illustration(GARDEN_PATH))
	var t := smoothstep(0, 0.96, elapsed)
	var moving := shot == "cabbage" and t < 1.0
	var x := 140.0 if not moving else 50 + 90 * t
	_icon(GREENS, 171, 130, 48)
	_hero(x, 2 + int(clock * 11) % 6 if moving else 0, 1, 137 - 6 * sin(PI * t))
	_shadow(342, 136)
	_sheet(GARDENER, int(GARDENER.get_width() / 48), int(GARDENER.get_height() / 48), 0, Vector2(342, 93 + 2 * sin(clock * 3)), 144)
	_icon(CAN, 296, 101 + 4 * cos(clock * 3), 56, true)
	for i in 6:
		var flow := fmod(clock * 1.7 + i * 0.16, 1.0)
		draw_circle(Vector2(277 - flow * 26, 92 + 46 * flow * flow), 2, CYAN)
	_book(226, 69, 69)
	if shot == "cabbage" and t == 1:
		_notice(333, 52)
	if shot == "bread":
		var bun := Vector2(164, 105).lerp(Vector2(225, 61 + Mentor.lift(clock) * 4), t) + Vector2.UP * sin(t * PI) * 32
		draw_rect(Rect2(bun - Vector2(14, 5), Vector2(28, 10)), Color("a0562d"))
		draw_rect(Rect2(bun - Vector2(12, 8), Vector2(24, 11)), Color("e99a51"))
		for dx in [-6, 0, 6]:
			draw_line(bun + Vector2(dx, -7), bun + Vector2(dx + 4, -2), Color("ffe4a2"), 2)


func _place_settings() -> void:
	_background(_illustration(GARDEN_PATH))
	draw_rect(Rect2(0, 0, 480, 160), Color("1812248c"))
	for i in 5:
		draw_rect(Rect2(21, 52 + 19 * i, 438, 18), Color("9b563a") if i % 2 == 0 else Color("a56340"))
		draw_line(Vector2(22, 52 + 19 * i), Vector2(456, 52 + 19 * i), Color("da935c"), 2)
	for i in 4:
		var at := Vector2(84 + i * 105, 100)
		for r in [43, 39, 34, 31]:
			draw_circle(at, r, Color("583046") if r == 43 else Color("e1a45c") if r == 34 else Color("ffe4b3"))
		match i:
			0:
				draw_circle(at, 25, Color("713d37"))
				draw_circle(at, 22, Color("ffe5a0"))
				var angle := floorf(elapsed * 2) * PI / 6 if shot == "watch" else 0.0
				draw_line(at, at + Vector2.UP.rotated(angle) * 19, Color("552848"), 3)
				draw_line(at, at + Vector2.LEFT * 12, Color("552848"), 4)
				draw_circle(at, 3, Color("b34731"))
			1:
				draw_line(at + Vector2(-11, 19), at + Vector2(9, -9), Color("7184a1"), 5)
				draw_circle(at + Vector2(10, -11), 10, Color("8294ae"))
				draw_circle(at + Vector2(9, -13), 7, Color("dbe7ed"))
			2:
				var lift := smoothstep(0.44, 2.45, elapsed) if shot == "lift" else 0.0
				draw_circle(at, 12 - lift * 9, Color("57374a66"))
				var rock := at + Vector2.UP * (4 + 114 * lift)
				draw_colored_polygon(PackedVector2Array([rock+Vector2(-17,5),rock+Vector2(-10,-10),rock+Vector2(9,-13),rock+Vector2(18,4),rock+Vector2(8,12),rock+Vector2(-9,11)]), Color("4d4662"))
				draw_line(rock + Vector2(-9,-7), rock + Vector2(7,-10), Color("afa4b4"), 4)
			3:
				draw_arc(at + Vector2(0, -10), 15, 0, TAU, 16, Color("866044"), 2)
				draw_rect(Rect2(at - Vector2(13, 10), Vector2(26, 32)), Color("8c5740"))
				draw_rect(Rect2(at - Vector2(10, 7), Vector2(20, 26)), Color("d7a275"))
				draw_circle(at + Vector2.UP * 3, 3, Color("6a4b51"))
		if shot == "table":
			_ring(at, elapsed - i * 0.54, GOLD)
	_book(241 + 120 * sin(elapsed * 0.74), 24, 50)


func _minute() -> void:
	_background(_illustration(SUMMIT_PATH))
	var finish := shot == "release"
	var passage := fmod(elapsed, 2.75)
	var center := Vector2(335, 79)
	var hand := -0.9 + (elapsed * 0.55 if finish else 0.86 * smoothstep(0, 2.35, passage))
	if shot == "stop":
		hand = -0.04
	for i in 60:
		var dir := Vector2.UP.rotated(i * TAU / 60)
		draw_line(center + dir * (59 if i % 5 == 0 else 65), center + dir * 68, GOLD, 3 if i % 5 == 0 else 1)
	draw_arc(center, 71, 0, TAU, 64, Color("ffe0a288"), 2)
	draw_line(center, center + Vector2.UP.rotated(hand) * 62, GOLD, 3)
	for i in 11:
		var x := 38 + 22 * i
		draw_rect(Rect2(x, 141, 20, 7), Color("ecbc7588"))
		if shot == "bridge":
			var alpha := clampf(1 - absf(passage * 5 - i) * 0.42, 0, 1)
			draw_rect(Rect2(x, 130 + i % 2 * 4, 11, 6), Color(GOLD, alpha))
	var step := smoothstep(0, 1.24, elapsed) if shot == "reach" else (0.0 if shot == "bridge" else 1.0)
	_hero(108 + 92 * step, 2 + int(clock * 10) % 6 if step > 0 and step < 1 else 0)
	_book(49 + 83 * step, 69)
	var frame := 4 + mini(3, int(elapsed * 1.25)) if finish else int(clock * 4) % 4
	draw_texture_rect_region(CLOCK, Rect2(222, -34, 226, 226), Rect2(frame * 96, 0, 96, 96), Color(Color.WHITE, 1 - smoothstep(2, 4.9, elapsed) if finish else 1.0))
	var dial := Vector2(334, 84)
	draw_line(dial, dial + Vector2.UP.rotated(hand) * 20, GOLD, 3)
	draw_circle(dial, 3.0, Color("fff5cc"))
	if shot == "stop" or finish:
		var age := elapsed if shot == "stop" else elapsed - 1.65
		_ring(center, age, GOLD)
		_ring(center, age - 0.27, GOLD)


func _memory() -> void:
	if shot == "loop":
		var cycle := fmod(elapsed, 2.65)
		_background(FOREST)
		_draw_sign()
		var fall := smoothstep(1.87, 2.45, cycle)
		if cycle > 1.82:
			_draw_hole(fall)
		if fall < 1.0:
			_hero(72 + minf(1, cycle / 1.9) * 287, 2 + int(cycle * 10) % 6 if fall == 0 else 10, 1, 132 + 123 * fall * fall)
		draw_rect(Rect2(0, 0, 480, 160), Color("ffcd7055"))
		for i in range(0, 160, 4):
			draw_line(Vector2(0, i), Vector2(480, i), Color("2a214c33"), 1)
		draw_rect(Rect2(0, 0, 480, 160), Color(GOLD, smoothstep(2.32, 2.65, cycle)))
		return
	_background(_illustration(SUMMIT_PATH))
	var lift := smoothstep(0, 1.5, elapsed)
	_hero(148, 5 if lift < 1 else 0)
	_book(68 if shot != "core" else 279, 78, 80)
	if shot == "core":
		_ring(Vector2(279, 72), elapsed - 1.1, GOLD)
		_icon(CORE, 279, 32 + 37 * lift, 55 - 36 * lift)
		return
	var opening := lift if shot == "lever" else 1.0 - lift
	draw_rect(Rect2(210, 28, 175, 111), Color("281e34"))
	draw_texture_rect(FOREST, Rect2(216, 34, 163, 99), false)
	draw_rect(Rect2(216, 34, 163, 99 * (1 - opening)), Color("392b49"))
	for i in 4:
		var y := 27.0 + i * 24.0 - opening * 100
		draw_rect(Rect2(214, y, 167, 5), Color("ae7845"))
	draw_colored_polygon(PackedVector2Array([Vector2(221,133),Vector2(374,133),Vector2(427,160),Vector2(137,160)]), Color(GOLD, opening * 0.48))
	_shovel(206, 109 - 36 * opening, 101)


func _bearers() -> void:
	draw_texture_rect_region(_illustration(SKY_PATH), Rect2(0, 0, 480, 160), Rect2(0, 0, 1536, 510))
	draw_rect(Rect2(0, 0, 480, 160), Color("130d29bd"))
	# Light travels from four emblems to the people beneath them.
	for i in 4:
		var color: Color = [GOLD, CYAN, Color("ee95fc"), Color("ada6ee")][i]
		var t := smoothstep(i * 0.6, i * 0.6 + 2.45, elapsed)
		var foot := Vector2(93 + 98 * i, 141)
		var head := foot + Vector2.UP * (62 + int([0, 7, 4, 1][i]))
		var crest := foot + Vector2.UP * (110 - 64 * t)
		draw_line(crest, foot, Color(color, 0.18 + 0.12 * sin(elapsed * 3)), 33)
		draw_circle(head, 11, color.darkened(0.55))
		draw_rect(Rect2(head - Vector2(10, 5), Vector2(20, 14)), Color("241633"))
		for y in 14:
			var width := 17 + maxi(0, y - 6) * 2
			draw_rect(Rect2(head.x - width, head.y + 11 + y * 4, width * 2, 4), color.darkened(0.71 + y * 0.012))
			draw_rect(Rect2(head.x - width, head.y + 11 + y * 4, 2, 4), color)
		for side in [-1, 1]:
			var shoulder := head + Vector2(14 * side, 15)
			var palm := shoulder + Vector2(10 * side, -12 - 10 * t)
			draw_line(shoulder, palm, color.darkened(0.48), 8)
			draw_circle(palm, 4, color)
			draw_line(head + Vector2(0, 19), foot + Vector2(20 * side, 0), color.darkened(0.49), 2)
		draw_line(head + Vector2(-6, 0), head + Vector2(6, 0), color, 2)
		draw_arc(crest, 12, 0, TAU, 24, color, 2)
		for n in 4:
			var ray := Vector2.UP.rotated(n * PI / 2 + elapsed * 0.7)
			draw_line(crest + ray * 5, crest + ray * 16, color, 2)
		draw_circle(crest, 5, color)
		_ring(crest, elapsed - (i * 0.6 + 2.35), color)
		for j in 18:
			var p := Vector2(sin(j * 53.7 + elapsed) * 29, fposmod(elapsed * 24 + j * 23, 123))
			draw_rect(Rect2(foot - p, Vector2(2, 2)), Color(color, t * 0.8))


func _orbit() -> void:
	draw_texture_rect_region(_illustration(SKY_PATH), Rect2(0,0,480,160), Rect2(0,0,1536,510))
	var drift := smoothstep(0, 3.0, elapsed)
	for i in 5:
		var pos := Vector2(29 + 106 * i - 22 * drift, 65 + sin(clock + i * 3) * 9 + (i % 2) * 40)
		_sheet(RELICS, 2, 2, i % 2, pos, 77)
		draw_rect(Rect2(pos.x - 39, pos.y + 28, 78, 12), Color("473865"))
		draw_line(pos + Vector2(-39, 28), pos + Vector2(39, 28), GOLD, 2)
	draw_rect(Rect2(0, 137, 480, 23), Color("342648"))
	draw_line(Vector2(0, 137), Vector2(480, 137), GOLD, 2)
	var wall := shot == "wall"
	if wall:
		draw_rect(Rect2(312, 25, 168, 135), Color("48335b"))
		for row in 7:
			for col in 5:
				var brick := Vector2(314 + col * 37 - row % 2 * 14, 26 + 19 * row)
				draw_rect(Rect2(brick, Vector2(35, 17)), Color("584470") if (col + row) % 3 else Color("62497c"))
		draw_line(Vector2(312, 25), Vector2(480, 25), GOLD, 2)
		draw_line(Vector2(312, 25), Vector2(312, 137), Color("26203d"), 6)
		for i in 5:
			var y := 40.0 + 20 * i - fmod(clock * 15, 20.0)
			draw_polyline(PackedVector2Array([Vector2(306, y+5), Vector2(312, y), Vector2(318, y+5)]), CYAN, 2)
	_hero(118 + (110 * drift if wall else 0.0), 2 + int(clock * 10) % 6 if wall and drift < 1 else 0)
	_book(182 + (89 * drift if wall else 0.0), 62)
	for i in 15:
		var y := 139 - fmod(clock * (12 + 3 * (i % 5)) + i * 71, 162)
		draw_rect(Rect2(12 + 31 * i, y, 5 + i % 5, 4 + i % 4), Color("b499cc"))


func _sanctum() -> void:
	if shot == "relief":
		_bearers()
		_book(240, 102 - 23 * smoothstep(0.4, 1.75, elapsed), 80)
		return
	draw_texture_rect_region(_illustration(SKY_PATH), Rect2(0, 0, 480, 160), Rect2(0, 0, 1536, 510))
	var peace := shot in ["promise", "return"]
	var drop := 1.0 if peace or shot == "open_hand" else 0.0
	if shot == "bell":
		drop = pow(smoothstep(0.15, 1.4, elapsed), 2)
	# The toll coincides with the floating foundations settling.
	for i in 3:
		var base := Vector2(40 + i * 198, 55 + i % 2 * 16)
		var at := base.lerp(Vector2(base.x, 115), drop)
		_sheet(RELICS, 2, 2, 0, at, 72)
		draw_rect(Rect2(at + Vector2(-39, 29), Vector2(78, 12)), Color("392755"))
		draw_line(at + Vector2(-39, 29), at + Vector2(39, 29), GOLD, 2)
	draw_rect(Rect2(0, 139, 480, 21), Color("392548"))
	for x in range(0, 480, 24):
		draw_rect(Rect2(x, 141, 23, 8), Color("644775"))
	draw_line(Vector2(0, 139), Vector2(480, 139), GOLD, 2)
	var mark := smoothstep(0, 1.4, elapsed) if shot == "chalk" else 1.0
	draw_line(Vector2(193, 139), Vector2(193 + 24 * mark, 139 + 20 * mark), Color("ffefd9"), 4)
	var movement := smoothstep(0, 1.3, elapsed) if shot == "chalk" else 1.0
	_hero(84 + 65 * movement, 2 + int(clock * 10) % 6 if movement < 1 else 0)
	if peace:
		var distance := 60 * smoothstep(0, 2.0, elapsed) if shot == "return" else 0.0
		_book(232 + distance, 73, 86)
		for i in 3:
			var angle := i * TAU / 3 + elapsed
			var point := Vector2(232 + distance, 73) + Vector2(cos(angle) * 68, sin(angle) * 44)
			var hue: Color = [GOLD, CYAN, Color("ee9eff")][i]
			draw_circle(point, 9, Color(hue, 0.35))
			draw_circle(point, 5, hue)
			_ring(point, fmod(elapsed + i * 0.45, 1.6), hue)
		return
	_book(76, 64)
	var tremble := 2.0 * sin(41 * elapsed) if shot == "tremor" else 0.0
	var pose := 4 + int(clock * 5) % 4 if drop == 0 else int(clock * 4) % 4
	var center := Vector2(324 + tremble, 65 + 3 * sin(clock * 3))
	_sheet(_illustration(ORBIT_PATH), 4, 4, pose, center, 158)
	if shot == "open_hand":
		var t := smoothstep(3.55, 5.45, elapsed)
		var chalk := Vector2(280, 75).lerp(Vector2(174, 107), t) + Vector2.UP * 40 * sin(PI * t)
		draw_line(chalk - Vector2(5, -3), chalk + Vector2(5, -3), Color("ffeed9"), 5)
		_ring(chalk, elapsed - 5.45, GOLD)
	if shot == "bell":
		var bell := Vector2(216, 11 + 72 * drop)
		draw_line(Vector2(216, 0), bell, Color("533353"), 3)
		draw_circle(bell, 11, Color("df9743"))
		draw_rect(Rect2(bell - Vector2(11, 0), Vector2(22, 13)), Color("ce7d31"))
		draw_rect(Rect2(bell + Vector2(-15, 10), Vector2(30, 5)), GOLD)
		draw_circle(bell + Vector2(4 * sin(elapsed * 16), 17), 3, GOLD)
		_ring(bell, elapsed - 1.35, GOLD)
		_ring(bell, elapsed - 1.61, CYAN)
