extends "res://scenes/enemies/skeleton/skeleton_bullet.gd"
## Preserve native reflect/melee/wall contacts; bound travel in pausable game time.
var _age := 0.0
func _ready() -> void:
	$HitArea3D.hitted.connect(_on_hitted)
	body_entered.connect(_on_body_entered)
func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:_consume()

func parry_from_player(player: Node3D) -> void:
	var was_reflected := _reflected
	super.parry_from_player(player)
	# Give a successful return its own bounded trip, even at maximum forward range.
	if _reflected and not was_reflected:_age=0.0
