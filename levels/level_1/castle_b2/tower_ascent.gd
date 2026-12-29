extends InteractiveArea3D
## Collision-aware timed travel over physical flights. Reuses Player's standard cancellation.
@export var duration_seconds := 30.0
@export_file("*.tscn") var summit_scene := "res://levels/level_1/castle_summit.tscn"
@export var route := PackedVector3Array()
@export var route_points: Node3D
@export var required_clear_flag := "castle_b2_cleared"
var _ascending := true
var _was_climbing := false
var _trip_ascending := true
var _actor: Player
var _active_elapsed := 0.0
var _status: Label

func _ready() -> void:
	if is_instance_valid(route_points):
		route.clear()
		for point in route_points.get_children():
			if point is Marker3D: route.append(point.global_position)
	super._ready()
	interacted.connect(_climb)
	var layer := CanvasLayer.new()
	layer.layer = 32
	add_child(layer)
	_status = Label.new()
	_status.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	_status.add_theme_font_size_override("font_size",8)
	_status.add_theme_color_override("font_outline_color",Color.BLACK)
	_status.add_theme_constant_override("outline_size",2)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.hide()
	layer.add_child(_status)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	_status.position = Vector2(0,60)
	_status.size.x = get_viewport().get_visible_rect().size.x

func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _remaining_route(actor: Player) -> PackedVector3Array:
	var result := PackedVector3Array()
	if route.size() < 2: return result
	if actor.global_position.distance_to(route[0]) < 3: _ascending = true
	elif actor.global_position.distance_to(route[-1]) < 3: _ascending = false
	var path := route.duplicate()
	if not _ascending: path.reverse()
	var nearest := Vector3.INF
	var distance := INF
	var index := 0
	for i in path.size()-1:
		var point := Geometry3D.get_closest_point_to_segment(actor.global_position,path[i],path[i+1])
		var gap := actor.global_position.distance_to(point)
		if gap < distance:
			distance = gap
			nearest = point
			index = i
	if distance > 2.0 or absf(actor.global_position.y-nearest.y) > 0.75: return result
	result.append(nearest)
	for i in range(index+1,path.size()): result.append(path[i])
	return result

func _someone_can_interact() -> bool:
	var actor := _player()
	var stage := get_parent()
	return actor != null and not GameManager.is_changing() and actor.health > 0 \
			and actor.can_interact() and actor.is_on_floor() and GameManager.is_door_unlocked(required_clear_flag) \
			and stage.tower_passage_open() and not _remaining_route(actor).is_empty()

func _process(_delta: float) -> void:
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	_prompt.font_size = 25
	_prompt.text = "F: Lên đỉnh tháp (~30 giây)" if _ascending else "F: Xuống tháp (~30 giây)"
	if eligible:
		var actor := _player()
		_prompt.global_position = actor.global_position+Vector3.UP*2.5
	set_process_unhandled_input(eligible)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo(): super._unhandled_input(event)

func _length(path: PackedVector3Array,start: Vector3) -> float:
	var result := 0.0
	for point in path:
		result += start.distance_to(point)
		start = point
	return result

func _climb() -> void:
	if not _someone_can_interact(): return
	var actor := _player()
	var remaining := _remaining_route(actor)
	var fraction := _length(remaining,actor.global_position)/_length(route,route[0])
	if actor.start_automatic_stairs(remaining,false,duration_seconds*fraction):
		_actor = actor
		_was_climbing = true
		_trip_ascending = _ascending
		_active_elapsed = 0
		_prompt.hide()

func _physics_process(delta: float) -> void:
	if not _was_climbing or not is_instance_valid(_actor):
		_status.hide()
		return
	if _actor.is_climbing_stairs():
		_active_elapsed += delta
		_status.show()
		_status.text = ("Đang lên tháp" if _ascending else "Đang xuống tháp")+" · F / di chuyển để dừng"
		return
	_was_climbing = false
	_status.hide()
	if _trip_ascending and _actor.health > 0 and _actor.global_position.distance_to(route[-1]) < 0.9 and not GameManager.is_changing():
		# Finishing the route only reaches the landing.
		_status.text = "Đã tới cổng mây · Tiến vào màn sương"
