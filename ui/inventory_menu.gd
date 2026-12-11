extends CanvasLayer

const COMBAT_STATS := preload("res://scripts/combat_stats.gd")

const ART := preload("res://ui/arcana_theme.gd")
const CATALOG := preload("res://scripts/item_catalog.gd")
const CHEAT_MENU_SCRIPT := preload("res://ui/cheat_menu.gd")
const RESCUE_QUEST := preload("res://scripts/b3_rescue_quest.gd")
const FARM_CROPS := {"broccoli": "Bông cải", "cucumber": "Dưa leo", "spinach": "Rau bina", "pineapple": "Dứa"}
const FARM_ICONS := "res://assets/vendor/free_pixel_farm_crops/icons/32px/x1/"
const GOLD := Color("f1e2b6")
const INK := Color("3f2419")
const SKIN_ROOT := "res://assets/ui/hearthmark/"

class InventorySlotGlyph extends Control:
	var kind: String = ""

	func _draw() -> void:
		var names := {"main":"combat","armor":"shield","consumable":"potion","charm":"celestial"}
		var artwork: Texture2D = preload("res://ui/arcana_theme.gd").icon(str(names.get(kind,"inventory")))
		draw_texture_rect(artwork,Rect2(Vector2(8,8),Vector2(48,48)),false,Color(1,1,1,0.65))

signal menu_opened
signal menu_closed

var is_open := false
var page := "equipment"
var selected := ""
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _closing := false
var _root: Control
var _panel: PanelContainer
var _loadout: VBoxContainer
var _list: VBoxContainer
var _detail: VBoxContainer
var _detail_actions: VBoxContainer
var _detail_name: Label
var _chip_values: Dictionary = {}
var _status: Label
var _tabs: HBoxContainer
var _title: Label
var _skin_data: Dictionary = {}
var _skin_cache: Dictionary = {}
var _cheat_menu: CanvasLayer
var _grayscale_material: ShaderMaterial

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 115
	var grayscale_shader := Shader.new()
	grayscale_shader.code = "shader_type canvas_item;\nvoid fragment() { vec4 texel = texture(TEXTURE, UV) * COLOR; float gray = dot(texel.rgb, vec3(0.299, 0.587, 0.114)); COLOR = vec4(vec3(gray), texel.a); }"
	_grayscale_material = ShaderMaterial.new()
	_grayscale_material.shader = grayscale_shader
	_skin_data = JSON.parse_string(FileAccess.get_file_as_string(SKIN_ROOT + "slices.json"))
	_build()
	_cheat_menu = CHEAT_MENU_SCRIPT.new()
	_cheat_menu.name = "CheatMenu"
	add_child(_cheat_menu)
	get_viewport().size_changed.connect(_layout)
	get_tree().scene_changed.connect(close_menu)
	GameManager.inventory_changed.connect(_refresh)
	GameManager.skill_progress_changed.connect(_refresh_balance)
	GameManager.potion_use_rejected.connect(_show_potion_rejection)
	_layout()
	_root.hide()

func _skin(asset: String, inset: float = 12.0) -> StyleBoxTexture:
	var generated := ART.legacy_skin(asset, inset)
	if generated != null: return generated
	var key := asset + str(inset)
	if _skin_cache.has(key):
		return _skin_cache[key]
	var data: Dictionary = _skin_data[asset]
	var border: Dictionary = data.nineSlice
	var style := StyleBoxTexture.new()
	style.texture = load(SKIN_ROOT + str(data.file))
	style.texture_margin_left = float(border.left)
	style.texture_margin_top = float(border.top)
	style.texture_margin_right = float(border.right)
	style.texture_margin_bottom = float(border.bottom)
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.content_margin_left = inset
	style.content_margin_right = inset
	style.content_margin_top = inset
	style.content_margin_bottom = inset
	_skin_cache[key] = style
	return style

func _build() -> void:
	_root = Control.new()
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.055, 0.92)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	ART.add_background(_root)
	_panel = PanelContainer.new()
	_panel.minimum_size_changed.connect(_layout.call_deferred)
	_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 18))
	_root.add_child(_panel)
	var theme := Theme.new()
	theme.default_font = preload("res://ui/ui_fonts.gd").BODY
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", Color("ece7dc"))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var asset: String = "button_a_wood_" + ("hover" if state == "focus" else state)
		theme.set_stylebox(state, "Button", _skin(asset, 10))
	theme.set_color("font_color", "Button", GOLD)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color("a49aa9"))
	theme.set_stylebox("scroll", "VScrollBar", _skin("scroll_track", 3))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", _skin("scroll_thumb", 3))
	var focus_ring := ART.skin("button-hover",10).duplicate() as StyleBoxTexture
	focus_ring.draw_center = false
	theme.set_stylebox("focus","Button",focus_ring)
	theme.set_stylebox("hover_pressed","Button",ART.skin("button-pressed",10))
	theme.set_color("font_pressed_color","Button",ART.LIGHT)
	theme.set_color("font_hover_pressed_color","Button",ART.LIGHT)
	_panel.theme = theme
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_panel.add_child(body)
	# Give the decorative title strip its own layout row.
	var header_frame := PanelContainer.new()
	header_frame.name = "InventoryHeader"
	var header_style := StyleBoxTexture.new()
	header_style.texture = ART.texture("panel")
	header_style.region_rect = Rect2(30, 8, 420, 46)
	header_style.texture_margin_left = 12
	header_style.texture_margin_right = 12
	header_style.texture_margin_top = 8
	header_style.texture_margin_bottom = 8
	header_style.content_margin_left = 14
	header_style.content_margin_right = 14
	header_style.content_margin_top = 6
	header_style.content_margin_bottom = 6
	header_frame.add_theme_stylebox_override("panel", header_style)
	body.add_child(header_frame)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header_frame.add_child(header)
	_title = _label("TÚI ĐỒ", 26)
	_title.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	_title.add_theme_color_override("font_color", GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_title)
	var stat_chips := HBoxContainer.new()
	stat_chips.name = "HeaderStats"
	stat_chips.add_theme_constant_override("separation", 8)
	stat_chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(stat_chips)
	_stat_chip(stat_chips, "health", load("res://assets/ui/skill_stats_v1/stat_heart.png"))
	_stat_chip(stat_chips, "armor", load("res://assets/ui/skill_stats_v1/stat_shield.png"))
	_stat_chip(stat_chips, "gold", ART.icon("gold"))
	_stat_chip(stat_chips, "sp", load("res://assets/ui/skill_stats_v1/stat_spark.png"))
	var close_button := _button(header, "", close_menu)
	close_button.tooltip_text = "Đóng túi đồ"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.custom_minimum_size = Vector2(52, 44)
	var close_glyph := TextureRect.new()
	close_glyph.texture = _close_icon()
	close_glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	close_glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	close_glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_glyph.offset_left = 11.0
	close_glyph.offset_right = -11.0
	close_glyph.offset_top = 8.0
	close_glyph.offset_bottom = -8.0
	close_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_button.add_child(close_glyph)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	body.add_child(columns)
	_loadout = _scroll_column(columns, 0.82)
	_loadout.add_theme_constant_override("separation", 6)
	_list = _scroll_column(columns, 1.35)
	_detail = _scroll_column(columns, 1.08, true)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	body.add_child(footer)
	var shortcut_hint := HBoxContainer.new()
	shortcut_hint.add_theme_constant_override("separation", 12)
	shortcut_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shortcut_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(shortcut_hint)
	var hint_margin := Control.new()
	hint_margin.custom_minimum_size = Vector2(16, 0)
	shortcut_hint.add_child(hint_margin)
	for shortcut in [["B", "Túi đồ"], ["Esc", "Đóng túi"]]:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 4)
		shortcut_hint.add_child(group)
		_key_chip(group, str(shortcut[0]))
		group.add_child(_label(str(shortcut[1]), 13))
	_status = _label("", 13)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Wrapped labels have no useful minimum width; share the footer's free space
	# so action feedback cannot wrap one character per line and stretch the menu.
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(_status)

func _scroll_column(parent: Control, ratio: float, parchment: bool = false) -> VBoxContainer:
	var holder := PanelContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_stretch_ratio = ratio
	holder.add_theme_stylebox_override("panel", _skin("panel_parchment", 16) if parchment else StyleBoxEmpty.new())
	parent.add_child(holder)
	var content: Node = holder
	if parchment:
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stack.add_theme_constant_override("separation", 8)
		holder.add_child(stack)
		_detail_name = _label("", 18)
		_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_name.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").BODY)
		stack.add_child(_detail_name)
		_detail_actions = VBoxContainer.new()
		_detail_actions.name = "PrimaryItemActions"
		stack.add_child(_detail_actions)
		content = stack
	var scroll := ScrollContainer.new()
	scroll.resized.connect(_reflow_grids.call_deferred)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 9)
	scroll.add_child(column)
	return column

func _label(value: String, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _paragraph(parent: Control, value: String) -> void:
	var label := _label(value, 14)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if parent == _detail:
		label.add_theme_color_override("font_color", ART.LIGHT)
	parent.add_child(label)

func _button(parent: Control, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	ART.infer_icon(button, value)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.clip_text = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _key_chip(parent: Control, value: String) -> void:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _skin("slot_normal", 6))
	# Longer keys such as "Esc" need a wider cap so the text stays inside the border.
	chip.custom_minimum_size = Vector2(26 if value.length() <= 1 else 22 + value.length() * 10, 26)
	parent.add_child(chip)
	var key := _label(value, 11)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.add_theme_color_override("font_color", GOLD)
	chip.add_child(key)

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var factor := maxf(0.1, minf(viewport_size.x / 960.0, viewport_size.y / 540.0))
	_root.scale = Vector2.ONE * factor
	_root.size = viewport_size / factor
	_panel.position = Vector2(18, 16)
	_panel.size = _root.size - Vector2(36, 32)
	_reflow_grids.call_deferred()

func _reflow_grids() -> void:
	for node in _list.get_children():
		if node is GridContainer:
			var cell := (_farm_tile_size().x + 8.0) if node.name == "FarmItemsGrid" else 96.0
			node.columns = clampi(int((_list.get_parent().size.x + 8) / cell), 1, 6)

func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _closing:
		return
	if is_open:
		if event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close_menu()
		return
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		if bool(_cheat_menu.get("is_open")):
			_open_after_cheat("equipment")
		else:
			open_menu("equipment")

func _open_after_cheat(target: String) -> void:
	await _cheat_menu.call("close_menu")
	open_menu(target)

func open_menu(target: String = "equipment") -> bool:
	if target == "trade":
		return false
	if is_open or _closing or get_tree().paused or GameManager.is_changing():
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health <= 0 or player.is_talking:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.get("current_timeline") != null:
		return false
	player._cancel_skill_aim()
	is_open = true
	page = target
	_previous_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root.show()
	_refresh()
	menu_opened.emit()
	return true

func close_menu() -> void:
	if not is_open or _closing:
		return
	_root.hide()
	_closing = true
	await get_tree().process_frame
	await get_tree().process_frame
	await GameManager.set_pause_safely(false)
	is_open = false
	_closing = false
	Input.mouse_mode = _previous_mouse
	menu_closed.emit()

func _show_page(target: String) -> void:
	if target == "trade":
		return # Trading belongs to the Garden NPC.
	page = target
	_refresh()

func _tab_icon(tab_id: String) -> Texture2D:
	match tab_id:
		"equipment": return ART.icon("combat")
		"consumables": return ART.icon("potion")
	var path := "res://assets/ui/inventory_tabs_v1/tab_farm.png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return load(FARM_ICONS + "products/spinach.png") as Texture2D

func _close_icon() -> Texture2D:
	var path := "res://assets/ui/inventory_tabs_v1/close_red.png"
	return load(path if ResourceLoader.exists(path) else "res://assets/ui/hud_symbols/close-v1.png") as Texture2D

func _stat_chip(parent: Control, key: String, icon_texture: Texture2D) -> void:
	var chip := PanelContainer.new()
	chip.name = key.capitalize() + "Chip"
	chip.add_theme_stylebox_override("panel", _skin("slot_normal", 6))
	chip.custom_minimum_size = Vector2(0, 40)
	parent.add_child(chip)
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	chip.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var icon := TextureRect.new()
	icon.texture = icon_texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(30, 30)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var value := _label("", 16)
	value.add_theme_color_override("font_color", GOLD)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	_chip_values[key] = value

func _refresh_balance() -> void:
	if _chip_values.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	var armor_bonus := int(GameManager.inventory.definition_for_slot("armor").get("health", 0))
	_chip_values.health.text = "%s/%s" % [COMBAT_STATS.text(player.health), COMBAT_STATS.text(player.max_health)] if player != null else "-"
	_chip_values.armor.text = "+%s" % COMBAT_STATS.text(armor_bonus)
	_chip_values.gold.text = str(GameManager.gold)
	_chip_values.sp.text = "%d SP" % GameManager.skill_points

func _refresh() -> void:
	if not is_open:
		return
	_refresh_balance()
	_layout.call_deferred()
	_clear(_loadout)
	_clear(_list)
	_clear(_detail)
	_clear(_detail_actions)
	_detail_name.text = ""
	_title.text = "BÀN ENCHANT" if page == "enchant" else "TÚI ĐỒ"
	_build_loadout()
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	_list.add_child(_tabs)
	for entry in [["equipment", "Trang bị"], ["consumables", "Tiêu hao"], ["farm_items", "Nông sản"]]:
		var tab := _button(_tabs, str(_tab_count(str(entry[0]))), _show_page.bind(entry[0]))
		tab.icon = _tab_icon(str(entry[0]))
		tab.tooltip_text = str(entry[1])
		tab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tab.custom_minimum_size = Vector2(96, 46)
		tab.add_theme_constant_override("icon_max_width", 32)
		tab.add_theme_constant_override("h_separation", 8)
		tab.add_theme_font_size_override("font_size", 18)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			tab.add_theme_stylebox_override(state, _skin("tab_wood_active" if page == entry[0] else "tab_wood_inactive", 10))
		tab.add_theme_color_override("font_disabled_color", GOLD)
		tab.disabled = page == entry[0]
		ART.style_tab(tab, page == entry[0], 10)
	if page == "enchant":
		_build_enchant()
		return
	var rescue := RESCUE_QUEST.progress_text()
	if not rescue.is_empty():
		_paragraph(_list, "Giải cứu tù nhân · " + rescue)
	if page == "farm_items":
		_build_farm_items()
		return
	_paragraph(_list, "VẬT PHẨM TRONG TÚI" if page == "equipment" else "VẬT PHẨM TIÊU HAO")
	var grid := GridContainer.new()
	grid.name = "InventoryGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	var visible_items: Array[String] = []
	for uid: String in GameManager.inventory.items:
		var data := _equipment_data(GameManager.inventory.items[uid].definition)
		if data.slot == "offhand":
			continue
		if page == "consumables" and data.slot != "consumable":
			continue
		if page == "equipment" and data.slot == "consumable":
			continue
		visible_items.append(uid)
	if not visible_items.is_empty() and not visible_items.has(selected):
		selected = visible_items[0]
	for uid: String in visible_items:
		_item_tile(grid, uid)
	for index in range(maxi(20, visible_items.size()) - visible_items.size()):
		_empty_grid_tile(grid, index + visible_items.size() + 1)
	if visible_items.is_empty():
		_paragraph(_detail, "Chưa có vật phẩm ở mục này.")
	else:
		_item_details(selected)

func _tab_count(target: String) -> int:
	if target == "equipment":
		var equipment_total := 0
		for uid: String in GameManager.inventory.items:
			var slot := str(_equipment_data(GameManager.inventory.items[uid].definition).slot)
			if slot in ["main", "armor", "charm", "quest"]:
				equipment_total += 1
		return equipment_total
	if target == "consumables":
		var consumable_total := 0
		for uid: String in GameManager.inventory.items:
			if _equipment_data(GameManager.inventory.items[uid].definition).slot == "consumable":
				consumable_total += int(GameManager.inventory.items[uid].get("count", 1))
		return consumable_total
	var farm := _farm_data()
	var seeds: Dictionary = farm.get("seeds", {}) if farm.get("seeds", {}) is Dictionary else {}
	var produce: Dictionary = farm.get("produce", {}) if farm.get("produce", {}) is Dictionary else {}
	var farm_total := 0
	for crop: String in FARM_CROPS:
		farm_total += maxi(0, int(seeds.get(crop, 0))) + maxi(0, int(produce.get(crop, 0)))
	return farm_total

func _farm_data() -> Dictionary:
	var raw: Variant = GameManager.flags.get("garden_farm_v1", {})
	return raw if raw is Dictionary else {}

func _empty_grid_tile(parent: Control, number: int) -> void:
	var tile := PanelContainer.new()
	tile.name = "EmptySlot_%d" % number
	tile.custom_minimum_size = Vector2(88, 88)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.add_theme_stylebox_override("panel", _empty_slot_style())
	parent.add_child(tile)

func _empty_slot_style() -> StyleBoxTexture:
	return ART.skin("panel-body",3)

func _build_loadout() -> void:
	_paragraph(_loadout, "ĐANG TRANG BỊ")
	for slot_row in [["main", "armor"], ["consumable", "charm"]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_loadout.add_child(line)
		for slot: String in slot_row:
			var box := VBoxContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(box)
			var heading_row := HBoxContainer.new()
			heading_row.alignment = BoxContainer.ALIGNMENT_CENTER
			heading_row.custom_minimum_size.y = 28
			box.add_child(heading_row)
			heading_row.add_child(_label("Tiêu hao" if slot == "consumable" else str(CATALOG.SLOTS[slot]).replace(" · Q", ""), 12))
			if slot == "consumable":
				_key_chip(heading_row, "Q")
			var uid := str(GameManager.inventory.equipped.get(slot, ""))
			if GameManager.inventory.items.has(uid):
				_item_tile(box, uid, true)
			else:
				_empty_equipment_slot(box, slot)
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 14))
	stats_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_loadout.add_child(stats_panel)
	var summary := VBoxContainer.new()
	stats_panel.add_child(summary)
	var player := get_tree().get_first_node_in_group("player") as Player
	_paragraph(summary, "Sát thương  %s" % COMBAT_STATS.text(player.attack_damage if player != null else 0))
	_paragraph(summary, "HP tối đa  %s" % COMBAT_STATS.text(player.max_health if player != null else 0))

func _empty_equipment_slot(parent: Control, slot: String) -> void:
	var tile := PanelContainer.new()
	tile.name = "EmptyEquipment_%s" % slot
	tile.custom_minimum_size = Vector2(96, 96)
	tile.add_theme_stylebox_override("panel", _empty_slot_style())
	var icon := InventorySlotGlyph.new()
	icon.kind = slot
	icon.custom_minimum_size = Vector2(64, 64)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(center)
	center.add_child(icon)
	parent.add_child(tile)

func _build_farm_items() -> void:
	var farm := _farm_data()
	var seeds: Dictionary = farm.get("seeds", {}) if farm.get("seeds", {}) is Dictionary else {}
	var produce: Dictionary = farm.get("produce", {}) if farm.get("produce", {}) is Dictionary else {}
	_paragraph(_list, "HẠT GIỐNG & NÔNG SẢN")
	var grid := GridContainer.new()
	grid.name = "FarmItemsGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	var ids: Array[String] = []
	for kind in ["seeds", "produce"]:
		var counts: Dictionary = seeds if kind == "seeds" else produce
		for crop: String in FARM_CROPS:
			var id := "farm:%s:%s" % [kind, crop]
			ids.append(id)
			_farm_tile(grid, kind, crop, maxi(0, int(counts.get(crop, 0))))
	if not ids.has(selected):
		selected = ids[0]
	var parts := selected.split(":")
	if parts.size() == 3 and parts[0] == "farm" and parts[1] in ["seeds", "produce"] and FARM_CROPS.has(parts[2]):
		var kind := str(parts[1])
		var crop := str(parts[2])
		var count := int((seeds if kind == "seeds" else produce).get(crop, 0))
		var art := TextureRect.new()
		art.texture = _farm_icon(kind, crop)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(100, 90)
		_detail.add_child(art)
		_paragraph(_detail, ("Hạt giống · " if kind == "seeds" else "Nông sản · ") + str(FARM_CROPS[crop]))
		_paragraph(_detail, "Số lượng: %d" % maxi(0, count))
		_paragraph(_detail, "Dùng F tại ô đất trống để trồng. Cây lớn sau 90 giây." if kind == "seeds" else "Thu hoạch từ cây đã trưởng thành trong khu vườn.")
		if kind == "seeds" and count > 0:
			_button(_detail, "Trồng hạt giống", func() -> void: _status.text = "Mang hạt giống đến một ô đất trống và nhấn F.")
	else:
		_paragraph(_detail, "CHỌN MỘT VẬT PHẨM")
		_paragraph(_detail, "Chọn hạt giống hoặc nông sản để xem số lượng và thông tin.")

func _farm_icon(kind: String, crop: String) -> Texture2D:
	var path := FARM_ICONS + ("seeds/" + crop + "_seeds.png" if kind == "seeds" else "products/" + crop + ".png")
	return load(path) as Texture2D

# Anchor cell contents to their real bounds, including wider loadout slots.
func _tile_region(control: Control, tile: Control, left: float, top: float, right: float, bottom: float, at_bottom: bool = false) -> void:
	tile.add_child(control)
	control.anchor_left = 0.0
	control.anchor_right = 1.0
	control.anchor_top = 1.0 if at_bottom else 0.0
	control.anchor_bottom = 1.0 if at_bottom or control is TextureRect else 0.0
	control.offset_left = left
	control.offset_right = right
	control.offset_top = top
	control.offset_bottom = bottom

# Tile sized to its longest caption so no label is trimmed and no space is wasted.
func _farm_tile_size() -> Vector2:
	var font: Font = preload("res://ui/ui_fonts.gd").BODY
	var widest := 0.0
	for crop: String in FARM_CROPS:
		for prefix in ["Hạt · ", "Nông · "]:
			widest = maxf(widest, font.get_string_size(prefix + str(FARM_CROPS[crop]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	return Vector2(maxf(88.0, ceilf(widest) + 12.0 + 10.0), 92.0)

func _farm_tile(parent: Control, kind: String, crop: String, count: int) -> void:
	var id := "farm:%s:%s" % [kind, crop]
	var tile := _button(parent, "", _select.bind(id))
	tile.name = "Farm_%s_%s" % [kind, crop]
	tile.custom_minimum_size = _farm_tile_size()
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		if count == 0:
			tile.add_theme_stylebox_override(state, _empty_slot_style())
		else:
			var asset := "slot_selected" if selected == id or state in ["pressed", "focus"] else ("slot_hover" if state == "hover" else "slot_normal")
			tile.add_theme_stylebox_override(state, _skin(asset, 6))
	var icon := TextureRect.new()
	icon.texture = _farm_icon(kind, crop)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tile_region(icon, tile, 10, 18, -10, -28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := _label(("Hạt · " if kind == "seeds" else "Nông · ") + str(FARM_CROPS[crop]), 11)
	_tile_region(caption, tile, 6, -27, -6, -6, true)
	caption.clip_text = true
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := _label(str(count), 12)
	badge.name = "Count"
	_tile_region(badge, tile, 12, 10, -12, 30)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_color_override("font_color", GOLD)
	badge.add_theme_color_override("font_outline_color", INK)
	badge.add_theme_constant_override("outline_size", 1)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if count == 0:
		icon.material = _grayscale_material
		icon.modulate = Color(0.66, 0.68, 0.72, 0.82)
		caption.add_theme_color_override("font_color", Color("9398a0"))
		badge.add_theme_color_override("font_color", Color("a0a5ac"))

func _item_tile(parent: Control, uid: String, equipment: bool = false) -> void:
	var entry: Dictionary = GameManager.inventory.items[uid]
	var data := _equipment_data(entry.definition)
	var is_equipped := GameManager.inventory.equipped.values().has(uid)
	var tile := _button(parent, "", _select.bind(uid))
	tile.custom_minimum_size = Vector2(96, 96) if equipment else Vector2(88, 88)
	if not equipment:
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.tooltip_text = ""
	var equipped_highlight := is_equipped
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var art := "slot_selected" if selected == uid or equipped_highlight or state in ["pressed", "focus"] else ("slot_hover" if state == "hover" else "slot_normal")
		tile.add_theme_stylebox_override(state, _skin(art, 6))
	var icon := TextureRect.new()
	icon.texture = _equipment_texture(entry.definition)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tile_region(icon, tile, 10, 24 if equipment else 18, -10, -10 if equipment else -28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not equipment:
		var caption := _label(str(data.get("short_name", str(data.name).split(" · ")[0])), 10)
		_tile_region(caption, tile, 6, -27, -6, -6, true)
		caption.clip_text = true
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_equipped or data.slot == "consumable":
		var badge := _label(str(entry.count) if data.slot == "consumable" else "ĐANG DÙNG", 9 if data.slot != "consumable" else 12)
		badge.name = "EquippedBadge" if data.slot != "consumable" else "StackCount"
		if data.slot != "consumable":
			_tile_region(badge, tile, 8, 6, -8, 23)
			badge.add_theme_font_size_override("font_size", 10 if equipment else 8)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			_tile_region(badge, tile, 12, 10, -12, 30)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.add_theme_color_override("font_color", GOLD)
		badge.add_theme_color_override("font_outline_color", INK)
		badge.add_theme_constant_override("outline_size", 1)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _select(uid: String) -> void:
	if uid.begins_with("farm:"):
		page = "farm_items"
	if page == "equipment" and GameManager.inventory.items.has(uid) and _equipment_data(GameManager.inventory.items[uid].definition).slot == "consumable":
		page = "consumables"
	selected = uid
	_refresh()

func _item_details(uid: String) -> void:
	var entry: Dictionary = GameManager.inventory.items[uid]
	var data := _equipment_data(entry.definition)
	var art := TextureRect.new()
	art.texture = _equipment_texture(entry.definition)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(100, 90)
	_detail.add_child(art)
	_detail_name.text = str(data.name)
	_paragraph(_detail, "Loại · " + str(CATALOG.SLOTS.get(data.slot, "Vật phẩm")).replace(" · Q", ""))
	if data.slot == "consumable":
		_paragraph(_detail, "Số lượng · %d" % int(entry.get("count", 1)))
	if data.has("bonus"):
		_paragraph(_detail, "Sát thương cộng thêm · +%s" % COMBAT_STATS.text(data.bonus))
	if data.has("health"):
		_paragraph(_detail, "HP tối đa · +%s" % COMBAT_STATS.text(data.health))
	if data.has("movement_speed_bonus"):
		_paragraph(_detail, "Tốc độ di chuyển · +%.2f m/s" % float(data.movement_speed_bonus))
	if data.has("cooldown_reduction"):
		_paragraph(_detail, "Giảm hồi kỹ năng · %.2f giây" % float(data.cooldown_reduction))
	if data.get("kind", "") in ["sword", "axe", "spear", "dagger"]:
		_paragraph(_detail, "Tiến hóa · %d/2 · Theo số tuyệt kỹ đã học" % int(data.get("evolution_tier", 0)))
	if data.has("skill_damage_bonus"):
		_paragraph(_detail, "Sát thương kỹ năng · +%s" % COMBAT_STATS.text(data.skill_damage_bonus))
	_paragraph(_detail, str(data.description))
	if data.slot == "quest":
		return
	if data.slot == "material":
		_paragraph(_detail, "Dùng tại bàn chế thuốc Garden hoặc bán cho thương nhân.")
		return
	if GameManager.inventory.equipped.values().has(uid):
		_paragraph(_detail, "ĐANG DÙNG")
	for enchant: String in entry.enchants:
		_paragraph(_detail, "%s %d" % [CATALOG.ENCHANTS.get(enchant, {}).get("name", enchant), entry.enchants[enchant]])
	for enchant: String in entry.get("inactive_enchants", {}):
		_paragraph(_detail, "%s %d · Được giữ lại, không hoạt động" % [CATALOG.ENCHANTS.get(enchant, {}).get("name", enchant), entry.inactive_enchants[enchant]])
	if data.slot == "consumable":
		if GameManager.inventory.equipped.get("consumable", "") == uid:
			_button(_detail_actions, "Bỏ khỏi ô dùng nhanh", func() -> void: GameManager.unequip_item("consumable"))
		else:
			_button(_detail_actions, "Gán vào ô dùng nhanh (Q)", func() -> void: GameManager.equip_item(uid))
		if entry.definition != "venom_potion":
			_button(_detail_actions, "Sử dụng", func() -> void:
				if GameManager.use_inventory_item(uid):
					_status.text = "Đã sử dụng.")
	else:
		if GameManager.inventory.equipped.values().has(uid):
			_button(_detail_actions, "Tháo trang bị", func() -> void: GameManager.unequip_item(str(data.slot)))
		else:
			_button(_detail_actions, "Trang bị", func() -> void: GameManager.equip_item(uid))
	if data.slot == "consumable":
		_paragraph(_detail_actions, "Khi đang chơi: nhấn Q để dùng vật phẩm đã gán. Trong túi: chọn Sử dụng.")

func _show_potion_rejection(reason: String) -> void:
	if is_open:
		_status.text = reason


func _build_enchant() -> void:
	_paragraph(_list, "Chọn một vũ khí trong túi.")
	for uid: String in GameManager.inventory.items:
		var data := _equipment_data(GameManager.inventory.items[uid].definition)
		if data.slot == "main":
			_button(_list, str(data.name), _select.bind(uid))
	if not GameManager.inventory.items.has(selected) or str(_equipment_data(GameManager.inventory.items[selected].definition).slot) != "main":
		_paragraph(_detail, "Chọn vũ khí để xem 3 lựa chọn ngẫu nhiên.")
		return
	var definition := _equipment_data(GameManager.inventory.items[selected].definition)
	_paragraph(_detail, str(definition.name))
	var unlimited: bool = definition.get("unlimited_enchants", false)
	var line_count: int = GameManager.inventory.items[selected].enchants.size()
	_paragraph(_detail, "Blade: vô hạn dòng/cấp · 20 Vàng mỗi cấp" if unlimited else "Đã có %d / 3 dòng · Cấp I / II / III: 20 / 40 / 60 Vàng" % line_count)
	var choices := GameManager.prepare_enchants(selected)
	if choices.is_empty():
		_paragraph(_detail, "Đã tối đa 3 dòng và cấp enchant cho vũ khí này.")
		return
	for index in 3:
		if index >= choices.size():
			var unavailable := _button(_detail, "Không còn lựa chọn", func() -> void: pass)
			unavailable.disabled = true
			continue
		var offer: Dictionary = choices[index]
		var enchant: Dictionary = CATALOG.ENCHANTS[offer.id]
		var button := _button(_detail, "%s %d · %d Vàng" % [enchant.name, offer.rank, offer.cost], _enchant.bind(selected, index, GameManager.inventory.offer_epoch))
		button.disabled = GameManager.gold < int(offer.cost)
		_paragraph(_detail, str(enchant.text))
	_paragraph(_detail, "Chỉ vũ khí có cộng hưởng mới nhận enchant nguyên tố.")

func _enchant(uid: String, index: int, epoch: int) -> void:
	_status.text = "Đã enchant vũ khí." if GameManager.enchant_weapon(uid, index, epoch) else "Lựa chọn hết hạn hoặc không đủ Vàng."

func _equipment_data(definition: String) -> Dictionary:
	return CATALOG.item(definition, GameManager.weapon_evolution_tier())

func _equipment_texture(definition: String) -> Texture2D:
	return CATALOG.texture(definition, false, GameManager.weapon_evolution_tier())
