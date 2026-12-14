extends RefCounted
## Castle instance stats, including bosses/summons; shared resource values stay native.
const MULTIPLIER := 1.2
const BASELINE_META := &"castle_mob_baseline"
const STAGES := [
	"res://levels/level_1/castle.tscn",
	"res://levels/level_1/castle_b2.tscn",
	"res://levels/level_1/castle_summit.tscn",
]

static func apply(actor: Node, stage_path: String) -> bool:
	if stage_path not in STAGES or actor.has_meta(BASELINE_META):
		return false
	actor.set_meta(BASELINE_META, {"health": float(actor.get("max_health")), "damage": float(actor.get("attack_damage"))})
	actor.set("max_health", float(actor.get("max_health")) * MULTIPLIER)
	actor.set("attack_damage", float(actor.get("attack_damage")) * MULTIPLIER)
	return true

static func unscaled_health(actor: Node, fallback: float) -> float:
	var baseline: Dictionary = actor.get_meta(BASELINE_META, {})
	return float(baseline.get("health", fallback))

static func multiplier(actor: Node) -> float:
	return MULTIPLIER if actor.has_meta(BASELINE_META) else 1.0
