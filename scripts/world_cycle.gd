extends RefCounted
## Active-game time only: one day/night cycle is exactly300seconds.
const KEY := "world_cycle_v1"
const PHASE_SECONDS := 150.0
const CYCLE_SECONDS := 300.0
static func read(flags: Dictionary) -> Dictionary:
	var raw: Variant = flags.get(KEY, {})
	var data: Dictionary = raw.duplicate(true) if raw is Dictionary else {}
	var elapsed: Variant = data.get("elapsed", PHASE_SECONDS if data.get("night", false) == true else 0.0)
	var seconds := float(elapsed) if elapsed is float or elapsed is int else 0.0
	data["elapsed"] = fposmod(seconds, CYCLE_SECONDS) if is_finite(seconds) else 0.0
	data["night"] = float(data.elapsed) >= PHASE_SECONDS
	data["phase_index"] = maxi(0, int(data.get("phase_index", 0)))
	data.erase("rooms")
	data.erase("pending")
	if not data.get("cleared") is Array:
		data["cleared"] = []
	if not data.get("chest_phases") is Dictionary:
		data["chest_phases"] = {}
	return data
static func advance(data: Dictionary, delta: float) -> bool:
	if not is_finite(delta) or delta <= 0.0:
		return false
	var before := float(data.elapsed)
	var total := before + delta
	var crossed := int(floor(total / PHASE_SECONDS)) - int(floor(before / PHASE_SECONDS))
	data.elapsed = fposmod(total, CYCLE_SECONDS)
	data.night = float(data.elapsed) >= PHASE_SECONDS
	data.phase_index = int(data.phase_index) + crossed
	return crossed > 0
static func remaining(data: Dictionary) -> float:
	return PHASE_SECONDS - fposmod(float(data.elapsed), PHASE_SECONDS)
static func flip(data: Dictionary) -> Dictionary:
	var next := data.duplicate(true)
	next.elapsed = 0.0 if bool(data.night) else PHASE_SECONDS
	next.night = not bool(data.night)
	next.phase_index = int(data.phase_index) + 1
	return next
static func clear_room(data: Dictionary, room_id: String) -> bool:
	if room_id.is_empty() or data.cleared.has(room_id):
		return false
	data.cleared.append(room_id)
	return true
