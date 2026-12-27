extends RefCounted
## Instance-only Basement regular-wave balance. Never edit shared mob or boss resources.
const BOSS_CATALOG := preload("res://scripts/boss_catalog.gd")
const HEALTH_MULTIPLIER := 0.6
const DAMAGE_MULTIPLIER := 0.8
const BASELINE_META := &"basement_mob_baseline"
const STAGES := [
	"res://levels/level_1/basement_1.tscn",
	"res://levels/level_1/basement_2.tscn",
	"res://levels/level_1/basement_3.tscn",
]
const REGULAR_MOBS := [
	"res://scenes/enemies/skeleton/skeleton_warrior.tscn",
	"res://scenes/enemies/skeleton/skeleton_mage.tscn",
	"res://scenes/enemies/skeleton/skeleton_grandwarrior.tscn",
	"res://scenes/enemies/skeleton/skeleton_grandmage.tscn",
	"res://scenes/enemies/arcane/evil_wizard_1.tscn",
	"res://scenes/enemies/arcane/evil_wizard_2.tscn",
	"res://scenes/enemies/arcane/wizard_grandlunar.tscn",
]

static func apply(actor: Node, stage_path: String) -> bool:
	if stage_path not in STAGES or actor.scene_file_path not in REGULAR_MOBS:
		return false
	if BOSS_CATALOG.is_boss(actor) or actor.is_in_group("mini_bosses") or actor.has_meta(BASELINE_META):
		return false
	actor.set_meta(BASELINE_META, {"health": float(actor.get("max_health")), "damage": float(actor.get("attack_damage"))})
	actor.set("max_health", float(actor.get("max_health")) * HEALTH_MULTIPLIER)
	actor.set("attack_damage", float(actor.get("attack_damage")) * DAMAGE_MULTIPLIER)
	return true

static func unscaled_health(actor: Node) -> float:
	var baseline: Dictionary = actor.get_meta(BASELINE_META, {})
	return float(baseline.get("health", actor.get("max_health")))

static func phase_health(actor: Node, maximum: float) -> float:
	return maximum * HEALTH_MULTIPLIER if actor.has_meta(BASELINE_META) else maximum
