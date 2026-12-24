extends Node3D
## Fixed pool of nearby breadcrumbs. Receives existing paths; never queries navigation.
const SHEET := preload("res://assets/effects/pixelfx/ui/navigation-trail/navigation-trail.png")
const LIMIT := 12
const SPACING := 0.75
var points := PackedVector3Array()
var _sprites: Array[Sprite3D] = []
var _phase := 0.0
var _last_frame := -1
var alternate := false

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	for i in LIMIT:
		var sprite := Sprite3D.new()
		sprite.texture = SHEET
		sprite.hframes = 5
		sprite.vframes = 4
		sprite.pixel_size = 0.023
		sprite.rotation.x = -PI / 2.0
		sprite.shaded = false
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate = Color("c69aff") if alternate else Color.WHITE
		sprite.set_meta("mentor_route_direction", true)
		sprite.hide()
		add_child(sprite)
		_sprites.append(sprite)

func set_path(path: PackedVector3Array, origin: Vector3) -> void:
	points.clear()
	# Start at the closest point on the connected polyline, excluding stale behind-player nodes.
	if path.size() > 1:
		var best := INF
		var segment := 0
		var start := origin
		for i in path.size() - 1:
			var point := Geometry3D.get_closest_point_to_segment(origin, path[i], path[i+1])
			var distance := point.distance_squared_to(origin)
			if distance < best:
				best = distance
				segment = i
				start = point
		var remaining := 1.0
		for i in range(segment + 1, path.size()):
			var end := path[i]
			var distance := start.distance_to(end)
			while distance >= remaining and points.size() < LIMIT:
				start = start.move_toward(end, remaining)
				points.append(start + Vector3.UP * 0.09)
				distance -= remaining
				remaining = SPACING
			remaining -= distance
			start = end
			if points.size() == LIMIT:
				break
	for i in _sprites.size():
		_sprites[i].visible = i < points.size()
		if i < points.size():
			_sprites[i].global_position = points[i]
			_sprites[i].modulate.a = 0.92 - float(i) / LIMIT * 0.55

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_phase = fmod(_phase + delta, 1.5)
	var frame := int(_phase * 12.0)
	if frame == _last_frame:
		return
	_last_frame = frame
	for i in points.size():
		_sprites[i].frame = (frame - i * 2 + 36) % 18
