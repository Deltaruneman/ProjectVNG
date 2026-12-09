extends RefCounted
## Persistent quest steps. All item mutations are synchronous and saved with the stage.
const FLAG := "b3_prisoner_rescue"
const BOSS_FLAG := "bsm3_boss"
const FARM := "garden_farm_v1"
const CROPS := ["broccoli", "cucumber", "spinach", "pineapple"]
const KEY := "dark_fairy_cell_key"
const POTION := "healing_potion"
const REWARD := "blood_rune"
const SUPPLIES := "1 Bình hồi phục + 2 nông sản bất kỳ từ Garden"


static func state() -> Dictionary:
	return GameManager.flags.get(FLAG, {})


static func phase() -> String:
	return str(state().get("phase", ""))


static func discover() -> void:
	if phase().is_empty():
		_advance("locked")
		GameManager.save_game()


static func key_pending() -> bool:
	return phase() in ["", "locked"] and GameManager.is_door_unlocked(BOSS_FLAG)


static func record_landing(at: Vector3) -> void:
	var data := state()
	data["key_landing"] = [at.x, at.y, at.z]
	GameManager.flags[FLAG] = data
	GameManager.save_game()


static func saved_landing(fallback: Vector3) -> Vector3:
	var coords: Array = state().get("key_landing", [])
	if coords.size() == 3:
		return Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
	return fallback


static func collect_key() -> bool:
	if not key_pending() or GameManager.has_checkpoint_conflict():
		return false
	var uid := GameManager.inventory.grant(KEY)
	if uid.is_empty():
		return false
	_advance("key")
	GameManager.commit_rescue_inventory(uid, "", {})
	return true


static func unlock() -> bool:
	if phase() != "key" or GameManager.has_checkpoint_conflict():
		return false
	var pack = GameManager.inventory
	if not GameManager.INVENTORY_STATE.take_one(pack.items, pack.equipped, KEY):
		return false
	_advance("supplies")
	GameManager.commit_rescue_inventory("", KEY, {})
	return true


static func donate() -> bool:
	if phase() != "supplies" or GameManager.has_checkpoint_conflict():
		return false
	var items: Dictionary = GameManager.inventory.items
	var farm: Dictionary = GameManager.flags.get(FARM, {})
	var produce: Dictionary = farm.get("produce", {})
	var costs := _produce_cost(produce)
	if costs.is_empty() or _item_count(POTION) < 1:
		return false
	# The catalog is the source of the existing reward. Grant, consume and mark
	# the transaction before publishing any change to UI or writing to disk.
	var uid := GameManager.inventory.grant(REWARD)
	if uid.is_empty():
		return false
	GameManager.INVENTORY_STATE.take_one(items, GameManager.inventory.equipped, POTION)
	for crop: String in costs:
		produce[crop] = int(produce[crop]) - int(costs[crop])
	farm["produce"] = produce
	GameManager.flags[FARM] = farm
	_advance("complete")
	GameManager.commit_rescue_inventory(uid, POTION, costs)
	return true


static func progress_text() -> String:
	match phase():
		"locked":
			return "Nhặt chìa khóa Dark Fairy (F)." if key_pending() else "Hạ Dark Fairy để lấy chìa khóa."
		"key":
			return "Về phòng spawn Basement 3, nhấn F mở lồng."
		"supplies":
			var farm: Dictionary = GameManager.flags.get(FARM, {})
			var produce: Dictionary = farm.get("produce", {})
			var ready := _item_count(POTION) >= 1 and not _produce_cost(produce).is_empty()
			if ready:
				return "Đủ vật phẩm. Về phòng spawn Basement 3, nhấn F trao cho tù nhân."
			return "Trồng, thu hoạch ở Garden rồi về B3. Bình hồi phục %d/1 · Nông sản %d/2." % [
				mini(1, _item_count(POTION)), mini(2, _produce_total(produce))]
		"complete":
			return "Hoàn thành · Đã nhận Bùa xích huyết."
	return ""


static func _advance(next: String) -> void:
	var data := state()
	data["phase"] = next
	GameManager.flags[FLAG] = data


static func _produce_total(produce: Dictionary) -> int:
	var total := 0
	for crop: String in CROPS:
		total += maxi(0, int(produce.get(crop, 0)))
	return total


static func _produce_cost(produce: Dictionary) -> Dictionary:
	var costs := {}
	var left := 2
	for crop: String in CROPS:
		var used := clampi(int(produce.get(crop, 0)), 0, left)
		if used > 0:
			costs[crop] = used
			left -= used
	return costs if left == 0 else {}


static func _item_count(definition: String) -> int:
	var total := 0
	for item: Dictionary in GameManager.inventory.items.values():
		if item.definition == definition:
			total += int(item.count)
	return total
