extends "res://dialog/forest_opening.gd"

const CRYPT := preload("res://dialog/vn/crypt.png")
const GARDEN := preload("res://dialog/vn/garden.png")
const SUMMIT := preload("res://dialog/vn/summit.png")
const FAIRY := preload("res://assets/monsters/darkfairy/darkfairy_full_version/darkfairy_phase1/spritesheets/darkfairy_phase1_idle.png")
const CLOCK := preload("res://assets/bosses/chronos/chronos_body.png")
const GARDENER := preload("res://assets/monsters/mushroom/mushroom_sprite_sheet.png")
const SKELETON := preload("res://assets/monsters/skeleton/Fantasy Skeleton Enemies/Skeleton Warrior.png")
const BOOK := preload("res://dialog/portraits/mentor_book.tres")
const SHOVEL := preload("res://assets/vendor/free_pixel_farm_crops/icons/32px/x1/tools/shovel.png")
const CAN := preload("res://assets/vendor/free_pixel_farm_crops/icons/32px/x1/tools/watering_can.png")
const GREENS := preload("res://assets/vendor/free_pixel_farm_crops/icons/32px/x1/products/spinach.png")
const DAGGER := preload("res://assets/sprites/item/RavenmoreIconPack2023/RavenmoreIconPack2023/64/DaggerT1.png")

# The first five beats are the original forest walk. The rest follow vn_06–39.
func _process(delta: float) -> void:
	if beat < 5:
		super(delta)
	else:
		elapsed += delta
		queue_redraw()

func _draw() -> void:
	if beat < 5:
		super()
		return
	var zoom := minf(size.x / 480.0, size.y / 160.0)
	draw_set_transform(Vector2((size.x - 480 * zoom) / 2, 0), 0, Vector2.ONE * zoom)
	var n := beat + 1
	var t := smoothstep(0.0, 0.7, elapsed)
	if n <= 11:
		_basement(n, t)
	elif n <= 20:
		_garden(n, t)
	elif n <= 28:
		_castle(n, t)
	elif n <= 33:
		_summit(n, t)
	else:
		_escape(n, t)

func _background(tex: Texture2D) -> void:
	draw_texture_rect(tex, Rect2(0, 0, 480, 160), false)

func _icon(tex: Texture2D, x: float, y: float, width: float, flip := false) -> void:
	draw_texture_rect(tex, Rect2(x - width / 2, y - width / 2, -width if flip else width, width), false)

func _shadow(x: float, y: float, radius := 31) -> void:
	for i in 5:
		draw_rect(Rect2(x - radius + absi(2-i)*4, y-5+i*2, radius*2-absi(2-i)*8, 2), Color("170f2d88"))

func _hero(x: float, row := 0, face := 1, feet := 137.0, clip := 160.0) -> void:
	if clip == 160:
		_shadow(x, feet)
	var h := minf(64, 54 + (clip - feet) / 3)
	draw_texture_rect_region(HERO, Rect2(roundf(x)-96, feet-162, 192, h*3), Rect2(face*64, row*64, 64, h))

func _book(x: float, y: float, width := 60.0) -> void:
	_icon(BOOK, x, y + roundf(4*sin(4*elapsed)), width)

func _shovel(x: float, y: float, width := 78.0) -> void:
	_icon(SHOVEL, x, y, width)
	var mark := Vector2(x - width*0.18, y + width*0.18)
	draw_line(mark - Vector2(5,5), mark + Vector2(5,5), Color("ee3334"), 7)

func _notice(x: float, y: float) -> void:
	for i in 3:
		var direction := Vector2.UP.rotated((i-1)*0.64)
		draw_line(Vector2(x,y)+direction*7, Vector2(x,y)+direction*17, Color("fff38b"), 4)

func _basement(n: int, t: float) -> void:
	_background(CRYPT)
	var frame := int(elapsed * 10) % 8
	if n <= 8:
		_icon(DAGGER, 86, 129, 58)
		_hero(210, 35 if n == 6 else (24 if n == 7 else 0), 0 if n < 8 else 1)
		_book(140 if n != 7 else 140-52*t, 49)
		if n == 7:
			_notice(87, 98)
		if n == 8:
			var x := 447 - t*102
			_shadow(x, 137)
			draw_texture_rect_region(SKELETON, Rect2(x-110, -35, -192, 192), Rect2(frame*48, 0, 48, 48))
		return
	var fairy_x := 364.0 if n == 9 else 364-88*(t if n == 10 else 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(fairy_x-30,0),Vector2(fairy_x+30,0),Vector2(fairy_x+81,141),Vector2(fairy_x-81,141)]), Color("fff0b94d"))
	draw_texture_rect_region(FAIRY, Rect2(fairy_x-90, -32+4*sin(elapsed*4), -192, 192), Rect2(frame*64, 0, 64, 64))
	_hero(161 - (t*68 if n == 11 else 0.0), 5 if n == 11 and t < 1 else 0)
	_book(43, 24, 46)

func _garden(n: int, t: float) -> void:
	_background(GARDEN)
	var posing := n == 17 or n == 18
	var x := 125.0 if n < 15 else 163.0
	var row := 24 if n == 19 else (20 if posing else (10 if n == 16 else 0))
	_hero(x, row, 0 if n in [13,17,18,19] else 1)
	if n == 12:
		_icon(DAGGER, 170, 99+33*t, 58)
	if n == 13 or n == 18:
		_notice(125 if n == 13 else 344, 47)
	if n == 14:
		_notice(399, 51)
	if n >= 15:
		_book(65, 54, 76 if n == 19 else 60)
	if n == 17:
		for i in 12:
			var ray := Vector2.RIGHT.rotated(i*TAU/12)
			draw_line(Vector2(x,90)+ray*52, Vector2(x,90)+ray*(54+17*t), Color("fff59b"), 3)
	_shadow(350, 138)
	draw_texture_rect_region(GARDENER, Rect2(278, 21, 144, 144), Rect2(0, 0, 48, 48))
	if n < 15:
		_icon(GREENS, 311, 96 if n != 12 else 117-23*t, 55)
	else:
		var pouring := n < 18 or n == 20
		_icon(CAN, 298, 97 if pouring else 84, 56, true)
		if pouring:
			for i in 7:
				draw_rect(Rect2(267-i%3*5, 88+fmod(elapsed*76+i*8,53), 3, 5), Color("8beaff"))

func _castle(n: int, t: float) -> void:
	_background(CRYPT)
	var bottom := 37.0 if n < 23 else (37+96*t if n == 23 else 133.0)
	for x in range(248, 419, 21):
		draw_rect(Rect2(x,0,12,bottom), Color("19162e"))
		draw_rect(Rect2(x+2,0,4,bottom-2), Color("787496"))
	draw_rect(Rect2(245,bottom-15,186,14), Color("292337"))
	draw_rect(Rect2(245,bottom-14,186,3), Color("9289a6"))
	for x in range(256,420,21):
		draw_circle(Vector2(x,bottom-8), 3, Color("bdb8bc"))
	draw_rect(Rect2(243,bottom-13,43,9), Color("d69243"))
	if n <= 25:
		var reach := t if n == 22 else 0.0
		if n == 23:
			reach = 1.0 - t
		_hero(151 + 75*reach, 5 if n == 22 else 0, 0 if n == 24 else 1)
		var pull := 0.0 if n <= 22 else (t if n == 23 else 1.0)
		_shovel(292-86*pull, 85-22*t if n == 24 else 85, 105-27*pull)
		_book(63 if n < 25 else 261, 55)
		if n == 25:
			_notice(258, 111)
		return
	draw_rect(Rect2(29,125,53,14), Color("2a1f32"))
	draw_rect(Rect2(35,117,41,11), Color("ff5545"))
	_hero(135, 0, 0 if n == 26 else 1)
	if n == 26:
		_notice(55, 108)
	else:
		draw_rect(Rect2(208,25,192,111), Color("522934"))
		draw_rect(Rect2(212,29,184,103), Color("f0cd86"))
		draw_polyline(PackedVector2Array([Vector2(233,109),Vector2(233,50),Vector2(277,50),Vector2(277,104),Vector2(329,104),Vector2(329,53),Vector2(374,53)]), Color("925636"), 6)
		draw_circle(Vector2(233,109), 8, Color("bf3029"))
		draw_rect(Rect2(365,43,18,20), Color("593544"))
	_book(263 if n == 26 else 177, 47 if n != 28 else 47+33*t)

func _summit(n: int, t: float) -> void:
	_background(SUMMIT)
	var frame := int(elapsed * 4) % 4
	if n == 33:
		frame = 4 + int(t * 3)
	var x := 352.0 - (t*34 if n == 31 else 0.0)
	_shadow(x, 137, 68)
	draw_texture_rect_region(CLOCK, Rect2(x-144,-80,288,288), Rect2(frame*96,0,96,96))
	_hero(113 + (t*62 if n == 32 else 0.0), 5 if n == 32 else 0, 0 if n == 30 else 1)
	_book(49 if n != 32 else 49+174*t, 52)
	if n == 30:
		_notice(114, 43)
	if n in [31,32]:
		draw_line(Vector2(x,73), Vector2(x-91,43), Color("482439"), 10)
		draw_line(Vector2(x,73), Vector2(x-91,43), Color("ffdb69"), 5)

func _escape(n: int, t: float) -> void:
	if n <= 35:
		_background(CRYPT)
		draw_colored_polygon(PackedVector2Array([Vector2(173,0),Vector2(299,0),Vector2(390,151),Vector2(96,151)]), Color("ffe79e50"))
		draw_rect(Rect2(166,0,143,10+22*(1-t) if n == 34 else 10), Color("ffe895"))
		_hero(226, 10 if n == 34 else 0)
		_book(116,53)
		if n == 35:
			_shovel(278, 103-42*t)
		return
	_background(FOREST)
	_draw_sign()
	var open := 1.0 if n <= 37 else (1-t if n == 38 else t)
	var center := Vector2(352,113)
	draw_circle(center+Vector2(0,4), 39, Color("35212e"))
	draw_circle(center, 38, Color("15101e"))
	var lid := center+Vector2(55,-50)*open
	draw_circle(lid, 41, Color("231c30"))
	draw_circle(lid, 37, Color("676379"))
	draw_circle(lid, 31, Color("39394c"))
	for i in range(-18,19,9):
		draw_line(lid+Vector2(i,-21), lid+Vector2(i,21),Color("202235"),4)
	if n >= 37:
		var message := "ĐI VÒNG CŨNG TÉ"
		if n == 37:
			message = message.left(int(message.length()*t))
		draw_string(FONT, Vector2(135,151), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("502826"))
	if n == 36:
		_hero(339, 0, 0, 184-51*t, 144)
		_shovel(402,104)
	elif n == 37:
		_hero(108, 24)
		_shovel(402,104)
	else:
		_hero(85 if n == 38 else 254, 0 if n == 38 else 5, 1, 130)
		_shovel(128 if n == 38 else 299, 90 if n == 38 else 105-16*t)
		if n == 38:
			_notice(352, 77)
		else:
			_book(351,122-38*t)
