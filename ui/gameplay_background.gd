extends CanvasLayer
## The same UI paint, composited by Environment behind all 3D geometry.
## Stage adds this after WorldCycle makes its private Environment instance.
const ART := preload("res://ui/arcana_theme.gd")
const BACKGROUND_LAYER := -100
var _root: Control

func _ready() -> void:
	layer = BACKGROUND_LAYER
	var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null:
		world = WorldEnvironment.new()
		world.name = "WorldEnvironment"
		get_parent().add_child(world)
	if world.environment == null:
		world.environment = Environment.new()
	# Keep the exact resource held by WorldCycle so its lighting tweens still apply.
	world.environment.background_mode = Environment.BG_CANVAS
	world.environment.background_canvas_max_layer = BACKGROUND_LAYER
	_root = Control.new()
	_root.name = "GameplayPaint"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	ART.add_background(_root)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _layout() -> void:
	_root.size = get_viewport().get_visible_rect().size
