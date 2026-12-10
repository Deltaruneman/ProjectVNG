extends RefCounted

static func combo_description(skill_id: String) -> String:
	var form := skill_id.get_slice("_", 1)
	var benefit := {"wind": "hồi 16 thể lực", "fire": "gây cháy, hồi 8 thể lực", "ice": "đóng băng 0,6 giây, hồi 8 thể lực", "lightning": "giảm 0,5 giây hồi Z/X, hồi 8 thể lực"}
	return "Combo: Z đặt dấu 4 giây. Đòn thường hoặc sát thương từ X/C kích dấu: +50%% sát thương (làm tròn lên), %s." % str(benefit.get(form, ""))

const EXP_PER_POINT := 10
const SKILL_POINTS_PER_LEVEL := 3
const INITIAL_SKILL_POINTS := 3
const FORMS := ["wind", "fire", "ice", "lightning"]
# id: [maximum rank]
const CHARACTER := {
	"char_attack": [3], "char_crit": [3], "char_element": [3],
	"char_health": [3], "char_heal": [3], "char_parry": [2],
	"char_dash": [3], "char_speed": [3],
}
# Retired nodes are recognized only to refund existing saves.
static func is_retired(node_id: String) -> bool:
	if node_id.begins_with("evo_"):
		return true
	for form in FORMS:
		if node_id in ["active_%s_3" % form, "active_%s_4" % form, "ultimate_%s_1" % form]:
			return true
	return false

static func exp_to_next_level(level: int) -> int:
	return 120 + maxi(0, level - 1) * 60

static func definition(node_id: String) -> Dictionary:
	if CHARACTER.has(node_id):
		var data: Array = CHARACTER[node_id]
		return {"max": data[0], "cost": 1, "scaling": false}
	var parts := node_id.split("_")
	if parts.size() == 2 and parts[0] == "form" and parts[1] in FORMS:
		return {"max": 1, "cost": 1, "choose_form": parts[1]}
	if parts.size() == 3 and parts[1] in FORMS:
		var slot := int(parts[2])
		if str(slot) != parts[2]:
			return {}
		if parts[0] == "active" and slot >= 1 and slot <= 2:
			return {"max": 1, "cost": 1, "form": parts[1], "requires": ("form_" + parts[1]) if slot == 1 else "active_%s_%d" % [parts[1], slot - 1]}
		if parts[0] == "ultimate" and slot == 2:
			return {"max": 1, "cost": slot + 2, "form": parts[1], "requires": "active_%s_2" % parts[1]}
	return {}
