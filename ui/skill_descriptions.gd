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
		var power := player.scaled_skill_damage(attack, form) + focus if player != null else 0.0
		var factor := float({"wind": 0.45, "fire": 1.0, "ice": 0.85, "lightning": 0.55}.get(form, 1.0))
		var formula := "Công kỹ năng + thưởng nguyên tố + nội tại Z"
		if factor != 1.0:
			formula = "%s × (%s)" % [_number(factor), formula]
		match form:
			"wind": text = "Xoáy gió hút địch trong 1,6 giây. Gây sát thương mỗi 0,55 giây."
			"fire": text = "Ấn lửa nổ sau 0,35 giây, để lại vùng cháy trong 3 giây."
			"ice": text = "Trụ băng làm chậm địch khi xuất hiện. Đánh vào trụ để bắn 6 mảnh băng."
			"lightning": text = "Cột thu lôi tồn tại 4,5 giây, mỗi giây giật tối đa 3 địch gần đó."
		if GameManager.is_skill_upgraded(skill_id):
			text = "ĐÃ NÂNG CẤP\n" + upgrade_description(form, "z")
		text += "\n" + _damage(power * factor, formula, player) + " / lượt trúng. Đặt dấu combo."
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
			"fire": text = "Triệu hồi Hỏa thần phía sau trong 10 giây.\nTăng 50% sát thương đòn thường và kỹ năng. Hỏa thần đấm cùng mỗi đòn thường: 75% Công kỹ năng sau buff, hình nón 3 m.\nMỗi đòn thường (kể cả trượt) tiêu hao 5% HP tối đa. Khi còn 10% HP hoặc thấp hơn, Hỏa thần vẫn chiến đấu đến hết 10 giây và không trừ thêm HP. Cần trên 10% HP để triệu hồi."
			"ice": text = "Đánh mọi địch cùng tầng.\n" + damage + ".\nĐóng băng: %s giây." % _number(1.0 + status_bonus)
			"lightning": text = "Sét đánh mọi địch cùng tầng.\n" + damage + ".\nChoáng: %s giây." % _number(1.0 + status_bonus)
	var summary := "Hồi chiêu: %s giây" % _number(cooldown)
	if ultimate:
		summary += "  ·  %d Mana" % int(Player.STAMINA_ULTIMATE_COST)
	if (ultimate or slot == 2) and GameManager.is_skill_upgraded(skill_id):
		var key := "c" if ultimate else "x"
		text = "ĐÃ NÂNG CẤP\n" + upgrade_description(form, key)
		if player != null and not (form == "wind" and key == "x") and not (form == "fire" and ultimate):
			var base := attack * 2.0 if ultimate and form != "wind" else attack
			var factor := 3.0 if key == "x" else 1.5
			text += "\nSát thương hiện tại: %s / lượt trúng." % COMBAT_STATS.text(player.scaled_skill_damage(base, form) * factor)
		if form == "fire" and ultimate:
			text += "\nMỗi đòn thường (kể cả trượt) tiêu hao 5% HP tối đa. Ở 10% HP trở xuống, Hỏa thần vẫn chiến đấu đến hết 10 giây và không trừ thêm HP. Cần trên 10% HP để triệu hồi."
	text = summary + "\n" + text
	return text


static func upgrade_description(form: String, key: String) -> String:
	var descriptions := {
		"wind": ["Bão Xoáy Kép hút địch trong bán kính 4,5 m suốt 2,1 giây. Khi tan, xoáy gây choáng 0,35 giây.", "Phong Thần Bộ: +15 Tấn công và +3 m/s tốc chạy trong 7 giây; giữ dấu combo cho đòn kế tiếp.", "Nguyệt Vũ: +50% sát thương mỗi nhịp, bán kính 4,2 m. Giữ 3,6 giây, miễn sát thương và hồi Z/X khi kết thúc."],
		"fire": ["Liệt Địa Liên Hoàn mở rộng ấn lửa tới 3,6 m. Kích dấu trong vùng cháy để gây thêm một vụ nổ.", "Ma Hỏa Bộc: sau 1,2 giây, nổ 3 × (Công kỹ năng + thưởng nguyên tố) trong 6 m và gây cháy 5 HP/giây trong 2 giây.", "Hỏa Thần Thức Tỉnh: tăng 75% sát thương đòn thường và kỹ năng; Hỏa thần đấm 100% Công kỹ năng sau buff trong hình nón 4 m, góc 100°. Giữ 10 giây và phí HP như dạng gốc."],
		"ice": ["Lăng Kính Khúc Xạ tạo trụ băng trong 4,5 giây. Đánh trụ lần đầu bắn 3 tia, lần hai vỡ thành 6 mảnh.", "Băng Quan: 3 × (Công kỹ năng + thưởng nguyên tố), hình nón 7 m, góc 90°, đóng băng 3 giây.", "Vĩnh Hằng Băng Giá: 1,5 × (2 × Công kỹ năng + thưởng nguyên tố), đánh mọi địch cùng tầng, đóng băng 2 giây."],
		"lightning": ["Lưới Điện Từ cho phép đặt 2 cột trong 5,5 giây. Hai cột cách nhau tối đa 8,5 m tạo tường sét gây choáng.", "Thiểm Lôi: 3 × (Công kỹ năng + thưởng nguyên tố), tầm 9 m, choáng 0,8 giây; dịch chuyển sau mục tiêu nếu có vị trí an toàn.", "Thiên Lôi Phán Quyết: 1,5 × (2 × Công kỹ năng + thưởng nguyên tố), sét đánh mọi địch cùng tầng, choáng 2 giây."],
	}
	var index := ["z", "x", "c"].find(key)
	return str(descriptions.get(form, ["", "", ""])[index]) if index >= 0 else ""

static func _damage(value: float, formula: String, player: Player) -> String:
	return "Sát thương: %s (%s)" % [COMBAT_STATS.text(value), formula] if player != null else "Sát thương: " + formula

static func _number(value: float) -> String:
	return str(snappedf(value, 0.01)).replace(".", ",")
