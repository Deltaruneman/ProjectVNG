extends CanvasLayer
## A single skippable presentation. The stage owns the story and tutorial flags.

signal completed

const Film := preload("chapter_film.gd")
# The fall ends here, before the first subtitles baked into opening.ogv.
const LANDING := 12.4
const ASPECT := 16.0 / 9.0

var video := VideoStreamPlayer.new()
var skip := Button.new()
var interactive := true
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
	Film.style_skip(skip)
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


func _process(_delta: float) -> void:
	if not interactive or _closing or video.stream_position < LANDING:
		return
	set_process(false)
	set_process_input(false)
	video.stop()
	hide()
	await Film.new().play(GameManager.current_stage, "opening")
	_finish()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not event.canceled and skip.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		_finish()
		return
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
