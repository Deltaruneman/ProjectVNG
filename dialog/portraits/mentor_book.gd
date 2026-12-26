@tool
extends DialogicPortrait
## Keep the portrait, the floating companion and the cinematics on the same atlas.
const SHEET := preload("res://levels/level_1/space_castle/book_hinge.png")
# All poses share a spine. The first two angles are only used on entry/exit.
const OPEN := [0, 1, 2, 3, 4, 5, 6, 7]
const FLAP := [7, 7, 6, 5, 4, 3, 2, 2, 3, 4, 5, 6]
const FLAP_FPS := 15.0
const SPEAK := [12,13,14,15,14,13]
var _poses := frames()
var _elapsed := 0.0


static func flight_pose(seconds: float) -> int:
	return FLAP[int(seconds * FLAP_FPS) % FLAP.size()]


static func lift(seconds: float) -> float:
	# The spine reaches its high point just after the covers spread.
	return cos((seconds * FLAP_FPS - 1.6) * TAU / FLAP.size())


static func frames() -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []
	var size := SHEET.get_size() / 4.0
	for row in 4:
		for column in 4:
			var frame := AtlasTexture.new()
			frame.atlas = SHEET
			frame.region = Rect2(Vector2(column, row) * size, size)
			frame.filter_clip = true
			result.append(frame)
	return result


func _update_portrait(speaker: DialogicCharacter, expression: String) -> void:
	apply_character_and_portrait(speaker, expression)
	_elapsed = 0.0
	$Portrait.texture = _poses[14]
	set_meta("texture_holder_node", $Portrait)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_elapsed += delta
	var pose: int = SPEAK[int(_elapsed * 6) % SPEAK.size()]
	if _elapsed < 0.48:
		pose = 8 + int(_elapsed / 0.12)
	$Portrait.texture = _poses[pose]
