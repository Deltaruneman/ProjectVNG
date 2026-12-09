extends CanvasLayer
## Scene-local practice objective; never consumes gameplay input or owns pause.
const ART := preload("res://ui/arcana_theme.gd")
signal skip_requested
var _skip: Button
var _root: Control
var _card: PanelContainer
var _heading: Label
var _task: Label
var _hint: Label
var _feedback: Label
var _progress: ProgressBar

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_card = PanelContainer.new()
	_card.name = "PracticeObjective"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", ART.skin("panel-body", 16))
	var theme := Theme.new()
	theme.default_font = preload("res://assets/fonts/Noto/NotoSans.ttf")
	theme.default_font_size = 15
	_card.theme = theme
	_root.add_child(_card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	_card.add_child(column)
	_heading = _label(column, 13, ART.GOLD)
	_task = _label(column, 17, Color.WHITE)
	_hint = _label(column, 15, ART.LIGHT)
	_progress = ProgressBar.new()
	_progress.max_value = 8
	_progress.show_percentage = false
	_progress.custom_minimum_size.y = 6
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_progress)
	_feedback = _label(column, 13, Color("91efce"))
	_skip = Button.new()
	_skip.name = "SkipTutorial"
	_skip.text = "Bỏ qua hướng dẫn"
	_skip.custom_minimum_size.y = 38
	_skip.pressed.connect(func() -> void: skip_requested.emit())
	column.add_child(_skip)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func present(index: int, title: String, hint: String, feedback: String) -> void:
	var visible_index := index - 1 if index > 1 else index
	_heading.text = "THỰC HÀNH · %d/7" % (visible_index + 1) if index < 8 else ("THỬ SỨC · WAVE MẪU 1/1" if index == 8 else "HOÀN THÀNH PHÒNG TẬP")
	_task.text = title
	_hint.text = hint
	_hint.visible = false # The flying book speaks this; objective/progress stay on screen.
	_feedback.text = feedback
	_feedback.visible = not feedback.is_empty()
	_progress.value = visible_index
	_skip.visible = index < 9
	_layout()

func set_dialogue_mode(active: bool) -> void:
	# The shared Dialogic style captures clicks at layer 105.
	layer = 106 if active else 40
	for item in [_heading, _task, _progress, _feedback]: item.visible = not active
	if not active: _feedback.visible = not _feedback.text.is_empty()

func _layout() -> void:
	if _root == null: return
	var view := get_viewport().get_visible_rect().size
	var factor := maxf(0.1, minf(view.x / 960.0, view.y / 540.0))
	_root.scale = Vector2.ONE * factor
	_root.size = view / factor
	_card.size = Vector2(280, 0)
	_card.position = Vector2(_root.size.x - 300, 22)
