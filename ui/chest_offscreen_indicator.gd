extends Control

const CHEST_ICON := preload("res://assets/sprites/object/chest/chest_gold_close_01.png")

var target: Node3D
var active := true
var enemy_marker := false
var marker_scale := 1.0
var marker_color := Color("ffcf66")
var marker_icon: Texture2D = CHEST_ICON
var show_on_screen := false
var marker_height := 0.9
var require_visible_region := true
var _edge_position := Vector2.ZERO
var _direction := Vector2.UP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 100
	queue_redraw()


func _process(_delta: float) -> void:
	if not active or not is_instance_valid(target) or target.is_queued_for_deletion():
		visible = false
		return
	if enemy_marker and (not target is EnemyCharacter or target.health <= 0.0 or not target.is_visible_in_tree() or target.process_mode == Node.PROCESS_MODE_DISABLED):
		visible = false
		return
	var stage := GameManager.current_stage
	if require_visible_region and is_instance_valid(stage) and stage.is_ancestor_of(target):
		var fog := stage.get_node_or_null("ExplorationFog")
		if fog != null and not fog.is_content_visible_at(target.global_position):
			visible = false
			return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		visible = false
		return
	var point := target.global_position + Vector3.UP * marker_height
	var projected: Vector2 = camera.unproject_position(point)
	var view_size: Vector2 = get_viewport_rect().size
	var center: Vector2 = view_size * 0.5
	var behind := camera.is_position_behind(point)
	var safe_margin: Vector2 = Vector2(52.0, 58.0)
	var safe_rect: Rect2 = Rect2(safe_margin, view_size - safe_margin * 2.0)
	var on_screen := not behind and safe_rect.has_point(projected)
	visible = not on_screen or show_on_screen
	if on_screen:
		if show_on_screen:
			_edge_position = projected
			_direction = Vector2.DOWN
			queue_redraw()
		return
	_direction = projected - center
	if behind:
		_direction = -_direction
	if _direction.length_squared() < 0.001:
		_direction = Vector2.UP
	_direction = _direction.normalized()
	var half_extent: Vector2 = center - safe_margin
	var x_scale: float = half_extent.x / absf(_direction.x) if absf(_direction.x) > 0.001 else INF
	var y_scale: float = half_extent.y / absf(_direction.y) if absf(_direction.y) > 0.001 else INF
	_edge_position = center + _direction * minf(x_scale, y_scale)
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	draw_set_transform(_edge_position, 0.0, Vector2.ONE * marker_scale)
	var direction := _direction.normalized()
	var side := Vector2(-direction.y, direction.x)
	var icon_rect := Rect2(-Vector2(11.0, 11.0), Vector2(22.0, 22.0))
	draw_rect(icon_rect.grow(2.0), Color(0.08, 0.07, 0.08, 0.94), true)
	draw_rect(icon_rect.grow(2.0), marker_color, false, 2.0)
	if enemy_marker:
		draw_line(Vector2(0, -6), Vector2(0, 2), marker_color, 3.0)
		draw_circle(Vector2(0, 6), 1.6, marker_color)
	else:
		draw_texture_rect(marker_icon, icon_rect, false)
	var tip := direction * 22.0
	var tail := direction * 12.0
	var arrow := PackedVector2Array([
		tip,
		tail + side * 6.0,
		tail - side * 6.0,
	])
	draw_colored_polygon(arrow, marker_color)
	var outline := PackedVector2Array(arrow)
	outline.append(arrow[0])
	draw_polyline(outline, Color("241d1b"), 2.0, true)
