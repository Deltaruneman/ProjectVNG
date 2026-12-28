extends RefCounted
## Only the Garden portal starts this route. B1 also needs the B2 Slime. Keep the original room key for saves.
const FIRST := "res://levels/level_1/basement_2.tscn"


static func unlocked() -> bool:
	return GameManager.is_door_unlocked("orbit_boss_defeated")


static func opened(floor_number: int) -> bool:
	return unlocked() and GameManager.flags.get("story_void_descent", false) \
		and (floor_number == 2 or GameManager.is_door_unlocked("b2_secret_warden_clear"))
