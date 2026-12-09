extends InteractiveArea3D
@export var seal_index := 0
@export var lever := true
@export var room: Node3D
var _lit := false

func _ready() -> void:
	super._ready()
	_prompt.font_size = 27
	_prompt.text = "F: Kéo cần mở kho" if lever else "F: Kích hoạt ấn"
	interacted.connect(_activate)
	_refresh()

func _someone_can_interact() -> bool:
	if room == null or room.is_cleared or room.activated.has(seal_index) or GameManager.is_changing() or Dialogic.current_timeline != null: return false
	for actor in get_overlapping_bodies():
		if actor is Player and actor.health > 0 and actor.can_interact(): return true
	return false

func _activate() -> void:
	if _someone_can_interact() and room.activate(seal_index):
		if lever: create_tween().tween_property($Handle, "rotation:z", -0.9, 0.3)
		_refresh()

func _refresh() -> void:
	_lit = room.is_cleared or room.activated.has(seal_index)
	$Light.light_color = Color(0.3, 1, 0.65) if _lit else Color(1, 0.7, 0.2)
	$Light.light_energy = 1.5 if _lit else 0.65
	if lever and _lit: $Handle.rotation.z = -0.9
	$Handle.visible = lever

func _process(_delta: float) -> void:
	var eligible := _someone_can_interact()
	_prompt.visible = eligible
	set_process_unhandled_input(eligible)
	if not _lit and (room.is_cleared or room.activated.has(seal_index)): _refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_echo(): super._unhandled_input(event)
