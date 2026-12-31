@tool
extends RefCounted
## Each costume uses two rows of three expressions, in chapter_script.Mood order.
const Story := preload("../chapter_script.gd")
const Mood := Story.Mood
const BASE := preload("../vn/base_faces.png")
const BOOK := preload("../vn/book_faces.png")
const ELEMENTS := {
	"fire": preload("../vn/fire_faces.png"),
	"ice": preload("../vn/ice_faces.png"),
	"lightning": preload("../vn/lightning_faces.png"),
	"wind": preload("../vn/wind_faces.png"),
}


static func portrait(speaker: String, mood: int, element: String, tier: int) -> AtlasTexture:
	var sheet: Texture2D = BASE
	var row := 0
	if speaker == Story.BOOK:
		sheet = BOOK
	elif speaker != Story.GIRL:
		return null
	elif tier > 0 and ELEMENTS.has(element):
		sheet = ELEMENTS[element]
		if tier >= 2:
			row = 2
	if mood < Mood.CALM or mood > Mood.RESOLUTE:
		mood = Mood.CALM
	var size := sheet.get_width() / 3.0
	var image := AtlasTexture.new()
	image.atlas = sheet
	image.region = Rect2((mood % 3) * size, (row + floori(mood / 3.0)) * size, size, size)
	image.filter_clip = true
	return image


static func current(speaker: String, mood: int) -> AtlasTexture:
	if Engine.is_editor_hint():
		return portrait(speaker, mood, "", 0)
	return portrait(speaker, mood, GameManager.weapon_form, GameManager.weapon_evolution_tier())
