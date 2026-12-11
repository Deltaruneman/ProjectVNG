extends RefCounted
## Shared presentation only; durations/effects remain owned by Player and the native HUD.
const TEXTURES := {
	"mark_wind": preload("res://assets/ui/element_status_v1/mark_wind.png"),
	"mark_fire": preload("res://assets/ui/element_status_v1/mark_fire.png"),
	"mark_ice": preload("res://assets/ui/element_status_v1/mark_ice.png"),
	"mark_lightning": preload("res://assets/ui/element_status_v1/mark_lightning.png"),
	"buff_attack": preload("res://assets/ui/element_status_v1/buff_attack.png"),
	"buff_speed": preload("res://assets/ui/element_status_v1/buff_speed.png"),
	"buff_ice_shield": preload("res://assets/ui/element_status_v1/buff_ice_shield.png"),
	"buff_protection": preload("res://assets/ui/element_status_v1/buff_protection.png"),
	"buff_strength": preload("res://assets/ui/element_status_v1/buff_strength.png"),
	"effect_healing": preload("res://assets/ui/element_status_v1/effect_healing.png"),
	"debuff_poison": preload("res://assets/ui/element_status_v1/debuff_poison.png"),
}

static func mark(form: String) -> Texture2D:
	return TEXTURES.get("mark_" + form) as Texture2D

static func skill(kind: String) -> Texture2D:
	return TEXTURES.get({"attack": "buff_attack", "speed": "buff_speed", "shield": "buff_ice_shield", "lava_sparks": "mark_fire"}.get(kind, "")) as Texture2D

static func potion(definition: String) -> Texture2D:
	return TEXTURES.get({"protection_potion": "buff_protection", "strength_potion": "buff_strength", "venom_potion": "debuff_poison", "healing_potion": "effect_healing"}.get(definition, "")) as Texture2D
