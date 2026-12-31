extends CanvasLayer

const ART := preload("res://ui/pixel_theme.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const DEATH_MUSIC := preload("res://assets/music/player_death.mp3")

var _root: Control
var _card: PanelContainer
var _revive: Button
var _menu: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 150
	_root = Control.new()
	_root.name = "ReviveOverlay"
	_root.theme = InventoryMenu._panel.theme
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.name = "ReviveShade"
	shade.color = Color(0.035, 0.025, 0.065, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", ART.skin("panel", 24))
	_root.add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 15)
	_card.add_child(column)
	var title := Label.new()
	title.text = "THE UNKNOWN ĐÃ GỤC NGÃ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ART.font())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", ART.RED)
	column.add_child(title)
	ART.add_seal(title)
	var detail := Label.new()
	detail.text = "Hồi sinh với tiến trình lúc vào phòng." if GameManager.has_room_entry_snapshot() else "Tiếp tục tại điểm lưu gần nhất."
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 17)
	detail.add_theme_color_override("font_color", ART.INK)
	column.add_child(detail)
	_revive = _button("Hồi sinh", _on_revive)
	FEEDBACK.attach_button(_revive, {"spark": true, "hover_scale": 1.04})
	column.add_child(_revive)
	_menu = _button("Về màn hình chính", _on_main_menu)
	FEEDBACK.attach_button(_menu, {"click_sound": "cancel"})
	column.add_child(_menu)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_animate_intro.call_deferred()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_revive.grab_focus()
	# Phát một lần; menu đóng thì nhạc dừng theo. BackgroundMusic tự ngưng khi game pause.
	var jingle := AudioStreamPlayer.new()
	jingle.stream = DEATH_MUSIC
	jingle.bus = BackgroundMusic.bus
	jingle.volume_db = -3.0
	add_child(jingle)
	jingle.play()


func _animate_intro() -> void:
	_layout()
	var shade := _root.get_node_or_null("ReviveShade") as ColorRect
	FEEDBACK.animate_modal_in(shade, _card, 0.28)
	FEEDBACK.play(self, "cancel", 0.78, -5.5)


func _button(label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 44
	ART.page_action(button)
	button.pressed.connect(action)
	return button


func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var design := Vector2(520.0, 270.0)
	var fit := minf(viewport.x * 0.86 / design.x, viewport.y * 0.85 / design.y)
	_card.size = design
	_card.scale = Vector2.ONE * fit
	_card.position = (viewport - design * fit) * 0.5


func _on_revive() -> void:
	if GameManager.is_changing(): return
	get_tree().paused = false
	GameManager.respawn()
	if GameManager.is_changing():
		queue_free()
	else:
		get_tree().paused = true


func _on_main_menu() -> void:
	if GameManager.is_changing(): return
	GameManager.save_death_menu_progress()
	get_tree().paused = false
	GameManager.return_to_main_menu()
	if GameManager.is_changing():
		queue_free()
	else:
		get_tree().paused = true
