@tool
extends RefCounted
## Each costume uses two rows of three expressions, in chapter_script.Mood order.
const Story := preload("../chapter_script.gd")
const Mood := Story.Mood
const BASE_PATH := "res://dialog/vn/base_faces.png"
const BOOK_PATH := "res://dialog/vn/book_faces.png"
const ELEMENT_PATHS := {
	"fire": "res://dialog/vn/fire_faces.png",
	"ice": "res://dialog/vn/ice_faces.png",
	"lightning": "res://dialog/vn/lightning_faces.png",
	"wind": "res://dialog/vn/wind_faces.png",
}


static func portrait(speaker: String, mood: int, element: String, tier: int) -> AtlasTexture:
	var path := BASE_PATH
	var row := 0
	if speaker == Story.BOOK:
		path = BOOK_PATH
	elif speaker != Story.GIRL:
		return null
	elif tier > 0 and ELEMENT_PATHS.has(element):
		path = ELEMENT_PATHS[element]
		if tier >= 2:
			row = 2
	var sheet := load(path) as Texture2D
	if sheet == null:
		return null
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
