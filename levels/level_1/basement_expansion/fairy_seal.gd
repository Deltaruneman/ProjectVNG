extends RoomGate
## Independent story seal: combat room gates never own this barrier.
var _unlocked := false

func _ready() -> void:
	super._ready()
	_sync()

func _process(_delta: float) -> void:
	if _unlocked != GameManager.is_door_unlocked("bsm3_boss"):
		_sync()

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
