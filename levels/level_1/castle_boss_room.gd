extends "res://levels/objects/room/basement_room.gd"

## The authored Castle boss keeps its own story and chest. Its chamber opens
## only after both the native finite waves and that existing boss are defeated.
@export var boss: EnemyCharacter
var _waves_finished := false

func _ready() -> void:
	if is_instance_valid(boss):
		boss.defeated.connect(_on_boss_defeated)
	super._ready()

func _on_waves_completed() -> void:
	_waves_finished = true
	if not is_instance_valid(boss) or boss.health <= 0.0:
		super._on_waves_completed()

func _on_boss_defeated() -> void:
	if _waves_finished:
		super._on_waves_completed()
