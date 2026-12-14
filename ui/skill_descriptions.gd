extends RefCounted

const COMBAT_STATS := preload("res://scripts/combat_stats.gd")
## Read-only text for the three retained skills per element. Combat owns all values.
static func describe(skill_id: String, player: Player = null) -> String:
	var form := skill_id.get_slice("_", 1)
	var slot := int(skill_id.get_slice("_", 2))
	var ultimate := skill_id.begins_with("ultimate_")
	var attack: float = player.attack_damage if player != null else 0.0
	var element := int(GameManager.skill_allocations.get("char_element", 0))
	var sharp := int(GameManager.skill_allocations.get("char_crit", 0))
	var status_bonus := player.elemental_status_duration_bonus(true) if player != null else 0.0
	var cooldown := float(Player.ULTIMATE_SKILL_COOLDOWNS.get(skill_id, 0.0)) if ultimate else float(Player.ACTIVE_SKILL_COOLDOWNS.get(skill_id, 0.0))
	if player != null:
		cooldown = player.get_ultimate_cooldown_duration(skill_id) if ultimate else player.get_active_skill_cooldown_duration(skill_id)
	var text := ""
	if not ultimate and slot == 1:
		var action := "Phóng dao xuyên địch rồi quay về." if form == "wind" else "Bắn cầu nguyên tố bay thẳng, xuyên địch."
		var value: float = player.scaled_skill_damage(attack + element + sharp, form) if player != null else 0.0
		text = action + "\n" + _damage(value, "Tấn công + Cộng Hưởng + Sắc Bén + thưởng nguyên tố", player) + " / lượt trúng.\nTầm: 7 m."
		match form:
			"fire": text += " Cháy: 5 HP/giây trong 1 giây."
			"ice": text += " Chậm 50%% trong %s giây." % _number(2.0 + status_bonus)
			"lightning": text += " Choáng %s giây." % _number(0.35 + status_bonus)
	elif not ultimate:
		var value: float = 2 * player.scaled_skill_damage(attack + element, form) if player != null else 0.0
		var damage := _damage(value, "2 × (Tấn công + Cộng Hưởng + thưởng nguyên tố)", player)
		match form:
			"wind": text = "Tăng 10 Tấn công và 2 m/s tốc chạy trong 5 giây."
			"fire": text = "Sau 1,2 giây, nổ quanh bản thân.\n" + damage + ".\nBán kính: 5 m."
			"ice": text = "Phun băng hình nón phía trước.\n" + damage + ".\nTầm: 5 m · Góc: 64°.\nĐóng băng: %s giây." % _number(2.0 + status_bonus)
			"lightning": text = "Đánh địch đầu tiên trên đường ngắm, rồi dịch chuyển ra sau lưng.\n" + damage + ".\nTầm: 7 m · Choáng: %s giây." % _number(0.45 + status_bonus)
	else:
		var multiplier := 4 if form == "fire" else 2
		if form == "wind": multiplier = 1
		var value: float = player.scaled_skill_damage(attack * multiplier, form) if player != null else 0.0
		var formula := ("%d × Tấn công + thưởng nguyên tố" % multiplier) if multiplier > 1 else "Tấn công + thưởng nguyên tố"
		var damage := _damage(value, formula, player)
		match form:
			"wind": text = "Lướt quanh địch trong 3,6 giây; miễn sát thương.\n" + damage + " / nhịp (0,32 giây).\nBán kính trúng: 3,2 m · Chậm 50%%: %s giây.\nKết thúc: hồi ngay chiêu Z/X." % _number(0.55 + status_bonus)
			"fire": text = "Nổ quanh bản thân.\n" + damage + ".\nBán kính: 7 m · Cháy: 5 HP/giây trong 1 giây.\nMất tối đa 100 HP, giữ lại ít nhất 10 HP."
			"ice": text = "Đánh mọi địch cùng tầng.\n" + damage + ".\nĐóng băng: %s giây." % _number(1.0 + status_bonus)
			"lightning": text = "Sét đánh mọi địch cùng tầng.\n" + damage + ".\nChoáng: %s giây." % _number(1.0 + status_bonus)
	text += "\nHồi chiêu: %s giây." % _number(cooldown)
	if ultimate:
		text += " Cần 100 Nộ; dùng hết Nộ."
	return text

static func _damage(value: float, formula: String, player: Player) -> String:
	return "Sát thương: %s (%s)" % [COMBAT_STATS.text(value), formula] if player != null else "Sát thương: " + formula

static func _number(value: float) -> String:
	return str(snappedf(value, 0.01)).replace(".", ",")
