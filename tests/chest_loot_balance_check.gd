extends Node

const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")
const CATALOG := preload("res://scripts/item_catalog.gd")
const CHEST_SCRIPT := preload("res://levels/objects/experience_point/floor_clear_chest.gd")
const SAMPLES := 10000
var failures := 0
var checks := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("BasementEconomyTrial"):
		push_error("Run only in an isolated BasementEconomyTrial project.")
		get_tree().quit(2)
		return
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print("PASS " if ok else "FAIL ", label)


func run() -> void:
	SaveSystem.save_path = "user://chest-loot-balance-test.json"
	GameManager.reset()
	GameManager._booted = true
	var chest := CHEST.instantiate()
	for profile in CHEST_SCRIPT.LOOT_PROFILES:
		chest.loot_profile = profile
		chest.chest_id = "basement_b1_practice" if profile == "practice" else "chest_test"
		var seen := {}
		var spec: Dictionary = CHEST_SCRIPT.LOOT_PROFILES[profile]
		var valid := true
		for sample in SAMPLES:
			var roll: Dictionary = chest._roll_reward()
			if roll.items.size() != 1 or roll.gold_amount != spec.gold or roll.exp_drops * 10 != spec.exp:
				valid = false
				break
			var id: String = roll.items[0]
			var slot: String = CATALOG.item(id).get("slot", "")
			if slot.is_empty() or id in ["starter_blade", "blood_rune", "moon_herb"]:
				valid = false
				break
			seen[slot] = int(seen.get(slot, 0)) + 1
		check(valid, "%s each roll has one eligible item and its exact budget" % profile)
		for index in CHEST_SCRIPT.ITEM_SLOTS.size():
			var slot: String = CHEST_SCRIPT.ITEM_SLOTS[index]
			var observed := int(seen.get(slot, 0)) * 100.0 / SAMPLES
			var expected := int(spec.weights[index])
			check(is_zero_approx(observed) if expected == 0 else absf(observed - expected) < 2.0,
				"%s %s observed %.2f%% expected %d%%" % [profile, slot, observed, expected])
	chest.chest_id = "chest_test"
	chest.loot_profile = "wave"
	var cycle: Dictionary = GameManager.cycle_state()
	cycle.chest_phases["chest_test"] = true
	GameManager.flags[GameManager.WORLD_CYCLE.KEY] = cycle
	var night_roll: Dictionary = chest._roll_reward()
	check(night_roll.items.size() == 2 and night_roll.items[1] == "moon_herb", "night herb remains an independent bonus")
	chest.free()

	get_tree().current_scene = null
	var stage := (load("res://levels/level_1/basement_3.tscn") as PackedScene).instantiate() as Stage
	GameManager.flags["story_b3_arrival"] = true
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	await get_tree().process_frame
	await verify_pending(stage, "legacy-test", {"items": ["armor"], "gold_coins": 2, "claimed": index_strings(12)}, 12, 5)
	await verify_pending(stage, "new-test", {"items": ["armor"], "gold_coins": 0, "gold_amount": 2,
		"exp_drops": 7, "claimed": index_strings(8)}, 8, 2)
	print("CHEST_LOOT_RESULT ", checks - failures, "/", checks)
	get_tree().quit(0 if failures == 0 else 1)


func index_strings(count: int) -> Array:
	var values := []
	for index in count:
		values.append(str(index))
	return values


func verify_pending(stage: Stage, id: String, state: Dictionary, index: int, expected_gold: int) -> void:
	var key := "chest_loot:" + id
	GameManager.flags[key] = state
	var before := GameManager.gold
	CHEST_SCRIPT.restore_pending(stage, Vector3.INF, key)
	CHEST_SCRIPT.restore_pending(stage, Vector3.INF, key)
	var drops := get_tree().get_nodes_in_group("chest_drops").filter(func(drop): return drop.reward_key == key)
	check(drops.size() == 1 and drops[0].reward_index == index and drops[0].gold_amount == expected_gold,
		"%s restores one pending coin with original index and value" % id)
	for drop in drops:
		drop._collect(stage.player)
	await get_tree().process_frame
	CHEST_SCRIPT.restore_pending(stage, Vector3.INF, key)
	check(GameManager.gold == before + expected_gold
		and not get_tree().get_nodes_in_group("chest_drops").any(func(drop): return drop.reward_key == key),
		"%s pays once" % id)
