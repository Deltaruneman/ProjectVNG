extends InteractiveArea3D
## Collision-aware timed travel over physical flights. Reuses Player's standard cancellation.
@export var duration_seconds := 30.0
@export_file("*.tscn") var summit_scene := "res://levels/level_1/castle_summit.tscn"
@export var route := PackedVector3Array()
@export var route_points: Node3D
@export var required_clear_flag := "castle_b2_cleared"
var _ascending := true
var _was_climbing := false
var _actor: Player
var _active_elapsed := 0.0
var _hidden_layers: Array[CanvasLayer] = []
var _hidden_clouds: Array[GridMap] = []
var _lit_sprites: Array[Sprite3D] = []
var _fill: OmniLight3D

func _ready() -> void:
	if is_instance_valid(route_points):
		route.clear()
		for point in route_points.get_children():
			if point is Marker3D: route.append(point.global_position)
	super._ready()
	interacted.connect(_climb)
	_fill = OmniLight3D.new()
	_fill.light_color = Color("c2e2ff")
	_fill.omni_range = 9.0
	_fill.light_energy = 1.1
	_fill.hide()
	add_child(_fill)


func _begin_view() -> void:
	var hud := _actor.get_node("Hud")
	var layers := hud.find_children("*", "CanvasLayer", true, false)
	layers.append(hud)
	for path in ["MiniMapHUD", "AreaNameHUD", "RouteGuide/ObjectiveHUD", "WorldCycle/ClockHUD"]:
		var overlay := get_parent().get_node_or_null(path)
		if overlay is CanvasLayer:
			layers.append(overlay)
	for layer: CanvasLayer in layers:
		if layer.visible and layer.name != "SkillTreeLayer":
			_hidden_layers.append(layer)
			layer.hide()
	# Only the decorative banks beneath the flights intersect the moving camera.
	for cloud: GridMap in get_parent().get_node("TowerFlights").find_children("CloudBed", "GridMap", true, false):
		if cloud.visible:
			_hidden_clouds.append(cloud)
			cloud.hide()
	# The rotating camera can put the billboard normal opposite the fixed sun.
	for path in ["Sprite3D", "Direction/Blade/Sprite3D"]:
		var sprite := _actor.get_node_or_null(path) as Sprite3D
		if sprite != null and sprite.shaded:
			_lit_sprites.append(sprite)
			sprite.shaded = false
	_fill.global_position = _actor.global_position + Vector3.UP * 3.0
	_fill.show()


func _end_view() -> void:
	for layer in _hidden_layers:
		if is_instance_valid(layer):
			layer.show()
	_hidden_layers.clear()
	for cloud in _hidden_clouds:
		if is_instance_valid(cloud):
			cloud.show()
	_hidden_clouds.clear()
	for sprite in _lit_sprites:
		if is_instance_valid(sprite):
			sprite.shaded = true
	_lit_sprites.clear()
	_fill.hide()


func _input(event: InputEvent) -> void:
	if _was_climbing and event is InputEventScreenTouch and event.pressed and is_instance_valid(_actor):
		_actor.stop_automatic_stairs()
		get_viewport().set_input_as_handled()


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
	var key := "DÙNG" if preload("res://ui/mobile_controls.gd").is_mobile_device() else GameSettings.primary_binding_text("interact")
	_prompt.text = key + (" · Lên đỉnh tháp (~30 giây)" if _ascending else " · Xuống tháp (~30 giây)")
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
		_begin_view()
		_active_elapsed = 0
		_prompt.hide()

func _physics_process(delta: float) -> void:
	if not _was_climbing:
		return
	if is_instance_valid(_actor) and _actor.is_climbing_stairs():
		_active_elapsed += delta
		_fill.global_position = _actor.global_position + Vector3.UP * 3.0
		return
	_was_climbing = false
	_end_view()
