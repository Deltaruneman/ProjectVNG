extends Control

const ART := preload("res://ui/arcana_theme.gd")
const POWERS := preload("res://scripts/divine_powers.gd")
var _divine_selection := ""
var _divine_list: VBoxContainer
var _divine_note: Label

const SKILL_TEXT := preload("res://ui/skill_descriptions.gd")
const TREE_GRAPH := preload("res://ui/skill_tree_graph.gd")
const TREE_NODE := preload("res://ui/skill_tree_node.gd")
const MAGIC_BOOK_ROOT := "res://assets/ui/craftpix-net-809047-free-animated-magic-book-pixel-art-asset-pack/PNG/"
const BOOK_OPEN_SHEET := MAGIC_BOOK_ROOT + "Open_book.png"
const BOOK_CLOSE_SHEET := MAGIC_BOOK_ROOT + "Close_book.png"
const BOOK_TURN_LEFT_SHEET := MAGIC_BOOK_ROOT + "Turning_pages_left.png"
const BOOK_TURN_RIGHT_SHEET := MAGIC_BOOK_ROOT + "Turning_pages_right.png"
const INSCRIPTION_NOTES := preload("res://ui/inscription_notes.gd")
const INSCRIPTION_ART := "res://assets/ui/inscriptions/"
const INSCRIPTION_IDS := ["ember","frost","tempo","fury","resolve","reprise"]
const INSCRIPTION_FALLBACK_ICONS := {
	"ember":"fire_orb", "frost":"ice_orb", "tempo":"wind_orb",
	"fury":"fire_star", "resolve":"holy_orb", "reprise":"lightning_star",
}
const ARCANA_PAGE_TURNS := 2
const BOOK_FRAME_SECONDS := 0.012
const BOOK_EDGE_FRAME_SECONDS := 0.018
const BOOK_OPEN_FRAME := Rect2(816.0, 544.0, 272.0, 272.0)
const BOOK_DESIGN_SIZE := Vector2(1088.0, 1088.0)
const BOOK_ART_SIZE := Vector2(984.0, 732.0)
const BOOK_PIVOT := Vector2(544.0, 702.0)
const INK := Color("491f14")
const FOLIO := preload("res://ui/skill_tree_folio.gd")
const SKILL_ICON_ROOT := "res://assets/ui/skill_icons_v1/"
const LEGACY_SKILL_ICON_ROOT := "res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/"

const FORMS := [
	{"id": "wind", "name": "Phong Pháp", "short": "Phong", "color": Color("6acfff")},
	{"id": "fire", "name": "Hỏa Pháp", "short": "Hỏa", "color": Color("ff8155")},
	{"id": "ice", "name": "Băng Pháp", "short": "Băng", "color": Color("a4efff")},
	{"id": "lightning", "name": "Lôi Pháp", "short": "Lôi", "color": Color("ffe16b")},
]
const ACTIVE_SKILLS := {
	"wind": ["Phong Xoáy Tụ Điểm", "Phong Bộc", "Quét Kiếm Phi Gió", "Lốc Xoáy"],
	"fire": ["Ấn Hỏa Ngục", "Ma Hỏa", "Hỏa Nộ", "Mưa Thiên Thạch"],
	"ice": ["Trụ Tinh Thể Băng", "Hầm Mộ Băng Giá", "Khiên Băng", "Bão Băng"],
	"lightning": ["Cột Thu Lôi", "Xích Lôi", "Sét Đánh", "Lôi Bạo"],
}
const ACTIVE_SHORT_NAMES := {
	"wind": ["Phong Xoáy", "Phong Bộc", "Quét Kiếm", "Lốc Xoáy"],
	"fire": ["Ấn Hỏa Ngục", "Ma Hỏa", "Hỏa Nộ", "Thiên Thạch"],
	"ice": ["Trụ Băng", "Hầm Băng", "Khiên Băng", "Bão Băng"],
	"lightning": ["Thu Lôi", "Xích Lôi", "Sét Đánh", "Lôi Bạo"],
}
const ULTIMATE_SKILLS := {
	"wind": ["Cái Chết Tựa Cơn Gió", "Trăng Tối"],
	"fire": ["Hỏa Kiếm", "Hỏa Thần Giáng Lâm"],
	"ice": ["Chân Băng", "Kỷ Băng Hà"],
	"lightning": ["Tâm Bão", "Thiên Lôi"],
}
const ULTIMATE_SHORT_NAMES := {
	"wind": ["Tử Phong", "Trăng Tối"],
	"fire": ["Hỏa Kiếm", "Hỏa Thần"],
	"ice": ["Chân Băng", "Kỷ Băng Hà"],
	"lightning": ["Tâm Bão", "Thiên Lôi"],
}
const SKILL_DESCRIPTIONS := {
	"Phong Xoáy Tụ Điểm": "Triệu hồi xoáy gió tại vị trí mục tiêu trong 1,6 giây, hút gom quái vào tâm và đặt Dấu Phong lên toàn bộ địch trong xoáy. Nâng cấp (Bão Xoáy Kép): mở rộng bán kính hút và làm choáng nhẹ khi tan.",
	"Phong Bộc": "Trong 5 giây, tăng tốc độ chạy và sát thương đòn đánh.",
	"Quét Kiếm Phi Gió": "Lướt xa hơn, gây sát thương cho mọi kẻ địch trên đường; hạ gục được mục tiêu sẽ hồi chiêu ngay.",
	"Ấn Hỏa Ngục": "Khắc vòng ấn dung nham dưới chân mục tiêu, sau 0,35 giây bùng lửa đặt Dấu Hỏa và để lại mặt đất cháy 3 giây. Nâng cấp (Liệt Địa Liên Hoàn): kích Dấu Hỏa trong vòng sẽ kích nổ ấn lần 2.",
	"Ma Hỏa": "Tụ lửa rồi nổ sau 1,2 giây quanh người chơi. Nối sau Ấn Hỏa Ngục để kích nổ dấu Lửa.",
	"Hỏa Nộ": "Tốn 10 máu, cần trên 10 HP để dùng. Gây sát thương vòng lửa trong 3 giây; có thể kích nổ dấu combo.",
	"Trụ Tinh Thể Băng": "Gọi Trụ Tinh Thể Băng chắn quái, làm chậm và đặt Dấu Băng quanh trụ. Bắn đòn thường vào chính Trụ Băng làm trụ vỡ tung thành 6 mảnh băng tỏa 360°. Nâng cấp (Lăng Kính Khúc Xạ): phát đầu tách 3 tia băng, phát hai vỡ tung.",
	"Hầm Mộ Băng Giá": "Đóng băng kẻ địch trong vùng hình nón phía trước.",
	"Khiên Băng": "Tạo khiên đỡ trọn vẹn một đòn đánh của người chơi trong 8 giây.",
	"Lốc Xoáy": "Triệu hồi lốc xoáy quanh bạn, gây sát thương và làm chậm địch.",
	"Mưa Thiên Thạch": "Gọi thiên thạch xuống vùng phía trước và thiêu đốt mục tiêu.",
	"Bão Băng": "Tạo bão băng quanh bạn, gây sát thương và đóng băng kẻ địch.",
	"Cột Thu Lôi": "Cắm Cột Thu Lôi trong 4,5 giây tự giật đặt Dấu Lôi cho tối đa 3 địch quanh cột. Đòn thường đánh gần cột được +10% chí mạng và nhảy sét dây chuyền. Nâng cấp (Lưới Điện Từ): cắm tối đa 2 cột tạo tường sét nối giữa chúng.",
	"Xích Lôi": "Phóng tia sét thẳng, gây sát thương và dịch chuyển ra sau lưng kẻ địch đầu tiên trúng phải.",
	"Sét Đánh": "Triệu hồi phân thân sét đuổi theo kẻ địch, đánh thường trong 5 giây rồi phát nổ gây sát thương và choáng.",
	"Lôi Bạo": "Phóng thích vụ nổ điện quanh người, làm choáng kẻ địch.",
	"Cái Chết Tựa Cơn Gió": "Tuyệt kỹ diện rộng; tăng tốc độ di chuyển.",
	"Trăng Tối": "Trong 3,6 giây, lướt vòng quanh địch gần con trỏ trong tầm, gây sát thương và làm chậm kẻ địch trên đường đi. Miễn sát thương khi thi triển; kết thúc sẽ hồi các kỹ năng Phong đã mở khóa.",
	"Hỏa Kiếm": "Tuyệt kỹ lửa gây sát thương diện rộng và cháy 5 sát thương mỗi giây trong 1 giây.",
	"Hỏa Thần Giáng Lâm": "Hỏa thần tăng sát thương và đấm cùng bạn trong 10 giây. Mỗi đòn thường tiêu hao 5% HP tối đa. Khi HP còn 10% hoặc thấp hơn, chiêu vẫn tiếp tục và không trừ thêm máu.",
	"Chân Băng": "Đóng băng và gây sát thương kẻ địch quanh bạn.",
	"Kỷ Băng Hà": "Đóng băng kẻ địch toàn khu vực và gây sát thương băng.",
	"Tâm Bão": "Gây sát thương Lôi liên tục lên kẻ địch gần người chơi trong 2 giây.",
	"Thiên Lôi": "Sét đánh toàn bộ kẻ địch trong khu vực.",
}
const NORMAL_ATTACK_TRAITS := {
	"fire": "Đòn thường thiêu đốt 5 HP trong 1 giây; đánh tiếp làm mới hiệu ứng.",
	"ice": "Đòn thường làm chậm 50% trong 1 giây.",
	"lightning": "Đòn thường làm choáng 0,2 giây, tạm dừng hành động trong thời gian choáng.",
	"wind": "Đòn thường và nhịp nghỉ cuối combo nhanh hơn 25%.",
}
const STATS := preload("res://scripts/combat_stats.gd")

var _balance_label: Label
var _progress: ProgressBar
var _content: VBoxContainer
var _description_title: Label
var _description_meta_box: PanelContainer
var _description_meta: Label
var _description_body: Label
var _confirm_button: Button
var _reset_shade: ColorRect
var _reset_center: CenterContainer
var _reset_dialog: PanelContainer
var _reset_back_button: Button
var _reset_confirm_button: Button
var _reset_trigger_button: Button
var _selected_node: SkillTreeNode
var _hovered_node: SkillTreeNode
var _zoom_percent: Label
var _active_graph: SkillTreeGraph
var _book_dragging := false
var _book_offset := Vector2.ZERO
var _graph_zoom := 1.15
var _tab := "weapon"
var _offer_focus := ""
var _arcana_selection := ""
var _arcana_destination := -1
var _book_title: Label
var _folio_hint: Label
var _arcana_lines: HBoxContainer
var _is_open := false
var _book_animation: Tween
var _opening_burst: Node2D
var _book_body: Control
var _book_art: TextureRect
var _book_close: Button
var _page_content: Control
var _portrait_paper: Panel
var _folio: FOLIO
var _description_scroll: ScrollContainer
var _transition: TextureRect
var _transition_atlas: AtlasTexture
var _shade: ColorRect
var _chapter_title: Label
var _page_number: Label
var _input_shield: Control
var _tabs: Dictionary = {}
var _page_turning := false
var _transitioning := false:
	set(value):
		_transitioning = value
		if is_instance_valid(_input_shield):
			_input_shield.visible = value
		_sync_book_close()
var _pause_before_open := false
var _owns_pause := false
var _mouse_mode_before_open := Input.MOUSE_MODE_VISIBLE
var _presentation := 1.0
var _frame_bounds := Rect2(Vector2(52.0, 336.0), BOOK_ART_SIZE)
var _reward_panel: PanelContainer
var _reward_stack: VBoxContainer
var _reward_detail: Label
var _reward_grid: GridContainer
var _inscription_frame: Texture2D
var _inscription_atlas: Texture2D
var _content_home: Node
var _confirm_home: Node
var _confirm_home_index := 0
var _sheet_cache: Dictionary = {}
var _sheet_bounds: Dictionary = {}
var _guided_tutorial_active := false:
	set(value):
		_guided_tutorial_active = value
		_sync_book_close()
var _guided_tutorial_step := ""
var _guided_skill_id := ""
var _tutorial_overlay: Control
var _tutorial_hint: Label
var _tutorial_frame: Panel
var _tutorial_panels: Array[ColorRect] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu_canvas := get_parent() as CanvasLayer
	if menu_canvas != null:
		menu_canvas.layer = PlayerHUD.MENU_CANVAS_LAYER
	_match_parent_canvas_scale()
	z_index = 100
	z_as_relative = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	_build_tutorial_spotlight()
	call_deferred("_layout_book")
	GameManager.skill_progress_changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_instance_valid(_book_body):
		_layout_book()
		_layout_reset_dialog()


func _process(_delta: float) -> void:
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _guided_tutorial_active:
		_advance_guided_tutorial()
		_update_tutorial_spotlight()


func begin_guided_upgrade_tutorial() -> bool:
	if not _is_open or _transitioning:
		return false
	if _tab != "weapon":
		_turn_to_tab("weapon")
		return false
	var required_points := 1
	if GameManager.skill_points < required_points:
		return false
	_guided_tutorial_active = true
	_guided_tutorial_step = "choose_form" if GameManager.weapon_form.is_empty() else "choose_skill"
	if _guided_target() == null:
		_guided_tutorial_active = false
		_guided_tutorial_step = ""
		return false
	_tutorial_overlay.show()
	_update_tutorial_spotlight()
	return true


func cancel_guided_upgrade_tutorial() -> void:
	_guided_tutorial_active = false
	_guided_tutorial_step = ""
	_tutorial_overlay.hide()

func is_guided_upgrade_tutorial_complete() -> bool:
	return not _guided_tutorial_active and _guided_tutorial_step == "complete"


func _build_tutorial_spotlight() -> void:
	_tutorial_overlay = Control.new()
	_tutorial_overlay.name = "GuidedUpgradeSpotlight"
	_tutorial_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_overlay.z_index = 1000
	_tutorial_overlay.z_as_relative = false
	_tutorial_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_tutorial_overlay.hide()
	add_child(_tutorial_overlay)
	for panel_name in ["Top", "Bottom", "Left", "Right"]:
		var panel := ColorRect.new()
		panel.name = panel_name
		panel.color = Color(0.015, 0.012, 0.025, 0.84)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_tutorial_overlay.add_child(panel)
		_tutorial_panels.append(panel)
	_tutorial_frame = Panel.new()
	_tutorial_frame.name = "FocusFrame"
	_tutorial_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0)
	frame_style.border_color = Color("ffe18a")
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(7)
	_tutorial_frame.add_theme_stylebox_override("panel", frame_style)
	_tutorial_overlay.add_child(_tutorial_frame)
	_tutorial_hint = Label.new()
	_tutorial_hint.name = "Instruction"
	_tutorial_hint.anchor_left = 0.0
	_tutorial_hint.anchor_right = 1.0
	_tutorial_hint.anchor_top = 0.04
	_tutorial_hint.anchor_bottom = 0.04
	_tutorial_hint.offset_left = 16
	_tutorial_hint.offset_right = -16
	_tutorial_hint.offset_bottom = 52
	_tutorial_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_hint.add_theme_font_size_override("font_size", 16)
	_tutorial_hint.add_theme_color_override("font_color", Color("fff2cf"))
	_tutorial_hint.add_theme_color_override("font_outline_color", Color("17111c"))
	_tutorial_hint.add_theme_constant_override("outline_size", 5)
	_tutorial_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_overlay.add_child(_tutorial_hint)


func _guided_target() -> Control:
	if not is_instance_valid(_active_graph):
		return null
	var nodes := _active_graph.find_children("*", "Control", true, false)
	if _guided_tutorial_step == "choose_form":
		for candidate in nodes:
			if candidate is SkillTreeNode and candidate.action_label == "CHỌN NGUYÊN TỐ" and candidate.action_available:
				return candidate as Control
	elif _guided_tutorial_step == "confirm_form" or _guided_tutorial_step == "confirm_skill":
		return _confirm_button if is_instance_valid(_confirm_button) and _confirm_button.visible and not _confirm_button.disabled else null
	elif _guided_tutorial_step == "choose_skill":
		for candidate in nodes:
			if candidate is SkillTreeNode and str(candidate.get_meta("guided_skill_id", "")).begins_with("active_") and candidate.action_available and not candidate.purchased:
				return candidate as Control
	return null


func _advance_guided_tutorial() -> void:
	if _guided_tutorial_step == "confirm_form" and not GameManager.weapon_form.is_empty():
		_guided_tutorial_step = "choose_skill"
	elif _guided_tutorial_step == "confirm_skill" and GameManager.unlocked_skills.has(_guided_skill_id):
		_guided_tutorial_step = "complete"
		_guided_tutorial_active = false
		_tutorial_overlay.hide()
	elif _guided_tutorial_step == "choose_form" and is_instance_valid(_selected_node) and _selected_node.action_label == "CHỌN NGUYÊN TỐ":
		_guided_tutorial_step = "confirm_form"
	elif _guided_tutorial_step == "choose_skill" and is_instance_valid(_selected_node):
		var selected_id := str(_selected_node.get_meta("guided_skill_id", ""))
		if selected_id.begins_with("active_") and _selected_node.action_available:
			_guided_skill_id = selected_id
			_guided_tutorial_step = "confirm_skill"


func _update_tutorial_spotlight() -> void:
	if not is_instance_valid(_tutorial_overlay) or not _guided_tutorial_active:
		return
	var instructions := {
		"choose_form": "Chọn 1 trong 4 hệ miễn phí",
		"confirm_form": "Xác nhận hệ %s" % (_selected_node.title_text if is_instance_valid(_selected_node) else ""),
		"choose_skill": "Chọn chiêu đầu tiên đang sáng",
		"confirm_skill": "Dùng 1 SP để học chiêu",
	}
	_tutorial_hint.text = str(instructions.get(_guided_tutorial_step, ""))
	var target := _guided_target()
	if target == null or not target.is_visible_in_tree():
		for panel in _tutorial_panels:
			panel.position = Vector2.ZERO
			panel.size = _tutorial_overlay.size
		_tutorial_frame.hide()
		return
	var overlay_inverse := _tutorial_overlay.get_global_transform_with_canvas().affine_inverse()
	var target_transform := overlay_inverse * target.get_global_transform_with_canvas()
	var focus_rect: Rect2 = (target_transform * Rect2(Vector2.ZERO, target.size)).grow(10.0)
	if _guided_tutorial_step == "choose_form":
		# Open the entire elemental choice, not just the first available button.
		for node in _active_graph._nodes:
			if node is SkillTreeNode and node.action_label == "CHỌN NGUYÊN TỐ" and node.action_available:
				var rect := Rect2(Vector2.ZERO, node.size)
				focus_rect = focus_rect.merge((overlay_inverse * node.get_global_transform_with_canvas() * rect).grow(10))
	var bounds := Rect2(Vector2.ZERO, _tutorial_overlay.size)
	focus_rect = focus_rect.intersection(bounds)
	# Keep shade seams on whole pixels along the lit area.
	var canvas := _tutorial_overlay.get_global_transform_with_canvas()
	var screen_rect := canvas * focus_rect
	screen_rect.position = screen_rect.position.floor()
	screen_rect.end = (canvas * focus_rect).end.ceil()
	focus_rect = (canvas.affine_inverse() * screen_rect).intersection(bounds)
	var regions: Array[Rect2] = [
		Rect2(0, 0, bounds.size.x, focus_rect.position.y),
		Rect2(0, focus_rect.end.y, bounds.size.x, bounds.end.y - focus_rect.end.y),
		Rect2(0, focus_rect.position.y, focus_rect.position.x, focus_rect.size.y),
		Rect2(focus_rect.end.x, focus_rect.position.y, bounds.end.x - focus_rect.end.x, focus_rect.size.y),
	]
	for index in _tutorial_panels.size():
		_tutorial_panels[index].position = regions[index].position
		_tutorial_panels[index].size = regions[index].size
	_tutorial_frame.position = focus_rect.position
	_tutorial_frame.size = focus_rect.size
	_tutorial_frame.show()


func _match_parent_canvas_scale() -> void:
	var parent_canvas := get_parent() as CanvasLayer
	if parent_canvas == null:
		return
	var canvas_transform: Transform2D = parent_canvas.transform
	var scale_x := canvas_transform.x.length()
	var scale_y := canvas_transform.y.length()
	if scale_x > 0.001 and scale_y > 0.001:
		scale = Vector2(1.0 / scale_x, 1.0 / scale_y)


func _input(event: InputEvent) -> void:
	if _guided_tutorial_active and (event.is_action_pressed("skill_tree") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.button_index >= MOUSE_BUTTON_WHEEL_UP and event.button_index <= MOUSE_BUTTON_WHEEL_DOWN)):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_reset_shade) and _reset_shade.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_skill_tree_reset()
			get_viewport().set_input_as_handled()
		return
	if _book_dragging:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_book_dragging = false
		elif event is InputEventMouseMotion:
			_book_offset += get_global_transform_with_canvas().basis_xform_inv(event.relative)
			_layout_book()
			get_viewport().set_input_as_handled()
			return
	var inventory_menu := get_node_or_null("/root/InventoryMenu")
	if inventory_menu != null and inventory_menu.is_open:
		return
	var pause_menu := get_node_or_null("/root/PauseMenu")
	if pause_menu != null and pause_menu.is_open:
		return
	if event.is_echo():
		return
	if event.is_action_pressed("skill_tree"):
		set_open(not _is_open)
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


func _notify_hud(open: bool) -> void:
	var hud: Node = get_parent()
	while hud != null and not hud.has_method("set_skill_tree_open"):
		hud = hud.get_parent()
	if hud != null:
		hud.call("set_skill_tree_open", open)


func set_open(open: bool) -> void:
	if _guided_tutorial_active and not open:
		return
	# Never capture a pause owned by a cinematic or another gameplay system.
	# Our own opening/closing transitions may still reverse while paused.
	if open and GameManager.is_dialogue_active():
		return
	if open and get_tree().paused and not _owns_pause:
		return
	if open == _is_open:
		return
	if open and not _is_open:
		var rewards := _arcana_controller()
		if rewards != null:
			rewards.scan_rooms()
			if not rewards.pending.is_empty() and rewards.can_inscribe(): _tab = "arcana"
	_is_open = open
	_book_dragging = false
	# Finish the current leaf before reversing. Rapid T/Escape changes only
	# the final intent, without jumping to an unrelated sprite frame.
	if _transitioning:
		return
	if open:
		_begin_open()
	else:
		_begin_close()


func _begin_open() -> void:
	_transitioning = true
	if not _owns_pause:
		_pause_before_open = get_tree().paused
		_mouse_mode_before_open = Input.mouse_mode
		_owns_pause = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_notify_hud(true)
	visible = true
	_book_body.visible = true
	_page_content.visible = false
	_page_content.modulate.a = 0.0
	_book_art.visible = false
	_presentation = 0.78
	_shade.modulate.a = 0.0
	_layout_book()
	_refresh()
	_new_sequence()
	_transition.hide()
	var actor := get_tree().get_first_node_in_group("player") as Player
	if actor != null:
		_opening_burst = preload("res://scenes/player/battle_vfx.gd").book_open(actor)
		_book_animation.tween_interval(0.45)
	_book_animation.tween_property(_shade, "modulate:a", 1.0, 0.14)
	_append_sheet(BOOK_OPEN_SHEET, 4, 3)
	if _tab == "arcana":
		for turn in ARCANA_PAGE_TURNS:
			_append_sheet(BOOK_TURN_LEFT_SHEET, 4, 4)
	_book_animation.tween_callback(_show_open_frame)
	_book_animation.tween_property(_page_content, "modulate:a", 1.0, 0.18)
	_book_animation.tween_callback(_finish_open)


func _begin_close() -> void:
	if is_instance_valid(_opening_burst): _opening_burst.queue_free()
	_reward_panel.hide()
	_transitioning = true
	_page_content.process_mode = Node.PROCESS_MODE_DISABLED
	_new_sequence()
	_book_animation.tween_property(_page_content, "modulate:a", 0.0, 0.12)
	_book_animation.tween_callback(func() -> void:
		_page_content.visible = false
		_book_art.visible = false)
	_append_sheet(BOOK_CLOSE_SHEET, 4, 3)
	_book_animation.tween_property(_shade, "modulate:a", 0.0, 0.14)
	_book_animation.tween_callback(_finish_close)


func _new_sequence() -> void:
	if _book_animation != null and _book_animation.is_valid():
		_book_animation.kill()
	_book_animation = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)


func _append_sheet(path: String, columns: int, rows: int) -> void:
	var sheet: Texture2D = _sheet_cache.get(path) as Texture2D
	if sheet == null:
		push_warning("SkillTree: missing book animation sheet: %s" % path)
		return
	var frame_size := Vector2(sheet.get_width() / columns, sheet.get_height() / rows)
	var frame_count := columns * rows
	for index in frame_count:
		var region := Rect2(Vector2(index % columns, int(index / columns)) * frame_size, frame_size)
		var progress := float(index) / float(frame_count - 1)
		_book_animation.tween_callback(_set_transition_frame.bind(sheet, region, progress, path, _sheet_bounds[path][index]))
		_book_animation.tween_interval(BOOK_EDGE_FRAME_SECONDS if index == 0 or index == frame_count - 1 else BOOK_FRAME_SECONDS)


func _set_transition_frame(sheet: Texture2D, region: Rect2, progress: float, path: String, bounds: Rect2) -> void:
	_transition_atlas.atlas = sheet
	_transition_atlas.region = region
	_transition.visible = true
	if path == BOOK_OPEN_SHEET:
		_presentation = lerpf(0.78, 1.0, progress)
	elif path == BOOK_CLOSE_SHEET:
		_presentation = lerpf(1.0, 0.78, progress)
	else:
		_presentation = 1.0
	_frame_bounds = bounds
	_layout_book()


func _show_open_frame() -> void:
	_transition.visible = false
	_book_art.visible = true
	_page_content.visible = true
	_page_content.process_mode = Node.PROCESS_MODE_DISABLED
	_presentation = 1.0
	_frame_bounds = Rect2(Vector2(52.0, 336.0), BOOK_ART_SIZE)
	_layout_book()


func _finish_open() -> void:
	_transitioning = false
	_page_turning = false
	_page_content.process_mode = Node.PROCESS_MODE_INHERIT
	_layout_book()
	if _tab == "arcana":
		_book_art.hide()
		_page_content.hide()
		_reward_panel.show()
		_layout_reward()
	if not _is_open:
		_begin_close()


func _finish_close() -> void:
	var arcana := _arcana_controller()
	if arcana != null:
		arcana.is_open = false
	_transition.visible = false
	visible = false
	_transitioning = false
	if _is_open:
		_begin_open()
		return
	_notify_hud(false)
	_restore_pause()
	_tab = "weapon" # The inscription page has no manual tab after closing.
	_route_reward_controls(false)


func _restore_pause() -> void:
	if _owns_pause:
		get_tree().paused = _pause_before_open
		Input.mouse_mode = _mouse_mode_before_open
		_owns_pause = false


func _exit_tree() -> void:
	if is_instance_valid(_opening_burst): _opening_burst.queue_free()
	if _book_animation != null and _book_animation.is_valid():
		_book_animation.kill()
	if _owns_pause:
		_notify_hud(false)
		_restore_pause()


func is_open() -> bool:
	return visible


func _turn_to_tab(tab_id: String) -> void:
	if tab_id=="divine" and POWERS.owned().is_empty(): return
	if tab_id == _tab or _transitioning or not _is_open:
		return
	_page_turning = true
	_transitioning = true
	_page_content.process_mode = Node.PROCESS_MODE_DISABLED
	_new_sequence()
	_book_animation.tween_property(_page_content, "modulate:a", 0.0, 0.10)
	_book_animation.tween_callback(func() -> void:
		_page_content.visible = false
		_book_art.visible = false)
	var turns := ARCANA_PAGE_TURNS if tab_id == "arcana" or _tab == "arcana" else 1
	for turn in turns:
		_append_sheet(BOOK_TURN_RIGHT_SHEET if _tab == "arcana" or tab_id == "weapon" else BOOK_TURN_LEFT_SHEET, 4, 4)
	_book_animation.tween_callback(func() -> void:
		_tab = tab_id
		_refresh()
		_show_open_frame())
	_book_animation.tween_property(_page_content, "modulate:a", 1.0, 0.16)
	_book_animation.tween_callback(_finish_open)


func _build() -> void:
	for path in [BOOK_OPEN_SHEET, BOOK_CLOSE_SHEET, BOOK_TURN_LEFT_SHEET, BOOK_TURN_RIGHT_SHEET]:
		_sheet_cache[path] = load(path)
		var sheet := _sheet_cache[path] as Texture2D
		var bounds: Array[Rect2] = []
		if sheet != null:
			var source := sheet.get_image()
			for index in (12 if path == BOOK_OPEN_SHEET or path == BOOK_CLOSE_SHEET else 16):
				var cell := Rect2i(Vector2i(index % 4, int(index / 4)) * 272, Vector2i(272, 272))
				var used := source.get_region(cell).get_used_rect()
				bounds.append(Rect2(Vector2(used.position) * 4.0, Vector2(used.size) * 4.0))
		_sheet_bounds[path] = bounds
	_shade = ColorRect.new()
	_shade.color = Color(0.055, 0.038, 0.028, 0.9)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	ART.add_background(_shade, 0.27)

	_book_body = Control.new()
	_book_body.name = "Spellbook"
	_book_body.size = BOOK_DESIGN_SIZE
	_book_body.pivot_offset = BOOK_PIVOT
	_book_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book_body)
	_book_art = _make_book_texture("OpenBookArtwork")
	var book_atlas := AtlasTexture.new()
	book_atlas.atlas = _sheet_cache[BOOK_OPEN_SHEET]
	book_atlas.region = BOOK_OPEN_FRAME
	book_atlas.filter_clip = true
	_book_art.texture = book_atlas
	_book_art.material = FOLIO.paper()
	_book_body.add_child(_book_art)

	_page_content = Control.new()
	_page_content.name = "BookPageContent"
	_page_content.size = BOOK_DESIGN_SIZE
	_page_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_body.add_child(_page_content)
	_folio = FOLIO.new()
	_folio.size = BOOK_DESIGN_SIZE
	_portrait_paper = Panel.new()
	_portrait_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_paper.size = Vector2(448, 1016)
	_portrait_paper.position = BOOK_PIVOT - _portrait_paper.size * 0.5
	var parchment := StyleBoxFlat.new()
	parchment.bg_color = Color("f0e0ac")
	parchment.border_color = Color("aa7841")
	parchment.set_border_width_all(5)
	parchment.set_corner_radius_all(14)
	_portrait_paper.add_theme_stylebox_override("panel", parchment)
	_portrait_paper.hide()
	_portrait_paper.material = FOLIO.paper(true)
	_page_content.add_child(_portrait_paper)
	_page_content.add_child(_folio)

	var drag_handle := Control.new()
	drag_handle.name = "BookDragHandle"
	drag_handle.visible = not preload("res://ui/mobile_controls.gd").is_mobile_device()
	drag_handle.position = Vector2(100, 316)
	drag_handle.size = Vector2(880, 38)
	drag_handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	drag_handle.gui_input.connect(_on_book_drag_input)
	_page_content.add_child(drag_handle)
	var drag_hint := _label("Kéo để di chuyển", 15, Color("f5db9e"))
	drag_hint.position = Vector2(360, 5)
	drag_hint.add_theme_color_override("font_outline_color", Color("261630"))
	drag_hint.add_theme_constant_override("outline_size", 4)
	drag_handle.add_child(drag_hint)

	var left := VBoxContainer.new()
	left.name = "LeftPage"
	left.position = Vector2(104.0, 388.0)
	left.size = Vector2(384.0, 584.0)
	left.add_theme_constant_override("separation", 9)
	_page_content.add_child(left)
	var imprint := _label("T O W E R   O F   A R C A N A", 13, Color("6c5035"))
	imprint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	imprint.name = "Imprint"
	left.add_child(imprint)
	var title := _label("Cổ Thư", 38, INK)
	_book_title = title
	var serif := preload("res://ui/ui_fonts.gd").TITLE
	title.add_theme_font_override("font", serif)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(title)
	_balance_label = _label("", 14, Color("5a4028"))
	_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_balance_label)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 5.0
	_progress.show_percentage = false
	_progress.max_value = 100.0
	_progress.add_theme_stylebox_override("background", _progress_style(Color("c9b181")))
	_progress.add_theme_stylebox_override("fill", _progress_style(Color("852d1e")))
	left.add_child(_progress)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	left.add_child(tabs)
	_add_tab(tabs, "weapon", "I · VŨ KHÍ")
	_add_tab(tabs, "character", "II · NHÂN VẬT")
	_add_tab(tabs, "divine", "III · THẦN LỰC")
	var left_rule := HSeparator.new()
	var left_rule_style := StyleBoxLine.new()
	left_rule_style.color = Color(0.46, 0.31, 0.16, 0.38)
	left_rule_style.thickness = 1
	left_rule.add_theme_stylebox_override("separator", left_rule_style)
	left.add_child(left_rule)
	_divine_list = VBoxContainer.new()
	_divine_list.name = "OwnedDivinePowers"
	_divine_list.add_theme_constant_override("separation", 10)
	_divine_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_divine_list)
	_description_title = _label("", 22, INK)
	_description_title.add_theme_font_override("font", serif)
	_description_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_description_title)
	_description_meta_box = PanelContainer.new()
	_description_meta_box.name = "DescriptionMetaBadge"
	_description_meta_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_description_meta_box.visible = false
	var meta_style := StyleBoxFlat.new()
	meta_style.bg_color = Color("f9e4ad70")
	meta_style.border_color = Color("a67c46")
	meta_style.set_border_width_all(1)
	meta_style.set_border_width(SIDE_LEFT, 4)
	meta_style.content_margin_left = 10.0
	meta_style.content_margin_right = 10.0
	meta_style.content_margin_top = 4.0
	meta_style.content_margin_bottom = 4.0
	_description_meta_box.add_theme_stylebox_override("panel", meta_style)
	_description_meta = _label("", 13, Color("54260e"))
	_description_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_meta_box.add_child(_description_meta)
	left.add_child(_description_meta_box)
	# Scroll long descriptions on the paper while keeping the action pinned.
	var scroll := ScrollContainer.new()
	_description_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_parchment_scrollbar(scroll)
	left.add_child(scroll)
	_description_body = _label("", 17, Color("382014"))
	_description_body.add_theme_constant_override("line_spacing", 3)
	_description_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var description_column := VBoxContainer.new()
	description_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description_column.add_theme_constant_override("separation", 6)
	scroll.add_child(description_column)
	description_column.add_child(_description_body)
	_arcana_lines = HBoxContainer.new()
	_arcana_lines.add_theme_constant_override("separation", 10)
	description_column.add_child(_arcana_lines)
	_divine_note = _label("", 20, Color("7b2b1a"))
	_divine_note.add_theme_font_override("font", serif)
	_divine_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_divine_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_divine_note)
	_confirm_button = Button.new()
	_confirm_button.custom_minimum_size.y = 38.0
	_confirm_button.add_theme_font_size_override("font_size", 14)
	_style_book_button(_confirm_button, true)
	_confirm_button.visible = true
	_confirm_button.disabled = true
	_confirm_button.text = "CHỌN KỸ NĂNG"
	_confirm_button.pressed.connect(_confirm_selected_node_action)
	left.add_child(_confirm_button)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	left.add_child(footer)
	var reset := Button.new()
	_reset_trigger_button = reset
	reset.text = "Hoàn điểm"
	reset.custom_minimum_size = Vector2(0.0, 36.0)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.add_theme_font_size_override("font_size", 14)
	_style_book_button(reset)
	reset.pressed.connect(_request_skill_tree_reset)
	footer.add_child(reset)
	var close := Button.new()
	close.text = "Khép sách"
	close.custom_minimum_size = Vector2(0.0, 36.0)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.add_theme_font_size_override("font_size", 14)
	_style_book_button(close, true)
	close.pressed.connect(func() -> void: set_open(false))
	footer.add_child(close)


	var right := VBoxContainer.new()
	right.name = "RightPage"
	right.position = Vector2(580.0, 388.0)
	right.size = Vector2(404.0, 584.0)
	right.add_theme_constant_override("separation", 7)
	_page_content.add_child(right)
	_chapter_title = _label("", 22, INK)
	_chapter_title.add_theme_font_override("font", serif)
	_chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_chapter_title)
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	right.add_child(_content)
	var hint := _label("Cuộn: thu / phóng · Chuột trái/giữa: kéo", 13, Color("5a4028"))
	_folio_hint = hint
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(hint)
	_page_number = _label("", 14, Color("4d3420"))
	_page_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_page_number)
	_transition = _make_book_texture("BookAnimation")
	_transition_atlas = AtlasTexture.new()
	_transition_atlas.filter_clip = true
	_transition.texture = _transition_atlas
	_transition.material = FOLIO.paper(false, true)
	_transition.visible = false
	_book_body.add_child(_transition)
	_book_close = ART.close_button(set_open.bind(false), "")
	_book_close.custom_minimum_size = Vector2(38, 36)
	add_child(_book_close)
	_input_shield = Control.new()
	_input_shield.name = "MovingPageInputShield"
	_input_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_input_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_input_shield.visible = false
	add_child(_input_shield)
	_build_reward_panel()
	_build_reset_confirmation()
	_reset_shade.visibility_changed.connect(_sync_book_close)
	_sync_book_close()
	_layout_book()


func _make_book_texture(node_name: String) -> TextureRect:
	var art := TextureRect.new()
	art.name = node_name
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = BOOK_DESIGN_SIZE
	art.modulate = Color(1.0, 0.94, 0.83)
	return art


func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _add_tab(parent: HBoxContainer, tab_id: String, label_text: String) -> void:
	var button := Button.new()
	button.text = label_text
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 34.0
	button.add_theme_font_size_override("font_size", 12)
	button.clip_text = false
	_style_codex_tab(button, tab_id == _tab)
	button.pressed.connect(func() -> void:
		button.set_pressed_no_signal(tab_id == _tab)
		_turn_to_tab(tab_id))
	_tabs[tab_id] = button
	parent.add_child(button)


func _style_codex_tab(button: Button, active: bool) -> void:
	preload("res://ui/ui_feedback.gd").attach_button(button, {"click_sound": "tab", "hover_scale": 1.02})
	_style_codex_button(button, active)
	button.add_theme_font_size_override("font_size", 13)


func _style_codex_button(button: Button, dark: bool) -> void:
	for state: String in ["normal", "pressed", "hover_pressed", "hover", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		var hot := state in ["hover", "hover_pressed"]
		var filled := dark and state != "disabled"
		box.bg_color = Color("6d201a") if filled else Color("f5db9b66")
		if hot:
			box.bg_color = Color("913821") if filled else Color("ffe3a9bc")
		box.border_color = Color("b98945") if filled else Color("8e5529")
		box.set_border_width_all(1)
		box.border_width_bottom = 3 if filled else 2
		box.set_corner_radius_all(5)
		box.corner_detail = 1
		if state == "focus":
			box.draw_center = false
			box.border_color = Color("eaa73e")
			box.set_border_width_all(2)
		button.add_theme_stylebox_override(state, box)
		var key := "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override(key, Color("ffe4a5") if filled else INK)
	button.add_theme_constant_override("outline_size", 0)


func _style_parchment_scrollbar(scroll: ScrollContainer) -> void:
	var vbar := scroll.get_v_scroll_bar()
	if vbar == null:
		return
	vbar.custom_minimum_size.x = 6.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.55, 0.42, 0.24, 0.16)
	track.set_corner_radius_all(3)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(0.58, 0.41, 0.22, 0.65)
	grabber.set_corner_radius_all(3)
	var grabber_hi := StyleBoxFlat.new()
	grabber_hi.bg_color = Color(0.49, 0.33, 0.16, 0.88)
	grabber_hi.set_corner_radius_all(3)
	vbar.add_theme_stylebox_override("scroll", track)
	vbar.add_theme_stylebox_override("grabber", grabber)
	vbar.add_theme_stylebox_override("grabber_highlight", grabber_hi)
	vbar.add_theme_stylebox_override("grabber_pressed", grabber_hi)


func set_description_meta(text: String) -> void:
	if not is_instance_valid(_description_meta_box) or not is_instance_valid(_description_meta):
		return
	_description_meta.text = text
	_description_meta_box.visible = not text.is_empty()


# After the leaf animation, stack the existing graph and detail controls on
# narrow screens. Keep the original focus, purchase callbacks and scroll state.
func _stack_pages(stacked: bool) -> void:
	var left := _page_content.get_node("LeftPage") as VBoxContainer
	var right := _page_content.get_node("RightPage") as VBoxContainer
	_portrait_paper.visible = stacked
	_folio.stacked = stacked
	_page_content.get_node("BookDragHandle").visible = not stacked and not preload("res://ui/mobile_controls.gd").is_mobile_device()
	_book_art.visible = not stacked
	_page_number.visible = not stacked
	_folio_hint.visible = not stacked and not preload("res://ui/mobile_controls.gd").is_mobile_device()
	_book_title.visible = not stacked
	left.get_node("Imprint").visible = not stacked
	left.add_theme_constant_override("separation", 7 if stacked else 12)
	var origin := _portrait_paper.position + Vector2(22, 16)
	right.position = origin if stacked else Vector2(580, 390)
	right.size = Vector2(404, 508 if stacked else 580)
	left.position = origin + Vector2(0, 524) if stacked else Vector2(104, 390)
	left.size = Vector2(404, 456) if stacked else Vector2(384, 580)

	_sync_book_close()

func _layout_book() -> void:
	if not is_instance_valid(_book_body):
		return
	var viewport_size := get_viewport_rect().size
	var safe := get_viewport_rect()
	if OS.has_feature("mobile"):
		var screen_to_view := get_viewport().get_screen_transform().affine_inverse()
		var device_safe := screen_to_view * Rect2(DisplayServer.get_display_safe_area())
		if safe.intersects(device_safe):
			safe = safe.intersection(device_safe)
	safe = safe.grow(-8.0)
	if _page_content.visible and _tab != "arcana":
		var stacked := safe.size.y > safe.size.x * 1.15
		_stack_pages(stacked)
		if stacked:
			var fit_page := minf(safe.size.x / _portrait_paper.size.x, safe.size.y / _portrait_paper.size.y)
			_book_body.scale = Vector2.ONE * fit_page
			_book_body.position = safe.get_center() - BOOK_PIVOT
			if preload("res://ui/mobile_controls.gd").is_mobile_device():
				_book_close.size = _book_close.get_combined_minimum_size()
				_book_close.position = Vector2(safe.end.x - _book_close.size.x, safe.position.y)
			return
	var close_size := _book_close.get_combined_minimum_size()
	var gutter := close_size.x + 8.0
	var fit := minf(viewport_size.x * 0.94 / BOOK_ART_SIZE.x, viewport_size.y * 0.92 / BOOK_ART_SIZE.y)
	# Fit upright leaves too, without cropping the cover or changing frame geometry.
	fit = minf(fit, viewport_size.y * 0.92 / maxf(_frame_bounds.size.y, 1.0))
	fit = minf(fit, viewport_size.x * 0.94 / maxf(_frame_bounds.size.x, 1.0))
	fit = minf(fit, (safe.size.x - gutter) / maxf(_frame_bounds.size.x, 1.0))
	_book_body.scale = Vector2.ONE * fit * _presentation
	var top := viewport_size.y * 0.5 + (_frame_bounds.position.y - BOOK_PIVOT.y) * _book_body.scale.y
	var bottom := top + _frame_bounds.size.y * _book_body.scale.y
	var shift := clampf(0.0, viewport_size.y * 0.04 - top, viewport_size.y * 0.96 - bottom)
	var left := viewport_size.x * 0.5 + (_frame_bounds.position.x - BOOK_PIVOT.x) * _book_body.scale.x
	var right := left + _frame_bounds.size.x * _book_body.scale.x
	var shift_x := clampf(0.0, viewport_size.x * 0.03 - left, viewport_size.x * 0.97 - right)
	var centered := viewport_size * 0.5 - BOOK_PIVOT + Vector2(shift_x, shift)
	_book_body.position = centered
	# Keep the drag handle reachable even when the player moves the book to an edge.
	var handle_bounds := _book_body.get_transform() * Rect2(Vector2(100, 316), Vector2(880, 38))
	_book_offset.x = clampf(_book_offset.x, 8.0 - handle_bounds.position.x, viewport_size.x - 8.0 - handle_bounds.end.x)
	_book_offset.y = clampf(_book_offset.y, 8.0 - handle_bounds.position.y, viewport_size.y - 16.0 - handle_bounds.end.y)
	_book_body.position = centered + _book_offset
	var book_bounds := _book_body.get_transform() * _frame_bounds
	_book_body.position.x -= maxf(0.0, book_bounds.end.x + gutter - safe.end.x)
	book_bounds = _book_body.get_transform() * _frame_bounds
	_book_close.size = close_size
	_book_close.position = Vector2(
		maxf(safe.position.x, book_bounds.end.x + 8.0),
		clampf(book_bounds.position.y + 12.0, safe.position.y, safe.end.y - close_size.y))
	_layout_reward()


func _sync_book_close() -> void:
	if is_instance_valid(_book_close):
		_book_close.visible = _is_open and not _transitioning and not _guided_tutorial_active \
			and _tab != "arcana" and not _reset_shade.visible and (not _portrait_paper.visible or preload("res://ui/mobile_controls.gd").is_mobile_device())


func _refresh() -> void:
	if not is_instance_valid(_content):
		return
	if is_instance_valid(_selected_node):
		_selected_node.focused = false
		_selected_node.queue_redraw()
	_selected_node = null
	_hovered_node = null
	_confirm_button.release_focus()
	_confirm_button.visible = false
	if _tab=="divine" and POWERS.owned().is_empty(): _tab="weapon"
	var divine := _tab=="divine"
	_divine_list.visible=divine
	_divine_note.visible = divine
	_description_title.visible=not divine
	_description_scroll.visible=not divine
	_balance_label.visible=not divine
	_progress.visible=not divine
	var total_points: int = GameManager.total_skill_points()
	var spent_points: int = GameManager.allocated_skill_points()
	_balance_label.text = "%d SP khả dụng   ·   %d / %d SP đã phân bổ" % [GameManager.skill_points, spent_points, total_points]
	_progress.value = 0.0 if total_points == 0 else 100.0 * float(spent_points) / float(total_points)
	_chapter_title.text = "I · Vũ khí và nguyên tố" if _tab == "weapon" else "II · Nhân vật"
	_page_number.text = "—  TRANG 1–2 · PHẦN I  —" if _tab == "weapon" else "—  TRANG 3–4 · PHẦN II  —"
	for tab_id: String in _tabs:
		(_tabs[tab_id] as Button).visible = _tab != "arcana" and (tab_id != "divine" or not POWERS.owned().is_empty())
		(_tabs[tab_id] as Button).set_pressed_no_signal(tab_id == _tab)
		_style_codex_tab(_tabs[tab_id] as Button, tab_id == _tab)
	set_description_meta("")
	_reset_skill_description()
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	var arcana := _arcana_controller()
	if arcana != null:
		arcana.is_open = _is_open and _tab == "arcana"
	for line: Node in _arcana_lines.get_children():
		_arcana_lines.remove_child(line)
		line.queue_free()
	var violet := _tab == "arcana"
	_route_reward_controls(violet)
	_arcana_lines.visible = violet
	_book_art.modulate = Color("b9a2ef") if violet else Color.WHITE
	_transition.modulate = _book_art.modulate
	_shade.color = Color(0.055, 0.025, 0.12, 0.92) if violet else Color(0.055, 0.038, 0.028, 0.9)
	_book_title.text = "Cổ thư ấn chú" if violet else "Cổ Thư"
	_folio_hint.text = "◈ Chọn ấn · Chọn dòng · Xác nhận" if violet else "Cuộn: thu / phóng · Chuột trái/giữa: kéo"
	_reset_trigger_button.visible = not violet and not divine
	if divine:
		_confirm_button.visible=false
		_page_number.text="— TRANG 5–6 · PHẦN III —"
		preload("res://ui/divine_power_page.gd").build(self)
	elif violet:
		_build_arcana_page()
	elif _tab == "weapon":
		_build_weapon_tree()
	else:
		_build_character_tree()

func _build_weapon_tree() -> void:
	var current_form: String = GameManager.weapon_form
	_reset_skill_description()
	var graph: SkillTreeGraph = TREE_GRAPH.new()
	_prepare_graph(graph)
	var root_color := Color("e5d08d")
	var root_position := Vector2(0.5, 0.78)
	if current_form == "":
		_make_node(graph, root_position, "sword", "Khởi đầu", "CHỌN HỆ", root_color, false, true, false, "Chọn nguyên tố miễn phí", Callable(), _stat_icon_path("sword"))
		var roles := {"wind": "Cơ động", "fire": "Thiêu đốt", "ice": "Khống chế", "lightning": "Chí mạng"}
		var form_positions: Array[Vector2] = [Vector2(0.27, 0.57), Vector2(0.73, 0.57), Vector2(0.27, 0.27), Vector2(0.73, 0.27)]
		for index in FORMS.size():
			var form_data: Dictionary = FORMS[index]
			var position: Vector2 = form_positions[index]
			var form_id: String = str(form_data["id"])
			var form_color: Color = form_data["color"]
			var already_chosen := int(GameManager.skill_allocations.get("form_" + form_id, 0)) > 0
			var can_choose := GameManager.can_purchase_skill("form_" + form_id)
			graph.add_link(root_position, position, form_color.darkened(0.15), already_chosen)
			var form_callback := func() -> void:
				GameManager.spend_skill_point("form_" + form_id, form_id)
			var form_tooltip := "%s\nChọn miễn phí. Dùng 1 SP học Z để mở các nội tại.\n%s" % [str(form_data["name"]), str(NORMAL_ATTACK_TRAITS.get(form_id, ""))]
			_make_node(graph, position, form_id.substr(0, 1).to_upper(), str(form_data["short"]), roles[form_id], form_color, can_choose, already_chosen, false, form_tooltip, form_callback, _skill_icon_path("form_" + form_id), true, "CHỌN NGUYÊN TỐ", GameManager.weapon_form != "")
		return

	var selected_form: Dictionary = _form_data(current_form)
	var form_color: Color = selected_form.color
	var form_position := Vector2(0.50, 0.81)
	_make_node(graph, form_position, current_form.substr(0, 1).to_upper(), str(selected_form.short), "ĐÃ CHỌN", form_color, false, true, true, str(selected_form.name), Callable(), _skill_icon_path("form_" + current_form))
	var mana_pos := Vector2(0.20, 0.81)
	var mana_rank := int(GameManager.skill_allocations.get("mana", 0))
	var mana_cap := GameManager.PROGRESSION.MANA_RANKS
	var mana_color := Color("70cafa")
	var per_rank := int(GameManager.PROGRESSION.MANA_PER_RANK)
	var mana_hint := "Nguồn Mana\n+%d Mana tối đa mỗi bậc.\nHiện tại +%d Mana · Tối đa +%d.\nMỗi bậc tốn 1 SP." % [per_rank, mana_rank * per_rank, mana_cap * per_rank]
	graph.add_link(form_position, mana_pos, mana_color, mana_rank > 0)
	var buy_mana := func() -> void: GameManager.spend_skill_point("mana")
	var mana := _make_node(graph, mana_pos, "", "Mana", "%d/%d" % [mana_rank, mana_cap], mana_color,
			GameManager.can_purchase_skill("mana"), mana_rank > 0, false, mana_hint, buy_mana,
			STAT_ICON_ROOT + "stat_mana.svg", false, "NÂNG MANA · 1 SP")
	mana.set_meta("passive_id", "mana")
	mana.set_meta("upgrade_pending", mana_rank < mana_cap)
	var active_names: Array = ACTIVE_SKILLS[current_form]
	var short_names: Array = ACTIVE_SHORT_NAMES[current_form]
	var active_positions: Array[Vector2] = [Vector2(0.50, 0.50), Vector2(0.80, 0.50)]
	for index in 2:
		var skill_id := "active_%s_%d" % [current_form, index + 1]
		var position: Vector2 = active_positions[index]
		graph.add_link(form_position if index == 0 else active_positions[index - 1], position, form_color.darkened(0.3), GameManager.unlocked_skills.has(skill_id))
		_add_skill_node(graph, position, skill_id, str(active_names[index]), str(short_names[index]), "Z" if index == 0 else "X", str(SKILL_DESCRIPTIONS.get(active_names[index], "Kỹ năng vũ khí.")), false, form_color)

	var ultimate_position := Vector2(0.80, 0.19)
	var ultimate_id := "ultimate_%s_2" % current_form
	var ultimate_name: String = ULTIMATE_SKILLS[current_form][1]
	graph.add_link(active_positions[1], ultimate_position, form_color.darkened(0.3), GameManager.unlocked_skills.has(ultimate_id))
	_add_skill_node(graph, ultimate_position, ultimate_id, ultimate_name, str(ULTIMATE_SHORT_NAMES[current_form][1]), "C", str(SKILL_DESCRIPTIONS.get(ultimate_name, "Tuyệt kỹ.")), true, form_color)

	var passives: Dictionary = GameManager.PROGRESSION.PASSIVES[current_form]
	var points := [Vector2(0.20, 0.50), Vector2(0.20, 0.19), Vector2(0.50, 0.19)]
	for index in passives.size():
		var key: String = passives.keys()[index]
		var info: Array = passives[key]
		var id := "passive_%s_%s" % [current_form, key]
		var rank := GameManager.passive_rank(current_form, key)
		var cap := GameManager.PROGRESSION.PASSIVE_RANKS
		var locked := not GameManager.skill_allocations.has(GameManager.PROGRESSION.definition(id).requires)
		var cost := "Tối đa" if rank >= cap else "1 SP mỗi bậc"
		var hint := "%s · %d/%d\n%s\n%s" % [info[0], rank, cap, info[2], cost]
		if key == "focus":
			hint += "\nĐạt 3/3 để mở hiệu ứng dạng 3 cho Z và X đã nâng cấp."
		if locked and key != "surge":
			hint += "\nCần học Z."
		var parent: Vector2 = points[0] if key == "surge" else active_positions[0]
		graph.add_link(parent, points[index], form_color, rank > 0)
		var buy := func() -> void: GameManager.spend_skill_point(id)
		var node := _make_node(graph, points[index], "", info[0], "%d/%d" % [rank, cap], form_color, GameManager.can_purchase_skill(id), rank > 0, false, hint, buy, _stat_icon_path(info[1]), false, "NÂNG NỘI TẠI · 1 SP", locked)
		node.set_meta("passive_id", id)


func _add_skill_node(graph: SkillTreeGraph, position: Vector2, skill_id: String, skill_name: String, short_name: String, icon: String, description: String, ultimate: bool, color: Color) -> void:
	var unlocked: bool = GameManager.unlocked_skills.has(skill_id)
	var key := "c" if ultimate else ("z" if skill_id.ends_with("_1") else "x")
	var form := skill_id.get_slice("_", 1)
	var upgrade_id := "upgrade_%s_%s" % [form, key]
	var upgraded := GameManager.is_skill_upgraded(skill_id)
	var purchase_id := upgrade_id if unlocked else skill_id
	var cost := GameManager.skill_point_cost(purchase_id)
	var can_buy := not upgraded and GameManager.can_purchase_skill(purchase_id)
	var rank_text := "%d SP" % cost
	var equipped := GameManager.active_skill_loadout().find(skill_id) if not ultimate else -1
	var is_selected := (ultimate and skill_id == GameManager.selected_ultimate_skill) or equipped >= 0
	if is_selected:
		rank_text = "%s · %d/2" % [key.to_upper(), 2 if upgraded else 1]
	var definition := GameManager.PROGRESSION.definition(skill_id)
	var player := get_tree().get_first_node_in_group("player") as Player
	description = SKILL_TEXT.describe(skill_id, player)
	if upgraded and not ultimate:
		description += "\nHiệu ứng dạng %d/3 · Dạng 3 cần %s bậc 3." % [GameManager.skill_visual_tier(skill_id), GameManager.PROGRESSION.PASSIVES[form].focus[0]]
	if not upgraded:
		description += "\n\nNâng cấp %s · %d SP\n%s" % [key.to_upper(), GameManager.skill_point_cost(upgrade_id), SKILL_TEXT.upgrade_description(form, key)]
	if not unlocked and definition.has("requires"):
		var prerequisite := str(definition.requires)
		var prerequisite_form := prerequisite.get_slice("_", 1)
		var prerequisite_name := str(ACTIVE_SKILLS[prerequisite_form][int(prerequisite.get_slice("_", 2)) - 1]) if prerequisite.begins_with("active_") else str({"wind": "Kiếm Gió", "fire": "Kiếm Lửa", "ice": "Kiếm Băng", "lightning": "Kiếm Sấm Sét"}.get(prerequisite_form, prerequisite_form))
		description += "\nCần học: " + prerequisite_name
	var tooltip := "%s\n%s\n%s" % [skill_name, description, "Đã mở khóa" if unlocked else "Tốn %d SP" % cost]
	var skill_callback := func() -> void:
		GameManager.spend_skill_point(purchase_id)
	var action_label := "HỌC TUYỆT KỸ · C" if ultimate else "HỌC CHIÊU · " + ("Z" if skill_id.ends_with("_1") else "X")
	if unlocked:
		action_label = "ĐÃ TỐI ĐA" if upgraded else "NÂNG %s · %d SP" % [key.to_upper(), cost]
	var prerequisite_missing := definition.has("requires") and not GameManager.skill_allocations.has(str(definition.requires)) and not GameManager.unlocked_skills.has(str(definition.requires))
	var skill_node := _make_node(graph, position, icon, short_name, rank_text, color, can_buy, unlocked, is_selected, tooltip, skill_callback, _skill_icon_path(_icon_kind_for_skill(skill_id)), false, action_label, not unlocked and prerequisite_missing)
	skill_node.set_meta("guided_skill_id", skill_id)
	skill_node.set_meta("upgrade_id", upgrade_id)
	skill_node.set_meta("upgrade_pending", unlocked and not upgraded)


func _build_character_tree() -> void:
	_active_graph = null
	_folio_hint.text = "Chỉ số hiện tại gồm trang bị và hiệu ứng"
	_confirm_button.hide()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var rows := [
		["Sinh lực tối đa", STATS.text(player.max_health)],
		["Mana tối đa", str(int(player.max_stamina))],
		["Sức đánh", STATS.text(player.attack_damage)],
		["Công kỹ năng", STATS.text(player.skill_attack_power())],
		["Chí mạng đòn thường", "%d%%" % roundi(player.melee_crit_chance() * 100)],
		["Tốc chạy", "%.1f m/s" % player.movement_speed],
		["Hồi lướt", "%.2f s" % player.dash_cooldown],
		["Cửa sổ phản thủ", "%.2f s" % player.parry_window],
		["Giảm ST phòng thủ", "%d%%" % roundi(Player.DEFEND_DAMAGE_REDUCTION * 100.0)],
	]
	for idx in rows.size():
		var pair: Array = rows[idx]
		var card := PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.84, 0.74, 0.53, 0.34 if idx % 2 == 0 else 0.16)
		card_style.border_color = Color(0.58, 0.43, 0.24, 0.28)
		card_style.border_width_bottom = 1
		card_style.set_corner_radius_all(4)
		card_style.content_margin_left = 12.0
		card_style.content_margin_right = 12.0
		card_style.content_margin_top = 6.0
		card_style.content_margin_bottom = 6.0
		card.add_theme_stylebox_override("panel", card_style)
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var title := _label(pair[0], 15, INK)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var val := _label(str(pair[1]).replace(".", ","), 16, Color("7e3d19"))
		val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(val)
		card.add_child(row)
		_content.add_child(card)


const STAT_ICON_ROOT := "res://assets/ui/skill_stats_v1/"

func _stat_icon_path(icon: String) -> String:
	var path := STAT_ICON_ROOT + "stat_" + icon + ".png"
	return path if ResourceLoader.exists(path) else ""

func _make_node(graph: SkillTreeGraph, position: Vector2, icon: String, title: String, rank: String, accent: Color, available: bool, purchased: bool, selected: bool, tooltip: String, callback: Callable = Callable(), icon_path: String = "", prominent_icon: bool = false, action_label: String = "HỌC KỸ NĂNG", locked: bool = false) -> SkillTreeNode:
	var node: SkillTreeNode = TREE_NODE.new()
	node.prominent_icon = prominent_icon
	node.layout_size = SkillTreeNode.LARGE_NODE_SIZE if prominent_icon else SkillTreeNode.NODE_SIZE
	node.icon_text = icon
	if icon_path != "":
		node.icon_texture = load(icon_path) as Texture2D
	node.title_text = title
	node.rank_text = rank
	node.accent_color = accent
	var tooltip_lines := tooltip.split("\n", false)
	node.detail_title = tooltip_lines[0] if not tooltip_lines.is_empty() else title
	node.description_text = "\n".join(tooltip_lines.slice(1)) if tooltip_lines.size() > 1 else tooltip
	node.action_label = action_label
	node.action_callback = callback
	node.available = available
	node.reachable = not locked
	node.action_available = available
	node.purchased = purchased
	node.selected = selected
	node.locked = locked
	node.tooltip_text = ""
	node.hover_changed.connect(_show_skill_description)
	node.activated.connect(_on_skill_node_activated.bind(node))
	graph.add_tree_node(node, position)
	return node


func _prepare_graph(graph: SkillTreeGraph) -> void:
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph.layout_offset_ratio = Vector2.ZERO
	graph.clip_contents = true
	graph.zoom_changed.connect(_on_graph_zoom_changed)
	_content.add_child(_make_zoom_controls())
	_content.add_child(graph)
	_active_graph = graph
	graph.set_zoom(_graph_zoom, _graph_zoom == 1.0)
	_update_zoom_label()


func _make_zoom_controls() -> HBoxContainer:
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.custom_minimum_size.y = 36.0
	controls.add_theme_constant_override("separation", 5)
	var zoom_out := Button.new()
	zoom_out.text = "−"
	zoom_out.custom_minimum_size = Vector2(40.0, 36.0)
	zoom_out.add_theme_font_size_override("font_size", 16)
	_style_book_button(zoom_out)
	zoom_out.pressed.connect(func() -> void: _set_graph_zoom(_graph_zoom - 0.15))
	controls.add_child(zoom_out)
	_zoom_percent = Label.new()
	_zoom_percent.text = "100%"
	_zoom_percent.custom_minimum_size.x = 52.0
	_zoom_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_percent.add_theme_font_size_override("font_size", 14)
	_zoom_percent.add_theme_color_override("font_color", INK)
	controls.add_child(_zoom_percent)
	var zoom_in := Button.new()
	zoom_in.text = "+"
	zoom_in.custom_minimum_size = Vector2(40.0, 36.0)
	zoom_in.add_theme_font_size_override("font_size", 16)
	_style_book_button(zoom_in)
	zoom_in.pressed.connect(func() -> void: _set_graph_zoom(_graph_zoom + 0.15))
	controls.add_child(zoom_in)
	var zoom_reset := Button.new()
	zoom_reset.text = "Đặt lại"
	zoom_reset.custom_minimum_size = Vector2(72.0, 34.0)
	zoom_reset.add_theme_font_size_override("font_size", 13)
	_style_book_button(zoom_reset)
	zoom_reset.pressed.connect(func() -> void: _set_graph_zoom(1.0, true))
	controls.add_child(zoom_reset)
	return controls


func _set_graph_zoom(value: float, reset_pan: bool = false) -> void:
	_graph_zoom = clampf(value, 0.65, 2.0)
	if is_instance_valid(_active_graph):
		_active_graph.set_zoom(_graph_zoom, reset_pan)
	_update_zoom_label()


func _build_reset_confirmation() -> void:
	_reset_shade = ColorRect.new()
	_reset_shade.name = "SkillResetShade"
	_reset_shade.color = Color(0.012, 0.01, 0.008, 0.72)
	_reset_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reset_shade.visible = false
	_reset_shade.z_index = 1
	add_child(_reset_shade)

	_reset_center = CenterContainer.new()
	_reset_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reset_center)

	_reset_dialog = PanelContainer.new()
	_reset_dialog.name = "SkillResetConfirmation"
	_reset_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_dialog.visible = false
	_reset_dialog.z_index = 2
	var reset_theme := Theme.new()
	reset_theme.default_font = preload("res://assets/fonts/Noto/NotoSans.ttf")
	_reset_dialog.theme = reset_theme
	_reset_dialog.add_theme_stylebox_override("panel", ART.skin("panel-body", 17))
	_reset_center.add_child(_reset_dialog)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_reset_dialog.add_child(body)
	var title := _label("Hoàn điểm kỹ năng?", 17, ART.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var separator := HSeparator.new()
	var rule := StyleBoxLine.new()
	rule.color = Color("9b719f")
	separator.add_theme_stylebox_override("separator", rule)
	body.add_child(separator)
	var message := _label("Tất cả điểm kỹ năng đã phân bổ sẽ được hoàn lại. Bạn có muốn tiếp tục không?", 13, ART.LIGHT)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(message)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)
	_reset_back_button = Button.new()
	_reset_back_button.text = "Quay lại"
	_style_reset_confirmation_button(_reset_back_button)
	_reset_back_button.pressed.connect(_close_skill_tree_reset)
	actions.add_child(_reset_back_button)
	_reset_confirm_button = Button.new()
	_reset_confirm_button.text = "Hoàn điểm"
	_style_reset_confirmation_button(_reset_confirm_button)
	_reset_confirm_button.pressed.connect(_confirm_skill_tree_reset)
	actions.add_child(_reset_confirm_button)

func _style_reset_confirmation_button(button: Button) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size.y = 38.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 13)
	ART.style_button(button, 10)

func _layout_reset_dialog() -> void:
	if not is_instance_valid(_reset_dialog):
		return
	var viewport_size := get_viewport_rect().size
	_reset_center.size = viewport_size
	_reset_dialog.custom_minimum_size.x = minf(360.0, viewport_size.x - 32.0)

func _request_skill_tree_reset() -> void:
	if _transitioning or not is_instance_valid(_reset_dialog):
		return
	_layout_reset_dialog()
	_reset_shade.show()
	_reset_dialog.show()
	_reset_back_button.grab_focus()

func _close_skill_tree_reset() -> void:
	if is_instance_valid(_reset_dialog):
		_reset_dialog.hide()
	if is_instance_valid(_reset_shade):
		_reset_shade.hide()
	if is_instance_valid(_reset_trigger_button) and _is_open:
		_reset_trigger_button.grab_focus()

func _confirm_skill_tree_reset() -> void:
	if not _transitioning:
		_close_skill_tree_reset()
		GameManager.reset_skill_tree()


func _on_graph_zoom_changed(value: float) -> void:
	_graph_zoom = value
	_update_zoom_label()


func _update_zoom_label() -> void:
	if is_instance_valid(_zoom_percent):
		_zoom_percent.text = "%d%%" % roundi(_graph_zoom * 100.0)


func _reset_skill_description() -> void:
	if not is_instance_valid(_description_title) or not is_instance_valid(_description_body):
		return
	set_description_meta("")
	if is_instance_valid(_confirm_button):
		_confirm_button.visible = true
		_confirm_button.disabled = true
		_confirm_button.text = "CHỌN KỸ NĂNG"
	_description_title.add_theme_color_override("font_color", INK)
	if _tab == "character":
		var level := GameManager.player_level
		_description_title.text = "NHÂN VẬT · CẤP %d" % level
		set_description_meta("+%s HP tối đa  ·  +%s sức đánh từ cấp" % [STATS.text(GameManager.PROGRESSION.health_growth(level)), STATS.text(GameManager.PROGRESSION.attack_growth(level))])
		_description_body.text = "Cấp 2–24 tăng 5 HP tối đa và 1 công mỗi cấp.\nTừ cấp 25 tăng 10 HP tối đa và 2 công mỗi cấp.\n\nNhận 1 SP mỗi cấp đến hết cấp 25. Hoàn điểm vẫn giữ chỉ số theo cấp."
	elif GameManager.weapon_form == "":
		_description_title.text = "CHỌN NGUYÊN TỐ"
		set_description_meta("Chọn miễn phí  ·  Dùng 1 SP học chiêu Z")
		_description_body.text = "Phong · Tốc độ và cơ động\nHỏa · Thiêu đốt và sát thương\nBăng · Khống chế và phòng thủ\nLôi · Chí mạng và hồi chiêu\n\nBạn có thể Hoàn điểm bất cứ lúc nào để đổi sang nguyên tố khác."
	else:
		_description_title.text = "HỆ %s" % str(_form_data(GameManager.weapon_form).short).to_upper()
		set_description_meta("Z/X: 1 SP · C: 2 SP · Nâng cấp: 2–3 SP")
		_description_body.text = str(NORMAL_ATTACK_TRAITS.get(GameManager.weapon_form, "")) + "\n\nChọn lại ô đã học để nâng cấp chiêu.\nNội tại và Mana tốn 1 SP mỗi bậc.\nNhận SP đến hết cấp 25."


func _show_skill_description(source: Control, title: String, description: String, color: Color) -> void:
	if _transitioning or is_instance_valid(_selected_node):
		return
	if not is_instance_valid(_description_title) or not is_instance_valid(_description_body):
		return
	if title.is_empty():
		if source == _hovered_node:
			_hovered_node = null
		if is_instance_valid(_hovered_node):
			return
		if is_instance_valid(_selected_node):
			_show_selected_node()
		else:
			_reset_skill_description()
		return
	_description_scroll.scroll_vertical = 0
	_hovered_node = source as SkillTreeNode
	_description_title.text = title
	set_description_meta(_hovered_node.rank_text if is_instance_valid(_hovered_node) else "")
	_description_body.text = description
	_description_title.add_theme_color_override("font_color", Color("60472f").lerp(color.darkened(0.48), 0.25))
	if is_instance_valid(_confirm_button):
		_confirm_button.release_focus()
		_confirm_button.visible = true
		_confirm_button.disabled = true
		_confirm_button.text = "CHỌN KỸ NĂNG"


func _on_skill_node_activated(node: SkillTreeNode) -> void:
	if _transitioning or not _is_open:
		return
	if is_instance_valid(_selected_node):
		_selected_node.focused = false
		_selected_node.queue_redraw()
	_selected_node = node
	_selected_node.focused = true
	_selected_node.queue_redraw()
	_play_skill_node_fx(node.get_global_rect(), node.accent_color, false)
	_show_selected_node()


func _show_selected_node() -> void:
	if not is_instance_valid(_selected_node):
		return
	_description_scroll.scroll_vertical = 0
	_description_title.text = _selected_node.detail_title
	set_description_meta(_selected_node.rank_text)
	_description_body.text = _selected_node.description_text
	_description_title.add_theme_color_override("font_color", Color("60472f").lerp(_selected_node.accent_color.darkened(0.48), 0.25))
	if not is_instance_valid(_confirm_button) or not _selected_node.action_callback.is_valid():
		if is_instance_valid(_confirm_button):
			_confirm_button.release_focus()
			_confirm_button.visible = true
			_confirm_button.disabled = true
			_confirm_button.text = "CHỈ XEM"
		return
	_confirm_button.visible = true
	_confirm_button.disabled = not _selected_node.action_available
	if bool(_selected_node.get_meta("upgrade_pending", false)):
		_confirm_button.text = _selected_node.action_label + (" · THIẾU SP" if not _selected_node.action_available else "")
	elif _selected_node.selected:
		_confirm_button.text = "ĐANG DÙNG"
		_confirm_button.disabled = true
	elif _selected_node.purchased and not _selected_node.action_available:
		_confirm_button.text = "ĐÃ HỌC"
	else:
		_confirm_button.text = _selected_node.action_label if _selected_node.action_available else "CHƯA ĐỦ ĐIỀU KIỆN"


func _confirm_selected_node_action() -> void:
	if _transitioning or not _is_open: return
	if _tab=="divine":
		if POWERS.equip(_divine_selection):
			preload("res://ui/ui_feedback.gd").play(self, "equip", 1.0, -5.0)
			_refresh()
		return
	if _tab == "arcana":
		var arcana := _arcana_controller()
		var id := str(_confirm_button.get_meta("arcana_id", ""))
		var index := int(_confirm_button.get_meta("arcana_index", -1))
		if arcana != null and arcana.inscribe(id, index):
			preload("res://ui/ui_feedback.gd").play(self, "upgrade", 1.0, -5.0)
			_arcana_selection = ""
			_arcana_destination = -1
			_refresh()
			var line := _arcana_lines.get_child(index) as Control
			line.modulate = Color("e6c5ff")
			line.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(line, "modulate", Color.WHITE, 0.7)
		return
	if _transitioning or not _is_open:
		return
	if not is_instance_valid(_selected_node) or not _selected_node.action_available \
			or not _selected_node.action_callback.is_valid():
		return
	var rect := _selected_node.get_global_rect()
	var color := _selected_node.accent_color
	var previous := GameManager.allocated_skill_points()
	_selected_node.action_callback.call()
	if GameManager.allocated_skill_points() > previous:
		preload("res://ui/ui_feedback.gd").play(self, "upgrade", 1.0, -4.5)
		_play_skill_node_fx(rect, color, true)
	else:
		preload("res://ui/ui_feedback.gd").play(self, "equip", 1.0, -5.5)
		_play_skill_node_fx(rect, color, false)


func _play_skill_node_fx(rect: Rect2, color: Color, upgraded: bool) -> void:
	# Separate from the graph: purchase refresh replaces nodes while FX finish.
	var id := "ui/skill-upgrade" if upgraded else "ui/skill-select"
	var frames := preload("res://scenes/player/battle_vfx.gd")._load_pixelfx_frames(id)
	if frames == null:
		return
	var sprite := AnimatedSprite2D.new()
	sprite.name = "SkillUpgradeFX" if upgraded else "SkillSelectFX"
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	sprite.sprite_frames = frames
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = 120
	sprite.modulate = Color("ffe5a1").lerp(color, 0.35 if upgraded else 0.65)
	var texture := frames.get_frame_texture("default", 0)
	var width := rect.size.x * (1.9 if upgraded else 1.25)
	sprite.scale = Vector2.ONE * width / maxf(texture.get_width(), 1.0)
	sprite.speed_scale = 2.0 if upgraded else 3.0
	sprite.position = get_global_transform_with_canvas().affine_inverse() * (rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.40))
	add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play("default")


func _skill_icon_path(icon_name: String) -> String:
	return SKILL_ICON_ROOT + icon_name + ".png"


func _legacy_skill_icon_path(icon_name: String) -> String:
	var element := icon_name.get_slice("_", 0)
	return LEGACY_SKILL_ICON_ROOT + element + "/" + icon_name + ".png"


func _icon_kind_for_skill(skill_id: String) -> String:
	var parts := skill_id.split("_")
	if parts.size() < 3 or (parts[0] != "active" and parts[0] != "ultimate"):
		return ""
	return "%s_%s_%d" % [parts[0], parts[1], int(parts[2])]


func _form_data(form_id: String) -> Dictionary:
	for data: Dictionary in FORMS:
		if data.id == form_id:
			return data
	return FORMS[0]


func _style_book_button(button: Button, dark := false) -> void:
	preload("res://ui/ui_feedback.gd").attach_button(button)
	_style_codex_button(button, dark)
	ART.infer_icon(button, button.text)

func _progress_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(1)
	return style


func _on_book_drag_input(event: InputEvent) -> void:
	if _transitioning or not _is_open or preload("res://ui/mobile_controls.gd").is_mobile_device():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_book_dragging = event.pressed
		get_viewport().set_input_as_handled()


func _arcana_controller() -> Node:
	var stage := GameManager.current_stage
	return stage.get_node_or_null("ArcanaRewards") if is_instance_valid(stage) else null

func open_arcana() -> bool:
	var rewards := _arcana_controller()
	if _transitioning or rewards == null or rewards.pending.is_empty() or not rewards.can_inscribe():
		return false
	if _is_open:
		_turn_to_tab("arcana")
	else:
		_tab = "arcana"
		set_open(true)
	return _is_open

func _arcana_card(parent: Control, title: String, text: String, action: Callable, accent: Color, compact: bool = false, selected: bool = false) -> Button:
	var button := Button.new()
	button.text = title + "\n" + text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 66 if compact else 96
	button.add_theme_font_size_override("font_size", 18 if compact else 20)
	button.add_theme_color_override("font_color", Color("f5edf9"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("49335a") if selected else Color("292137")
	normal.border_color = Color("ffe19a") if selected else accent.darkened(0.25)
	normal.set_border_width_all(2 if selected else 1)
	normal.set_corner_radius_all(0)
	normal.shadow_color = Color("100e19")
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0,4)
	for side in [SIDE_LEFT,SIDE_RIGHT]: normal.set_content_margin(side, 12)
	for side in [SIDE_TOP,SIDE_BOTTOM]: normal.set_content_margin(side, 9)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = normal.bg_color.lightened(0.14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _select_arcana_offer(id: String) -> void:
	var arcana := _arcana_controller()
	if _transitioning or arcana == null or not arcana.can_inscribe() or id not in arcana.offers: return
	_arcana_selection = id
	_arcana_destination = arcana.slots.size() if arcana.slots.size() < 3 else -1
	_refresh()

func _build_arcana_page() -> void:
	var arcana := _arcana_controller()
	_confirm_button.hide()
	_reward_detail.text = "Chọn một ấn để xem trước, rồi xác nhận."
	if arcana == null: return
	arcana.prepare_offers()
	_reward_stack.get_node("RewardActions/SkipInscription").visible = not arcana.pending.is_empty() and arcana.can_inscribe()
	if _arcana_selection not in arcana.offers:
		_arcana_selection = ""
		_arcana_destination = -1
	if not arcana.inscriptions_changed.is_connected(_refresh): arcana.inscriptions_changed.connect(_refresh)
	for index in 3:
		var id: String = arcana.slots[index] if index < arcana.slots.size() else ""
		var title := "Ô %d · %s" % [index + 1, str(arcana.BLESSINGS[id][0]) if id != "" else "Trống"]
		var card := _arcana_card(_arcana_lines, title, "Đang dùng" if id != "" else "Chưa khắc", _choose_arcana_line.bind(index), Color("9d8fd1"), true, index == _arcana_destination)
		card.name = "ArcanaSlot_" + str(index)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 68)
		card.add_theme_font_size_override("font_size", 17)
		card.disabled = index > arcana.slots.size()
	_offer_focus = ""
	_reward_grid = GridContainer.new()
	_reward_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_reward_grid.add_theme_constant_override("h_separation",16)
	_reward_grid.add_theme_constant_override("v_separation",12)
	_content.add_child(_reward_grid)
	if not arcana.can_inscribe():
		_reward_grid.add_child(_label("Chờ giao chiến và hội thoại kết thúc.",22,Color("e0d9ed")))
	elif arcana.offers.is_empty():
		_reward_grid.add_child(_label("ĐÃ XỬ LÝ PHẦN THƯỞNG\nĐóng sách để tiếp tục hành trình.",24,Color("f4d584")))
		_reward_detail.text = "Các ấn đang dùng được giữ lại. Chúc bạn may mắn ở tầng tiếp theo!"
	else:
		for id: String in arcana.offers:
			_offer_card(id,arcana)
		_reward_detail.text = "Chọn 1 trong 3 ấn. Đủ ba ô: chọn ô muốn thay." if arcana.slots.size() == 3 else "Chọn 1 trong 3 ấn. Ô trống sẽ được chọn tự động."
	if _arcana_selection != "":
		if _arcana_destination >= 0:
			_set_arcana_confirmation(_arcana_destination)
			_reward_detail.text = _description_body.text.replace("\n\n"," · ")
		else:
			_reward_detail.text = "Đã chọn " + str(arcana.BLESSINGS[_arcana_selection][0]) + ". Chọn ô đang dùng bên dưới để thay."
	_layout_reward()

func _ensure_inscription_art() -> void:
	# A live script reload or an earlier failed load can leave these fields empty
	# after the UI has already been built. Acquire them again at point of use.
	if _inscription_frame == null and ResourceLoader.exists(INSCRIPTION_ART + "inscription-card-v1.png"):
		_inscription_frame = load(INSCRIPTION_ART + "inscription-card-v1.png") as Texture2D
	if _inscription_atlas == null and ResourceLoader.exists(INSCRIPTION_ART + "inscription-emblems-v1.png"):
		_inscription_atlas = load(INSCRIPTION_ART + "inscription-emblems-v1.png") as Texture2D

func _inscription_icon(id: String) -> Texture2D:
	var index := INSCRIPTION_IDS.find(id)
	if _inscription_atlas != null and index >= 0:
		var cell := Vector2(_inscription_atlas.get_width()/2.0,_inscription_atlas.get_height()/3.0)
		if cell.x > 0.0 and cell.y > 0.0:
			var emblem := AtlasTexture.new()
			emblem.atlas = _inscription_atlas
			emblem.region = Rect2(Vector2(index%2,index/2)*cell,cell)
			emblem.filter_clip = true
			return emblem
	# Imported generated art is optional for choosing a reward. Keep the real
	# card/description/confirm controls usable with the existing packaged icons.
	return load(_legacy_skill_icon_path(str(INSCRIPTION_FALLBACK_ICONS.get(id,"holy_orb")))) as Texture2D

func _offer_card(id: String, arcana: Node) -> void:
	_ensure_inscription_art()
	var card := _arcana_card(_reward_grid,"","",_select_arcana_offer.bind(id),Color("9d8fd1"),false,id == _arcana_selection)
	card.text = ""
	card.name = "ArcanaOffer_" + id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.tooltip_text = "" # Hover explains the keywords inside the card instead.
	card.set_meta("offer_id", id)
	for state in ["hover","pressed","focus"]:
		var lit := card.get_theme_stylebox("hover").duplicate() as StyleBoxFlat
		lit.border_color = Color("ffe19a")
		lit.set_border_width_all(3)
		card.add_theme_stylebox_override(state,lit)
	card.mouse_entered.connect(_focus_offer.bind(id))
	card.focus_entered.connect(_focus_offer.bind(id))
	card.mouse_exited.connect(_unfocus_offer.bind(id))
	card.focus_exited.connect(_unfocus_offer.bind(id))
	var frame := NinePatchRect.new()
	frame.name = "GeneratedFrame"
	frame.texture = _inscription_frame
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.scale = Vector2.ONE * 0.18
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: frame.set_patch_margin(side,144)
	frame.modulate = Color(1.25,1.18,1.3) if id == _arcana_selection else Color.WHITE
	card.add_child(frame)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = _inscription_icon(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	for data in [["Title",str(arcana.BLESSINGS[id][0]),24,Color("ffe2a1")],["Selected","✓ ĐANG CHỌN" if id == _arcana_selection else "CHỌN ẤN NÀY",15,Color("b4d6b2")]]:
		var label := _label(data[1],data[2],data[3])
		label.name = data[0]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(label)
	for data in [["Description",INSCRIPTION_NOTES.description(id,str(arcana.BLESSINGS[id][1])),20,Color("eee9f5")],["Notes",INSCRIPTION_NOTES.notes(id),14,Color("c3b7d3")]]:
		var text := RichTextLabel.new()
		text.name = data[0]
		text.bbcode_enabled = true
		text.scroll_active = false
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_font_size_override("normal_font_size",data[2])
		text.add_theme_color_override("default_color",data[3])
		text.text = data[1]
		card.add_child(text)
	var rule := ColorRect.new()
	rule.name = "NotesRule"
	rule.color = Color("9c7838")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rule)
	var shown := id == _arcana_selection
	card.get_node("Notes").visible = shown
	rule.visible = shown
	card.resized.connect(_layout_offer.bind(card))
	_layout_offer(card)

func _focus_offer(id: String) -> void:
	_offer_focus = id
	_show_offer_focus()

func _unfocus_offer(id: String) -> void:
	if _offer_focus == id:
		_offer_focus = ""
		_show_offer_focus()

## The card under the pointer explains itself; the others step back slightly.
## Without a pointer (touch) the selected card keeps its explanation.
func _show_offer_focus() -> void:
	if not is_instance_valid(_reward_grid):
		return
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	var explained := _offer_focus if _offer_focus != "" else _arcana_selection
	for card in _reward_grid.get_children():
		if not card.has_meta("offer_id"):
			continue
		var id: String = card.get_meta("offer_id")
		card.get_node("Notes").visible = id == explained and not portrait
		card.get_node("NotesRule").visible = card.get_node("Notes").visible
		var tint := Color.WHITE if _offer_focus == "" or id == _offer_focus else Color(0.72,0.72,0.76)
		card.create_tween().tween_property(card,"modulate",tint,0.12)

func _layout_offer(card: Button) -> void:
	var portrait := get_viewport_rect().size.y > get_viewport_rect().size.x
	var w := card.size.x
	var frame := card.get_node("GeneratedFrame") as NinePatchRect
	frame.position = Vector2(3,3)
	frame.size = (card.size-Vector2(6,6))/0.18
	if portrait:
		card.get_node("Icon").position = Vector2(8,32)
		card.get_node("Icon").size = Vector2(88,88)
		card.get_node("Title").position = Vector2(104,14)
		card.get_node("Title").size = Vector2(w-126,36)
		card.get_node("Description").position = Vector2(104,54)
		card.get_node("Description").size = Vector2(w-126,68)
		card.get_node("Selected").position = Vector2(104,128)
		card.get_node("Selected").size = Vector2(w-126,24)
	else:
		card.get_node("Icon").position = Vector2(w*0.5-64,8)
		card.get_node("Icon").size = Vector2(128,108)
		card.get_node("Title").position = Vector2(14,118)
		card.get_node("Title").size = Vector2(w-28,40)
		card.get_node("Description").position = Vector2(18,164)
		card.get_node("Description").size = Vector2(w-36,98)
		card.get_node("Selected").position = Vector2(18,280)
		card.get_node("Selected").size = Vector2(w-36,28)
		# Explanations sit between the effect text and the choose line.
		card.get_node("Notes").position = Vector2(14,225)
		card.get_node("Notes").size = Vector2(w-28,60)
		card.get_node("NotesRule").position = Vector2(w*0.5-70,221)
		card.get_node("NotesRule").size = Vector2(140,1)
	for title in ["Title","Description","Selected","Notes"]:
		card.get_node(title).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if portrait else HORIZONTAL_ALIGNMENT_CENTER
	if portrait:
		card.get_node("Notes").hide()
		card.get_node("NotesRule").hide()

func _set_arcana_confirmation(index: int) -> void:
	var arcana := _arcana_controller()
	if arcana == null or _arcana_selection == "" or index < 0 or index > arcana.slots.size(): return
	var old: String = str(arcana.BLESSINGS[arcana.slots[index]][0]) if index < arcana.slots.size() else "Ô trống"
	_description_body.text = old + " → " + str(arcana.BLESSINGS[_arcana_selection][0]) + "\n\n" + str(arcana.BLESSINGS[_arcana_selection][1])
	_confirm_button.visible = true
	_confirm_button.disabled = false
	_confirm_button.text = "THAY ẤN Ở Ô %d" % (index + 1) if index < arcana.slots.size() else "KHẮC ẤN · Ô %d" % (index + 1)
	_confirm_button.set_meta("arcana_id", _arcana_selection)
	_confirm_button.set_meta("arcana_index", index)

func _choose_arcana_line(index: int) -> void:
	var arcana := _arcana_controller()
	if _transitioning or arcana == null or index < 0 or index >= 3: return
	if _arcana_selection == "":
		if index < arcana.slots.size():
			var id: String = arcana.slots[index]
			_description_title.text = "Ô %d · %s" % [index + 1, arcana.BLESSINGS[id][0]]
			_description_body.text = str(arcana.BLESSINGS[id][1])
		return
	if index > arcana.slots.size(): return
	_arcana_destination = index
	_refresh()


func _build_reward_panel() -> void:
	_ensure_inscription_art()
	_content_home = _content.get_parent()
	_confirm_home = _confirm_button.get_parent()
	_confirm_home_index = _confirm_button.get_index()
	_reward_panel = PanelContainer.new()
	_reward_panel.name = "FloorRewardPanel"
	# Text wrapping settles after containers receive their width. Refit after
	# that minimum changes so a fallback card cannot leave the actions offscreen.
	_reward_panel.minimum_size_changed.connect(func() -> void:
		if _tab == "arcana": _layout_reward.call_deferred())
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("171625")
	skin.border_color = Color("c4a361")
	skin.set_border_width_all(4)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: skin.set_content_margin(side,24)
	_reward_panel.add_theme_stylebox_override("panel",skin)
	add_child(_reward_panel)
	move_child(_reward_panel,_input_shield.get_index())
	_reward_stack = VBoxContainer.new()
	_reward_stack.add_theme_constant_override("separation",12)
	_reward_panel.add_child(_reward_stack)
	var heading := _label("CHỌN MỘT ẤN",32,Color("ffe2a1"))
	heading.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_stack.add_child(heading)
	var subtitle := _label("PHẦN THƯỞNG BOSS · NGƯỜI GIỮ SÁCH",16,Color("b9accd"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_stack.add_child(subtitle)
	_reward_detail = _label("",18,Color("ded2e9"))
	_reward_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reward_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bottom := VBoxContainer.new()
	bottom.name = "RewardActions"
	bottom.add_theme_constant_override("separation",14)
	_reward_stack.add_child(bottom)
	var close := Button.new()
	close.text = "ĐỂ SAU"
	close.custom_minimum_size.y = 48
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ART.style_button(close, 6)
	ART.infer_icon(close, close.text)
	close.add_theme_font_size_override("font_size",18)
	close.pressed.connect(func() -> void: set_open(false))
	var skip := Button.new()
	skip.name = "SkipInscription"
	skip.text = "BỎ ẤN NÀY"
	skip.tooltip_text = "Bỏ phần thưởng lần này và giữ nguyên các ấn đang dùng."
	skip.custom_minimum_size.y = 48
	ART.style_button(skip, 6)
	ART.infer_icon(skip, skip.text)
	skip.add_theme_font_size_override("font_size",18)
	skip.pressed.connect(func() -> void:
		var rewards := _arcana_controller()
		if not _transitioning and rewards != null and rewards.skip_reward(): set_open(false))
	bottom.add_child(skip)
	bottom.add_child(close)
	_reward_panel.hide()

func _route_reward_controls(reward: bool) -> void:
	if reward:
		if _content.get_parent() != _reward_stack:
			_content.reparent(_reward_stack,false)
			_reward_stack.move_child(_content,2)
			if _arcana_lines.get_parent() != _reward_stack: _arcana_lines.reparent(_reward_stack,false)
			_reward_stack.move_child(_arcana_lines,3)
			if _reward_detail.get_parent() == null: _reward_stack.add_child(_reward_detail)
			_reward_stack.move_child(_reward_detail,4)
			_confirm_button.reparent(_reward_stack.get_node("RewardActions"),false)
			_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_confirm_button.custom_minimum_size.y = 48
			_confirm_button.add_theme_font_size_override("font_size",18)
	else:
		_reward_panel.hide()
		if _content.get_parent() != _content_home:
			_content.reparent(_content_home,false)
			_content_home.move_child(_content,1)
			_confirm_button.reparent(_confirm_home,false)
			_confirm_home.move_child(_confirm_button,_confirm_home_index)
			_confirm_button.custom_minimum_size.y = 40
			_confirm_button.add_theme_font_size_override("font_size",15)

func _layout_reward() -> void:
	if not is_instance_valid(_reward_panel): return
	var view := get_viewport_rect().size
	var portrait := view.y > view.x
	var design := Vector2(600,930) if portrait else Vector2(1000,650)
	_reward_panel.size = design
	_reward_panel.scale = Vector2.ONE * minf(view.x*0.92/design.x,view.y*0.92/design.y)
	_reward_panel.position = (view - design*_reward_panel.scale)*0.5
	if is_instance_valid(_reward_grid):
		_reward_grid.columns = 1 if portrait else 3
		for card in _reward_grid.get_children():
			if card is Button:
				card.custom_minimum_size = Vector2(0,164 if portrait else 320)
				_layout_offer(card)
	# Action rows and wrapped descriptions can exceed the base design height.
	var fitted := design.max(_reward_panel.get_combined_minimum_size())
	_reward_panel.size = fitted
	_reward_panel.scale = Vector2.ONE * minf(view.x*0.92/fitted.x,view.y*0.92/fitted.y)
	_reward_panel.position = (view - fitted*_reward_panel.scale)*0.5
