extends "res://levels/level_1/basement_expansion/hidden_passage.gd"

const GateVisual := preload("res://levels/level_1/kaykit_gate_visual.gd")

@export var ossuary: BasementRoom
var _gate_visual: GateVisual


func _ready() -> void:
	super._ready()
	_gate_visual = GateVisual.new()
	add_child(_gate_visual)
	_gate_visual.build(6.0)
	$Doorway.visible = opened
	_prompt.text = "F: Mở cổng Vault"
	_clue.text = "Có vẻ cánh cổng này có thể mở được"
	if not opened and GameManager.is_door_unlocked(required_clear_flag):
		_show_gate(false)
	ossuary.cleared.connect(_show_gate.bind(true))


func _show_gate(animated: bool) -> void:
	if opened:
		return
	$ConcealedWall.clear()
	$LightLeak.hide()
	$Doorway.show()
	_gate_visual.set_barred(true, animated)


func _apply_open() -> void:
	super._apply_open()
	$Doorway.show()
	if is_instance_valid(_gate_visual):
		_gate_visual.set_barred(false, true)
