extends Control
## A short, deterministic timing round; the farm controller owns rewards and persistence.
signal attempted(success: bool)
const ROUND_SECONDS := 2.0
const TARGETS := [0.35, 0.65, 0.5]
const HALF_WINDOW := 0.12
var elapsed := 0.0
var round_index := 0
var running := false

func _ready() -> void:
	custom_minimum_size = Vector2(0, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func start_round(index: int) -> void:
	round_index = clampi(index, 0, 2)
	elapsed = 0.0
	running = true
	queue_redraw()

func _process(delta: float) -> void:
	if not running:
		return
	elapsed = minf(ROUND_SECONDS, elapsed + delta)
	queue_redraw()
	if elapsed >= ROUND_SECONDS:
		_resolve(false)

func attempt() -> void:
	if not running or elapsed < 0.18:
		return
	var position_on_track := elapsed / ROUND_SECONDS
	_resolve(absf(position_on_track - TARGETS[round_index]) <= HALF_WINDOW)

func _resolve(success: bool) -> void:
	if not running:
		return
	running = false
	attempted.emit(success)

func _draw() -> void:
	var track := Rect2(10, 24, maxf(1, size.x - 20), 28)
	draw_style_box(_track_style(), track)
	var target_x: float = TARGETS[round_index]
	var zone := Rect2(track.position + Vector2((target_x - HALF_WINDOW) * track.size.x, 3), Vector2(HALF_WINDOW * 2 * track.size.x, track.size.y - 6))
	draw_rect(zone, Color("72d5a2"))
	var x := track.position.x + clampf(elapsed / ROUND_SECONDS, 0, 1) * track.size.x
	draw_line(Vector2(x, 15), Vector2(x, 61), Color("fff4c2"), 5)
	draw_circle(Vector2(x, 13), 5, Color("fff4c2"))

func _track_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("182a2d")
	style.border_color = Color("94ac98")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style
