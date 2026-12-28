extends RefCounted
const KEY := "divine_power_equipped"
const DATA := {
	"cronos":{"name":"Core of Cronos","flag":"castle_summit_chronos_defeated","icon":preload("res://assets/ui/divine_powers/core_of_cronos.png"),"cost":40,"cooldown":30,"text":"Thần lực thời gian của Cronos.\n\nDừng thời gian trong 5 giây. Bạn vẫn di chuyển và tấn công. Sát thương tích lũy được giải phóng khi thời gian tiếp tục, kèm hiệu ứng vỡ kính.\n\nNhận khi đánh bại Cronos."},
	"astral":{"name":"Portal of Astral","flag":"space_regent_defeated","icon":preload("res://assets/ui/divine_powers/portal_of_astral.png"),"cost":0,"cooldown":5,"text":"Thần lực không gian của Astral Regent.\n\nMở cổng không gian để dịch chuyển trực tiếp đến một bia hồi sinh thuộc bất kỳ khu vực nào bạn đã đi qua.\n\nNhận khi đánh bại Astral Regent."},
	"orbit":{"name":"Core of Orbit","flag":"orbit_boss_defeated","icon":preload("res://assets/ui/divine_powers/core_of_orbit.png"),"cost":40,"cooldown":30,"text":"Quyền năng của Orbit.\n\nHất tung mọi kẻ địch trên màn hình rồi đập xuống đất, gây 300 sát thương cơ bản và làm choáng 2 giây.\n\nNhận khi đánh bại Orbit."}
}
static func owned() -> Array[String]:
	var result: Array[String]=[]
	for id: String in DATA:
		if GameManager.is_door_unlocked(DATA[id].flag): result.append(id)
	return result

static func equipped() -> String:
	var powers := owned()
	var chosen := str(GameManager.flags.get(KEY,"cronos"))
	return chosen if chosen in powers else (powers[0] if not powers.is_empty() else "")

static func busy(player: Player) -> bool:
	return player.time_core.active or player.astral_power.active or player.orbit_core.active

static func cooldown(player: Player) -> float:
	return maxf(player.orbit_core.cooldown, maxf(player.time_core.cooldown, player.astral_power.cooldown))

static func equip(id: String) -> bool:
	if id not in owned(): return false
	var stage=GameManager.current_stage
	if is_instance_valid(stage) and busy(stage.player): return false
	GameManager.flags[KEY]=id
	GameManager.save_game()
	return true

static func announce(stage: Node,id: String) -> void:
	var layer := CanvasLayer.new()
	layer.name="DivinePowerReward"
	layer.layer=40
	stage.add_child(layer)
	var row := HBoxContainer.new()
	layer.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.position.y=72
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture=DATA[id].icon
	icon.custom_minimum_size=Vector2(36,36)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var text := Label.new()
	text.text="Đã nhận %s\nMở sách phép để chọn Thần lực" % DATA[id].name
	text.add_theme_font_size_override("font_size",10)
	text.add_theme_color_override("font_color",Color("ffe6a0"))
	text.add_theme_color_override("font_outline_color",Color("1a0f29"))
	text.add_theme_constant_override("outline_size",3)
	row.add_child(text)
	stage.get_tree().create_timer(3.5,false).timeout.connect(layer.queue_free)
