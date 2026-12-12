extends RefCounted
## Serializable inventory, kept by GameManager across stage changes.
const CATALOG := preload("res://scripts/item_catalog.gd")
var items: Dictionary = {}
var equipped: Dictionary = {"main": "", "offhand": "", "consumable": "", "armor": "", "charm": ""}
var next_id := 1
# Derived from current skill unlocks by GameManager; never serialized or stored on an item.
var weapon_evolution_tier := 0
var resonance_upgrades: Dictionary = {}

func _init() -> void:
	equip(grant("starter_blade"))

func grant(definition: String, count: int = 1) -> String:
	definition = CATALOG.canonical_id(definition)
	var data := CATALOG.item(definition)
	if data.is_empty() or count <= 0:
		return ""
	if data.slot == "consumable":
		for uid: String in items:
			if items[uid].definition == definition:
				items[uid].count += count
				return uid
	var uid := "item_%d" % next_id
	next_id += 1
	items[uid] = {"definition": definition, "count": count if data.slot == "consumable" else 1}
	return uid

## Remove one unit from either live inventory or serialized checkpoint inventory.
static func take_one(stock: Dictionary, slots: Dictionary, definition: String) -> bool:
	for uid: String in stock:
		var item: Dictionary = stock[uid]
		if item.definition != definition or int(item.count) <= 0:
			continue
		item.count -= 1
		if item.count == 0:
			stock.erase(uid)
			for slot: String in slots:
				if slots[slot] == uid:
					slots[slot] = ""
		return true
	return false


func equip(uid: String) -> bool:
	if not items.has(uid):
		return false
	var slot := str(CATALOG.item(items[uid].definition).get("slot", ""))
	if slot == "offhand" or not equipped.has(slot):
		return false
	equipped[slot] = uid
	return true

func definition_for_slot(slot: String) -> Dictionary:
	var uid := str(equipped.get(slot, ""))
	return CATALOG.item(items[uid].definition, weapon_evolution_tier) if items.has(uid) else {}

func texture_for_slot(slot: String) -> Texture2D:
	return CATALOG.texture(id_for_slot(slot), false, weapon_evolution_tier)

func id_for_slot(slot: String) -> String:
	var uid := str(equipped.get(slot, ""))
	return str(items[uid].definition) if items.has(uid) else ""

func consume_equipped_charm(definition: String) -> bool:
	var uid := str(equipped.get("charm", ""))
	return consume_charm_instance(uid, definition)


func consume_charm_instance(uid: String, definition: String) -> bool:
	if not items.has(uid) or str(items[uid].get("definition", "")) != definition:
		return false
	if str(equipped.get("charm", "")) == uid:
		equipped["charm"] = ""
	items.erase(uid)
	return true

func serialize() -> Dictionary:
	return {"items": items.duplicate(true), "equipped": equipped.duplicate(), "next_id": next_id,
		"resonance_upgrades": resonance_upgrades.duplicate()}

func restore(payload: Variant) -> void:
	items.clear()
	weapon_evolution_tier = 0
	equipped = {"main": "", "offhand": "", "consumable": "", "armor": "", "charm": ""}
	next_id = 1
	resonance_upgrades.clear()
	if not payload is Dictionary or not payload.has("items"):
		equip(grant("starter_blade"))
		return
	var saved: Variant = payload.get("items", {})
	if saved is Dictionary:
		for raw_uid: Variant in saved:
			var uid := str(raw_uid)
			var entry: Variant = saved[raw_uid]
			if not entry is Dictionary or CATALOG.item(str(entry.get("definition", ""))).is_empty():
				continue
			var definition := CATALOG.canonical_id(str(entry.definition))
			var count := maxi(0, int(entry.get("count", 1)))
			if count == 0:
				continue
			items[uid] = {"definition": definition, "count": count if CATALOG.item(definition).slot == "consumable" else 1}
			if uid.begins_with("item_"):
				next_id = maxi(next_id, int(uid.trim_prefix("item_")) + 1)
	var starter_uid := ""
	for uid: String in items:
		if items[uid].definition == "starter_blade":
			starter_uid = uid
			break
	if starter_uid == "":
		starter_uid = grant("starter_blade")
	if payload.get("equipped") is Dictionary:
		for slot: String in equipped:
			var uid := str(payload.equipped.get(slot, ""))
			if items.has(uid) and CATALOG.item(items[uid].definition).slot == slot:
				equipped[slot] = uid
	if equipped.main == "" and starter_uid != "" and not (payload.get("equipped") is Dictionary and payload.equipped.get("main", null) == ""):
		equipped.main = starter_uid
	if payload.get("resonance_upgrades") is Dictionary:
		for element: String in CATALOG.ELEMENTS:
			if payload.resonance_upgrades.get(element, false) == true:
				resonance_upgrades[element] = true
