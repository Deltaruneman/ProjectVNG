extends RoomGate
## Independent story seal: combat room gates never own this barrier.
const LOCKED_MESSAGE := "Một sức mạnh kì lạ khiến bạn không thể bước qua"
var _unlocked := false

func _ready() -> void:
	super._ready()
	$SealLabel.text = LOCKED_MESSAGE
	$SealLabel.font = preload("res://ui/ui_fonts.gd").BODY
	$SealLabel.font_size = 28
	$SealLabel.width = 420.0
	$SealLabel.position.y = 5.0
	$SealLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$SealLabel.no_depth_test = true
	_sync()

func _process(_delta: float) -> void:
	if _unlocked != GameManager.is_door_unlocked("bsm3_boss"):
		_sync()
	var stage := GameManager.current_stage
	$SealLabel.visible = not _unlocked and is_instance_valid(stage) and stage.is_ancestor_of(self) and stage.player.global_position.distance_to(global_position) < 14.0

func _sync() -> void:
	_unlocked = GameManager.is_door_unlocked("bsm3_boss")
	if _unlocked: open(false)
	else: close(false)
	$SealLabel.visible = not _unlocked
	var finder := get_parent().get_node_or_null("Pathfinder")
	if finder != null:
		finder._built = false
		finder._astar.clear()
		finder._ids.clear()
