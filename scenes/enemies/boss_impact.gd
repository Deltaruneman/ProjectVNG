extends RefCounted
## One-shot accents for confirmed attack frames, including attacks the player dodged.
## The floor sheets have a 96 px half-width and a visible radius of 86 px.
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const DIAL := "bosses/dial"
const FRACTURE := "bosses/fracture"
const BLOOM := "bosses/bloom"
const COLLAPSE := "bosses/collapse"


static func floor_burst(host: Node3D, motif: String, at: Vector3, radius: float, tint: Color, speed := 1.45) -> void:
	var width := radius * 192.0 / 86.0
	BattleFX.boss_fx(host, motif, at + Vector3.UP * 0.075, width, tint, true, speed)


static func lance(host: Node3D, at: Vector3, width: float, tint: Color) -> void:
	BattleFX.boss_fx(host, "bosses/lance", at + Vector3.UP * 0.08, width, tint, false, 1.8)
