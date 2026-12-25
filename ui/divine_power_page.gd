extends RefCounted

const POWERS := preload("res://scripts/divine_powers.gd")
const SIGIL := preload("res://ui/divine_power_sigil.gd")


static func _divine_key_label() -> String:
	var slots: Array = GameSettings.bindings.get("core_of_time", [])
	if slots.is_empty():
		return "E"
	var chosen: Variant = slots[1] if (slots[0] is Dictionary and slots[0].is_empty() and slots.size() > 1) else slots[0]
	if chosen is Dictionary and not chosen.is_empty():
		var text := GameSettings.binding_text(chosen)
		if not text.is_empty():
			return text
	return "E"


static func _status_text(power_id: String, equipped_id: String) -> String:
	if not POWERS.DATA.has(power_id):
		return "Chọn biểu tượng trên pháp trận"
	var name_text := str(POWERS.DATA[power_id].name)
	var suffix := "Đang mang theo" if power_id == equipped_id else "Nhấn để xem"
	return "✦  %s  ·  %s" % [name_text, suffix]


static func build(book) -> void:
	var owned := POWERS.owned()
	var equipped_id := POWERS.equipped()
	if book._divine_selection not in owned:
		book._divine_selection = equipped_id
	book._divine_list.hide()
	book._description_title.show()
	book._description_scroll.show()

	var data: Dictionary = POWERS.DATA[book._divine_selection]
	book._description_title.text = str(data.name)
	var cost_text := "Miễn phí thể lực" if int(data.cost) <= 0 else "Thể lực %d" % int(data.cost)
	var status_tag := "Đang mang theo" if book._divine_selection == equipped_id else "Chưa mang theo"
	book.set_description_meta("%s  ·  Hồi %d giây  ·  %s" % [cost_text, int(data.cooldown), status_tag])

	var raw_text := str(data.text).replace("\n\n", "\n")
	book._description_body.text = raw_text
	book._description_scroll.scroll_vertical = 0

	book._confirm_button.show()
	var busy: bool = is_instance_valid(GameManager.current_stage) and (GameManager.current_stage.player.time_core.active or GameManager.current_stage.player.astral_power.active)
	book._confirm_button.disabled = busy or book._divine_selection == equipped_id
	book._confirm_button.text = "CHỜ THẦN LỰC KẾT THÚC" if busy else ("✓ ĐANG MANG THEO" if book._divine_selection == equipped_id else "✦ MANG THEO THẦN LỰC")

	var sigil := SIGIL.new()
	sigil.name = "DivineSigil"
	sigil.owned = owned
	sigil.selected = book._divine_selection
	sigil.equipped = equipped_id
	sigil.power_selected.connect(func(id: String) -> void:
		book._divine_selection = id
		book._refresh())
	book._content.add_child(sigil)

	var badge_panel := PanelContainer.new()
	badge_panel.name = "DivineStatusBadge"
	badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("e5d2a7")
	badge_style.border_color = Color("9f743e")
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(6)
	badge_style.content_margin_left = 12.0
	badge_style.content_margin_right = 12.0
	badge_style.content_margin_top = 5.0
	badge_style.content_margin_bottom = 5.0
	badge_panel.add_theme_stylebox_override("panel", badge_style)

	var caption: Label = book._label(_status_text(book._divine_selection, equipped_id), 14, Color("472d14"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_panel.add_child(caption)
	book._content.add_child(badge_panel)

	sigil.power_hovered.connect(func(hovered_id: String) -> void:
		if not is_instance_valid(caption):
			return
		var shown_id: String = hovered_id if not hovered_id.is_empty() else str(book._divine_selection)
		caption.text = _status_text(shown_id, equipped_id))

	book._folio_hint.text = "Chọn biểu tượng trên pháp trận · Phím [%s] kích hoạt" % _divine_key_label()
