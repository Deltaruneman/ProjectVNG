@tool
extends DialogicPortrait
## Keep the legacy timeline identity while displaying the current Player form.
const VISUALS := preload("res://ui/the_unknow_visuals.gd")
var _atlas: AtlasTexture

func _update_portrait(passed_character: DialogicCharacter, passed_portrait: String) -> void:
	apply_character_and_portrait(passed_character, passed_portrait)
	if _atlas == null:
		_atlas = VISUALS.portrait_texture()
		$Portrait.texture = _atlas
		$Portrait.position = Vector2(-24, -48)
		set_meta("texture_holder_node", $Portrait)
	_refresh()

func _process(_delta: float) -> void:
	if _atlas != null and not Engine.is_editor_hint():
		_refresh()

func _refresh() -> void:
	var texture := VISUALS.DEFAULT if Engine.is_editor_hint() else VISUALS.current_sheet()
	if _atlas.atlas != texture:
		_atlas.atlas = texture
