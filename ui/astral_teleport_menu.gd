extends CanvasLayer
## Interactive map-style destination picker for Portal of Astral.
## Players pick a visited area from the dropdown tab, then click a checkpoint pin on the map to teleport.

signal destination_selected(stage_path: String, checkpoint_id: String)
signal closed

const ART := preload("res://ui/arcana_theme.gd")
const POWERS := preload("res://scripts/divine_powers.gd")
const CHECKPOINTS := preload("res://scripts/checkpoint_registry.gd")
const SPACE_ART := preload("res://levels/level_1/space_castle/space_art.gd")
const MODEL := preload("res://ui/mini_map/model.gd")
const NAV_ART := preload("res://ui/navigation_art.gd")

const GOLD := Color("f1e2b6")
const CYAN := Color("9befff")
const MUTED := Color("c6bddb")
const MAP_BG := Color("110f21")
const MAP_GRID := Color(0.45, 0.42, 0.65, 0.14)

var _destinations: Array[Dictionary] = []
var _areas: Array[Dictionary] = [] # [{key, title, group, stage, entries}]
var _current_stage: Stage
var _current_area_key := ""
var _selected_area_key := ""
var _active_checkpoint_stage := ""
var _active_checkpoint_id := ""

var _root: Control
var _panel: PanelContainer
var _dropdown_button: Button
var _dropdown_backdrop: Control
var _dropdown_popup: PanelContainer
var _dropdown_list: VBoxContainer
var _dropdown_open := false
var _area_meta_label: Label
var _map_canvas: Control
var _pin_layer: Control
var _footer_label: Label

var _crystal_icon: AtlasTexture
var _preview_stage: Node3D
var _map_model = null
var _world_bounds := Rect2()
var _orbit_decks: Array[Rect2] = []
var _map_area := Rect2()
var _map_fit := 1.0
var _map_offset := Vector2.ZERO
var _pins: Array[Dictionary] = [] # [{entry, world, button}]
var _hovered_id := ""
var _pulse_time := 0.0


func setup(destinations: Array[Dictionary], current_stage: Stage, active_stage: String, active_id: String) -> void:
	_destinations = destinations.duplicate(true)
	_current_stage = current_stage
	_current_area_key = CHECKPOINTS.area_key_for_stage(current_stage)
	_active_checkpoint_stage = active_stage
	_active_checkpoint_id = active_id
	_areas.clear()
	var by_key := {}
	for entry in _destinations:
		var key := str(entry.get("area_key", ""))
		if key.is_empty():
			key = str(entry.stage).get_file().get_basename()
		if not by_key.has(key):
			var group_entry := {
				"key": key,
				"title": str(entry.get("area_title", entry.title)),
				"group": str(entry.get("group", "")),
				"stage": str(entry.stage),
				"entries": [] as Array[Dictionary],
			}
			by_key[key] = group_entry
			_areas.append(group_entry)
		(by_key[key].entries as Array).append(entry)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 125
	_crystal_icon = AtlasTexture.new()
	_crystal_icon.atlas = SPACE_ART.SHEET
	_crystal_icon.region = SPACE_ART.CUTS["crystal"]
	_crystal_icon.filter_clip = true
	_build()
	get_viewport().size_changed.connect(_layout)
	_layout()
	call_deferred("_layout")
	var initial_key := _current_area_key
	var found_initial := false
	for area in _areas:
		if area.key == initial_key:
			found_initial = true
			break
	if not found_initial and not _areas.is_empty():
		initial_key = str(_areas[0].key)
	if not initial_key.is_empty():
		select_area(initial_key)


func _exit_tree() -> void:
	_release_preview()


func _release_preview() -> void:
	if is_instance_valid(_preview_stage) and _preview_stage != _current_stage:
		_preview_stage.free()
	_preview_stage = null
	_map_model = null


func _build() -> void:
	_root = Control.new()
	_root.name = "AstralTeleportOverlay"
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_instance_valid(InventoryMenu) and is_instance_valid(InventoryMenu._panel):
		_root.theme = InventoryMenu._panel.theme
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.025, 0.075, 0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	ART.add_background(_root)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 26))
	_root.add_child(_panel)

	var container := Control.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_child(container)

	var body := VBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("separation", 10)
	container.add_child(body)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	body.add_child(header)
	var emblem := TextureRect.new()
	emblem.texture = POWERS.DATA["astral"].icon
	emblem.custom_minimum_size = Vector2(38, 38)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header.add_child(emblem)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	header.add_child(title_col)
	var title := Label.new()
	title.text = "BẢN ĐỒ ASTRAL"
	title.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GOLD)
	title_col.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Chọn khu vực ở tab sổ xuống, rồi nhấp chuột vào tinh thể để dịch chuyển"
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", CYAN)
	title_col.add_child(subtitle)
	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.text = "Đóng · Esc"
	close_btn.custom_minimum_size = Vector2(126, 36)
	_style_arcana_button(close_btn, 14.0)
	close_btn.pressed.connect(func() -> void: closed.emit())
	header.add_child(close_btn)

	# Area selector bar (dropdown tab)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	body.add_child(bar)
	var area_caption := Label.new()
	area_caption.text = "Khu vực:"
	area_caption.add_theme_font_size_override("font_size", 15)
	area_caption.add_theme_color_override("font_color", GOLD)
	bar.add_child(area_caption)
	_dropdown_button = Button.new()
	_dropdown_button.name = "AreaDropdownButton"
	_dropdown_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dropdown_button.custom_minimum_size = Vector2(330, 38)
	_dropdown_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dropdown_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_arcana_button(_dropdown_button, 22.0)
	_dropdown_button.pressed.connect(_toggle_dropdown)
	bar.add_child(_dropdown_button)
	_area_meta_label = Label.new()
	_area_meta_label.name = "AreaMetaLabel"
	_area_meta_label.add_theme_font_size_override("font_size", 13)
	_area_meta_label.add_theme_color_override("font_color", MUTED)
	bar.add_child(_area_meta_label)

	# Interactive Map Canvas
	var map_frame := PanelContainer.new()
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = MAP_BG
	frame_style.border_color = Color("b68e58")
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(4)
	frame_style.set_content_margin_all(4)
	map_frame.add_theme_stylebox_override("panel", frame_style)
	body.add_child(map_frame)

	_map_canvas = Control.new()
	_map_canvas.name = "MapCanvas"
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.draw.connect(_draw_map)
	_map_canvas.resized.connect(_reposition_pins)
	map_frame.add_child(_map_canvas)

	_pin_layer = Control.new()
	_pin_layer.name = "PinLayer"
	_pin_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_canvas.add_child(_pin_layer)

	# Bottom info & legend bar
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 10)
	body.add_child(footer_row)
	_footer_label = Label.new()
	_footer_label.name = "FooterStatus"
	_footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_label.add_theme_font_size_override("font_size", 13)
	_footer_label.add_theme_color_override("font_color", GOLD)
	footer_row.add_child(_footer_label)
	var legend := Label.new()
	legend.text = "Tinh thể: Bấm dịch chuyển  ·  Mũi tên: Vị trí hiện tại"
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", MUTED)
	footer_row.add_child(legend)

	# Dropdown click-outside backdrop + floating dropdown list inside panel
	_dropdown_backdrop = Control.new()
	_dropdown_backdrop.name = "DropdownBackdrop"
	_dropdown_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dropdown_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_dropdown_backdrop.z_index = 18
	_dropdown_backdrop.gui_input.connect(_on_backdrop_input)
	_dropdown_backdrop.hide()
	container.add_child(_dropdown_backdrop)

	_dropdown_popup = PanelContainer.new()
	_dropdown_popup.name = "AreaDropdownPopup"
	_dropdown_popup.z_index = 20
	var popup_style := StyleBoxFlat.new()
	popup_style.bg_color = Color("19142b")
	popup_style.border_color = Color("d8b272")
	popup_style.set_border_width_all(2)
	popup_style.set_corner_radius_all(4)
	popup_style.set_content_margin_all(10)
	_dropdown_popup.add_theme_stylebox_override("panel", popup_style)
	_dropdown_popup.hide()
	container.add_child(_dropdown_popup)

	var pop_frame := Control.new()
	pop_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pop_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dropdown_popup.add_child(pop_frame)
	var pop_scroll := ScrollContainer.new()
	pop_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pop_scroll.follow_focus = true
	pop_scroll.get_v_scroll_bar().custom_minimum_size.x = 14
	pop_frame.add_child(pop_scroll)
	var pop_margin := MarginContainer.new()
	pop_margin.add_theme_constant_override("margin_right", 10)
	pop_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pop_scroll.add_child(pop_margin)
	_dropdown_list = VBoxContainer.new()
	_dropdown_list.name = "AreaDropdownList"
	_dropdown_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dropdown_list.add_theme_constant_override("separation", 6)
	pop_margin.add_child(_dropdown_list)

	_populate_dropdown()


func _style_arcana_button(button: Button, h_pad: float = 14.0) -> void:
	ART.style_button(button, 8.0)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var box := button.get_theme_stylebox(state).duplicate() as StyleBoxTexture
		box.content_margin_left = h_pad
		box.content_margin_right = h_pad
		box.content_margin_top = 5.0
		box.content_margin_bottom = 5.0
		button.add_theme_stylebox_override(state, box)


func _populate_dropdown() -> void:
	for child in _dropdown_list.get_children():
		_dropdown_list.remove_child(child)
		child.queue_free()
	var last_group := ""
	for area in _areas:
		var group_name := str(area.group)
		if group_name != last_group:
			last_group = group_name
			var heading := Label.new()
			heading.text = group_name.to_upper()
			heading.add_theme_font_size_override("font_size", 12)
			heading.add_theme_color_override("font_color", Color("e4a356"))
			_dropdown_list.add_child(heading)
		var key := str(area.key)
		var btn := Button.new()
		btn.name = "Area_" + key.replace(":", "_")
		btn.custom_minimum_size.y = 34
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var prefix := "◆ " if key == _current_area_key else "   "
		var count: int = (area.entries as Array).size()
		var suffix := " (%d tinh thể)" % count if count > 1 else ""
		btn.text = prefix + str(area.title) + suffix
		_style_arcana_button(btn, 22.0)
		btn.pressed.connect(func() -> void:
			select_area(key)
			_set_dropdown_open(false))
		_dropdown_list.add_child(btn)


func _toggle_dropdown() -> void:
	_set_dropdown_open(not _dropdown_open)


func _set_dropdown_open(value: bool) -> void:
	_dropdown_open = value and not _areas.is_empty()
	_dropdown_backdrop.visible = _dropdown_open
	_dropdown_popup.visible = _dropdown_open
	_update_dropdown_button_text()
	if _dropdown_open:
		_position_dropdown_popup()


func _position_dropdown_popup() -> void:
	if not is_instance_valid(_dropdown_button) or not is_instance_valid(_dropdown_popup):
		return
	var btn_rect := _dropdown_button.get_rect()
	var bar := _dropdown_button.get_parent() as Control
	var panel_inner := (_dropdown_popup.get_parent() as Control).size
	var top: float = bar.position.y + btn_rect.size.y + 4.0
	var width := maxf(btn_rect.size.x, 340.0)
	var height := minf(panel_inner.y - top - 16.0, 310.0)
	_dropdown_popup.position = Vector2(_dropdown_button.position.x, top)
	_dropdown_popup.size = Vector2(minf(width, panel_inner.x - _dropdown_button.position.x), maxf(120.0, height))


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_set_dropdown_open(false)
		get_viewport().set_input_as_handled()


func _find_area(area_key: String) -> Dictionary:
	for area in _areas:
		if str(area.key) == area_key:
			return area
	return {}


func _update_dropdown_button_text() -> void:
	var area := _find_area(_selected_area_key)
	var arrow := "▲" if _dropdown_open else "▼"
	if area.is_empty():
		_dropdown_button.text = "Chưa có khu vực khả dụng   " + arrow
		return
	var here := "◆ " if _selected_area_key == _current_area_key else ""
	_dropdown_button.text = "%s%s   %s" % [here, str(area.title), arrow]


func select_area(area_key: String) -> void:
	var area := _find_area(area_key)
	if area.is_empty():
		return
	_selected_area_key = area_key
	_hovered_id = ""
	_update_dropdown_button_text()
	_area_meta_label.text = "%d khu vực · %d tinh thể" % [_areas.size(), _destinations.size()]
	_load_map_data(area)
	_rebuild_pins(area)
	_update_footer()
	_map_canvas.queue_redraw()


func _load_map_data(area: Dictionary) -> void:
	_release_preview()
	var key := str(area.key)
	var base_id := key.get_slice(":", 0)
	var deck := key.get_slice(":", 1).to_int() if base_id == "castle" else 0
	_world_bounds = Rect2()
	if MODEL.TITLES.has(base_id):
		var stage_node: Node3D = null
		if is_instance_valid(_current_stage) and _current_stage.scene_file_path.get_file().get_basename() == base_id:
			stage_node = _current_stage
		else:
			var packed := load(MODEL.scene_path(base_id)) as PackedScene
			if packed != null:
				_preview_stage = packed.instantiate() as Node3D
				stage_node = _preview_stage
		if stage_node != null:
			_map_model = MODEL.new()
			var use_live := stage_node == _current_stage and (base_id != "castle" or deck == (1 if _current_stage.player.global_position.y >= 5.0 else 0))
			_map_model.setup(stage_node, -1 if use_live else deck)
			_map_model.refresh(0.0)
			_world_bounds = _map_model.bounds
	elif key == "castle_summit":
		_world_bounds = Rect2(-12.5, -10.5, 25.0, 31.5)
	elif key in ["space_castle", "space_archive", "space_bastion"]:
		var idx := ["space_castle", "space_archive", "space_bastion"].find(key)
		var space_script: Script = load("res://levels/level_1/space_castle/space_region.gd")
		for rect: Rect2 in space_script.REGIONS[idx].rects:
			_world_bounds = rect if not _world_bounds.has_area() else _world_bounds.merge(rect)
	elif key == "space_throne":
		_world_bounds = Rect2(-12.5, -12.5, 25.0, 36.5)
	elif key in ["orbit", "orbit_observatory", "orbit_foundry"]:
		var g_idx := ["orbit", "orbit_observatory", "orbit_foundry"].find(key)
		var gravity_script: Script = load("res://levels/level_1/orbit_art/gravity_region.gd")
		_orbit_decks.clear()
		for rect: Rect2 in gravity_script.REGIONS[g_idx].rects:
			_orbit_decks.append(rect)
			_world_bounds = rect if not _world_bounds.has_area() else _world_bounds.merge(rect)
	elif key == "orbit_sanctum":
		_world_bounds = Rect2(-13.5, -13.5, 27.0, 38.0)

	# Ensure every visited checkpoint in this area sits comfortably inside the map bounds.
	for entry in area.entries:
		var pos := _pin_world_position(entry)
		var pad := Rect2(pos - Vector2(6.0, 6.0), Vector2(12.0, 12.0))
		_world_bounds = pad if not _world_bounds.has_area() else _world_bounds.merge(pad)


func _pin_world_position(entry: Dictionary) -> Vector2:
	var cid := str(entry.id)
	if _map_model != null:
		for marker in _map_model.markers:
			if str(marker.kind) == "checkpoint" and str(marker.info) == cid:
				return MODEL.flat(marker.point)
	var fallback: Variant = entry.get("pos", Vector2.ZERO)
	return fallback if fallback is Vector2 else Vector2.ZERO


func _rebuild_pins(area: Dictionary) -> void:
	for child in _pin_layer.get_children():
		_pin_layer.remove_child(child)
		child.queue_free()
	_pins.clear()
	for entry in area.entries:
		var stage_path := str(entry.stage)
		var cid := str(entry.id)
		var btn := Button.new()
		btn.name = "Dest_" + cid
		btn.flat = true
		btn.custom_minimum_size = Vector2(56, 56)
		btn.size = Vector2(56, 56)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = str(entry.title) + "\nNhấp chuột để dịch chuyển"
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		btn.mouse_entered.connect(func() -> void:
			_hovered_id = cid
			_update_footer()
			_map_canvas.queue_redraw())
		btn.mouse_exited.connect(func() -> void:
			if _hovered_id == cid:
				_hovered_id = ""
				_update_footer()
				_map_canvas.queue_redraw())
		btn.focus_entered.connect(func() -> void:
			_hovered_id = cid
			_update_footer()
			_map_canvas.queue_redraw())
		btn.pressed.connect(func() -> void:
			destination_selected.emit(stage_path, cid))
		_pin_layer.add_child(btn)
		_pins.append({"entry": entry, "world": _pin_world_position(entry), "button": btn})
	_reposition_pins()


func _compute_projection() -> void:
	if _map_canvas == null or not _world_bounds.has_area():
		return
	var margin := 28.0
	_map_area = Rect2(margin, margin, maxf(10.0, _map_canvas.size.x - margin * 2.0), maxf(10.0, _map_canvas.size.y - margin * 2.0))
	_map_fit = minf(_map_area.size.x / _world_bounds.size.x, _map_area.size.y / _world_bounds.size.y)
	_map_offset = _map_area.get_center() - _world_bounds.get_center() * _map_fit


func _to_screen(world: Vector2) -> Vector2:
	return world * _map_fit + _map_offset


func _to_box(world_rect: Rect2) -> Rect2:
	return Rect2(_to_screen(world_rect.position), world_rect.size * _map_fit)


func _reposition_pins() -> void:
	_compute_projection()
	for pin in _pins:
		var at := _to_screen(pin.world)
		var btn := pin.button as Button
		if is_instance_valid(btn):
			btn.position = at - btn.size * 0.5
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _update_footer() -> void:
	if _footer_label == null:
		return
	if not _hovered_id.is_empty():
		for pin in _pins:
			var entry: Dictionary = pin.entry
			if str(entry.id) == _hovered_id:
				var active_tag := "  [Điểm hồi sinh]" if str(entry.stage) == _active_checkpoint_stage and str(entry.id) == _active_checkpoint_id else ""
				_footer_label.text = "Dịch chuyển tới: %s%s  ·  Nhấp để xác nhận" % [str(entry.title), active_tag]
				_footer_label.add_theme_color_override("font_color", CYAN)
				return
	_footer_label.text = "Di chuột và nhấp vào tinh thể trên bản đồ để mở cổng dịch chuyển"
	_footer_label.add_theme_color_override("font_color", GOLD)


func _area_theme() -> Array[Color]:
	if _selected_area_key == "garden":
		return [Color("#9ac977"), Color("#58764a")]
	if _selected_area_key.begins_with("castle"):
		return [Color("#d7c594"), Color("#646783")]
	if _selected_area_key.begins_with("orbit"):
		return [Color("#d09bff"), Color("#4b356c")]
	if _selected_area_key.begins_with("space"):
		return [Color("#9befff"), Color("#4b446c")]
	return [Color("#d8a75c"), Color("#7b6146")]


func _draw_map() -> void:
	_compute_projection()
	var rect := Rect2(Vector2.ZERO, _map_canvas.size)
	_map_canvas.draw_rect(rect, MAP_BG)
	# Subtle celestial grid
	var step := 36.0
	var x := fmod(rect.size.x * 0.5, step)
	while x < rect.size.x:
		_map_canvas.draw_line(Vector2(x, 0), Vector2(x, rect.size.y), MAP_GRID, 1.0)
		x += step
	var y := fmod(rect.size.y * 0.5, step)
	while y < rect.size.y:
		_map_canvas.draw_line(Vector2(0, y), Vector2(rect.size.x, y), MAP_GRID, 1.0)
		y += step
	if not _world_bounds.has_area():
		return

	var theme := _area_theme()
	if _map_model != null:
		_draw_standard_map(theme)
	elif _selected_area_key == "castle_summit":
		_draw_castle_summit(theme)
	elif _selected_area_key in ["space_castle", "space_archive", "space_bastion"]:
		_draw_space_region(["space_castle", "space_archive", "space_bastion"].find(_selected_area_key))
	elif _selected_area_key == "space_throne":
		_draw_space_throne()
	elif _selected_area_key in ["orbit", "orbit_observatory", "orbit_foundry"]:
		_draw_gravity_region(["orbit", "orbit_observatory", "orbit_foundry"].find(_selected_area_key))
	elif _selected_area_key == "orbit_sanctum":
		_draw_gravity_sanctum()

	# Player position arrow when viewing current area
	if _selected_area_key == _current_area_key and is_instance_valid(_current_stage) and is_instance_valid(_current_stage.player):
		var p3 := _current_stage.player.global_position
		var pat := _to_screen(Vector2(p3.x, p3.z))
		_map_canvas.draw_circle(pat, 9.5, Color("#10272e"))
		_map_canvas.draw_arc(pat, 10.5, 0.0, TAU, 24, Color("#8fe9dd"), 1.6, true)
		var picon := NAV_ART.icon("player")
		_map_canvas.draw_texture_rect(picon, Rect2(pat - Vector2(9, 9), Vector2(18, 18)), false)

	# Draw interactive checkpoint crystal pins on top
	_draw_checkpoint_pins()

	# Subtle compass badge top-right
	var font := ThemeDB.fallback_font
	var compass := Vector2(rect.size.x - 24.0, 24.0)
	_map_canvas.draw_circle(compass, 12.0, Color(0.11, 0.09, 0.19, 0.85))
	_map_canvas.draw_arc(compass, 12.0, 0.0, TAU, 20, theme[0].darkened(0.2), 1.2, true)
	_map_canvas.draw_string(font, compass + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD)


func _draw_standard_map(theme: Array[Color]) -> void:
	for tile in _map_model.current_tiles:
		var room: Dictionary = tile.room
		var state: String = room.get("state", "")
		var color: Color = theme[1]
		if state == "locked":
			color = Color("#403e48")
		elif state == "current":
			color = color.lightened(0.18)
		elif state == "cleared" or state == "visited":
			color = color.lightened(0.08)
		else:
			color = color.darkened(0.22)
		if tile.garden_path:
			color = Color("#997e57")
		if tile.secret:
			color = color.lerp(Color("#ab8651"), 0.32)
		if tile.wall:
			color = theme[0].darkened(0.61)
		_map_canvas.draw_rect(_to_box(tile.box).grow(0.35), color)
	if _map_model.farm_bounds.has_area():
		var border := _to_box(_map_model.farm_bounds)
		_map_canvas.draw_rect(border, Color("#303e26"))
		for plot in _map_model.farm_plots:
			_map_canvas.draw_rect(_to_box(plot).grow(-0.5), Color("#7d8d52"))
		_map_canvas.draw_rect(border, Color("#9ac977"), false, 1.4)
	for room in _map_model.current_rooms:
		var box := _to_box(room.box)
		var cleared := GameManager.is_door_unlocked(room.node.clear_flag)
		_map_canvas.draw_rect(box, Color("#7cdc92") if cleared else theme[0].darkened(0.25), false, 1.4)
		if cleared:
			var c := box.get_center()
			_map_canvas.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 3.8), c + Vector2(5.5, -4.2)]), Color("#7cdc92"), 2.0, true)
	if _map_model.map_id == "castle_b2" and _map_model.tower_line.size() > 1:
		var steps := PackedVector2Array()
		for step in _map_model.tower_line:
			steps.append(_to_screen(step))
		_map_canvas.draw_polyline(steps, Color("#b9d8fa"), 3.0, true)
	for marker in _map_model.current_markers:
		if str(marker.kind) == "stairs" or str(marker.kind) == "heaven":
			var at := _to_screen(MODEL.flat(marker.point))
			_map_canvas.draw_circle(at, 8.5, Color("#18273e"))
			_map_canvas.draw_texture_rect(NAV_ART.icon("stairs"), Rect2(at - Vector2(7, 7), Vector2(14, 14)), false, Color(0.82, 0.9, 1.0))


func _draw_castle_summit(theme: Array[Color]) -> void:
	var terrace := _to_box(Rect2(-4.0, -8.0, 8.0, 8.0))
	_map_canvas.draw_rect(terrace, theme[1])
	_map_canvas.draw_rect(terrace, theme[0], false, 1.6)
	var center := _to_screen(Vector2(0.0, 8.5))
	var radius := 10.72 * _map_fit
	_map_canvas.draw_circle(center, radius, Color("#564a5b"))
	_map_canvas.draw_arc(center, radius, 0.0, TAU, 48, theme[0], 2.0, true)
	_map_canvas.draw_arc(center, 8.1 * _map_fit, 0.0, TAU, 40, Color("#c4995d"), 1.2, true)
	_map_canvas.draw_arc(center, 2.3 * _map_fit, 0.0, TAU, 24, Color("#c4995d"), 1.2, true)
	for i in 12:
		var angle := float(i) * TAU / 12.0
		var dir := Vector2(sin(angle), -cos(angle))
		_map_canvas.draw_line(center + dir * (radius * 0.78), center + dir * (radius * 0.94), Color("#e2bd7e"), 1.6, true)
	var gate_at := _to_screen(Vector2(0.0, -7.0))
	_map_canvas.draw_texture_rect(NAV_ART.icon("portal"), Rect2(gate_at - Vector2(9, 9), Vector2(18, 18)), false)


func _draw_space_region(region_index: int) -> void:
	var space_script: Script = load("res://levels/level_1/space_castle/space_region.gd")
	var data: Dictionary = space_script.REGIONS[region_index]
	for rect: Rect2 in data.rects:
		var box := _to_box(rect)
		_map_canvas.draw_rect(box, Color("#44405f"))
		_map_canvas.draw_rect(box, Color("#736b99"), false, 1.0)
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var key := "space_zone_%d_%d" % [region_index, i]
		var cleared := GameManager.is_door_unlocked(key)
		var box := _to_box(room)
		_map_canvas.draw_rect(box, Color("#465d5b") if cleared else Color("#534a78"))
		_map_canvas.draw_rect(box, Color("#8ce0b0") if cleared else Color("#9e94c8"), false, 1.4)
		if cleared:
			_map_canvas.draw_texture_rect(NAV_ART.icon("cleared"), Rect2(box.get_center() - Vector2(8, 8), Vector2(16, 16)), false)
	var exit_z := -9.0 if region_index == 0 else (-23.0 if region_index == 1 else -27.0)
	for pt in [Vector2(0.0, 40.0), Vector2(0.0, exit_z)]:
		var at := _to_screen(pt)
		_map_canvas.draw_texture_rect(NAV_ART.icon("portal"), Rect2(at - Vector2(9, 9), Vector2(18, 18)), false)


func _draw_space_throne() -> void:
	var bridge := _to_box(Rect2(-5.0, 10.0, 10.0, 12.0))
	_map_canvas.draw_rect(bridge, Color("#4e4b73"))
	_map_canvas.draw_rect(bridge, Color("#8f86ba"), false, 1.4)
	var center := _to_screen(Vector2.ZERO)
	var radius := 10.8 * _map_fit
	_map_canvas.draw_circle(center, radius, Color("#56447e"))
	_map_canvas.draw_arc(center, radius, 0.0, TAU, 48, Color("#b99cff"), 2.0, true)
	_map_canvas.draw_arc(center, radius * 0.62, 0.0, TAU, 36, Color("#7ae7ff"), 1.2, true)
	var gate_at := _to_screen(Vector2(0.0, 21.0))
	_map_canvas.draw_texture_rect(NAV_ART.icon("portal"), Rect2(gate_at - Vector2(9, 9), Vector2(18, 18)), false)


func _draw_gravity_region(region_index: int) -> void:
	var gravity_script: Script = load("res://levels/level_1/orbit_art/gravity_region.gd")
	var data: Dictionary = gravity_script.REGIONS[region_index]
	for rect: Rect2 in data.rects:
		var box := _to_box(rect)
		_map_canvas.draw_rect(box, Color("#483166"))
		_map_canvas.draw_rect(box, Color("#8967bd"), false, 1.0)
	for i in data.rooms.size():
		var room: Rect2 = data.rooms[i]
		var key := "orbit_zone_%d_%d" % [region_index, i]
		var cleared := GameManager.is_door_unlocked(key)
		var box := _to_box(room)
		_map_canvas.draw_rect(box, Color("#465d5b") if cleared else Color("#5c3f84"))
		_map_canvas.draw_rect(box, Color("#8ce0b0") if cleared else Color("#c29ef7"), false, 1.4)
		if cleared:
			_map_canvas.draw_texture_rect(NAV_ART.icon("cleared"), Rect2(box.get_center() - Vector2(8, 8), Vector2(16, 16)), false)
	var exit_z := -9.0 if region_index == 0 else (-25.0 if region_index == 1 else -27.0)
	for pt in [Vector2(0.0, 40.0), Vector2(0.0, exit_z)]:
		var at := _to_screen(pt)
		_map_canvas.draw_texture_rect(NAV_ART.icon("portal"), Rect2(at - Vector2(9, 9), Vector2(18, 18)), false)


func _draw_gravity_sanctum() -> void:
	var bridge := _to_box(Rect2(-5.0, 11.0, 10.0, 11.6))
	_map_canvas.draw_rect(bridge, Color("#4f3873"))
	_map_canvas.draw_rect(bridge, Color("#9b77cf"), false, 1.4)
	var center := _to_screen(Vector2.ZERO)
	var radius := 12.0 * _map_fit
	_map_canvas.draw_circle(center, radius, Color("#563980"))
	_map_canvas.draw_arc(center, radius, 0.0, TAU, 48, Color("#d48aff"), 2.0, true)
	_map_canvas.draw_arc(center, radius * 0.62, 0.0, TAU, 36, Color("#54dbfa"), 1.2, true)
	var gate_at := _to_screen(Vector2(0.0, 21.0))
	_map_canvas.draw_texture_rect(NAV_ART.icon("portal"), Rect2(gate_at - Vector2(9, 9), Vector2(18, 18)), false)


func _draw_checkpoint_pins() -> void:
	var font := ThemeDB.fallback_font
	var pulse := 0.5 + 0.5 * sin(_pulse_time * 4.2)
	for pin in _pins:
		var entry: Dictionary = pin.entry
		var cid := str(entry.id)
		var hovered := cid == _hovered_id
		var is_active_cp := str(entry.stage) == _active_checkpoint_stage and cid == _active_checkpoint_id
		var at := _to_screen(pin.world)
		var ring_color := Color("ffea99") if hovered else (Color("7ff4ff") if is_active_cp else Color("b99cff"))
		var outer_r := (22.0 if hovered else 17.5) + pulse * 3.5
		_map_canvas.draw_circle(at, outer_r, Color(ring_color.r, ring_color.g, ring_color.b, 0.22 if hovered else 0.12))
		_map_canvas.draw_arc(at, outer_r, 0.0, TAU, 28, ring_color, 2.2 if hovered else 1.5, true)
		var disc_r := 16.0 if hovered else 14.0
		_map_canvas.draw_circle(at, disc_r, Color(0.10, 0.08, 0.20, 0.94))
		_map_canvas.draw_arc(at, disc_r, 0.0, TAU, 24, GOLD if hovered or is_active_cp else Color("9e8fc7"), 1.5, true)
		var icon_w := 22.0 if hovered else 18.0
		var icon_h := icon_w * (_crystal_icon.get_height() / maxf(1.0, float(_crystal_icon.get_width())))
		_map_canvas.draw_texture_rect(_crystal_icon, Rect2(at - Vector2(icon_w * 0.5, icon_h * 0.54), Vector2(icon_w, icon_h)), false, Color(1.2, 1.15, 1.3) if hovered else Color.WHITE)

		# Floating label pill under the pin
		var caption := ("★ " if is_active_cp else "") + str(entry.get("short_label", entry.title))
		var font_size := 12 if hovered else 11
		var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pad := Vector2(8.0, 4.0)
		var pill_size := Vector2(text_size.x + pad.x * 2.0, text_size.y + pad.y * 2.0)
		var pill_x := clampf(at.x - pill_size.x * 0.5, 6.0, maxf(6.0, _map_canvas.size.x - pill_size.x - 6.0))
		var pill_y := at.y + disc_r + 6.0
		if pill_y + pill_size.y > _map_canvas.size.y - 4.0:
			pill_y = at.y - disc_r - pill_size.y - 6.0
		var pill := Rect2(Vector2(pill_x, pill_y), pill_size)
		_map_canvas.draw_rect(pill, Color(0.08, 0.06, 0.16, 0.92))
		_map_canvas.draw_rect(pill, ring_color, false, 1.3 if hovered else 1.0)
		var baseline := pill.position.y + pad.y + font.get_ascent(font_size) - 1.0
		_map_canvas.draw_string(font, Vector2(pill.position.x + pad.x, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if hovered else GOLD)


func _process(delta: float) -> void:
	_pulse_time += delta
	if is_instance_valid(_map_canvas):
		_map_canvas.queue_redraw()


func _layout() -> void:
	if _panel == null:
		return
	var viewport := get_viewport().get_visible_rect().size
	_root.size = viewport
	var portrait := viewport.y > viewport.x
	var design := Vector2(580.0, 720.0) if portrait else Vector2(860.0, 560.0)
	var fit := minf(viewport.x * 0.93 / design.x, viewport.y * 0.92 / design.y)
	_panel.size = design
	_panel.scale = Vector2.ONE * fit
	_panel.position = (viewport - design * fit) * 0.5
	_reposition_pins()
	if _dropdown_open:
		_position_dropdown_popup()


func _input(event: InputEvent) -> void:
	if event.is_echo():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		if _dropdown_open:
			_set_dropdown_open(false)
		else:
			closed.emit()
		return
	if event.is_action_pressed("core_of_time"):
		get_viewport().set_input_as_handled()
		closed.emit()
		return
	for blocked in ["inventory", "skill_tree", "mini_map", "cheat_menu"]:
		if event.is_action_pressed(blocked):
			get_viewport().set_input_as_handled()
			return
