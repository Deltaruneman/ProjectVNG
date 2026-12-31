@tool
extends DialogicPortrait
## Keep the legacy timeline identity while displaying the current Player form.
const Faces := preload("story_faces.gd")
const Story := preload("../chapter_script.gd")
var _element := ""
var _tier := 0
var _line := ""

func _update_portrait(passed_character: DialogicCharacter, passed_portrait: String) -> void:
	apply_character_and_portrait(passed_character, passed_portrait)
	set_meta("texture_holder_node", $Portrait)
	$Portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_refresh(true)


func _process(_delta: float) -> void:
	# Save restoration can replace Player without emitting skill_progress_changed.
	if character and not Engine.is_editor_hint():
		_refresh(false)


func _expression(text: String) -> Story.Mood:
	# Several legacy timelines reuse lines from the chapter scripts.
	for rows: Array in Story.SCENES.values():
		for cue: Array in rows:
			if cue[1] == Story.GIRL and cue[2] == text:
				return cue[4] if cue.size() > 4 else Story.Mood.CALM
	return Story.Mood.SURPRISED if text.ends_with("!") else Story.Mood.CALM


func _refresh(force: bool) -> void:
	if not Engine.is_editor_hint():
		var tier := GameManager.weapon_evolution_tier()
		var text: String = Dialogic.Text.dialog_text_parsed
		if not force and _element == GameManager.weapon_form and _tier == tier and _line == text:
			return
		_element = GameManager.weapon_form
		_tier = tier
		_line = text
	var image := Faces.portrait(Story.GIRL, _expression(_line.strip_edges()), _element, _tier)
	$Portrait.texture = image
	$Portrait.position = -image.get_size() * Vector2(0.5, 1.0)
