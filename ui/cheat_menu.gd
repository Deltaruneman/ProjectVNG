extends CanvasLayer

const ART := preload("res://ui/arcana_theme.gd")
const CATALOG := preload("res://scripts/item_catalog.gd")
const PROGRESSION := preload("res://scripts/skill_progression.gd")
const POWERS := preload("res://scripts/divine_powers.gd")
const CHECKPOINTS := preload("res://scripts/checkpoint_registry.gd")
const WORLD_CYCLE := preload("res://scripts/world_cycle.gd")
const GOLD := Color("f1e2b6")
const CYAN := Color("9befff")
const MUTED := Color("c6bddb")

var is_open := false
var _closing := false
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _root: Control
var _panel: PanelContainer
var _actions: VBoxContainer
var _summary: Label
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 116
	_build()
	get_viewport().size_changed.connect(_layout)
	get_tree().scene_changed.connect(close_menu)
	_layout()
	_root.hide()


func _build() -> void:
	_root = Control.new()
	_root.name = "CheatOverlay"
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_instance_valid(InventoryMenu) and is_instance_valid(InventoryMenu._panel):
		_root.theme = InventoryMenu._panel.theme
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.055, 0.90)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	ART.add_background(_root)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override("panel", ART.skin("panel-body", 26))
	_root.add_child(_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	_panel.add_child(body)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	body.add_child(header)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	header.add_child(title_col)
	var title := Label.new()
	title.text = "MENU THỬ NGHIỆM"
	title.add_theme_font_override("font", preload("res://ui/ui_fonts.gd").TITLE)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	title_col.add_child(title)
	_summary = Label.new()
	_summary.name = "SummaryLabel"
	_summary.add_theme_font_size_override("font_size", 14)
	_summary.add_theme_color_override("font_color", CYAN)
	title_col.add_child(_summary)
	var close_btn := _make_button("Đóng · P / Esc", close_menu)
	close_btn.name = "CloseButton"
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.custom_minimum_size = Vector2(150, 38)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(close_btn)
	body.add_child(HSeparator.new())

	var scroll_frame := Control.new()
	scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll_frame)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.get_v_scroll_bar().custom_minimum_size.x = 16
	scroll_frame.add_child(scroll)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_right", 14)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	_actions = VBoxContainer.new()
	_actions.name = "Actions"
	_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions.add_theme_constant_override("separation", 10)
	margin.add_child(_actions)

	_add_section("Cấp độ & Chỉ số", [
		["+1 Cấp", _level_up.bind(1)],
		["Lên cấp tối đa (Lv %d)" % PROGRESSION.maximum_level(), _level_max],
		["+10 Điểm kỹ năng (SP)", _grant_sp.bind(10)],
		["+500 Vàng", _grant_gold.bind(500)],
		["Hồi đầy Máu · TL · Nộ", _restore_vitals],
		["Hoàn điểm kỹ năng", _reset_skills],
	])
	_add_section("Vật phẩm", [
		["Nhận toàn bộ trang bị", _grant_equipment],
		["Nhận bình thuốc & nguyên liệu (×5)", _grant_consumables],
		["Nhận tất cả vật phẩm", _grant_all_items],
	])
	_add_section("Thần lực", [
		["Mở khóa tất cả Thần lực", _unlock_all_powers],
		["Xóa hồi chiêu Thần lực", _clear_power_cooldowns],
		["Mở & mang Core of Cronos", _unlock_and_equip_power.bind("cronos")],
		["Mở & mang Portal of Astral", _unlock_and_equip_power.bind("astral")],
	])
	_add_section("Bản đồ & Thế giới", [
		["Mở khóa tất cả điểm lưu", _unlock_all_checkpoints],
		["Đổi Ngày / Đêm", _toggle_day_night],
	])

	_status = Label.new()
	_status.name = "StatusLabel"
	_status.text = "Chọn tính năng để áp dụng ngay. Tiến trình thử nghiệm vẫn được lưu."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 14)
	_status.add_theme_color_override("font_color", MUTED)
	body.add_child(_status)


func _add_section(heading_text: String, items: Array) -> void:
	var heading := Label.new()
	heading.text = heading_text.to_upper()
	heading.add_theme_font_size_override("font_size", 14)
	heading.add_theme_color_override("font_color", Color("e4a356"))
	_actions.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_actions.add_child(grid)
	for entry in items:
		var button := _make_button(str(entry[0]), entry[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)


func _make_button(title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 38
	ART.style_button(button, 10.0)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var box := button.get_theme_stylebox(state).duplicate() as StyleBoxTexture
		box.content_margin_left = 18.0
		box.content_margin_right = 18.0
		box.content_margin_top = 6.0
		box.content_margin_bottom = 6.0
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	return button


func _refresh_summary() -> void:
	if _summary == null:
		return
	var equipped_id := POWERS.equipped()
	var power_name := str(POWERS.DATA[equipped_id].name) if not equipped_id.is_empty() else "Chưa mở"
	var phase := "Đêm" if GameManager.is_night() else "Ngày"
	_summary.text = "Cấp %d/%d · SP: %d · Vàng: %d · Thần lực: %s · %s" % [
		GameManager.player_level, PROGRESSION.maximum_level(),
		GameManager.skill_points, GameManager.gold, power_name, phase
	]


func _notify(message: String) -> void:
	if _status != null:
		_status.text = message
		_status.add_theme_color_override("font_color", GOLD)
	_refresh_summary()


func _layout() -> void:
	if _panel == null:
		return
	var viewport := get_viewport().get_visible_rect().size
	_root.size = viewport
	var portrait := viewport.y > viewport.x
	var design := Vector2(580.0, 700.0) if portrait else Vector2(820.0, 540.0)
	var fit := minf(viewport.x * 0.92 / design.x, viewport.y * 0.90 / design.y)
	_panel.size = design
	_panel.scale = Vector2.ONE * fit
	_panel.position = (viewport - design * fit) * 0.5


func _input(event: InputEvent) -> void:
	if event.is_echo() or _closing:
		return
	if event.is_action_pressed("cheat_menu"):
		get_viewport().set_input_as_handled()
		if is_open:
			close_menu()
		else:
			_open_menu()
	elif is_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause_menu")):
		get_viewport().set_input_as_handled()
		close_menu()


func _open_menu() -> void:
	if is_open or _closing:
		return
	var inventory_menu := get_node_or_null("/root/InventoryMenu")
	if inventory_menu != null and bool(inventory_menu.get("is_open")):
		await inventory_menu.call("close_menu")
	if get_tree().paused or GameManager.is_changing():
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health <= 0 or player.is_talking:
		return
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.get("current_timeline") != null:
		return
	player._cancel_skill_aim()
	_previous_mouse = Input.mouse_mode
	is_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_summary()
	_root.show()
	_layout()
	call_deferred("_layout")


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


func _level_up(levels: int) -> void:
	var max_lv := PROGRESSION.maximum_level()
	if GameManager.player_level >= max_lv:
		_notify("Đã đạt cấp tối đa (%d)." % max_lv)
		return
	var before := GameManager.player_level
	for i in levels:
		if GameManager.player_level >= max_lv:
			break
		var needed := maxi(1, GameManager.exp_to_next_level() - GameManager.experience)
		GameManager.award_experience(needed)
	_notify("Đã lên cấp %d (+%d cấp)." % [GameManager.player_level, GameManager.player_level - before])


func _level_max() -> void:
	var remaining := PROGRESSION.maximum_level() - GameManager.player_level
	if remaining <= 0:
		_notify("Đã đạt cấp tối đa (%d)." % PROGRESSION.maximum_level())
		return
	_level_up(remaining)


func _grant_sp(amount: int) -> void:
	GameManager.skill_points += amount
	GameManager.notify_inventory_changed()
	_notify("Đã nhận +%d SP (hiện có %d SP)." % [amount, GameManager.skill_points])


func _grant_gold(amount: int) -> void:
	GameManager.gold += amount
	GameManager.notify_inventory_changed()
	_notify("Đã nhận +%d Vàng (hiện có %d Vàng)." % [amount, GameManager.gold])


func _restore_vitals() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		_notify("Không tìm thấy nhân vật đang hoạt động.")
		return
	player.health = player.max_health
	player.stamina = Player.MAX_STAMINA
	player.stamina_exhausted = false
	player.stamina_changed.emit(player.stamina, Player.MAX_STAMINA)
	player.rage = Player.MAX_RAGE
	player.rage_changed.emit(player.rage, Player.MAX_RAGE)
	_notify("Đã hồi đầy Máu, Thể lực và Nộ.")


func _reset_skills() -> void:
	GameManager.reset_skill_tree()
	_notify("Đã hoàn toàn bộ điểm kỹ năng (%d SP)." % GameManager.skill_points)


func _grant_equipment() -> void:
	var granted := 0
	for definition: String in CATALOG.definitions():
		var info := CATALOG.item(definition)
		var slot := str(info.get("slot", ""))
		if slot not in ["main", "armor", "charm"] or bool(info.get("legacy", false)):
			continue
		if GameManager.inventory.grant(definition, 1) != "":
			granted += 1
	GameManager.notify_inventory_changed()
	_notify("Đã nhận %d trang bị (vũ khí, giáp, bùa)." % granted)


func _grant_consumables() -> void:
	var granted := 0
	for definition: String in CATALOG.definitions():
		var slot := str(CATALOG.item(definition).get("slot", ""))
		if slot not in ["consumable", "material"]:
			continue
		if GameManager.inventory.grant(definition, 5) != "":
			granted += 1
	GameManager.notify_inventory_changed()
	_notify("Đã nhận bình thuốc và nguyên liệu (×5 mỗi loại, %d loại)." % granted)


func _grant_all_items() -> void:
	var granted := 0
	for definition: String in CATALOG.definitions():
		var info := CATALOG.item(definition)
		var slot := str(info.get("slot", ""))
		if slot in ["offhand", "quest"] or bool(info.get("legacy", false)):
			continue
		var count := 5 if slot in ["consumable", "material"] else 1
		if GameManager.inventory.grant(definition, count) != "":
			granted += 1
	GameManager.notify_inventory_changed()
	_notify("Đã nhận toàn bộ vật phẩm (%d loại)." % granted)


func _unlock_all_powers() -> void:
	for id: String in POWERS.DATA:
		GameManager.flags[str(POWERS.DATA[id].flag)] = true
	GameManager.save_game()
	_notify("Đã mở khóa Core of Cronos và Portal of Astral.")


func _unlock_and_equip_power(id: String) -> void:
	if not POWERS.DATA.has(id):
		return
	GameManager.flags[str(POWERS.DATA[id].flag)] = true
	var equipped := POWERS.equip(id)
	if not equipped:
		GameManager.save_game()
		_notify("Đã mở khóa %s (chờ thần lực hiện tại kết thúc để đổi)." % str(POWERS.DATA[id].name))
		return
	_notify("Đã mở khóa và trang bị %s." % str(POWERS.DATA[id].name))


func _clear_power_cooldowns() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		_notify("Không tìm thấy nhân vật đang hoạt động.")
		return
	player.time_core.cooldown = 0.0
	player.astral_power.cooldown = 0.0
	_notify("Đã xóa toàn bộ thời gian hồi chiêu Thần lực.")


func _unlock_all_checkpoints() -> void:
	var count := 0
	for entry in CHECKPOINTS.ENTRIES:
		CHECKPOINTS.record_visited(GameManager.flags, str(entry.stage), str(entry.id))
		count += 1
	GameManager.save_game()
	_notify("Đã mở khóa tất cả %d điểm lưu cho Portal of Astral." % count)


func _toggle_day_night() -> void:
	GameManager.flags[WORLD_CYCLE.KEY] = WORLD_CYCLE.flip(GameManager.cycle_state())
	GameManager.world_cycle_changed.emit()
	GameManager.save_game()
	_notify("Đã chuyển thời gian sang %s." % ("Ban đêm" if GameManager.is_night() else "Ban ngày"))
