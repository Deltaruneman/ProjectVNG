extends Node3D
## Presentation only. Reward identity, rolls and pending drops stay in FloorClearChest.
@onready var lid: Node3D = $Model.find_child("chest_gold_lid", true, false)

func set_open(progress: float) -> void:
	if lid != null: lid.rotation.x = -deg_to_rad(105) * clampf(progress, 0, 1)
	$Glow.light_energy = lerpf(0.18, 0.7, progress)

func play_open() -> void:
	$OpenSound.play()
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(set_open, 0.0, 1.0, 0.45)
