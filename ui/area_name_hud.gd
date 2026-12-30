extends CanvasLayer
## Stage-local area identification; no discovery, progress or combat state is written.
@export var stage_title := ""
@export var fallback_name := "Sảnh chính"
@export var floor_titles := PackedStringArray()
@export var climbing_name := ""
var current_name := ""
var _stage: Node
var _panel: PanelContainer
var _title: Label
var _section: Label
var _regions: Array[Node] = []
var _timer := 0.0

func _ready() -> void:
	visible = not preload("res://ui/mobile_controls.gd").is_mobile_device()
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 28
	_stage = get_parent()
	for node in _stage.find_children("*", "Node3D", true, false):
		if node.has_method("contains_actor"): _regions.append(node)
	_panel = PanelContainer.new()
	_panel.resized.connect(_layout.call_deferred)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.11, 0.16, 0.82)
	style.border_color = Color(0.78, 0.61, 0.3)
	style.border_width_left = 1
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	_panel.add_child(stack)
	_section = Label.new()
	_section.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	_section.add_theme_font_size_override("font_size", 8)
	_section.add_theme_color_override("font_color", Color(0.84, 0.71, 0.47))
	_section.clip_text = true
	_section.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_section)
	_title = Label.new()
	_title.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	_title.add_theme_font_size_override("font_size", 9)
	_title.add_theme_color_override("font_color", Color(0.96, 0.93, 0.85))
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.clip_text = true
	_section.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_section.clip_text = true
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_title)
	get_viewport().size_changed.connect(_layout.call_deferred)
	_layout.call_deferred()

func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	var left := 4.0
	var width := minf(96,view.x-8)
	var bottom := view.y-17
	var hud := _stage.get_node_or_null("Player/Hud")
	if hud == null: hud = _stage.get_node_or_null("Hud")
	var rail := hud.get_node_or_null("MenuShortcuts") as Control if hud != null else null
	if rail == null and hud != null: rail = hud.get_node_or_null("SkillBar") as Control
	var stick := hud.get_node_or_null("MobileLayer/MobileControls/MovementJoystick") as Control if hud != null else null
	if stick != null and stick.is_visible_in_tree():
		var stick_rect := stick.get_global_rect()
		left = stick_rect.position.x
		bottom = stick_rect.position.y - 12.0
	elif rail != null:
		var bounds: Rect2 = rail.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,rail.size)
		width = minf(width,maxf(24,bounds.position.x-left-4))
		bottom = bounds.end.y
	_panel.size = Vector2(width,0)
	_panel.position = Vector2(left,bottom-_panel.size.y)

func _process(delta: float) -> void:
	var actor = _stage.get("player")
	if not is_instance_valid(actor):
		_panel.hide()
		return
	_panel.visible = actor.health > 0 and not actor.is_talking and not get_tree().paused and not GameManager.is_changing() and Dialogic.current_timeline == null
	_timer -= delta
	if _timer > 0: return
	_timer = 0.1
	_layout.call_deferred()
	var selected := fallback_name
	var highest := -2147483648
	for region in _regions:
		if region.priority > highest and region.contains_actor(actor):
			highest = region.priority
			selected = region.display_name
	if not climbing_name.is_empty() and actor.is_climbing_stairs(): selected = climbing_name
	var section := stage_title
	if not floor_titles.is_empty() and _stage.has_method("current_level"):
		section = floor_titles[clampi(_stage.current_level(), 0, floor_titles.size() - 1)]
	if current_name != selected or _section.text != section:
		current_name = selected
		_title.text = selected
		_section.text = section
		_layout.call_deferred()
