extends RefCounted
## Pixel rectangles in the original sheets. Align upright art on the bottom edge.
const GROUNDS := preload("grounds.png")
const LANDMARKS := preload("landmarks.png")
const ARCHITECTURE := preload("architecture.png")
const PROPS := preload("props.png")
const HORIZONS := preload("horizons.png")
const DETAILS := preload("details.png")
const RIM := preload("rim.png")
const BANK := [
	Rect2(6,44,300,265), Rect2(320,82,293,228), Rect2(644,94,268,213), Rect2(963,50,260,259),
	Rect2(11,370,285,235), Rect2(323,393,294,215), Rect2(640,397,287,214), Rect2(951,368,295,244),
	Rect2(12,666,296,245), Rect2(335,660,263,257), Rect2(640,649,277,265), Rect2(954,667,288,237),
	Rect2(2,979,299,245), Rect2(320,963,292,255), Rect2(631,993,293,227), Rect2(945,1040,312,184)
]

enum Zone { BASEMENT, GARDEN, CASTLE, SUMMIT }
const ZONES := {
	"basement_1.tscn": Zone.BASEMENT, "basement_2.tscn": Zone.BASEMENT,
	"basement_3.tscn": Zone.BASEMENT, "garden.tscn": Zone.GARDEN,
	"castle.tscn": Zone.CASTLE, "castle_b2.tscn": Zone.CASTLE,
	"castle_summit.tscn": Zone.SUMMIT,
}
const EXTRA := {
	"chair": Rect2(67,47,184,248), "stool": Rect2(373,94,194,183),
	"weapons": Rect2(671,53,224,236), "torch": Rect2(1001,31,182,244),
	"hedge": Rect2(37,381,241,198), "wagon": Rect2(330,370,281,229),
	"fence": Rect2(658,384,252,207), "stones": Rect2(970,364,247,227),
	"open_chest": Rect2(36,665,242,246), "feast": Rect2(309,675,323,230),
	"barrels": Rect2(691,656,188,261), "crates": Rect2(963,662,269,246),
	"rubble": Rect2(24,1028,269,191), "ivy_portal": Rect2(332,957,276,273),
	"battlement": Rect2(657,1014,253,209), "lectern": Rect2(986,963,223,271)
}
# Summit repeats between tile centers so the gold intersections stay whole.
const FLOORS := [
	Rect2(1, 1, 625, 625), Rect2(628, 1, 625, 625),
	Rect2(1, 628, 625, 625), Rect2(705, 707, 470, 468)
]
const WALLS := [
	[Rect2(64,89,418,182), Rect2(559,89,418,182), Rect2(1074,86,404,185)],
	[Rect2(59,340,429,172), Rect2(553,334,429,178), Rect2(1071,332,408,181)],
	[Rect2(56,581,432,179), Rect2(552,581,431,179), Rect2(1063,574,422,188)],
	[Rect2(53,830,438,163), Rect2(551,830,433,163), Rect2(1064,824,416,169)]
]
const FEATURES := {
	"portcullis": Rect2(38,47,238,234), "pillar": Rect2(386,43,171,246),
	"brazier": Rect2(700,39,163,248), "chest": Rect2(986,79,222,199),
	"bower": Rect2(17,349,274,250), "apple": Rect2(350,345,248,260),
	"cauldron": Rect2(693,354,183,245), "harvest": Rect2(987,379,229,220),
	"doors": Rect2(29,654,256,255), "column": Rect2(399,656,147,255),
	"banner": Rect2(668,669,232,237), "throne": Rect2(993,645,208,267),
	"portal": Rect2(39,972,238,256), "obelisk": Rect2(386,970,170,258),
	"armillary": Rect2(672,973,215,255), "crystal": Rect2(998,979,199,245),
}
const ITEMS := {
	"barrel": Rect2(50,44,213,251), "crate": Rect2(359,46,222,243),
	"desk": Rect2(647,37,272,252), "bed": Rect2(972,45,250,243),
	"checkpoint": Rect2(32,344,249,264), "book": Rect2(338,386,264,166),
	"dummy": Rect2(683,335,201,276), "shelf": Rect2(978,335,241,274),
	"flowers": Rect2(46,663,219,259), "well": Rect2(339,641,269,285),
	"plot": Rect2(653,677,261,228), "stall": Rect2(957,653,280,267),
	"clock": Rect2(77,953,161,282), "candles": Rect2(378,957,183,278),
	"rug": Rect2(647,998,271,199), "hourglass": Rect2(1009,965,177,269),
}

static func region(sheet: Texture2D, rect: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = sheet
	result.region = rect
	result.filter_clip = true
	return result

static func prop(key: String) -> AtlasTexture:
	if EXTRA.has(key):
		return region(DETAILS, EXTRA[key])
	if FEATURES.has(key):
		return region(LANDMARKS, FEATURES[key])
	return region(PROPS, ITEMS[key])
