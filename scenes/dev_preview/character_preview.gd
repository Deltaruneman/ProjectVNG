extends Node2D
## Scene tạm để xem thử 8 nhân vật (4 hệ x mốc 2/3). Có thể xóa cả thư mục scenes/dev_preview.
## Phím: 1/2/3 = trước/ngang/sau, V = đổi góc nhìn, Space = đổi nền (tối/sáng/xanh lá), Esc = thoát.

const ELEMS := [["fire", "Hỏa"], ["wind", "Phong"], ["lightning", "Lôi"], ["ice", "Băng"]]
const TIERS := [2, 3]
const CELL := 64
const BACKGROUNDS := [Color("222642"), Color("78aa5a"), Color("3a3048")]
const VIEW_NAMES := ["trước", "ngang", "sau"]

var _sprites: Array[Sprite2D] = []
var _bg: ColorRect
var _bg_index := 0
var _view := 0
var _help: Label

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg = ColorRect.new()
	_bg.size = Vector2(480, 270)
	_bg.color = BACKGROUNDS[0]
	_bg.z_index = -10
	add_child(_bg)
	_help = Label.new()
	_help.position = Vector2(6, 4)
	_help.add_theme_font_size_override("font_size", 8)
	add_child(_help)
	for e in ELEMS.size():
		for t in TIERS.size():
			var path := "res://scenes/dev_preview/tex/%s_t%d.png" % [ELEMS[e][0], TIERS[t]]
			var tex := load(path) as Texture2D
			if tex == null:
				push_warning("Chưa import được " + path + " (mở Godot, đợi import xong rồi chạy lại)")
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.region_enabled = true
			s.region_rect = Rect2(0, 0, CELL, CELL)
			s.position = Vector2(60 + e * 120, 78 + t * 112)
			add_child(s)
			_sprites.append(s)
			var l := Label.new()
			l.text = "%s · mốc %d" % [ELEMS[e][1], TIERS[t]]
			l.add_theme_font_size_override("font_size", 8)
			l.position = Vector2(60 + e * 120 - 30, 78 + t * 112 + 36)
			add_child(l)
	_apply_view()

func _apply_view() -> void:
	for s in _sprites:
		s.region_rect = Rect2(_view * CELL, 0, CELL, CELL)
	_help.text = "Góc nhìn: %s   [1/2/3] đổi góc, [V] xoay, [Space] đổi nền, [Esc] thoát" % VIEW_NAMES[_view]

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1: _view = 0
		KEY_2: _view = 1
		KEY_3: _view = 2
		KEY_V: _view = (_view + 1) % 3
		KEY_SPACE:
			_bg_index = (_bg_index + 1) % BACKGROUNDS.size()
			_bg.color = BACKGROUNDS[_bg_index]
		KEY_ESCAPE:
			get_tree().quit()
	_apply_view()
