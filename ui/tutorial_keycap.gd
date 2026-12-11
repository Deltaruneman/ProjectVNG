extends Control
## Visual input cue. The real gameplay control keeps its input, focus and hit area.
const PLATE := preload("res://assets/ui/arcana/button-normal.png")
const FONT := preload("res://assets/fonts/Noto/NotoSans.ttf")
const COMPACT_FONT_SIZE := 8

var _plate := TextureRect.new()
var _caption := Label.new()
var _motion: Tween
var _pressed := false
var compact := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.texture = PLATE
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_plate)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", FONT)
	_caption.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE if compact else 14)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_caption)
	resized.connect(func() -> void: _plate.pivot_offset = size * 0.5)
	_plate.pivot_offset = size * 0.5

func present(caption: String, pressed: bool) -> void:
	if _caption.text != caption:
		_caption.text = caption
		var width := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, COMPACT_FONT_SIZE if compact else 14).x
		custom_minimum_size = Vector2(maxf(24.0, ceilf(width) + 14.0), 16.0) if compact else Vector2(maxf(44.0, width + 20.0), 30.0)
	if pressed == _pressed:
		return
	_pressed = pressed
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_plate, "scale", Vector2.ONE * (0.92 if pressed else 1.0), 0.1)
