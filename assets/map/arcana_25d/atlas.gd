extends RefCounted
## Pixel rectangles in the original sheets. Align upright art on the bottom edge.
const GROUNDS := preload("grounds.png")
const LANDMARKS := preload("landmarks.png")
const ARCHITECTURE := preload("architecture.png")
const PROPS := preload("props.png")
const HORIZONS := preload("horizons.png")
const DETAILS := preload("details.png")
const RIM := preload("rim.png")
const MEDIEVAL := preload("medieval_props.png")
const GARDEN_GROUND := preload("garden_ground.png")
const GARDEN_GROUND_RECT := Rect2(0, 0, 625, 625)
const GARDEN_RIM := preload("garden_rim.png")
const GARDEN_BANK := [
	Rect2(6,44,300,265), Rect2(320,82,293,228), Rect2(644,94,268,213), Rect2(963,50,260,259),
	Rect2(11,370,285,235), Rect2(323,393,294,215), Rect2(640,397,287,214), Rect2(951,368,295,244),
	Rect2(12,666,296,245), Rect2(335,660,263,257), Rect2(640,649,277,265), Rect2(954,667,288,237),
	Rect2(2,979,299,245), Rect2(320,963,292,255), Rect2(631,993,293,227), Rect2(945,1040,312,184)
]
const BANK := [
	Rect2(44,58,163,159), Rect2(321,52,129,166), Rect2(558,51,165,167), Rect2(811,67,171,151),
	Rect2(38,344,181,116), Rect2(290,340,186,123), Rect2(545,323,186,142), Rect2(801,316,188,149),
	Rect2(43,563,171,162), Rect2(310,607,148,116), Rect2(569,565,142,163), Rect2(804,553,183,173),
	Rect2(45,807,170,179), Rect2(291,828,188,153), Rect2(552,845,176,125), Rect2(822,815,146,166)
]
const MEDIEVAL_PROPS := {
	"gibbet": Rect2(61,26,122,209), "gargoyle": Rect2(310,36,148,199),
	"gothic_candelabra": Rect2(598,35,83,201), "war_banner": Rect2(832,24,128,212),
	"armor_stand": Rect2(77,284,101,206), "sarcophagus": Rect2(326,286,115,203),
	"dead_tree": Rect2(539,283,201,208), "ruined_arch": Rect2(793,284,206,207),
	"weapon_rack": Rect2(49,542,158,205), "cursed_well": Rect2(307,542,171,205),
	"iron_brazier": Rect2(597,582,86,166), "dark_stall": Rect2(803,542,186,205),
	"signpost": Rect2(57,796,142,202), "reliquary": Rect2(327,828,114,171),
	"iron_fence": Rect2(538,871,204,128), "chained_column": Rect2(857,795,78,204),
}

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
# Four seamless dark medieval quadrants in grounds.png (1024x1024).
const FLOORS := [
	Rect2(2, 2, 508, 508), Rect2(514, 2, 508, 508),
	Rect2(2, 514, 508, 508), Rect2(514, 514, 508, 508)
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
	if MEDIEVAL_PROPS.has(key):
		return region(MEDIEVAL, MEDIEVAL_PROPS[key])
	if EXTRA.has(key):
		return region(DETAILS, EXTRA[key])
	if FEATURES.has(key):
		return region(LANDMARKS, FEATURES[key])
	return region(PROPS, ITEMS[key])
