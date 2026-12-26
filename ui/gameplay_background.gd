extends CanvasLayer
## The same UI paint, composited by Environment behind all 3D geometry.
## Stage adds this after WorldCycle makes its private Environment instance.
const ART := preload("res://ui/arcana_theme.gd")
const MAP_ART := preload("res://assets/map/arcana_25d/atlas.gd")
const BACKGROUND_LAYER := -100
var _root: Control
var _horizon: TextureRect
var _camera: Camera3D

func _ready() -> void:
	layer = BACKGROUND_LAYER
	var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null:
		world = WorldEnvironment.new()
		world.name = "WorldEnvironment"
		get_parent().add_child(world)
	if world.environment == null:
		world.environment = Environment.new()
	# Keep the private environment held by WorldCycle.
	world.environment.background_mode = Environment.BG_CANVAS
	world.environment.background_canvas_max_layer = BACKGROUND_LAYER
	_root = Control.new()
	_root.name = "GameplayPaint"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var zone: int = MAP_ART.ZONES.get(get_parent().scene_file_path.get_file(), -1)
	if zone >= 0:
		_camera = (get_parent() as Stage).camera_rig.camera
		_horizon = TextureRect.new()
		_horizon.texture = MAP_ART.region(MAP_ART.HORIZONS, Rect2(0, zone * 256 + 2, 1536, 252))
		_horizon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_horizon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_horizon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if zone == MAP_ART.Zone.SUMMIT:
			_horizon.modulate = Color(0.68, 0.66, 0.78)
		elif zone == MAP_ART.Zone.CASTLE:
			_horizon.modulate = Color(0.50, 0.48, 0.60)
		else:
			_horizon.modulate = Color(0.29, 0.25, 0.4)
		_horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(_horizon)
	else:
		ART.add_background(_root)
		set_process(false)
	get_parent().get_node("WorldCycle").bind_daylight(_set_daylight)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _set_daylight(tint: Color, darkness: float) -> void:
	_root.modulate = tint * Color.WHITE.lerp(Color("acb7dc"), darkness)

func _layout() -> void:
	_root.size = get_viewport().get_visible_rect().size
	if _horizon:
		_horizon.size = _root.size * 1.15

func _process(_delta: float) -> void:
	if not is_instance_valid(_camera):
		return
	var pos := _camera.global_position
	var drift := Vector2(tanh(pos.x / 48.0), tanh(pos.z / 48.0))
	_horizon.position = -_root.size * 0.075 * (Vector2.ONE + drift)
