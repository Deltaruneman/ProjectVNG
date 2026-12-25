extends RefCounted
const POWERS := preload("res://scripts/divine_powers.gd")
const SIGIL := preload("res://ui/divine_power_sigil.gd")
static func build(book) -> void:
	var owned := POWERS.owned()
	if book._divine_selection not in owned: book._divine_selection=POWERS.equipped()
	book._divine_list.hide()
	book._description_title.show()
	book._description_scroll.show()
	var data: Dictionary=POWERS.DATA[book._divine_selection]
	book._description_title.text=data.name
	var cost_text := "Miễn phí thể lực" if int(data.cost) <= 0 else "Thể lực %d" % int(data.cost)
	book._description_body.text="%s · Hồi %d giây\n\n%s\n\nChọn biểu tượng trên pháp trận để xem. Mang theo một Thần lực và dùng bằng phím Thần lực trong điều khiển." % [cost_text,data.cooldown,data.text]
	book._description_scroll.scroll_vertical=0
	book._confirm_button.show()
	var busy: bool=is_instance_valid(GameManager.current_stage) and (GameManager.current_stage.player.time_core.active or GameManager.current_stage.player.astral_power.active)
	book._confirm_button.disabled=busy or book._divine_selection==POWERS.equipped()
	book._confirm_button.text="CHỜ THẦN LỰC KẾT THÚC" if busy else ("ĐANG MANG THEO" if book._divine_selection==POWERS.equipped() else "MANG THEO THẦN LỰC")
	var sigil := SIGIL.new()
	sigil.name="DivineSigil"
	sigil.owned=owned
	sigil.selected=book._divine_selection
	sigil.equipped=POWERS.equipped()
	sigil.power_selected.connect(func(id: String):
		book._divine_selection=id
		book._refresh())
	book._content.add_child(sigil)
	var caption=book._label("Chọn biểu tượng trên pháp trận",16,book.INK)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	book._content.add_child(caption)
