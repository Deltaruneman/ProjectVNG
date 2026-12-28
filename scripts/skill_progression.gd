extends RefCounted

static func combo_description(skill_id: String) -> String:
	var form := skill_id.get_slice("_", 1)
	var benefit := {"wind": "hồi 16 Mana", "fire": "gây cháy, hồi 8 Mana", "ice": "đóng băng 0,6 giây, hồi 8 Mana", "lightning": "giảm 0,5 giây hồi Z/X, hồi 8 Mana"}
	return "Combo: Z đặt dấu 4 giây. Đòn thường hoặc sát thương từ X/C kích dấu: +50%% sát thương (làm tròn lên), %s." % str(benefit.get(form, ""))

const EXP_PER_POINT := 10
const SKILL_POINTS_PER_LEVEL := 1
const INITIAL_SKILL_POINTS := 1
const FORMS := ["wind", "fire", "ice", "lightning"]
const LAST_SP_LEVEL := 25
const MANA_RANKS := 5
const MANA_PER_RANK := 10.0
const PASSIVE_RANKS := 3
const UPGRADE_COSTS := {"z": 2, "x": 2, "c": 3}
const UPGRADE_NAMES := {
	"wind": ["Bão Xoáy Kép", "Phong Thần Bộ", "Nguyệt Vũ"],
	"fire": ["Liệt Địa Liên Hoàn", "Ma Hỏa Bộc", "Hỏa Thần Thức Tỉnh"],
	"ice": ["Lăng Kính Khúc Xạ", "Băng Quan", "Vĩnh Hằng Băng Giá"],
	"lightning": ["Lưới Điện Từ", "Thiểm Lôi", "Thiên Lôi Phán Quyết"],
}

static func tree_point_budget() -> int:
	# One element is equipped at a time; resetting refunds its complete tree.
	var total := int(definition("active_wind_1").cost) + int(definition("active_wind_2").cost) + int(definition("ultimate_wind_2").cost)
	for key in PASSIVES.wind:
		var data := definition("passive_wind_" + str(key))
		total += int(data.cost) * int(data.max)
	for cost in UPGRADE_COSTS.values():
		total += int(cost)
	return total + MANA_RANKS * int(definition("mana").cost)


# The order also determines the three positions in the book.
const PASSIVES := {
	"wind": {
		"stride": ["Phong Bộ", "wing", "+0,3 m/s tốc chạy mỗi bậc."],
		"dash": ["Phi Vũ", "boot", "Kích dấu giảm 0,15 giây hồi lướt mỗi bậc. Tối đa một lần mỗi 0,3 giây."],
		"focus": ["Bão Thép", "sword", "+2 sát thương mỗi lượt trúng Z mỗi bậc."],
	},
	"fire": {
		"scorch": ["Hỏa Diên", "spark", "Đòn thường gây thêm 4% sát thương mỗi bậc lên địch đang cháy."],
		"finish": ["Tàn Tro", "sword", "Đòn thường gây thêm 6% sát thương mỗi bậc khi địch còn tối đa 30% HP."],
		"focus": ["Hỏa Lực", "spark", "+3 sát thương Z mỗi bậc."],
	},
	"ice": {
		"ward": ["Băng Giáp", "shield", "Kích dấu tạo giáp đỡ 4 sát thương mỗi bậc trong 2 giây. Hồi 5 giây, không cộng dồn."],
		"guard": ["Thủ Thế", "heart", "+0,03 giây cho cửa sổ phản thủ hoàn hảo mỗi bậc."],
		"focus": ["Băng Tiễn", "spark", "+3 sát thương Z mỗi bậc."],
	},
	"lightning": {
		"crit": ["Chí Mạng", "spark", "+4 điểm phần trăm chí mạng mỗi bậc cho đòn thường. Tối đa 35% kể cả vũ khí."],
		"surge": ["Dẫn Điện", "sword", "Chí mạng đòn thường giảm 0,2 giây hồi Z và X mỗi bậc. Hồi 2 giây. Cần Chí Mạng bậc 1."],
		"focus": ["Lôi Quang", "spark", "+3 sát thương Z mỗi bậc."],
	},
}

static func _growth_steps(level: int) -> int:
	# The last SP level is also the first double increment.
	return maxi(0, level - 1) + maxi(0, level - LAST_SP_LEVEL + 1)


static func health_growth(level: int) -> float:
	return 0.5 * _growth_steps(level)


static func attack_growth(level: int) -> float:
	return _growth_steps(level) / 10.0


# Retired nodes are recognized only to refund existing saves.
static func is_retired(node_id: String) -> bool:
	if node_id.begins_with("evo_") or node_id.begins_with("char_"):
		return true
	for form in FORMS:
		if node_id in ["active_%s_3" % form, "active_%s_4" % form, "ultimate_%s_1" % form]:
			return true
	return false

static func exp_to_next_level(level: int) -> int:
	return 120 + maxi(0, level - 1) * 60

static func definition(node_id: String) -> Dictionary:
	if node_id == "mana":
		return {"max": MANA_RANKS, "cost": 1}
	var parts := node_id.split("_")
	if parts.size() == 3 and parts[0] == "upgrade" and parts[1] in FORMS and UPGRADE_COSTS.has(parts[2]):
		var base := "ultimate_%s_2" % parts[1] if parts[2] == "c" else "active_%s_%d" % [parts[1], 1 if parts[2] == "z" else 2]
		return {"max": 1, "cost": UPGRADE_COSTS[parts[2]], "form": parts[1], "requires": base}
	if parts.size() == 3 and parts[0] == "passive" and parts[1] in FORMS and PASSIVES[parts[1]].has(parts[2]):
		var required := "passive_lightning_crit" if parts[2] == "surge" else "active_%s_1" % parts[1]
		return {"max": PASSIVE_RANKS, "cost": 1, "form": parts[1], "requires": required}
	if parts.size() == 2 and parts[0] == "form" and parts[1] in FORMS:
		return {"max": 1, "cost": 0, "choose_form": parts[1]}
	if parts.size() == 3 and parts[1] in FORMS:
		var slot := int(parts[2])
		if str(slot) != parts[2]:
			return {}
		if parts[0] == "active" and slot >= 1 and slot <= 2:
			return {"max": 1, "cost": 1, "form": parts[1], "requires": ("form_" + parts[1]) if slot == 1 else "active_%s_%d" % [parts[1], slot - 1]}
		if parts[0] == "ultimate" and slot == 2:
			return {"max": 1, "cost": 2, "form": parts[1], "requires": "active_%s_2" % parts[1]}
	return {}
