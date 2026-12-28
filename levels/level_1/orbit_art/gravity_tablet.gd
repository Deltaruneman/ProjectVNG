extends Node3D
## Interactive carved stone tablet placed at each Gravity Puzzle entrance.
## Pressing interact (F) opens a stone-plaque overlay showing puzzle rules & lore hints.

const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const STELE := preload("res://levels/level_1/orbit_art/gravity_stele.png")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")

const CONTROLS := "Bước lên ô mũi tên xanh. Nhấn W, A, S, D để đổi hướng trọng lực theo màn hình.\nR đặt lại bàn. Nhấn Thoát hoặc Esc để rời bàn."
const ENTRIES := [
	{
		"title": "BIA TRỌNG LỰC I · LÕI ĐƠN",
		"rules": "Lõi trượt đến khi gặp trụ hoặc mép bàn. Hãy đưa lõi vào vòng vàng.",
		"clue": "Gợi ý trên bia\nDùng trụ ở rìa để đổi hướng. Có thể giải trong bốn lượt.",
	},
	{
		"title": "BIA TRỌNG LỰC II · SONG LÕI",
		"rules": "Hai lõi trượt cùng lúc và có thể chặn nhau. Đưa cả hai vào hai vòng vàng.",
		"clue": "Gợi ý trên bia\nThử đẩy sang trái, rồi xuống dưới để hai lõi làm điểm tựa cho nhau.",
	},
	{
		"title": "BIA TRỌNG LỰC III · TAM TINH HỢP NHẤT",
		"rules": "Ba lõi trượt cùng lúc. Xếp cả ba vào các vòng vàng ở giữa bàn.",
		"clue": "Gợi ý trên bia\nThử gom hai lõi về phía trái trước khi đưa cả ba về giữa bàn.",
	},
]

var _index := 0
var _reading := false
var _opened_msec := 0
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _area: InteractiveArea3D
var _prompt: Label3D
var _layer: CanvasLayer
var _close_btn: Button
var _rune_light: OmniLight3D
var _clock := 0.0


func setup(puzzle_index: int) -> void:
	_index = clampi(puzzle_index, 0, ENTRIES.size() - 1)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_stele()
	_build_interaction()
	_build_overlay()


func _build_stele() -> void:
	var stele := Sprite3D.new()
	stele.texture = STELE
	stele.pixel_size = 2.65 / STELE.get_height()
	stele.offset.y = STELE.get_height() * 0.46
	stele.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stele.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	stele.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	stele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stele)
	ARCH.body(self, Vector3(0.0, 1.1, 0.0), Vector3(1.35, 2.2, 0.65))

	_rune_light = OmniLight3D.new()
	_rune_light.light_color = Color("6be6ff")
	_rune_light.light_energy = 2.0
	_rune_light.omni_range = 5.5
	_rune_light.shadow_enabled = false
	_rune_light.set_meta("light_boosted", true)
	_rune_light.position = Vector3(0.0, 1.6, 0.0)
	add_child(_rune_light)


func _build_interaction() -> void:
	_area = InteractiveArea3D.new()
	_area.name = "InteractiveArea3D"
	_area.process_mode = Node.PROCESS_MODE_PAUSABLE
	_area.prompt_height = 2.95
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.15
	shape.position.y = 0.9
	shape.shape = sphere
	_area.add_child(shape)
	add_child(_area)
	_area.interacted.connect(_open)
	_prompt = _area.get_node("Prompt") as Label3D
	_prompt.text = "F · Đọc bia hướng dẫn"
	_prompt.font_size = 38
	_prompt.modulate = Color("ffe8a3")


func _build_overlay() -> void:
	var cfg: Dictionary = ENTRIES[_index]
	_layer = CanvasLayer.new()
	_layer.name = "GravityTabletOverlay"
	_layer.layer = 60
	_layer.visible = false
	add_child(_layer)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.01, 0.06, 0.68)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(_on_scrim_input)
	_layer.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(center)

	var plaque := PanelContainer.new()
	plaque.custom_minimum_size = Vector2(360.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.07, 0.21, 0.97)
	style.border_color = Color("e5b259")
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style.shadow_size = 10
	plaque.add_theme_stylebox_override("panel", style)
	center.add_child(plaque)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	plaque.add_child(box)

	var title := Label.new()
	title.text = str(cfg.title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color("ffd97d"))
	title.add_theme_color_override("font_outline_color", Color("120726"))
	title.add_theme_constant_override("outline_size", 4)
	box.add_child(title)

	var div1 := ColorRect.new()
	div1.custom_minimum_size = Vector2(0.0, 2.0)
	div1.color = Color(0.33, 0.86, 0.98, 0.55)
	box.add_child(div1)

	var rules := Label.new()
	rules.text = CONTROLS + "\n" + str(cfg.rules)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.add_theme_font_size_override("font_size", 10)
	rules.add_theme_color_override("font_color", Color("ece6ff"))
	rules.add_theme_constant_override("line_spacing", 2)
	box.add_child(rules)

	var clue_box := PanelContainer.new()
	var clue_style := StyleBoxFlat.new()
	clue_style.bg_color = Color(0.17, 0.10, 0.30, 0.92)
	clue_style.border_color = Color("9a6bff")
	clue_style.set_border_width_all(1)
	clue_style.set_corner_radius_all(4)
	clue_style.content_margin_left = 12
	clue_style.content_margin_right = 12
	clue_style.content_margin_top = 8
	clue_style.content_margin_bottom = 8
	clue_box.add_theme_stylebox_override("panel", clue_style)
	box.add_child(clue_box)

	var clue := Label.new()
	clue.text = str(cfg.clue)
	clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue.add_theme_font_size_override("font_size", 10)
	clue.add_theme_color_override("font_color", Color("9ef5ff"))
	clue.add_theme_constant_override("line_spacing", 3)
	clue_box.add_child(clue)

	_close_btn = Button.new()
	_close_btn.text = "Đóng bia đá  [F / Esc]"
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_btn.add_theme_font_size_override("font_size", 10)
	_close_btn.add_theme_color_override("font_color", Color("ffe7a3"))
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.24, 0.16, 0.38, 1.0)
	btn_style.border_color = Color("e5b259")
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(4)
	btn_style.content_margin_top = 5
	btn_style.content_margin_bottom = 5
	_close_btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover := btn_style.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.35, 0.24, 0.52, 1.0)
	_close_btn.add_theme_stylebox_override("hover", btn_hover)
	_close_btn.add_theme_stylebox_override("pressed", btn_hover)
	_close_btn.pressed.connect(_close)
	box.add_child(_close_btn)


func _on_scrim_input(event: InputEvent) -> void:
	if _reading and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close()
		get_viewport().set_input_as_handled()


func _find_player() -> Player:
	var stage := GameManager.current_stage
	if is_instance_valid(stage) and "player" in stage:
		return stage.player as Player
	return null


func _open() -> void:
	var player := _find_player()
	if _reading or player == null or not player.can_interact() or player.time_core.active or GameManager.is_changing():
		return
	if Dialogic.current_timeline != null or get_tree().paused:
		return
	_reading = true
	_opened_msec = Time.get_ticks_msec()
	_previous_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.is_talking = true
	get_tree().paused = true
	if is_instance_valid(_prompt):
		_prompt.hide()
	_layer.show()
	UI_FEEDBACK.play(self, "page_open", 1.02, -6.0)


func _close() -> void:
	if not _reading:
		return
	_reading = false
	_layer.hide()
	var player := _find_player()
	if is_instance_valid(player):
		player.is_talking = false
		if is_instance_valid(_prompt):
			_prompt.visible = _area.overlaps_body(player)
	get_tree().paused = false
	Input.mouse_mode = _previous_mouse
	UI_FEEDBACK.play(self, "cancel", 1.06, -7.5)


func _unhandled_input(event: InputEvent) -> void:
	if not _reading or event.is_echo():
		return
	if Time.get_ticks_msec() - _opened_msec < 150:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") \
			or event.is_action_pressed("ui_accept") or event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_close()


func _process(delta: float) -> void:
	_clock += delta
	if is_instance_valid(_rune_light):
		_rune_light.light_energy = 1.85 + 0.35 * sin(_clock * 3.0)


func _exit_tree() -> void:
	if _reading:
		_close()
