extends Stage
## Layout and gameplay anchors are authored in castle_b2.tscn; never rebuilt on play.
@onready var _rooms: Node3D = $Rooms
@onready var _tower_gate: RoomGate = $TowerGate

func _ready() -> void:
	super._ready()
	player.set_collision_mask_value(9,true)
	for room: BasementRoom in _rooms.get_children(): room.cleared.connect(_check_progress)
	var ascent = $TowerAscent
	if not ascent.route.is_empty():
		$Transitions/FromSummit/Spawn.global_position = ascent.route[-1]+Vector3.UP*0.2
	_check_progress()

var _progress_label: Label
var _progress_layer: CanvasLayer
func _process(_delta: float) -> void:
	if _progress_label == null: return
	_progress_layer.visible = not get_tree().paused and not player.is_talking and player.health > 0 and not GameManager.is_changing()
	var viewport := get_viewport().get_visible_rect().size
	_progress_label.position = Vector2(maxf(8,viewport.x-208),48)
	_progress_label.size = Vector2(200,52)
func _check_progress() -> void:
	if _progress_label == null:
		_progress_layer = CanvasLayer.new()
		_progress_layer.name = "TowerProgress"
		add_child(_progress_layer)
		_progress_label = Label.new()
		_progress_label.name = "Status"
		_progress_label.add_theme_font_size_override("font_size",8)
		_progress_label.add_theme_color_override("font_color",Color("f4dfac"))
		_progress_label.add_theme_color_override("font_shadow_color",Color.BLACK)
		_progress_label.add_theme_constant_override("shadow_offset_x",1)
		_progress_label.add_theme_constant_override("shadow_offset_y",1)
		_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress_layer.add_child(_progress_label)
	var remaining := PackedStringArray()
	var names := {"Hall":"Đại sảnh", "Armory":"Kho binh khí", "Archives":"Thư viện", "Observatory":"Điện sao", "Sanctum":"Điện canh tháp"}
	for room: BasementRoom in _rooms.get_children():
		if not room.is_cleared: remaining.append(names.get(str(room.name),str(room.name)))
	_progress_label.text = "CỔNG LÊN THÁP · %d/5 phòng\n" % (5-remaining.size())
	if not remaining.is_empty():
		_progress_label.text += "Còn: " + ", ".join(remaining)
		return
	_progress_label.text += "Cổng đã mở — tiến lên phía bắc"

	if not GameManager.is_door_unlocked("castle_b2_cleared"):
		GameManager.unlock_door("castle_b2_cleared")
	_tower_gate.open()
