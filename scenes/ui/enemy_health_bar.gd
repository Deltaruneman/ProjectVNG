extends TextureProgressBar

const HEALTH_BAR_DRAIN := preload("res://ui/health_bar_drain.gd")

@onready var enemy: BaseCharacter = get_parent() as BaseCharacter
var _drain: HEALTH_BAR_DRAIN


func _ready() -> void:
	# Run after CameraRig (priority 100) and any stage camera overrides so unproject matches the final frame view.
	process_priority = 200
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


func _compute_anchor(camera: Camera3D) -> Vector3:
	var spr: Sprite3D = enemy.sprite
	if spr == null:
		return enemy.global_position + camera.global_basis.y * 1.8
	# Billboarded sprites face the camera, so their visual top aligns with camera up rather than world +Y.
	var billboarded := spr.billboard == BaseMaterial3D.BILLBOARD_ENABLED
	var up_axis := camera.global_basis.y if billboarded else Vector3.UP
	if enemy.has_meta("health_bar_top"):
		var custom_top := float(enemy.get_meta("health_bar_top"))
		return enemy.global_position + up_axis * custom_top
	var aabb := spr.get_aabb()
	var scale_y := absf(spr.scale.y)
	var top_extent := maxf(0.45, aabb.end.y * scale_y)
	if billboarded:
		# Compensate slightly for transparent top cell margins so the bar hugs the head cleanly.
		return spr.global_position + up_axis * (top_extent * 0.86 + 0.14)
	return spr.to_global(Vector3(0.0, aabb.end.y + 0.22, 0.0))


func _update_position() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(enemy):
		hide()
		return
	var anchor := _compute_anchor(camera)
	var base_visible := not enemy.is_in_group("bosses") and enemy.is_visible_in_tree() \
		and enemy.health > 0.0 and not camera.is_position_behind(anchor)
	if not base_visible:
		visible = false
		return
	var screen_anchor := camera.unproject_position(anchor)
	var view_rect := get_viewport_rect().grow(36.0)
	if not view_rect.has_point(screen_anchor):
		visible = false
		return
	visible = true
	var bar := Rect2(Vector2(screen_anchor.x - size.x * 0.5, screen_anchor.y - size.y), size)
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
