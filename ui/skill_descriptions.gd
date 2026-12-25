extends RefCounted

const COMBAT_STATS := preload("res://scripts/combat_stats.gd")
## Read-only text for the three retained skills per element. Combat owns all values.
static func describe(skill_id: String, player: Player = null) -> String:
	var form := skill_id.get_slice("_", 1)
	var slot := int(skill_id.get_slice("_", 2))
	var ultimate := skill_id.begins_with("ultimate_")
	var attack: float = player.skill_attack_power() if player != null else 0.0
	var focus := player.projectile_bonus(form) if player != null else 0.0
	var status_bonus := player.elemental_status_duration_bonus(true) if player != null else 0.0
	var cooldown := float(Player.ULTIMATE_SKILL_COOLDOWNS.get(skill_id, 0.0)) if ultimate else float(Player.ACTIVE_SKILL_COOLDOWNS.get(skill_id, 0.0))
	if player != null:
		cooldown = player.get_ultimate_cooldown_duration(skill_id) if ultimate else player.get_active_skill_cooldown_duration(skill_id)
	var text := ""
	if not ultimate and slot == 1:
		var action := "Phóng dao xuyên địch rồi quay về." if form == "wind" else "Bắn cầu nguyên tố bay thẳng, xuyên địch."
		var value: float = player.scaled_skill_damage(attack + focus, form) if player != null else 0.0
		text = action + "\n" + _damage(value, "Công kỹ năng + nội tại Z + thưởng nguyên tố", player) + " / lượt trúng.\nTầm: 7 m."
		match form:
			"fire": text += " Cháy: 5 HP/giây trong 1 giây."
			"ice": text += " Chậm 50%% trong %s giây." % _number(2.0 + status_bonus)
			"lightning": text += " Choáng %s giây." % _number(0.35 + status_bonus)
	elif not ultimate:
		var value: float = 2 * player.scaled_skill_damage(attack, form) if player != null else 0.0
		var damage := _damage(value, "2 × (Công kỹ năng + thưởng nguyên tố)", player)
		match form:
			"wind": text = "Tăng 10 Tấn công và 2 m/s tốc chạy trong 5 giây."
			"fire": text = "Sau 1,2 giây, nổ quanh bản thân.\n" + damage + ".\nBán kính: 5 m."
			"ice": text = "Phun băng hình nón phía trước.\n" + damage + ".\nTầm: 5 m · Góc: 64°.\nĐóng băng: %s giây." % _number(2.0 + status_bonus)
			"lightning": text = "Đánh địch đầu tiên trên đường ngắm, rồi dịch chuyển ra sau lưng.\n" + damage + ".\nTầm: 7 m · Choáng: %s giây." % _number(0.45 + status_bonus)
	else:
		var multiplier := 4 if form == "fire" else 2
		if form == "wind": multiplier = 1
		var value: float = player.scaled_skill_damage(attack * multiplier, form) if player != null else 0.0
		var formula := ("%d × Công kỹ năng + thưởng nguyên tố" % multiplier) if multiplier > 1 else "Công kỹ năng + thưởng nguyên tố"
		var damage := _damage(value, formula, player)
		match form:
			"wind": text = "Lướt quanh địch trong 3,6 giây; miễn sát thương.\n" + damage + " / nhịp (0,32 giây).\nBán kính trúng: 3,2 m · Chậm 50%%: %s giây.\nKết thúc: hồi ngay chiêu Z/X." % _number(0.55 + status_bonus)
			"fire": text = "Triệu hồi Hỏa thần phía sau trong tối đa 10 giây.\nTăng 50% sát thương đòn thường và kỹ năng. Hỏa thần đấm cùng mỗi đòn thường: 75% Công kỹ năng sau buff, hình nón 3 m.\nMỗi lần ra đòn thường (kể cả trượt) mất 5% HP tối đa, giữ ít nhất 10%. Hết khi HP còn 10% hoặc hết 10 giây. Cần trên 10% HP để dùng."
			"ice": text = "Đánh mọi địch cùng tầng.\n" + damage + ".\nĐóng băng: %s giây." % _number(1.0 + status_bonus)
			"lightning": text = "Sét đánh mọi địch cùng tầng.\n" + damage + ".\nChoáng: %s giây." % _number(1.0 + status_bonus)
	var summary := "Hồi chiêu: %s giây" % _number(cooldown)
	if ultimate:
		summary += "  ·  %d Mana" % int(Player.STAMINA_ULTIMATE_COST)
	if GameManager.is_skill_upgraded(skill_id):
		var key := "c" if ultimate else ("z" if slot == 1 else "x")
		text = "ĐÃ NÂNG CẤP\n" + upgrade_description(form, key)
		if player != null and not (form == "wind" and key == "x") and not (form == "fire" and ultimate):
			var base := attack + focus if key == "z" else (attack * 2.0 if ultimate and form != "wind" else attack)
			var factor := 3.0 if key == "x" else 1.5
			text += "\nSát thương hiện tại: %s / lượt trúng." % COMBAT_STATS.text(player.scaled_skill_damage(base, form) * factor)
		if form == "fire" and ultimate:
			text += "\nMỗi đòn thường mất 5% HP tối đa (kể cả trượt). Dừng ở 10% HP hoặc sau 10 giây; cần trên 10% HP."
	text = summary + "\n" + text
	return text


static func upgrade_description(form: String, key: String) -> String:
	var descriptions := {
		"wind": ["Phi Dao Bão: +50% sát thương mỗi lượt trúng; tầm 9 m; tốc quay về +35%. Vẫn xuyên địch và đặt dấu combo.", "Phong Thần Bộ: +15 Tấn công và +3 m/s tốc chạy trong 7 giây; giữ dấu combo cho đòn kế tiếp.", "Nguyệt Vũ: +50% sát thương mỗi nhịp, bán kính 4,2 m. Giữ 3,6 giây, miễn sát thương và hồi Z/X khi kết thúc."],
		"fire": ["Liệt Hỏa Cầu: +50% sát thương, tầm 9 m. Thiêu đốt 7,5 HP/giây trong 2 giây; vẫn đặt dấu combo.", "Ma Hỏa Bộc: sau 1,2 giây, nổ 3 × (Công kỹ năng + thưởng nguyên tố) trong 6 m và gây cháy 5 HP/giây trong 2 giây.", "Hỏa Thần Thức Tỉnh: tăng 75% sát thương đòn thường và kỹ năng; Hỏa thần đấm 100% Công kỹ năng sau buff trong hình nón 4 m, góc 100°. Giữ 10 giây và phí HP như dạng gốc."],
		"ice": ["Hàn Băng Cầu: +50% sát thương, tầm 9 m, chậm 50% trong 3 giây; vẫn đặt dấu combo.", "Băng Quan: 3 × (Công kỹ năng + thưởng nguyên tố), hình nón 7 m, góc 90°, đóng băng 3 giây.", "Vĩnh Hằng Băng Giá: 1,5 × (2 × Công kỹ năng + thưởng nguyên tố), đánh mọi địch cùng tầng, đóng băng 2 giây."],
		"lightning": ["Lôi Quang Cầu: +50% sát thương, tầm 9 m, choáng 0,6 giây; vẫn đặt dấu combo.", "Thiểm Lôi: 3 × (Công kỹ năng + thưởng nguyên tố), tầm 9 m, choáng 0,8 giây; dịch chuyển sau mục tiêu nếu có vị trí an toàn.", "Thiên Lôi Phán Quyết: 1,5 × (2 × Công kỹ năng + thưởng nguyên tố), sét đánh mọi địch cùng tầng, choáng 2 giây."],
	}
	var index := ["z", "x", "c"].find(key)
	return str(descriptions.get(form, ["", "", ""])[index]) if index >= 0 else ""

static func _damage(value: float, formula: String, player: Player) -> String:
	return "Sát thương: %s (%s)" % [COMBAT_STATS.text(value), formula] if player != null else "Sát thương: " + formula

static func _number(value: float) -> String:
	return str(snappedf(value, 0.01)).replace(".", ",")
