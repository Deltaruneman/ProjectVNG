extends "res://levels/objects/automatic_stairs.gd"

## The Area extends beyond the physical foot gate; F must not bypass that gate.
const BOSS_CLEAR_FLAG := "castle_executioner_defeated"


func _someone_can_interact() -> bool:
	return GameManager.is_door_unlocked(BOSS_CLEAR_FLAG) and super._someone_can_interact()


func _climb() -> void:
	if GameManager.is_door_unlocked(BOSS_CLEAR_FLAG):
		super._climb()
