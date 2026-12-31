extends RefCounted
## Campaign state lives in the normal checkpoint flags. Only the list of
## endings is copied across an explicitly confirmed New Game.
const ROUTE := "arcana_route"
const HISTORY := "arcana_endings"
const PLUS := "arcana_plus"
const SEALS := {
	"time": "castle_summit_chronos_defeated",
	"space": "space_regent_defeated",
	"gravity": "orbit_boss_defeated",
	"void": "void_defeated",
}
const TITLES := {
	"guardian": "01   ·   Người gác tháp cuối cùng",
	"home": "02   ·   Đường về nhà",
	"broken": "03   ·   Giao ước tan vỡ",
	"god": "04   ·   Vị thần thứ năm",
	"loop": "05   ·   Lại một lần nữa",
	"true": "06   ·   Người cuối cùng qua cổng",
	"secret": "07   ·   Một chương mới",
}


static func history(flags: Dictionary) -> Array:
	var result := []
	var saved: Variant = flags.get(HISTORY, [])
	if saved is Array:
		for key in TITLES:
			if key in saved:
				result.append(key)
	return result


static func plus_available(flags: Dictionary) -> bool:
	var seen := history(flags)
	return "loop" in seen or "true" in seen


static func count(route: Dictionary, answer: String) -> int:
	var total := 0
	for key in SEALS:
		if route.get(key) == answer:
			total += 1
	return total


static func rescued(flags: Dictionary) -> bool:
	return flags.get("b3_prisoner_rescue", {}).get("phase") == "complete"


static func fifth_page(flags: Dictionary) -> bool:
	var route: Dictionary = flags.get(ROUTE, {})
	return flags.get(PLUS, false) and "true" in history(flags) and rescued(flags) \
		and route.get("bread") == "share" and count(route, "memory") == 4


static func next_event(flags: Dictionary) -> String:
	var route: Dictionary = flags.get(ROUTE, {})
	if route.has("ending"):
		return "" if route.get("read", false) else "epilogue"
	# A legacy save past the confession already committed to the duel.
	if flags.get("scribe_defeated", false):
		return "judgment"
	if flags.get("story_book_betrayal", false):
		return ""
	if not flags.get("story_garden_first_arrival_seen", false):
		return "garden_arrival"
	if flags.get("orbit_boss_defeated", false) and not flags.get("story_orbit_ending", false):
		return "orbit_ending"
	if flags.get("void_defeated", false) and not flags.get("story_void_release", false):
		return "void_release"
	for key in SEALS:
		if flags.get(SEALS[key], false) and not route.has(key):
			return key
	if flags.get("void_defeated", false):
		return "book_betrayal"
	if flags.get("orbit_boss_defeated", false) and not flags.get("story_void_call", false):
		return "void_call"
	return ""


static func choices(event: String, flags: Dictionary) -> Dictionary:
	var route: Dictionary = flags.get(ROUTE, {})
	match event:
		"garden_arrival":
			return {"share":"Chia nửa ổ bánh với Cổ Thư", "keep":"Để dành cho đường về"}
		"time", "space", "gravity", "void":
			var actions := {"memory": {
				"time":"Đợi đứa trẻ đi hết cây cầu",
				"space":"Đón người cuối cùng ở bến",
				"gravity":"Giữ mẩu phấn để Orbit buông tay",
				"void":"Tìm lại tên người mặc giáp",
			}[event]}
			if event == "space":
				actions["rift"] = "Dò vết nứt về rừng bằng cổng của Astral"
			actions["power"] = "Ép dấu ấn truyền thêm thần lực"
			return actions
		"book_betrayal":
			var actions := {"fight":"Từ chối và đối mặt Cổ Thư", "guardian":"Ở lại thay những người đã ký"}
			if route.get("space") == "rift":
				actions["home"] = "Mở lối về rừng một mình"
			return actions
		"judgment":
			var actions := {"forgive":"Tha thứ và cùng tìm cách khép vết rách", "broken":"Thiêu hủy Cổ Thư"}
			if count(route, "power") >= 2:
				actions["god"] = "Hấp thụ cả bốn thần lực"
			return actions
		"name":
			return {"name":"Viết tên cậu vào trang trắng", "leave":"Để cậu yên nghỉ"}
	return {}


static func forgive(flags: Dictionary) -> String:
	if count(flags.get(ROUTE, {}), "memory") < 4:
		return "loop"
	return "name" if fifth_page(flags) else "true"
