extends Node

const Film := preload("res://dialog/chapter_film.gd")
const ARRIVAL_FLAG := "story_garden_first_arrival_seen"


func _process(_delta: float) -> void:
	if GameManager.flags.get(ARRIVAL_FLAG, false):
		set_process(false)
		return
	var stage := get_parent() as Stage
	if GameManager.current_stage != stage or GameManager.is_changing() or get_tree().paused:
		return
	if not stage.player.can_interact() or Dialogic.current_timeline != null:
		return
	set_process(false)
	await Film.new().play(stage, "garden_arrival")
	if is_inside_tree() and not GameManager.is_changing():
		GameManager.flags[ARRIVAL_FLAG] = true
		GameManager.save_game()
