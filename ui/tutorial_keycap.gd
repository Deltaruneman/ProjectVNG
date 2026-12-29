extends Control
## Visual input cue. The real gameplay control keeps its input, focus and hit area.
const ART := preload("res://ui/pixel_theme.gd")
const COMPACT_FONT_SIZE := 8

var _plate := Panel.new()
var _caption := Label.new()
var _motion: Tween
var _pressed := false
var compact := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", ART.skin("slot", 0))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_plate)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_color", ART.GOLD)
	_caption.add_theme_font_override("font", ART.font())
	_caption.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE if compact else 14)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_caption)
	resized.connect(func() -> void: _plate.pivot_offset = size * 0.5)
	_plate.pivot_offset = size * 0.5

func present(caption: String, pressed: bool) -> void:
	if _caption.text != caption:
		_caption.text = caption
		var width := ART.font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, COMPACT_FONT_SIZE if compact else 14).x
		custom_minimum_size = Vector2(maxf(24.0, ceilf(width) + 14.0), 16.0) if compact else Vector2(maxf(44.0, width + 20.0), 30.0)
	if pressed == _pressed:
		return
	_pressed = pressed
	_plate.add_theme_stylebox_override("panel", ART.skin("button-pressed" if pressed else "slot", 0))
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(_plate, "scale", Vector2.ONE * (0.92 if pressed else 1.0), 0.1)
