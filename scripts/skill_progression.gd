extends RefCounted

static func combo_description(skill_id: String) -> String:
	var form := skill_id.get_slice("_", 1)
	var benefit := {"wind": "Gió: hồi 16 Thể lực.", "fire": "Lửa: thiêu đốt và hồi 8 Thể lực.", "ice": "Băng: đóng băng 0,6s và hồi 8 Thể lực.", "lightning": "Sét: giảm hồi kỹ năng 0,5s và hồi 8 Thể lực."}
	var description := "Chiêu 1 đặt dấu 4 giây. Đòn thường, chiêu diện rộng hoặc Xích Lôi tiêu dấu: +50% sát thương (làm tròn lên, tối thiểu 1). " + str(benefit.get(form, ""))
	if skill_id in ["active_wind_2", "active_ice_3", "active_lightning_3"]:
		description += " Chiêu này còn cường hóa đòn thường kế tiếp trong 5s để đặt dấu."
	return description

const EXP_PER_POINT := 10
const SKILL_POINTS_PER_LEVEL := 3
const INITIAL_SKILL_POINTS := 3
const FORMS := ["wind", "fire", "ice", "lightning"]
# id: [maximum rank, character-level gate, base cost]
const CHARACTER := {
	"char_attack": [3, 0, 1], "char_crit": [3, 1, 2], "char_element": [3, 2, 2],
	"char_health": [3, 0, 1], "char_heal": [3, 1, 2], "char_parry": [2, 2, 2],
	"char_dash": [3, 0, 1], "char_speed": [3, 1, 2],
}
# id: [character-level gate, cost, prerequisite]
const EVOLUTIONS := {
	"evo_wind_return": [3, 2, "active_wind_1"],
	"evo_wind_gale": [7, 3, "active_wind_3"],
	"evo_wind_tornado": [10, 4, "active_wind_4"],
	"evo_fire_ember": [3, 2, "active_fire_1"],
	"evo_fire_inferno": [7, 3, "active_fire_2"],
	"evo_fire_meteor": [10, 4, "active_fire_4"],
	"evo_ice_frostbite": [3, 2, "active_ice_1"],
	"evo_ice_shatter": [6, 3, "active_ice_2"],
	"evo_ice_storm": [10, 4, "active_ice_4"],
	"evo_lightning_chain": [4, 2, "active_lightning_2"],
	"evo_lightning_storm": [8, 3, "active_lightning_3"],
}

static func exp_to_next_level(level: int) -> int:
	return 120 + maxi(0, level - 1) * 60

static func definition(node_id: String) -> Dictionary:
	if CHARACTER.has(node_id):
		var data: Array = CHARACTER[node_id]
		return {"max": data[0], "gate": maxi(1, int(data[1])), "cost": 1, "scaling": false}
	if EVOLUTIONS.has(node_id):
		var data: Array = EVOLUTIONS[node_id]
		return {"max": 1, "gate": data[0], "cost": data[1], "requires": data[2], "form": node_id.get_slice("_", 1)}
	var parts := node_id.split("_")
	if parts.size() == 2 and parts[0] == "form" and parts[1] in FORMS:
		return {"max": 1, "gate": 1, "cost": 1, "choose_form": parts[1]}
	if parts.size() == 3 and parts[1] in FORMS:
		var slot := int(parts[2])
		if str(slot) != parts[2]:
			return {}
		if parts[0] == "active" and slot >= 1 and slot <= 4:
			return {"max": 1, "gate": [1, 3, 5, 8][slot - 1], "cost": [1, 1, 2, 2][slot - 1], "form": parts[1], "requires": ("form_" + parts[1]) if slot == 1 else "active_%s_%d" % [parts[1], slot - 1]}
		if parts[0] == "ultimate" and slot >= 1 and slot <= 2:
			return {"max": 1, "gate": [5, 10][slot - 1], "cost": slot + 2, "form": parts[1], "requires": "active_%s_%d" % [parts[1], 2 if slot == 1 else 4]}
	return {}
