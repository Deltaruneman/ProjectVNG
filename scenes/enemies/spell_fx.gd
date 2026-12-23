extends RefCounted
## PixelFX exports at 30 fps (burst/charge) or 16 fps (orb/clock). Each row describes the atlas, frame grid, count,
## floor pivot and displacement from the floor pivot to the luminous centre.
const BURST := 0
const ORB := 1
const CHARGE := 2
const CLOCK := 3
const SHEETS := [
	[preload("res://assets/effects/pixelfx/arcane/mana-burst/mana-burst.png"), 7, 8, 55, Vector2(104,124), Vector2(0,-47)],
	[preload("res://assets/effects/pixelfx/arcane/arcane-orb/arcane-orb.png"), 6, 7, 38, Vector2(68,104), Vector2(0,-54)],
	[preload("res://assets/effects/pixelfx/arcane/spell-charge/spell-charge.png"), 6, 8, 48, Vector2(44,80), Vector2(16,-23)],
	[preload("res://assets/effects/pixelfx/arcane/time-stop/time-stop.png"), 7, 9, 59, Vector2(98,118), Vector2(0,-42)]
]
static var clips: Dictionary = {}


static func _frames(id: int) -> SpriteFrames:
	if clips.has(id):
		return clips[id]
	var row: Array = SHEETS[id]
	var sheet: Texture2D = row[0]
	var size := sheet.get_size() / Vector2(row[1], row[2])
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 30 if id == CHARGE or id == BURST else 16)
	frames.set_animation_loop(&"default", id == ORB or id == CHARGE)
	for i in row[3]:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(Vector2(i % row[1], floorf(float(i) / row[1])) * size, size)
		frame.filter_clip = true
		frames.add_frame(&"default", frame)
	clips[id] = frames
	return frames


static func play(parent: Node3D, id: int, at: Vector3, width: float, color := Color.WHITE, duration := 0.0) -> AnimatedSprite3D:
	var sprite := AnimatedSprite3D.new()
	sprite.sprite_frames = _frames(id)
	var row: Array = SHEETS[id]
	var size := sprite.sprite_frames.get_frame_texture(&"default", 0).get_size()
	sprite.pixel_size = width / size.x
	sprite.offset = (size * 0.5 - row[4] - row[5]) * Vector2(1,-1)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.modulate = Color(color.r * 1.6, color.g * 1.55, color.b * 1.24, color.a)
	parent.add_child(sprite)
	sprite.global_position = at
	if id == BURST or id == CLOCK:
		sprite.animation_finished.connect(sprite.queue_free)
		if duration > 0:
			sprite.speed_scale = row[3] / (sprite.sprite_frames.get_animation_speed(&"default") * duration)
	elif duration > 0:
		var fade := sprite.create_tween()
		fade.tween_interval(duration * 0.8)
		fade.tween_property(sprite, "modulate:a", 0.0, duration * 0.2)
		fade.tween_callback(sprite.queue_free)
	sprite.play()
	return sprite


static func burst(parent: Node3D, at: Vector3, width: float, tint: Color) -> void:
	var pulse := play(parent, BURST, at, width, tint, 0.76)
	pulse.frame = 10
	pulse.top_level = true
