extends "res://scenes/enemies/crab/barrel.gd"

## A stationary, high-health target for trying player skills in the opening room.
func _ready() -> void:
	movement_enabled = false
	exp_point_drop = 0
	super._ready()


func _physics_process(_delta: float) -> void:
	stop_move()
