extends RefCounted
## Combat and saves retain normalized units; all HP/damage UI shares this conversion.
const DISPLAY_SCALE := 10.0

static func amount(value: float) -> float:
	return value * DISPLAY_SCALE

static func text(value: float) -> String:
	return ("%.2f" % snappedf(amount(value), 0.01)).trim_suffix("0").trim_suffix("0").trim_suffix(".")
