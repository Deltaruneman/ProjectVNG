extends Control

var continue_button: Button
var new_button: Button
var settings_button: Button
var status: Label
var confirmation_shade: ColorRect
var confirmation_panel: PanelContainer
var confirmation_back: Button
var confirmation_start: Button
var _starting := false
var _portrait: TextureRect
var _content_root: Control
var _elapsed := 0.0
var _element_icons: Array[TextureRect] = []
var _element_positions: Array[Vector2] = []

const ELEMENT_PATHS := [
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/fire/fire_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/earth/earth_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/ice/ice_orb.png",
	"res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/wind/wind_orb.png",
]
const ELEMENT_BASES := [Vector2(120, 320), Vector2(350, 320), Vector2(165, 420), Vector2(305, 420)]
const ELEMENT_PHASES := [0.0, 1.7, 3.1, 4.6]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = InventoryMenu._panel.theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_content_root = Control.new()
	_content_root.size = Vector2(960, 540)
	add_child(_content_root)

	var language_button := _button("VI  ·  EN", func(): pass)
	language_button.position = Vector2(18, 10)
	language_button.size = Vector2(118, 32)
	language_button.custom_minimum_size = Vector2(118, 32)
	language_button.add_theme_font_size_override("font_size", 12)
	_content_root.add_child(language_button)

	var eyebrow := _label("T O W E R   O F", 28, InventoryMenu.GOLD)
	eyebrow.position = Vector2(0, 58)
	eyebrow.size.x = 470
	_content_root.add_child(eyebrow)
	var title := _label("ARCANA", 66, Color("fff0c9"))
	title.position = Vector2(0, 92)
	title.size.x = 470
	_content_root.add_child(title)
	var subtitle := _label("D A Y   &   N I G H T", 16, Color("bfabd9"))
	subtitle.position = Vector2(0, 178)
	subtitle.size.x = 470
	_content_root.add_child(subtitle)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(155, 250)
	_portrait.size = Vector2(180, 174)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/foxy/fox_hat/foxy_hat_full_sheet.png")
	atlas.region = Rect2(0, 256, 64, 64)
	_portrait.texture = atlas
	_content_root.add_child(_portrait)

	for i in ELEMENT_PATHS.size():
		var icon := TextureRect.new()
		icon.texture = load(str(ELEMENT_PATHS[i]))
		icon.size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = ELEMENT_BASES[i]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_root.add_child(icon)
		_element_icons.append(icon)
		_element_positions.append(ELEMENT_BASES[i])

	var panel := PanelContainer.new()
	panel.name = "TitlePanel"
	panel.position = Vector2(555, 112)
	panel.size = Vector2(360, 310)
	panel.add_theme_stylebox_override("panel", InventoryMenu._skin("panel_stone", 24))
	_content_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_label("HÀNH TRÌNH CỦA FOXY", 18, InventoryMenu.GOLD))
	box.add_child(HSeparator.new())
	continue_button = _button("▶  Tiếp tục", _continue_game)
	continue_button.name = "Continue"
	continue_button.custom_minimum_size.y = 48
	continue_button.add_theme_color_override("font_color", Color("26190f"))
	continue_button.add_theme_color_override("font_hover_color", Color("26190f"))
	continue_button.add_theme_color_override("font_focus_color", Color("26190f"))
	var selected_style := StyleBoxFlat.new()
	selected_style.bg_color = Color("e4a356")
	selected_style.border_color = Color("ffe6a4")
	selected_style.set_border_width_all(2)
	selected_style.set_corner_radius_all(2)
	selected_style.shadow_color = Color(1.0, 0.72, 0.3, 0.55)
	selected_style.shadow_size = 8
	continue_button.add_theme_stylebox_override("normal", selected_style)
	continue_button.add_theme_stylebox_override("hover", selected_style)
	continue_button.add_theme_stylebox_override("focus", selected_style)
	continue_button.add_theme_stylebox_override("pressed", selected_style)
	box.add_child(continue_button)
	new_button = _button("Chơi mới", _ask_new_game)
	new_button.name = "NewGame"
	new_button.custom_minimum_size.y = 44
	box.add_child(new_button)
	settings_button = _button("Cài đặt", _settings)
	settings_button.name = "Settings"
	settings_button.custom_minimum_size.y = 44
	box.add_child(settings_button)
	if not OS.has_feature("web"):
		var divider := DashedDivider.new()
		divider.custom_minimum_size.y = 10
		box.add_child(divider)
		var quit := _button("Thoát", func(): get_tree().quit())
		quit.custom_minimum_size.y = 42
		var quit_style := StyleBoxFlat.new()
		quit_style.bg_color = Color("68433d")
		quit_style.border_color = Color("8d5b50")
		quit_style.set_border_width_all(1)
		quit_style.set_corner_radius_all(2)
		quit.add_theme_stylebox_override("normal", quit_style)
		quit.add_theme_stylebox_override("hover", quit_style)
		box.add_child(quit)

	status = _label("", 14, Color("e3d8c2"))
	status.position = Vector2(555, 435)
	status.size = Vector2(360, 54)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content_root.add_child(status)
	var version := _label("v0.1.0", 11, Color("9d9ab0"))
	version.position = Vector2(20, 508)
	version.size = Vector2(90, 20)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_content_root.add_child(version)

	_build_confirmation()
	GameManager.scene_change_failed.connect(_start_failed)
	_refresh_continue()
	(continue_button if not continue_button.disabled else new_button).grab_focus()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _build_confirmation() -> void:
	confirmation_shade = ColorRect.new()
	confirmation_shade.name = "ConfirmationShade"
	confirmation_shade.color = Color(0.015, 0.01, 0.025, 0.78)
	confirmation_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	confirmation_shade.hide()
	add_child(confirmation_shade)

	confirmation_panel = PanelContainer.new()
	confirmation_panel.name = "NewGameConfirmation"
	confirmation_panel.add_theme_stylebox_override("panel", InventoryMenu._skin("panel_stone", 22))
	confirmation_panel.hide()
	add_child(confirmation_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	confirmation_panel.add_child(body)
	body.add_child(_label("⚠  Bắt đầu hành trình mới?", 20, Color("f6bf55")))
	body.add_child(HSeparator.new())
	var message := _label("Tiến trình hiện tại của Foxy sẽ bị xóa vĩnh viễn và không thể khôi phục.", 16, Color("f5e6c4"))
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.y = 44
	body.add_child(message)
	var checkpoint := _label(_checkpoint_description(), 12, Color("bcc3d4"))
	checkpoint.name = "CheckpointDescription"
	checkpoint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(checkpoint)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	confirmation_back = _button("▶  Quay lại", _close_confirmation)
	confirmation_back.custom_minimum_size = Vector2(0, 44)
	confirmation_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirmation_start = _button("Chơi mới", _confirm_new_game)
	confirmation_start.custom_minimum_size = Vector2(0, 44)
	confirmation_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back_style := StyleBoxFlat.new()
	back_style.bg_color = Color("e4a356")
	back_style.border_color = Color("ffe6a4")
	back_style.set_border_width_all(2)
	back_style.set_corner_radius_all(2)
	confirmation_back.add_theme_stylebox_override("normal", back_style)
	confirmation_back.add_theme_stylebox_override("focus", back_style)
	var start_style := StyleBoxFlat.new()
	start_style.bg_color = Color("87483f")
	start_style.border_color = Color("a75c4d")
	start_style.set_border_width_all(1)
	start_style.set_corner_radius_all(2)
	confirmation_start.add_theme_stylebox_override("normal", start_style)
	confirmation_start.add_theme_stylebox_override("hover", start_style)
	actions.add_child(confirmation_back)
	actions.add_child(confirmation_start)

func _checkpoint_description() -> String:
	if not SaveSystem.has_save():
		return "Checkpoint: chưa có tiến trình đã lưu."
	var checkpoint_id := str(GameManager.checkpoint_id)
	if checkpoint_id.is_empty():
		return "Checkpoint: điểm bắt đầu hành trình."
	var checkpoint_name := checkpoint_id.replace("_", " ")
	if checkpoint_id == "b1_start":
		checkpoint_name = "B1 · Lối vào tầng hầm"
	elif checkpoint_id == "b2_start":
		checkpoint_name = "B2 · Tầng hầm sâu"
	return "Checkpoint gần nhất: %s" % checkpoint_name

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var factor := minf(viewport.x / 1000.0, viewport.y / 580.0)
	_content_root.scale = Vector2.ONE * factor
	_content_root.position = (viewport - Vector2(960, 540) * factor) * 0.5
	var modal_size := Vector2(minf(470.0, viewport.x - 28.0), 238.0)
	confirmation_panel.size = modal_size
	confirmation_panel.position = (viewport - modal_size) * 0.5
	queue_redraw()

func _draw() -> void:
	var viewport := get_viewport().get_visible_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport), Color("101421"))
	var glow := Vector2(viewport.x * 0.25, viewport.y * 0.55)
	for i in range(12, 0, -1):
		draw_circle(glow, float(i) * viewport.y * 0.055, Color(0.28, 0.16, 0.42, 0.016))
	for i in 50:
		var at := Vector2(fposmod(float(i) * 173.3, viewport.x), fposmod(float(i) * 97.7, viewport.y))
		draw_circle(at, 1.0, Color(0.77, 0.66, 0.93, 0.12 + 0.1 * sin(_elapsed + float(i))))
	var base := viewport.y * 0.88
	for i in 10:
		var x := float(i) * viewport.x / 9.0
		var height := viewport.y * (0.13 + 0.03 * sin(float(i) * 3.1))
		draw_rect(Rect2(x, base - height, viewport.x * 0.065, height), Color("151b2a"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, base - height), Vector2(x + viewport.x * 0.032, base - height - 30), Vector2(x + viewport.x * 0.07, base - height)]), Color("151b2a"))

func _process(delta: float) -> void:
	_elapsed += delta
	var atlas := _portrait.texture as AtlasTexture
	atlas.region.position.y = 256.0 + float(int(_elapsed / 0.3) % 2) * 64.0
	_portrait.position.y = 250.0 + sin(_elapsed * 1.6) * 3.0
	for i in _element_icons.size():
		var phase := float(ELEMENT_PHASES[i])
		_element_icons[i].position = _element_positions[i] + Vector2(0, sin(_elapsed * 1.8 + phase) * 7.0)
		_element_icons[i].rotation = sin(_elapsed * 1.3 + phase) * 0.06
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if confirmation_panel.visible and event.is_action_pressed("ui_cancel"):
		_close_confirmation()
		get_viewport().set_input_as_handled()

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 42
	button.pressed.connect(func():
		PauseMenu._preview_sound("UI")
		action.call())
	return button

func _refresh_continue() -> void:
	continue_button.disabled = not SaveSystem.has_save() or GameManager.has_checkpoint_conflict()
	status.text = "Nhấn Chơi mới để bắt đầu hành trình." if not SaveSystem.has_save() else "Tiếp tục từ checkpoint gần nhất."
	if SaveSystem.has_save() and GameManager.has_checkpoint_conflict():
		status.text = "Checkpoint chưa tương thích. Có thể bắt đầu hành trình mới."

func _continue_game() -> void:
	if _starting or continue_button.disabled: return
	_starting = true
	GameManager.continue_game()
	if not GameManager.is_changing(): _start_failed()

func _ask_new_game() -> void:
	if _starting: return
	if SaveSystem.has_save():
		confirmation_shade.show()
		confirmation_panel.show()
		(confirmation_back as Button).grab_focus()
		_layout()
	else:
		_new_game()

func _close_confirmation() -> void:
	confirmation_panel.hide()
	confirmation_shade.hide()
	new_button.grab_focus()

func _confirm_new_game() -> void:
	_close_confirmation()
	_new_game()

func _new_game() -> void:
	if _starting: return
	_starting = true
	GameManager.new_game()

func _settings() -> void:
	if not _starting:
		PauseMenu.open_title_settings()

func _start_failed() -> void:
	_starting = false
	_refresh_continue()

class DashedDivider extends Control:
	func _draw() -> void:
		var y := size.y * 0.5
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, y), Vector2(minf(x + 5.0, size.x), y), Color("a86b5b"), 1.0)
			x += 9.0
