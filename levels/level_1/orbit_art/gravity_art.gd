extends RefCounted
## The same trimmed sprites are used on the map and in the close-up puzzle view.

enum Piece { TILE, SOCKET, PAD, PILLAR, CORE, PLANET, ROCKS, GYROSCOPE, RUINS }

const SHEET := preload("res://levels/level_1/orbit_art/gravity_atlas.png")
const REGIONS := [
	Rect2(51, 29, 322, 320), Rect2(465, 29, 324, 320), Rect2(880, 29, 324, 320),
	Rect2(84, 392, 260, 351), Rect2(462, 417, 330, 312), Rect2(847, 396, 380, 330),
	Rect2(41, 765, 334, 445), Rect2(443, 754, 366, 474), Rect2(851, 760, 373, 456),
]
static var _textures := {}


static func texture(piece: Piece) -> AtlasTexture:
	if not _textures.has(piece):
		var tex := AtlasTexture.new()
		tex.atlas = SHEET
		tex.region = REGIONS[piece]
		tex.filter_clip = true
		_textures[piece] = tex
	return _textures[piece]


static func place(parent: Node3D, piece: Piece, at: Vector3, span: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture(piece)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.position = at
	var size := sprite.texture.get_size()
	sprite.pixel_size = span / maxf(size.x, size.y)
	if piece in [Piece.TILE, Piece.SOCKET, Piece.PAD]:
		sprite.rotation.x = -PI * 0.5
	else:
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(sprite)
	return sprite
