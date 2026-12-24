extends Node3D
## Cosmetic companion; the Player owns damage, HP fees and lifetime.
const SHEET := preload("res://assets/effects/fire_god/fire_god_stand.png")
var _player: Player
var _sprite: AnimatedSprite3D
var _punch_time := 0.0
var _elapsed := 0.0
var _aim := Vector3.FORWARD

func _ready() -> void:
	_player = get_parent() as Player
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "FireGodSprite"
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.shaded = false
	_sprite.no_depth_test = false
	_sprite.modulate = Color(1.0, 0.86, 0.73, 0.82)
	var size := SHEET.get_size() / Vector2(4, 2)
	_sprite.pixel_size = 3.6 / size.y
	var frames := SpriteFrames.new()
	for row in 2:
		var animation := "idle" if row == 0 else "punch"
		frames.add_animation(animation)
		frames.set_animation_speed(animation, 7.0 if row == 0 else 16.0)
		frames.set_animation_loop(animation, row == 0)
		for column in 4:
			var texture := AtlasTexture.new()
			texture.atlas = SHEET
			texture.region = Rect2(Vector2(column, row) * size, size)
			frames.add_frame(animation, texture)
	_sprite.sprite_frames = frames
	add_child(_sprite)
	_sprite.play("idle")
	_aim = _player.forward()
	_process(0.0)

func punch(aim: Vector3) -> void:
	_aim = aim
	_punch_time = 0.25
	_sprite.stop()
	_sprite.play("punch")

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		queue_free()
		return
	_elapsed += delta
	_punch_time = maxf(0.0, _punch_time - delta)
	if _punch_time <= 0.0:
		_aim = _player.forward()
		if _sprite.animation != "idle":
			_sprite.play("idle")
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Position on the far side of the body, offset left in camera space.
	var far := -camera.global_basis.z
	far.y = 0.0
	position = far.normalized() * 0.65 - camera.global_basis.x * 0.7 + Vector3.UP * (2.15 + sin(_elapsed * 5.0) * 0.07)
	if _punch_time > 0.0:
		position += _aim * sin(_punch_time / 0.25 * PI) * 0.35
	_sprite.flip_h = _aim.dot(camera.global_basis.x) < 0.0
