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
	var suffix := "Đang mang theo" if power_id == equipped_id else "Chưa mang theo"
	return "%s  ·  %s" % [name_text, suffix]


static func build(book) -> void:
	var owned := POWERS.owned()
	var equipped_id := POWERS.equipped()
	var gravity := GameManager.is_door_unlocked("orbit_boss_defeated")
	var show_print: bool = gravity and GameManager.flags.get("story_orbit_ending", false)
	var fourth := GameManager.is_door_unlocked("void_defeated")
	var revealed: bool = fourth and GameManager.flags.get("story_book_betrayal", false)
	book._chapter_title.text = "III · Thần Lực   /   %d dấu ấn" % (owned.size() + int(fourth))
	# Marginalia echo the last chapter, independently of the equipped power.
	var line := "Đồng hồ chạy lại rồi."
	if "astral" in owned:
		line = "Một… hai… ba.\nNgười cuối cùng đã qua cổng."
	if show_print:
		line = "Tôi đã bảo họ cứ ký đi.\nTôi sẽ đưa họ về."
	if revealed:
		line = "Chỉ có bốn. Ở giữa là\nngười giữ chúng."
	book._divine_note.text = "“%s”\n— Cổ Thư" % line
	if book._divine_selection not in owned:
		book._divine_selection = equipped_id
	book._divine_list.hide()
	book._description_title.show()
	book._description_scroll.show()

	var data: Dictionary = POWERS.DATA[book._divine_selection]
	book._description_title.text = str(data.name)
	var cost_text := "Miễn phí Mana" if int(data.cost) <= 0 else "Mana %d" % int(data.cost)
	var domain: String = SIGIL.TITLES[book._divine_selection]
	book.set_description_meta("%s  ·  %s  ·  Hồi %d giây" % [domain, cost_text, int(data.cooldown)])

	book._description_body.text = str(data.text).replace("\n\n", "\n")
	book._description_scroll.scroll_vertical = 0

	book._confirm_button.show()
	var busy: bool = is_instance_valid(GameManager.current_stage) and POWERS.busy(GameManager.current_stage.player)
	book._confirm_button.disabled = busy or book._divine_selection == equipped_id
	book._confirm_button.text = "CHỜ THẦN LỰC KẾT THÚC" if busy else ("✓ ĐANG MANG THEO" if book._divine_selection == equipped_id else "✦ MANG THEO THẦN LỰC")

	var sigil := SIGIL.new()
	sigil.name = "DivineSigil"
	sigil.owned = owned
	sigil.gravity = gravity
	sigil.fourth = fourth
	sigil.revealed = revealed
	sigil.show_print = show_print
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
	badge_style.bg_color = Color("87391313")
	badge_style.border_color = Color("9f743e")
	badge_style.border_width_top = 1
	badge_style.border_width_bottom = 1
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

	book._folio_hint.text = "Chọn dấu nền sẫm  ·  Nhấn [%s] để dùng thần lực" % _divine_key_label()
