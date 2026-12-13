extends Control
## A short, deterministic timing round; the farm controller owns rewards and persistence.
signal attempted(success: bool)
const ROUND_SECONDS := 2.0
const TARGETS := [0.35, 0.65, 0.5]
const HALF_WINDOW := 0.12
var elapsed := 0.0
var round_index := 0
var running := false
var round_seconds := ROUND_SECONDS
var _space_key: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0, 84)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space_key = Label.new()
	_space_key.text = "Space"
	_space_key.add_theme_font_size_override("font_size", 15)
	_space_key.add_theme_color_override("font_color", Color("e4f3e8"))
	_space_key.add_theme_stylebox_override("normal", _track_style())
	_space_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_space_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_space_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space_key.size = Vector2(68, 26)
	add_child(_space_key)
	resized.connect(_position_keycap)
	_position_keycap()

func start_round(index: int) -> void:
	round_index = clampi(index, 0, 2)
	elapsed = 0.0
	running = true
	_position_keycap()
	queue_redraw()

func _process(delta: float) -> void:
	if not running:
		return
	elapsed = minf(round_seconds, elapsed + delta)
	queue_redraw()
	if elapsed >= round_seconds:
		_resolve(false)

func attempt() -> void:
	if not running or elapsed < 0.18:
		return
	var position_on_track := elapsed / round_seconds
	_resolve(absf(position_on_track - TARGETS[round_index]) <= HALF_WINDOW)

func _resolve(success: bool) -> void:
	if not running:
		return
	running = false
	attempted.emit(success)

func _draw() -> void:
	var track := _track_rect()
	draw_style_box(_track_style(), track)
	var zone := Rect2(Vector2(_target_center() - HALF_WINDOW * track.size.x, track.position.y + 3), Vector2(HALF_WINDOW * 2 * track.size.x, track.size.y - 6))
	draw_rect(zone, Color("72d5a2"))
	var x := track.position.x + clampf(elapsed / round_seconds, 0, 1) * track.size.x
	draw_line(Vector2(x, track.position.y - 4), Vector2(x, track.end.y + 9), Color("fff4c2"), 5)
	draw_circle(Vector2(x, track.position.y - 4), 5, Color("fff4c2"))

func _track_rect() -> Rect2:
	return Rect2(10, 40, maxf(1, size.x - 20), 28)


func _target_center() -> float:
	var track := _track_rect()
	return track.position.x + float(TARGETS[round_index]) * track.size.x


func _position_keycap() -> void:
	_space_key.position = Vector2(_target_center() - _space_key.size.x * 0.5, 4)


func _track_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("182a2d")
	style.border_color = Color("94ac98")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style
