extends RefCounted
## Read-only UI projection of the existing Player appearance rules.
const DISPLAY_NAME := "The Unknown"
const DEFAULT := preload("res://assets/characters/elemental/default_tier1_v2.png")
const APPEARANCE := preload("res://scenes/player/elemental_appearance.gd")
const IDLE_ROWS := [4, 31, 32, 5, 33, 34]
const ELEMENTS := ["fire", "ice", "lightning", "wind"]
const NAMES := {"": "Nguyên bản", "fire": "Lửa", "ice": "Băng", "lightning": "Sét", "wind": "Gió"}

static func sheet(element: String, tier: int) -> Texture2D:
	if tier <= 0 or not APPEARANCE.SHEETS.has(element):
		return DEFAULT
	return APPEARANCE.SHEETS[element][clampi(tier, 1, 2) - 1]

static func current_sheet() -> Texture2D:
	return sheet(GameManager.weapon_form, GameManager.weapon_evolution_tier())

static func idle_region(elapsed: float) -> Rect2:
	return Rect2(0, int(IDLE_ROWS[int(elapsed / 0.1) % IDLE_ROWS.size()]) * 64, 64, 64)

static func portrait_texture() -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = DEFAULT if Engine.is_editor_hint() else current_sheet()
	# Fixed frontal crop preserves head/particles across all supplied forms.
	atlas.region = Rect2(8, 4 * 64 + 8, 48, 48)
	return atlas
