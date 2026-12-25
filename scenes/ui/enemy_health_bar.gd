extends TextureProgressBar

const HEALTH_BAR_DRAIN := preload("res://ui/health_bar_drain.gd")

@onready var enemy: BaseCharacter = get_parent() as BaseCharacter
var _drain: HEALTH_BAR_DRAIN


func _ready() -> void:
	step = 0.01
	_drain = HEALTH_BAR_DRAIN.attach(self)
	if is_instance_valid(enemy):
		_drain.sync(enemy.health, enemy.max_health, false)
	_update_position()


func _process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	if _drain == null:
		_drain = HEALTH_BAR_DRAIN.attach(self)
	_drain.sync(enemy.health, enemy.max_health, true)
	_update_position()


func _update_position() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		hide()
		return
	var sprite_top := enemy.sprite.get_aabb().end.y
	var anchor := enemy.sprite.to_global(Vector3(0.0, sprite_top + 0.3, 0.0))
	visible = not enemy.is_in_group("bosses") and enemy.is_visible_in_tree() and enemy.health > 0 and not camera.is_position_behind(anchor)
	if visible:
		var bar := Rect2(camera.unproject_position(anchor) - size * 0.5, size)
		var cue := enemy.get_node_or_null("ParryCue") as AnimatedSprite3D
		if cue != null and cue.is_visible_in_tree() and (cue.layers & camera.cull_mask) != 0 and not camera.is_position_behind(cue.global_position):
			var half_extent := cue.get_item_rect().size * cue.pixel_size * 0.5
			var corner := cue.global_position + camera.global_basis.x * half_extent.x + camera.global_basis.y * half_extent.y
			var center := camera.unproject_position(cue.global_position)
			var extent := (camera.unproject_position(corner) - center).abs()
			var flash := Rect2(center - extent, extent * 2.0)
			if bar.intersects(flash):
				bar.position.y = flash.position.y - size.y - 4.0
		position = bar.position.round()
