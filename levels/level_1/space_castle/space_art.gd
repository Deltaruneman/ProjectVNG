extends RefCounted
const SHEET := preload("space.png")
const CUTS := {
	"spire": Rect2(46, 304, 227, 313), "arch": Rect2(309, 312, 325, 305),
	"crystal": Rect2(670, 309, 231, 310), "banner": Rect2(986, 308, 220, 309),
	"blue": Rect2(40, 629, 239, 304), "pink": Rect2(354, 627, 230, 303),
	"orb": Rect2(672, 672, 224, 230), "star": Rect2(937, 634, 316, 286),
	"seal": Rect2(10, 940, 297, 292), "isle": Rect2(314, 938, 299, 312),
	"planet": Rect2(614, 960, 338, 254), "treasure": Rect2(953, 968, 296, 243)
}


static func frames(sheet: Texture2D, cuts: Array) -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []
	for cut: Rect2 in cuts:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = cut
		frame.filter_clip = true
		result.append(frame)
	return result


static func paint(sprite: Sprite3D, key: String, width: float) -> void:
	var tex := AtlasTexture.new()
	tex.atlas = SHEET
	tex.region = CUTS[key]
	tex.filter_clip = true
	sprite.texture = tex
	sprite.pixel_size = width / tex.get_width()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func prop(parent: Node3D, key: String, at: Vector3, width: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	paint(sprite, key, width)
	sprite.name = key.capitalize()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.offset.y = sprite.texture.get_height() * 0.5
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.modulate = Color(0.80, 0.78, 0.86)
	sprite.position = at
	parent.add_child(sprite)
	return sprite


static func portal(parent: Node3D, at: Vector3, pink: bool, width := 2.15) -> Sprite3D:
	var ring := prop(parent, "pink" if pink else "blue", at, width)
	var pulse := ring.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(ring, "modulate", Color(1.4, 1.25, 1.4), 0.58)
	pulse.tween_property(ring, "modulate", Color.WHITE, 0.58)
	return ring


static func mark(parent: Node3D, at: Vector3, size: Vector2, round_mark: bool, angle := 0.0) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	var shape := 0 if round_mark else (4 if size.y < 0.5 else 3)
	tile.mesh = preload("res://scenes/enemies/castle/boss_telegraph.gd").surface(size,shape,Color("ff4157"))
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tile)
	tile.position = at + Vector3.UP * 0.055
	tile.rotation.y = angle
	return tile
