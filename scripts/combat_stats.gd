extends RefCounted
## Combat and saves retain normalized units; all HP/damage UI shares this conversion.
const DISPLAY_SCALE := 10.0

static func amount(value: float) -> float:
	return value * DISPLAY_SCALE

static func whole(value: float) -> int:
	# Remove floating-point noise at half points before rounding to displayed HP.
	return roundi(snappedf(amount(value), 0.000001))

static func damage(value: float) -> float:
	# A positive hit that gets through protection still costs at least one HP.
	return maxi(1, whole(value)) / DISPLAY_SCALE if value > 0.0 else value

static func text(value: float) -> String:
	return str(whole(value))
