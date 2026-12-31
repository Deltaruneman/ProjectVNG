extends Node

const EndingRoute := preload("res://dialog/ending_route.gd")
const ROUTE := preload("basement_expansion/void_route.gd")


func _ready() -> void:
	_open_final_gate()
	if ROUTE.unlocked():
		var door := get_node("../Transitions/Door_from_basement")
		door.target_stage = ROUTE.FIRST
		door.target_door = "b2_annex_from_b3"


func _next_chapter() -> String:
	return EndingRoute.RULES.next_event(GameManager.flags)


func _process(_delta: float) -> void:
	var chapter := _next_chapter()
	if chapter.is_empty():
		set_process(false)
		return
	var stage := get_parent() as Stage
	if GameManager.current_stage != stage or GameManager.is_changing() or get_tree().paused:
		return
	if not stage.player.can_interact() or Dialogic.current_timeline != null:
		return
	set_process(false)
	await EndingRoute.new(stage).run(chapter)
	if is_inside_tree() and not GameManager.is_changing():
		_open_final_gate()
		set_process(true)


func _open_final_gate() -> void:
	if not GameManager.flags.get("story_book_betrayal", false) or GameManager.flags.get("scribe_defeated", false):
		return
	var doors := get_node("../Transitions")
	if doors.has_node("Covenant"):
		return
	var gate := preload("res://levels/objects/door/door.tscn").instantiate()
	gate.name = "Covenant"
	gate.position = Vector3(14, 1, 4)
	gate.id = "garden_covenant"
	gate.target_stage = "res://levels/level_1/finale/covenant.tscn"
	gate.show_door_sprite = false
	gate.destination_prompt = "F · Đối mặt Cổ Thư"
	doors.add_child(gate)
	preload("space_castle/space_art.gd").portal(gate, Vector3(0, 0.05, 0.3), true, 3.7, true)
	var label := preload("castle_b2/architecture.gd").sign(gate, Vector3(0, 4.1, 0), "Đài Giao Ước", 32)
	label.modulate = Color("ffdb86")
	var area := gate.get_node("InteractiveArea3D")
	area.body_entered.connect(func(actor):
		if actor is Player: label.hide())
	area.body_exited.connect(func(actor):
		if actor is Player: label.show())
	area.interacted.connect(func():
		if not GameManager.is_changing():
			GameManager.set_checkpoint(get_parent().scene_file_path, "garden_start"))
