extends CanvasLayer
## A single skippable presentation. The stage owns the story and tutorial flags.

signal completed

const ART := preload("res://ui/arcana_theme.gd")
const FONT := preload("res://assets/fonts/BeVietnamPro/BeVietnamPro-SemiBold.ttf")
const ASPECT := 16.0 / 9.0

var video := VideoStreamPlayer.new()
var skip := Button.new()
var _closing := false


func _ready() -> void:
	name = "OpeningMovie"
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	video.name = "Movie"
	video.expand = true
	video.bus = &"SFX"
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.finished.connect(_finish)
	background.add_child(video)
	skip.name = "SkipMovie"
	skip.icon = preload("res://assets/ui/hud_symbols/close-v1.png")
	skip.expand_icon = true
	skip.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip.add_theme_constant_override("icon_max_width", 15)
	skip.tooltip_text = "Bỏ qua phim (Esc)"
	skip.add_theme_font_override("font", FONT)
	skip.add_theme_font_size_override("font_size", 10)
	skip.custom_minimum_size = Vector2.ONE * (44.0 if DisplayServer.is_touchscreen_available() else 32.0)
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ART.style_button(skip, 5)
	skip.pressed.connect(_finish)
	background.add_child(skip)
	background.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var bounds := get_viewport().get_visible_rect().size
	var width := minf(bounds.x, bounds.y * ASPECT)
	video.size = Vector2(width, width / ASPECT)
	video.position = (bounds - video.size) * 0.5
	skip.size = skip.get_combined_minimum_size()
	skip.position = Vector2(bounds.x - skip.size.x - 8, 8)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _closing:
		return
	_closing = true
	skip.disabled = true
	# Allow the click/key event to finish before releasing the player's input.
	completed.emit.call_deferred()
