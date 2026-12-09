extends Control

const ART := preload("res://ui/arcana_theme.gd")

const TREE_GRAPH := preload("res://ui/skill_tree_graph.gd")
const TREE_NODE := preload("res://ui/skill_tree_node.gd")
const MAGIC_BOOK_ROOT := "res://assets/ui/craftpix-net-809047-free-animated-magic-book-pixel-art-asset-pack/PNG/"
const BOOK_OPEN_SHEET := MAGIC_BOOK_ROOT + "Open_book.png"
const BOOK_CLOSE_SHEET := MAGIC_BOOK_ROOT + "Close_book.png"
const BOOK_TURN_LEFT_SHEET := MAGIC_BOOK_ROOT + "Turning_pages_left.png"
const BOOK_TURN_RIGHT_SHEET := MAGIC_BOOK_ROOT + "Turning_pages_right.png"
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
const INK := Color("513b2b")
const FOLIO := preload("res://ui/skill_tree_folio.gd")
const SKILL_ICON_ROOT := "res://assets/sprites/Pixel_Skill_Spell_Icons_v1.0/PNG/32x32/"

const FORMS := [
	{"id": "wind", "name": "Kiếm Gió", "short": "Phong", "color": Color("6acfff")},
	{"id": "fire", "name": "Kiếm Lửa", "short": "Hỏa", "color": Color("ff8155")},
	{"id": "ice", "name": "Kiếm Băng", "short": "Băng", "color": Color("a4efff")},
	{"id": "lightning", "name": "Kiếm Sấm Sét", "short": "Lôi", "color": Color("ffe16b")},
]
const ACTIVE_SKILLS := {
	"wind": ["Phi Dao Gió", "Phong Bộc", "Quét Kiếm Phi Gió", "Lốc Xoáy"],
	"fire": ["Hỏa Cầu", "Ma Hỏa", "Hỏa Nộ", "Mưa Thiên Thạch"],
	"ice": ["Băng Cầu", "Hầm Mộ Băng Giá", "Khiên Băng", "Bão Băng"],
	"lightning": ["Lôi Cầu", "Xích Lôi", "Sét Đánh", "Lôi Bạo"],
}
const ACTIVE_SHORT_NAMES := {
	"wind": ["Phi Dao", "Phong Bộc", "Quét Kiếm", "Lốc Xoáy"],
	"fire": ["Hỏa Cầu", "Ma Hỏa", "Hỏa Nộ", "Thiên Thạch"],
	"ice": ["Băng Cầu", "Hầm Băng", "Khiên Băng", "Bão Băng"],
	"lightning": ["Lôi Cầu", "Xích Lôi", "Sét Đánh", "Lôi Bạo"],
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
const WEAPON_EVOLUTIONS := {
	"wind": [
		{"id": "evo_wind_return", "name": "Hồi Phong", "short": "Hồi Phong", "icon": "↩", "icon_asset": "wind_shard", "desc": "Phi dao bay xa hơn 1m và quay về nhanh hơn 1m/s.", "req": 3, "requires": "active_wind_1"},
		{"id": "evo_wind_gale", "name": "Tàn Ảnh", "short": "Tàn Ảnh", "icon": "➤", "icon_asset": "wind_strike", "desc": "Quét Kiếm lướt xa hơn 0.5m và gây thêm 2 sát thương mỗi cấp.", "req": 7, "requires": "active_wind_3"},
		{"id": "evo_wind_tornado", "name": "Cuồng Phong", "short": "Cuồng Phong", "icon": "✧", "icon_asset": "wind_nova", "desc": "Lốc Xoáy lớn hơn và làm chậm lâu hơn.", "req": 10, "requires": "active_wind_4"},
	],
	"fire": [
		{"id": "evo_fire_ember", "name": "Tàn Hỏa", "short": "Tàn Hỏa", "icon": "✦", "icon_asset": "fire_star", "desc": "Kéo dài dấu Lửa từ 4 lên 5 giây để dễ nối combo.", "req": 3, "requires": "active_fire_1"},
		{"id": "evo_fire_inferno", "name": "Bùng Nổ", "short": "Bùng Nổ", "icon": "✹", "icon_asset": "fire_nova", "desc": "Ma Hỏa, Hỏa Nộ và Hỏa Thần có bán kính nổ tăng 1m.", "req": 7, "requires": "active_fire_2"},
		{"id": "evo_fire_meteor", "name": "Mưa Lửa", "short": "Mưa Lửa", "icon": "☄", "icon_asset": "fire_nova", "desc": "Mưa Thiên Thạch gây thêm sát thương và thiêu đốt.", "req": 10, "requires": "active_fire_4"},
	],
	"ice": [
		{"id": "evo_ice_frostbite", "name": "Hàn Khí", "short": "Hàn Khí", "icon": "❄", "icon_asset": "ice_star", "desc": "Băng cầu làm chậm thêm 1 giây; Hầm Băng đóng băng thêm 0.5 giây.", "req": 3, "requires": "active_ice_1"},
		{"id": "evo_ice_shatter", "name": "Vỡ Băng", "short": "Vỡ Băng", "icon": "✧", "icon_asset": "ice_nova", "desc": "Hầm Băng gây thêm 2 sát thương mỗi cấp lên kẻ địch đang đóng băng.", "req": 6, "requires": "active_ice_2"},
		{"id": "evo_ice_storm", "name": "Băng Tâm", "short": "Băng Tâm", "icon": "❄", "icon_asset": "ice_nova", "desc": "Bão Băng đóng băng lâu hơn và tăng bán kính.", "req": 10, "requires": "active_ice_4"},
	],
	"lightning": [
		{"id": "evo_lightning_chain", "name": "Dẫn Điện", "short": "Dẫn Điện", "icon": "⚡", "icon_asset": "lightning_strike", "desc": "Xích Lôi đánh xa hơn và làm choáng lâu hơn.", "req": 4, "requires": "active_lightning_2"},
		{"id": "evo_lightning_storm", "name": "Tụ Lôi", "short": "Tụ Lôi", "icon": "✦", "icon_asset": "lightning_nova", "desc": "Sét Đánh và Lôi Bạo gây thêm sát thương.", "req": 8, "requires": "active_lightning_3"},
	],
}
const SKILL_DESCRIPTIONS := {
	"Phi Dao Gió": "Phóng dao gió xuyên qua nhiều kẻ địch.",
	"Phong Bộc": "Trong 5 giây, tăng tốc độ chạy và sát thương đòn đánh.",
	"Quét Kiếm Phi Gió": "Lướt xa hơn, gây sát thương cho mọi kẻ địch trên đường; hạ gục được mục tiêu sẽ hồi chiêu ngay.",
	"Hỏa Cầu": "Phóng quả cầu lửa bay thẳng, không quay về; gây sát thương và thiêu đốt mục tiêu: 0,5 sát thương mỗi giây trong 1 giây.",
	"Ma Hỏa": "Tụ lửa rồi nổ sau 1,2 giây quanh người chơi. Nối sau Hỏa Cầu để kích nổ dấu Lửa.",
	"Hỏa Nộ": "Tốn 1 máu, cần trên 1 HP để dùng. Gây sát thương vòng lửa trong 3 giây; có thể kích nổ dấu combo.",
	"Băng Cầu": "Phóng quả cầu băng bay thẳng, không quay về; gây sát thương và làm chậm mục tiêu trong 2 giây.",
	"Hầm Mộ Băng Giá": "Đóng băng kẻ địch trong vùng hình nón phía trước.",
	"Khiên Băng": "Tạo khiên đỡ trọn vẹn một đòn đánh của người chơi trong 8 giây.",
	"Lốc Xoáy": "Triệu hồi lốc xoáy quanh bạn, gây sát thương và làm chậm địch.",
	"Mưa Thiên Thạch": "Gọi thiên thạch xuống vùng phía trước và thiêu đốt mục tiêu.",
	"Bão Băng": "Tạo bão băng quanh bạn, gây sát thương và đóng băng kẻ địch.",
	"Lôi Cầu": "Phóng quả cầu điện bay thẳng, không quay về; làm choáng mục tiêu trong thoáng chốc.",
	"Xích Lôi": "Phóng tia sét thẳng, gây sát thương và dịch chuyển ra sau lưng kẻ địch đầu tiên trúng phải.",
	"Sét Đánh": "Triệu hồi phân thân sét đuổi theo kẻ địch, đánh thường trong 5 giây rồi phát nổ gây sát thương và choáng.",
	"Lôi Bạo": "Phóng thích vụ nổ điện quanh người, làm choáng kẻ địch.",
	"Cái Chết Tựa Cơn Gió": "Tuyệt kỹ diện rộng; tăng tốc độ di chuyển.",
	"Trăng Tối": "Trong 3,6 giây, lướt vòng quanh địch gần con trỏ trong tầm, gây sát thương và làm chậm kẻ địch trên đường đi. Miễn sát thương khi thi triển; kết thúc sẽ hồi các kỹ năng Phong đã mở khóa.",
	"Hỏa Kiếm": "Tuyệt kỹ lửa gây sát thương diện rộng và cháy 0,5 sát thương mỗi giây trong 1 giây.",
	"Hỏa Thần Giáng Lâm": "Mất 10 máu (giữ lại tối thiểu 1 máu) để bùng nổ diện rộng và gây cháy 0,5 sát thương mỗi giây trong 1 giây.",
	"Chân Băng": "Đóng băng và gây sát thương kẻ địch quanh bạn.",
	"Kỷ Băng Hà": "Đóng băng kẻ địch toàn khu vực và gây sát thương băng.",
	"Tâm Bão": "Gây sát thương Lôi liên tục lên kẻ địch gần người chơi trong 2 giây.",
	"Thiên Lôi": "Sét đánh toàn bộ kẻ địch trong khu vực.",
}
const NORMAL_ATTACK_TRAITS := {
	"fire": "Đòn thường thiêu đốt 0,5 HP trong 1 giây; đánh tiếp làm mới hiệu ứng.",
	"ice": "Đòn thường làm chậm 50% trong 1 giây.",
	"lightning": "Đòn thường làm choáng 0,2 giây, tạm dừng hành động trong thời gian choáng.",
	"wind": "Đòn thường và nhịp nghỉ cuối combo nhanh hơn 25%.",
}
const CHARACTER_NODES := [
		{"id": "char_attack", "name": "Tấn Công", "short": "Tấn Công", "icon": "sword", "desc": "+1 sát thương đòn đánh thường mỗi cấp", "branch": "Tấn công", "color": Color("ff9c73"), "max": 3, "req": 0},
		{"id": "char_crit", "name": "Sắc Bén", "short": "Sắc Bén", "icon": "spark", "desc": "+1 sát thương dao phóng mỗi cấp", "branch": "Tấn công", "color": Color("ff9c73"), "max": 3, "req": 1},
		{"id": "char_element", "name": "Cộng Hưởng", "short": "Cộng Hưởng", "icon": "spark", "desc": "+1 sát thương kỹ năng nguyên tố mỗi cấp", "branch": "Tấn công", "color": Color("ff9c73"), "max": 3, "req": 2},
		{"id": "char_health", "name": "Sinh Lực", "short": "Sinh Lực", "icon": "heart", "desc": "+1 HP tối đa mỗi cấp. Giữ nguyên HP hiện tại khi nâng cấp.", "branch": "Phòng thủ", "color": Color("73d6c0"), "max": 3, "req": 0},
		{"id": "char_heal", "name": "Hồi Phục", "short": "Hồi Phục", "icon": "leaf", "desc": "Tự hồi 1 máu sau mỗi 60 / 40 / 20 giây khi đang chơi, theo bậc 1 / 2 / 3.", "branch": "Phòng thủ", "color": Color("73d6c0"), "max": 3, "req": 1},
		{"id": "char_parry", "name": "Phản Đòn", "short": "Phản Đòn", "icon": "shield", "desc": "Tăng 0,05 giây thời gian đỡ đòn mỗi cấp", "branch": "Phòng thủ", "color": Color("73d6c0"), "max": 2, "req": 2},
		{"id": "char_dash", "name": "Bước Gió", "short": "Bước Gió", "icon": "boot", "desc": "Giảm 0,1 giây hồi chiêu lướt mỗi cấp", "branch": "Cơ động", "color": Color("e4cb78"), "max": 3, "req": 0},
		{"id": "char_speed", "name": "Nhanh Nhẹn", "short": "Nhanh Nhẹn", "icon": "wing", "desc": "+0,5 m/s tốc độ di chuyển mỗi cấp", "branch": "Cơ động", "color": Color("e4cb78"), "max": 3, "req": 1},
]

var _balance_label: Label
var _progress: ProgressBar
var _content: VBoxContainer
var _description_title: Label
var _description_body: Label
var _confirm_button: Button
var _reset_shade: ColorRect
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
var _arcana_selection := ""
var _arcana_destination := -1
var _book_serif: Font
var _book_title: Label
var _folio_hint: Label
var _arcana_lines: HBoxContainer
var _is_open := false
var _book_animation: Tween
var _opening_burst: Node2D
var _book_body: Control
var _book_art: TextureRect
var _page_content: Control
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
var _guided_tutorial_active := false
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
	var required_points := 2 if GameManager.weapon_form.is_empty() else 1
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

func _skip_practice() -> void:
	var stage := GameManager.current_stage
	var practice := stage.get_node_or_null("B1/Onboarding") if is_instance_valid(stage) else null
	if practice != null: practice.skip_tutorial()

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
	_tutorial_hint.anchor_left = 0.5
	_tutorial_hint.anchor_right = 0.5
	_tutorial_hint.anchor_top = 0.04
	_tutorial_hint.anchor_bottom = 0.04
	_tutorial_hint.offset_left = -350
	_tutorial_hint.offset_right = 350
	_tutorial_hint.offset_bottom = 74
	_tutorial_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_hint.add_theme_font_size_override("font_size", 21)
	_tutorial_hint.add_theme_color_override("font_color", Color("fff2cf"))
	_tutorial_hint.add_theme_color_override("font_outline_color", Color("17111c"))
	_tutorial_hint.add_theme_constant_override("outline_size", 5)
	_tutorial_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_overlay.add_child(_tutorial_hint)
	var skip := Button.new()
	skip.name = "SkipTutorial"
	skip.text = "Bỏ qua hướng dẫn"
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -245
	skip.offset_top = -65
	skip.offset_right = -20
	skip.offset_bottom = -20
	skip.pressed.connect(_skip_practice)
	_tutorial_overlay.add_child(skip)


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
		"choose_form": "BƯỚC 1 · Bấm nguyên tố đang sáng.",
		"confirm_form": "BƯỚC 2 · Bấm xác nhận để chọn nguyên tố.",
		"choose_skill": "BƯỚC 3 · Bấm kỹ năng đầu tiên đang sáng.",
		"confirm_skill": "BƯỚC 4 · Bấm xác nhận để học kỹ năng bằng SP.",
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
	var bounds := Rect2(Vector2.ZERO, _tutorial_overlay.size)
	focus_rect = focus_rect.intersection(bounds)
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
	ART.add_background(_shade,0.8)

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
	_book_body.add_child(_book_art)

	_page_content = Control.new()
	_page_content.name = "BookPageContent"
	_page_content.size = BOOK_DESIGN_SIZE
	_page_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_body.add_child(_page_content)
	var folio := FOLIO.new()
	folio.size = BOOK_DESIGN_SIZE
	_page_content.add_child(folio)

	var drag_handle := Control.new()
	drag_handle.name = "BookDragHandle"
	drag_handle.position = Vector2(100, 316)
	drag_handle.size = Vector2(880, 38)
	drag_handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	drag_handle.tooltip_text = "Kéo để di chuyển cửa sổ kỹ năng"
	drag_handle.gui_input.connect(_on_book_drag_input)
	_page_content.add_child(drag_handle)
	var drag_hint := _label("Kéo để di chuyển", 16, Color("49321f"))
	drag_hint.position = Vector2(320, 4)
	drag_handle.add_child(drag_hint)

	var left := VBoxContainer.new()
	left.name = "LeftPage"
	left.position = Vector2(104.0, 390.0)
	left.size = Vector2(384.0, 580.0)
	left.add_theme_constant_override("separation", 12)
	_page_content.add_child(left)
	var imprint := _label("T O W E R   O F   A R C A N A", 14, Color("654a30"))
	imprint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(imprint)
	var title := _label("Cổ thư kỹ năng", 34, INK)
	_book_title = title
	var serif := preload("res://ui/ui_fonts.gd").TITLE
	title.add_theme_font_override("font", serif)
	_book_serif = serif
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(title)
	_balance_label = _label("", 16, INK)
	_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_balance_label)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 4.0
	_progress.show_percentage = false
	_progress.max_value = 100.0
	_progress.add_theme_stylebox_override("background", _progress_style(Color("c3a875")))
	_progress.add_theme_stylebox_override("fill", _progress_style(Color("89602f")))
	_progress.tooltip_text = "Tổng điểm đã phân bổ"
	left.add_child(_progress)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	left.add_child(tabs)
	_add_tab(tabs, "weapon", "I · VŨ KHÍ")
	_add_tab(tabs, "character", "II · NHÂN VẬT")
	_description_title = _label("", 22, INK)
	_description_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_description_title)
	# Scroll long descriptions on the paper while keeping the action pinned.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_description_body = _label("", 18, Color("655039"))
	_description_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var description_column := VBoxContainer.new()
	description_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(description_column)
	description_column.add_child(_description_body)
	_arcana_lines = HBoxContainer.new()
	_arcana_lines.add_theme_constant_override("separation", 10)
	description_column.add_child(_arcana_lines)
	_confirm_button = Button.new()
	_confirm_button.custom_minimum_size.y = 40.0
	_confirm_button.add_theme_font_size_override("font_size", 15)
	_style_book_button(_confirm_button)
	_confirm_button.visible = true
	_confirm_button.disabled = true
	_confirm_button.text = "CHỌN KỸ NĂNG"
	_confirm_button.pressed.connect(_confirm_selected_node_action)
	left.add_child(_confirm_button)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 18)
	left.add_child(footer)
	var reset := Button.new()
	_reset_trigger_button = reset
	reset.text = "Hoàn điểm"
	reset.custom_minimum_size.x = 170.0
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.add_theme_font_size_override("font_size", 14)
	reset.tooltip_text = "Hoàn lại toàn bộ SP đã phân bổ sau khi xác nhận"
	_style_book_button(reset)
	reset.pressed.connect(_request_skill_tree_reset)
	footer.add_child(reset)
	var close := Button.new()
	close.text = "Khép sách · T"
	close.custom_minimum_size.x = 150.0
	close.add_theme_font_size_override("font_size", 14)
	_style_book_button(close)
	close.pressed.connect(func() -> void: set_open(false))
	footer.add_child(close)


	var right := VBoxContainer.new()
	right.name = "RightPage"
	right.position = Vector2(580.0, 390.0)
	right.size = Vector2(404.0, 580.0)
	right.add_theme_constant_override("separation", 8)
	_page_content.add_child(right)
	_chapter_title = _label("", 22, INK)
	_chapter_title.add_theme_font_override("font", serif)
	_chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_chapter_title)
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	right.add_child(_content)
	var hint := _label("Cuộn: thu / phóng · Chuột trái/giữa: kéo", 14, Color("49321f"))
	_folio_hint = hint
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(hint)
	_page_number = _label("", 15, Color("49321f"))
	_page_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_page_number)
	_transition = _make_book_texture("BookAnimation")
	_transition_atlas = AtlasTexture.new()
	_transition_atlas.filter_clip = true
	_transition.texture = _transition_atlas
	_transition.visible = false
	_book_body.add_child(_transition)
	_input_shield = Control.new()
	_input_shield.name = "MovingPageInputShield"
	_input_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_input_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_input_shield.visible = false
	add_child(_input_shield)
	_build_reward_panel()
	_build_reset_confirmation()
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
	button.custom_minimum_size.y = 36.0
	button.add_theme_font_size_override("font_size", 15)
	_style_book_button(button)
	button.pressed.connect(func() -> void:
		button.set_pressed_no_signal(tab_id == _tab)
		_turn_to_tab(tab_id))
	_tabs[tab_id] = button
	parent.add_child(button)


func _layout_book() -> void:
	if not is_instance_valid(_book_body):
		return
	var viewport_size := get_viewport_rect().size
	var fit := minf(viewport_size.x * 0.94 / BOOK_ART_SIZE.x, viewport_size.y * 0.92 / BOOK_ART_SIZE.y)
	# Fit upright leaves too, without cropping the cover or changing frame geometry.
	fit = minf(fit, viewport_size.y * 0.92 / maxf(_frame_bounds.size.y, 1.0))
	fit = minf(fit, viewport_size.x * 0.94 / maxf(_frame_bounds.size.x, 1.0))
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
	_layout_reward()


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
	var total_points: int = GameManager.total_skill_points()
	var spent_points: int = GameManager.allocated_skill_points()
	_balance_label.text = "%d SP khả dụng   ·   %d / %d SP đã phân bổ" % [GameManager.skill_points, spent_points, total_points]
	_progress.value = 0.0 if total_points == 0 else 100.0 * float(spent_points) / float(total_points)
	_chapter_title.text = "I · Vũ khí và nguyên tố" if _tab == "weapon" else "II · Nhân vật"
	_page_number.text = "—  TRANG 1–2 · PHẦN I  —" if _tab == "weapon" else "—  TRANG 3–4 · PHẦN II  —"
	for tab_id: String in _tabs:
		(_tabs[tab_id] as Button).visible = _tab != "arcana"
		(_tabs[tab_id] as Button).set_pressed_no_signal(tab_id == _tab)
		ART.style_tab(_tabs[tab_id], tab_id == _tab, 6)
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
	_book_title.text = "Cổ thư ấn chú" if violet else "Cổ thư kỹ năng"
	if violet:
		_book_title.add_theme_font_override("font", _book_serif)
		_chapter_title.add_theme_font_override("font", _book_serif)
	else:
		_book_title.add_theme_font_override("font", _book_serif)
		_chapter_title.add_theme_font_override("font", _book_serif)
	_folio_hint.text = "◈ Chọn ấn · Chọn dòng · Xác nhận" if violet else "Cuộn: thu / phóng · Chuột trái/giữa: kéo"
	_reset_trigger_button.visible = not violet
	if violet:
		_build_arcana_page()
	elif _tab == "weapon":
		_build_weapon_tree()
	else:
		_build_character_tree()

func _build_weapon_tree() -> void:
	var current_form: String = GameManager.weapon_form
	if current_form == "":
		_description_title.text = "DAO GĂM CƠ BẢN · CHỌN NGUYÊN TỐ"
		_description_body.text = "Chọn một nguyên tố để mở cây kỹ năng cho Dao Găm. Mỗi nguyên tố tốn 1 SP.\n\nCuộn để thu/phóng; chuột trái hoặc giữa để kéo cây."
	else:
		_description_title.text = "DAO GĂM · %s" % str(_form_data(current_form).short).to_upper()
		_description_body.text = "Chỉ trang bị hai phép vào Z / X; chọn phép đã học để đổi ô. Tuyệt kỹ đang chọn dùng C. Học chiêu theo thứ tự nhánh và điều kiện tiên quyết; chiêu tốn 1 / 1 / 2 / 2 SP, tuyệt kỹ tốn 3 / 4 SP. Không yêu cầu cấp nhân vật. Rê chuột hoặc chọn nút để xem hiệu ứng."
	var graph: SkillTreeGraph = TREE_GRAPH.new()
	_prepare_graph(graph)
	var root_color := Color("e5d08d")
	var root_position := Vector2(0.5, 0.84)
	_make_node(graph, root_position, "sword", "Dao Găm", "VŨ KHÍ GỐC", root_color, false, true, false, "Dao Găm Cơ Bản · vũ khí hiện tại", Callable(), "", true)
	if current_form == "":
		var form_positions: Array[Vector2] = [Vector2(0.27, 0.65), Vector2(0.73, 0.65), Vector2(0.27, 0.35), Vector2(0.73, 0.35)]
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
			var form_tooltip := "%s\nChọn nguyên tố này để mở cây kỹ năng tương ứng. Tốn 1 SP.\n%s" % [str(form_data["name"]), str(NORMAL_ATTACK_TRAITS.get(form_id, ""))]
			_make_node(graph, position, form_id.substr(0, 1).to_upper(), str(form_data["short"]), "0/1 · 1 SP", form_color, can_choose, already_chosen, false, form_tooltip, form_callback, _skill_icon_path(form_id + "_orb"), true, "CHỌN NGUYÊN TỐ", GameManager.weapon_form != "")
		return

	var selected_form: Dictionary = _form_data(current_form)
	var form_color: Color = selected_form.color
	var form_position := Vector2(0.5, 0.67)
	graph.add_link(root_position, form_position, form_color, true)
	_make_node(graph, form_position, current_form.substr(0, 1).to_upper(), str(selected_form.short), "ĐÃ CHỌN", form_color, false, true, true, str(selected_form.name), Callable(), _skill_icon_path(current_form + "_orb"))
	var active_names: Array = ACTIVE_SKILLS[current_form]
	var short_names: Array = ACTIVE_SHORT_NAMES[current_form]
	var active_positions: Array[Vector2] = [Vector2(0.18, 0.50), Vector2(0.39, 0.50), Vector2(0.61, 0.50), Vector2(0.82, 0.50)]
	for index in active_names.size():
		var skill_id := "active_%s_%d" % [current_form, index + 1]
		var position: Vector2 = active_positions[index]
		graph.add_link(form_position if index == 0 else active_positions[index - 1], position, form_color.darkened(0.3), GameManager.unlocked_skills.has(skill_id))
		_add_skill_node(graph, position, skill_id, str(active_names[index]), str(short_names[index]), str(index + 1), str(SKILL_DESCRIPTIONS.get(active_names[index], "Kỹ năng vũ khí.")), false, form_color)

	var ultimate_names: Array = ULTIMATE_SKILLS[current_form]
	var ultimate_short: Array = ULTIMATE_SHORT_NAMES[current_form]
	var evolution_data: Array = WEAPON_EVOLUTIONS[current_form]
	var evolution_positions: Array[Vector2] = []
	if evolution_data.size() == 3:
		evolution_positions = [Vector2(0.2, 0.33), Vector2(0.5, 0.33), Vector2(0.8, 0.33)]
	else:
		evolution_positions = [Vector2(0.35, 0.33), Vector2(0.65, 0.33)]
	for index in evolution_data.size():
		var required_skill: String = str(evolution_data[index]["requires"])
		var required_slot := clampi(int(required_skill.get_slice("_", 2)) - 1, 0, active_positions.size() - 1)
		graph.add_link(active_positions[required_slot], evolution_positions[index], form_color.darkened(0.4), GameManager.skill_allocations.has(evolution_data[index]["id"]))
		_add_evolution_node(graph, evolution_positions[index], evolution_data[index], form_color)
	var ultimate_positions: Array[Vector2] = [Vector2(0.35, 0.16), Vector2(0.65, 0.16)]
	graph.add_link(active_positions[1], ultimate_positions[0], form_color.darkened(0.45), GameManager.unlocked_skills.has("active_%s_2" % current_form))
	graph.add_link(active_positions[3], ultimate_positions[1], form_color.darkened(0.45), GameManager.unlocked_skills.has("active_%s_4" % current_form))
	for index in ultimate_names.size():
		var skill_id := "ultimate_%s_%d" % [current_form, index + 1]
		_add_skill_node(graph, ultimate_positions[index], skill_id, str(ultimate_names[index]), str(ultimate_short[index]), "C", str(SKILL_DESCRIPTIONS.get(ultimate_names[index], "Tuyệt kỹ.")), true, form_color)


func _choose_active_slot(skill_id: String) -> void:
	var picker := AcceptDialog.new()
	picker.title = "Trang bị kỹ năng · hai ô Z / X"
	picker.dialog_text = ""
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	var explanation := Label.new()
	explanation.text = "Chọn ô để thay phép. Các phép đã học vẫn giữ trong sách."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.custom_minimum_size = Vector2(260, 40)
	explanation.add_theme_font_size_override("font_size", 14)
	body.add_child(explanation)
	picker.process_mode = Node.PROCESS_MODE_ALWAYS
	var row := HBoxContainer.new()
	for slot in 2:
		var button := Button.new()
		button.text = "Gắn Z" if slot == 0 else "Gắn X"
		button.custom_minimum_size = Vector2(110, 36)
		button.pressed.connect(func() -> void:
			GameManager.equip_active_skill(skill_id, slot)
			picker.queue_free())
		row.add_child(button)
	body.add_child(row)
	picker.add_child(body)
	picker.get_ok_button().text = "Đóng"
	picker.confirmed.connect(picker.queue_free)
	picker.canceled.connect(picker.queue_free)
	add_child(picker)
	picker.popup_centered(Vector2i(310, 150))

func _add_evolution_node(graph: SkillTreeGraph, position: Vector2, data: Dictionary, color: Color) -> void:
	var rank := int(GameManager.skill_allocations.get(data.id, 0))
	var cost := GameManager.skill_point_cost(str(data.id))
	var can_buy := GameManager.can_purchase_skill(str(data.id))
	var tooltip := "%s\n%s\nCần mở kỹ năng nhánh · Tốn %d SP" % [data.name, data.desc, cost]
	if rank > 0:
		tooltip = "%s\n%s\nĐã tiến hóa" % [data.name, data.desc]
	var purchase_callback := func() -> void:
		GameManager.spend_skill_point(str(data.id))
	_make_node(graph, position, str(data.icon), str(data.short), "1/1" if rank > 0 else "%d SP" % cost, color.lightened(0.12), can_buy, rank > 0, false, tooltip, purchase_callback, _skill_icon_path(str(data.icon_asset)), false, "TIẾN HÓA", not GameManager.unlocked_skills.has(str(data.requires)))


func _add_skill_node(graph: SkillTreeGraph, position: Vector2, skill_id: String, skill_name: String, short_name: String, icon: String, description: String, ultimate: bool, color: Color) -> void:
	var unlocked: bool = GameManager.unlocked_skills.has(skill_id)
	var cost := GameManager.skill_point_cost(skill_id)
	var can_buy := unlocked or GameManager.can_purchase_skill(skill_id)
	var rank_text := "1/1" if unlocked else "%d SP" % cost
	var equipped := GameManager.active_skill_loadout().find(skill_id) if not ultimate else -1
	var is_selected := (ultimate and skill_id == GameManager.selected_ultimate_skill) or equipped >= 0
	if is_selected:
		rank_text = "C" if ultimate else ("Z" if equipped == 0 else "X")
	var definition := GameManager.PROGRESSION.definition(skill_id)
	description += "\n\n" + GameManager.PROGRESSION.combo_description(skill_id)
	if ultimate:
		description += "\n\nMỗi tuyệt kỹ đã học tăng 1 bậc tiến hóa cho kiếm, rìu, thương và dao: +1/+2 sát thương cùng hình mới. Kiếm cũ giữ nguyên. Hoàn SP đổi về bậc tương ứng; đổi chiêu đang dùng không đổi bậc."
	if definition.has("requires"):
		var prerequisite := str(definition.requires)
		var form := prerequisite.get_slice("_", 1)
		var prerequisite_name := str(ACTIVE_SKILLS[form][int(prerequisite.get_slice("_", 2)) - 1]) if prerequisite.begins_with("active_") else str({"wind": "Kiếm Gió", "fire": "Kiếm Lửa", "ice": "Kiếm Băng", "lightning": "Kiếm Sấm Sét"}.get(form, form))
		description += "\nCần học: " + prerequisite_name
	var tooltip := "%s\n%s\n%s" % [skill_name, description, "Đã mở khóa" if unlocked else "Tốn %d SP" % cost]
	var skill_callback := func() -> void:
		if unlocked:
			if ultimate: GameManager.select_ultimate_skill(skill_id)
			else: _choose_active_slot(skill_id)
		elif GameManager.spend_skill_point(skill_id):
			if ultimate: GameManager.select_ultimate_skill(skill_id)
	var action_label := "HỌC TUYỆT KỸ" if ultimate else "HỌC CHIÊU"
	if unlocked:
		action_label = "CHỌN TUYỆT KỸ · C" if ultimate else "TRANG BỊ · Z / X"
	var prerequisite_missing := definition.has("requires") and not GameManager.skill_allocations.has(str(definition.requires)) and not GameManager.unlocked_skills.has(str(definition.requires))
	var skill_node := _make_node(graph, position, icon, short_name, rank_text, color, can_buy, unlocked, is_selected, tooltip, skill_callback, _skill_icon_path(_icon_kind_for_skill(skill_id)), false, action_label, not unlocked and prerequisite_missing)
	skill_node.set_meta("guided_skill_id", skill_id)


func _build_character_tree() -> void:
	_description_title.text = "NHÂN VẬT · 3 SP MỖI LẦN LÊN CẤP"
	_description_body.text = "Mỗi lần nhân vật lên cấp, nhận 3 điểm kỹ năng (SP). Mỗi bậc chỉ số tốn 1 SP; Vàng dùng riêng cho giao dịch. Rê chuột hoặc chọn kỹ năng để xem hiệu ứng, điều kiện và giá nâng cấp."
	var branch_header := HBoxContainer.new()
	for data in [
		{"name": "TẤN CÔNG", "color": Color("ff9c73")},
		{"name": "PHÒNG THỦ", "color": Color("73d6c0")},
		{"name": "CƠ ĐỘNG", "color": Color("e4cb78")},
	]:
		var label := Label.new()
		label.text = str(data.name)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color("49321f"))
		branch_header.add_child(label)
	_content.add_child(branch_header)

	var graph: SkillTreeGraph = TREE_GRAPH.new()
	_prepare_graph(graph)
	var branches := ["Tấn công", "Phòng thủ", "Cơ động"]
	var columns := [0.17, 0.5, 0.83]
	for column in branches.size():
		var branch_nodes: Array[Dictionary] = []
		for node_data: Dictionary in CHARACTER_NODES:
			if node_data.branch == branches[column]:
				branch_nodes.append(node_data)
		var row_positions: Array = [0.16, 0.50, 0.84] if branch_nodes.size() == 3 else [0.31, 0.69]
		for row in branch_nodes.size():
			var node_data: Dictionary = branch_nodes[row]
			var position := Vector2(columns[column], float(row_positions[row]))
			if row > 0:
				var previous_id := str(branch_nodes[row - 1].id)
				graph.add_link(Vector2(columns[column], float(row_positions[row - 1])), position, node_data.color.darkened(0.3), int(GameManager.skill_allocations.get(previous_id, 0)) > 0)
			var rank := int(GameManager.skill_allocations.get(node_data.id, 0))
			var cost := GameManager.skill_point_cost(str(node_data.id))
			var can_buy := GameManager.can_purchase_skill(str(node_data.id))
			var tooltip := "%s\n%s\nNhánh %s · %s" % [node_data.name, node_data.desc, node_data.branch, "Đã tối đa" if rank >= int(node_data.max) else "Tốn %d SP" % cost]
			var upgrade_callback := func() -> void:
				GameManager.spend_skill_point(str(node_data.id))
			_make_node(graph, position, str(node_data.icon), str(node_data.short), ("%d/%d" % [rank, node_data.max]) + (" · %d SP" % cost if rank < int(node_data.max) else ""), node_data.color, can_buy, rank > 0, false, tooltip, upgrade_callback, "", false, "NÂNG CẤP")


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
	zoom_reset.custom_minimum_size = Vector2(72.0, 36.0)
	zoom_reset.add_theme_font_size_override("font_size", 15)
	zoom_reset.tooltip_text = "Đặt lại zoom"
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

	_reset_dialog = PanelContainer.new()
	_reset_dialog.name = "SkillResetConfirmation"
	_reset_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_dialog.visible = false
	_reset_dialog.z_index = 2
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("27303a")
	panel_style.border_color = Color("c3a875")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.content_margin_left = 24.0
	panel_style.content_margin_right = 24.0
	panel_style.content_margin_top = 18.0
	panel_style.content_margin_bottom = 18.0
	_reset_dialog.add_theme_stylebox_override("panel", panel_style)
	add_child(_reset_dialog)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_reset_dialog.add_child(body)
	var title := _label("⚠  Hoàn điểm kỹ năng?", 21, Color("f1c56b"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var separator := HSeparator.new()
	separator.add_theme_color_override("color", Color("a78b5a"))
	body.add_child(separator)
	var message := _label("Tất cả điểm kỹ năng đã phân bổ sẽ được hoàn lại. Bạn có muốn tiếp tục không?", 16, Color("f0e8d8"))
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.custom_minimum_size.y = 48.0
	body.add_child(message)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)
	_reset_back_button = Button.new()
	_reset_back_button.text = "▶  Quay lại"
	_reset_back_button.custom_minimum_size = Vector2(0.0, 46.0)
	_reset_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_back_button.add_theme_font_size_override("font_size", 16)
	_style_reset_confirmation_button(_reset_back_button, true)
	_reset_back_button.pressed.connect(_close_skill_tree_reset)
	actions.add_child(_reset_back_button)
	_reset_confirm_button = Button.new()
	_reset_confirm_button.text = "Hoàn điểm"
	_reset_confirm_button.custom_minimum_size = Vector2(0.0, 46.0)
	_reset_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_confirm_button.add_theme_font_size_override("font_size", 16)
	_style_reset_confirmation_button(_reset_confirm_button, false)
	_reset_confirm_button.pressed.connect(_confirm_skill_tree_reset)
	actions.add_child(_reset_confirm_button)

func _style_reset_confirmation_button(button: Button, safe_action: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("d99b4e") if safe_action else Color("87483f")
	style.border_color = Color("ffe0a0") if safe_action else Color("ad675b")
	style.set_border_width_all(2 if safe_action else 1)
	style.set_corner_radius_all(3)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("efad60") if safe_action else Color("a35b50")
	var focus := style.duplicate() as StyleBoxFlat
	focus.border_color = Color("fff0bb")
	focus.set_border_width_all(3)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_color", Color("27190e") if safe_action else Color("f2dfc3"))
	button.add_theme_color_override("font_hover_color", Color("27190e") if safe_action else Color("fff0db"))

func _layout_reset_dialog() -> void:
	if not is_instance_valid(_reset_dialog):
		return
	var viewport_size := get_viewport_rect().size
	var dialog_size := Vector2(minf(500.0, viewport_size.x - 32.0), minf(250.0, viewport_size.y - 32.0))
	_reset_dialog.size = dialog_size
	_reset_dialog.position = (viewport_size - dialog_size) * 0.5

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
	if is_instance_valid(_confirm_button):
		_confirm_button.visible = true
		_confirm_button.disabled = true
		_confirm_button.text = "CHỌN KỸ NĂNG"
	_description_title.add_theme_color_override("font_color", INK)
	if _tab == "character":
		_description_title.text = "NHÂN VẬT"
		_description_body.text = "Điểm kỹ năng dùng chung cho các nhánh. Chọn một nút để xem hiệu ứng, điều kiện và giá nâng cấp; nút xác nhận sẽ sáng khi có thể mua."
	elif GameManager.weapon_form == "":
		_description_title.text = "DAO GĂM CƠ BẢN · CHỌN NGUYÊN TỐ"
		_description_body.text = "Chọn một nguyên tố để mở cây kỹ năng cho Dao Găm. Mỗi nguyên tố tốn 1 SP."
	else:
		_description_title.text = "DAO GĂM · %s" % str(_form_data(GameManager.weapon_form).short).to_upper()
		_description_body.text = str(NORMAL_ATTACK_TRAITS.get(GameManager.weapon_form, "")) + "\n\nChỉ trang bị hai phép vào Z / X; chọn phép đã học để đổi ô. Tuyệt kỹ đang chọn dùng C. Học chiêu theo thứ tự nhánh và điều kiện tiên quyết; không yêu cầu cấp nhân vật. Rê chuột hoặc chọn nút để xem hiệu ứng và giá."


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
	_hovered_node = source as SkillTreeNode
	_description_title.text = title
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
	_show_selected_node()


func _show_selected_node() -> void:
	if not is_instance_valid(_selected_node):
		return
	_description_title.text = _selected_node.detail_title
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
	if _selected_node.selected:
		_confirm_button.text = "ĐANG DÙNG"
		_confirm_button.disabled = true
	elif _selected_node.purchased and not _selected_node.action_available:
		_confirm_button.text = "ĐÃ HỌC"
	else:
		_confirm_button.text = _selected_node.action_label if _selected_node.action_available else "CHƯA ĐỦ ĐIỀU KIỆN"


func _confirm_selected_node_action() -> void:
	if _transitioning or not _is_open: return
	if _tab == "arcana":
		var arcana := _arcana_controller()
		var id := str(_confirm_button.get_meta("arcana_id", ""))
		var index := int(_confirm_button.get_meta("arcana_index", -1))
		if arcana != null and arcana.inscribe(id, index):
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
	_selected_node.action_callback.call()


func _skill_icon_path(icon_name: String) -> String:
	var element := icon_name.get_slice("_", 0)
	return SKILL_ICON_ROOT + element + "/" + icon_name + ".png"


func _icon_kind_for_skill(skill_id: String) -> String:
	var parts := skill_id.split("_")
	if parts.size() < 3:
		return ""
	var element: String = parts[1]
	var index := int(parts[2]) - 1
	if parts[0] == "active":
		var active_icons: Array[String] = ["shard", "orb", "strike", "nova"]
		return element + "_" + active_icons[clampi(index, 0, active_icons.size() - 1)]
	if parts[0] == "ultimate":
		var ultimate_icons: Array[String] = ["nova", "star"]
		return element + "_" + ultimate_icons[clampi(index, 0, ultimate_icons.size() - 1)]
	return ""


func _form_data(form_id: String) -> Dictionary:
	for data: Dictionary in FORMS:
		if data.id == form_id:
			return data
	return FORMS[0]


func _style_book_button(button: Button) -> void:
	ART.style_button(button,6)
	ART.infer_icon(button,button.text)

func _progress_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(1)
	return style


func _on_book_drag_input(event: InputEvent) -> void:
	if _transitioning or not _is_open:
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
	return load(_skill_icon_path(str(INSCRIPTION_FALLBACK_ICONS.get(id,"holy_orb")))) as Texture2D

func _offer_card(id: String, arcana: Node) -> void:
	_ensure_inscription_art()
	var card := _arcana_card(_reward_grid,"","",_select_arcana_offer.bind(id),Color("9d8fd1"),false,id == _arcana_selection)
	card.text = ""
	card.name = "ArcanaOffer_" + id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.tooltip_text = str(arcana.BLESSINGS[id][0]) + ": " + str(arcana.BLESSINGS[id][1])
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
	for data in [["Title",str(arcana.BLESSINGS[id][0]),24,Color("ffe2a1")],["Description",str(arcana.BLESSINGS[id][1]),20,Color("eee9f5")],["Selected","✓ ĐANG CHỌN" if id == _arcana_selection else "CHỌN ẤN NÀY",15,Color("b4d6b2")]]:
		var label := _label(data[1],data[2],data[3])
		label.name = data[0]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(label)
	card.resized.connect(_layout_offer.bind(card))
	_layout_offer(card)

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
	for title in ["Title","Description","Selected"]:
		card.get_node(title).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if portrait else HORIZONTAL_ALIGNMENT_CENTER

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
	close.text = "ĐỂ SAU · ĐÓNG SÁCH"
	close.custom_minimum_size.y = 48
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_book_button(close)
	close.add_theme_font_size_override("font_size",18)
	close.pressed.connect(func() -> void: set_open(false))
	var skip := Button.new()
	skip.name = "SkipInscription"
	skip.text = "BỎ ẤN NÀY"
	skip.tooltip_text = "Bỏ phần thưởng lần này và giữ nguyên các ấn đang dùng."
	skip.custom_minimum_size.y = 48
	_style_book_button(skip)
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
