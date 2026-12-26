extends Node3D
## Optional records. Only the flying book runs while Dialogic pauses the stage.
const Art := preload("space_art.gd")
const LETTER := preload("res://assets/npc/expansion_v1/lost_courier/props/sealed_letter.png")
const SCROLL := preload("res://assets/npc/expansion_v1/lost_courier/props/delivery_scroll.png")
const Book := preload("res://dialog/portraits/mentor_book.gd")
const RECORDS := [
	["letter", "Lá thư dính mứt", LETTER, Vector3(-3.1,1,31.6)],
	["chart", "Bản đồ gấp", SCROLL, Vector3(2.25,1,23.2)],
	["order", "Lệnh phong ấn", LETTER, Vector3(-3.2,1,-22)],
	["last_page", "Trang cuối", SCROLL, Vector3(3.6,1,1.8)]
]
const FLAP := Book.FLAP
const SPEAK := Book.SPEAK
const OPEN_TIME := 0.36
const TURN_TIME := 0.36
var _record: Array
var _paper := Sprite3D.new()
var _area := InteractiveArea3D.new()
var _prompt: Label3D
var _book := Sprite2D.new()
var _frames: Array[AtlasTexture]
var _clock := 0.0
var _flight := 0.0
var _reading := false
var _speaking := false
var _turn := 0.0
var _map: Control
@onready var _stage := get_parent() as Stage


func _init(index: int, map: Control = null) -> void:
	name = "SpaceMemory"
	_map = map
	_record = RECORDS[index]
	position = _record[3]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var seal := Art.prop(self, "seal", Vector3.UP * 0.04, 1.85)
	seal.offset = Vector2.ZERO
	seal.axis = Vector3.AXIS_Y
	seal.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_paper.texture = _record[2]
	_paper.pixel_size = 1.95 / _paper.texture.get_width()
	_paper.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(_paper)
	_area.name = "InteractiveArea3D"
	_area.process_mode = Node.PROCESS_MODE_PAUSABLE
	_area.prompt_height = 3.45
	var trigger := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.75
	trigger.position.y = 0.8
	trigger.shape = sphere
	_area.add_child(trigger)
	add_child(_area)
	_area.interacted.connect(_read)
	_prompt = _area.get_node("Prompt")
	_prompt.text = "F · " + _record[1]
	_prompt.font_size = 36
	_prompt.modulate = Color("ffecad")
	var art := CanvasLayer.new()
	art.layer = 104 # Above the dialogue dimmer, below Dialogic.
	add_child(art)
	_book.name = "FlyingBook"
	_book.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_book.hide()
	art.add_child(_book)
	_frames = Book.frames()


func _read() -> void:
	var player := _stage.player
	if _reading or not player.can_interact() or player.time_core.active or GameManager.is_changing():
		return
	if Dialogic.current_timeline != null or get_tree().paused:
		return
	if _map and _map.expanded:
		return
	_reading = true
	_flight = 0.0
	_turn = 0.0
	_speaking = false
	_prompt.hide()
	Dialogic.Text.text_started.connect(_on_line)
	Dialogic.Text.text_finished.connect(_on_finished)
	await Conversation.play("space_memories", player, null, _record[0])
	Dialogic.Text.text_started.disconnect(_on_line)
	Dialogic.Text.text_finished.disconnect(_on_finished)
	_reading = false
	_prompt.visible = _area.overlaps_body(player)


func _on_line(info: Dictionary) -> void:
	_speaking = info.character != null and info.character.get_identifier() == "mentor_book"
	if _speaking:
		_turn = TURN_TIME


func _on_finished(_info: Dictionary) -> void:
	_speaking = false


func _process(delta: float) -> void:
	_clock += delta
	if not get_tree().paused:
		_paper.position.y = 0.95 + 0.10 * sin(_clock * 2.8)
		if _prompt.visible:
			# Keep the label above both the paper and the hat on northern approaches.
			_prompt.position.z = minf(0.0, _stage.player.global_position.z - global_position.z)
	if not _reading and _flight <= 0.0:
		return
	_flight = clampf(_flight + delta * (1.0 if _reading else -1.6), 0.0, OPEN_TIME)
	_book.visible = _flight > 0.0
	var frame := 0
	if _flight < OPEN_TIME:
		frame = Book.OPEN[int(_flight / OPEN_TIME * Book.OPEN.size())]
	elif _turn > 0:
		frame = 8 + mini(3, int((1.0 - _turn / TURN_TIME) * 4.0))
		_turn = maxf(0, _turn - delta)
	else:
		frame = SPEAK[int(_clock * 9.0) % SPEAK.size()] if _speaking else Book.flight_pose(_clock)
	_book.texture = _frames[frame]
	var screen := get_viewport()
	var start := screen.get_camera_3d().unproject_position(_stage.player.global_position + Vector3.UP)
	var t := smoothstep(0.0, OPEN_TIME, _flight)
	var target := start + Vector2(49, -29 - 4 * Book.lift(_clock))
	target.y = minf(target.y, screen.get_visible_rect().size.y * 0.5)
	_book.position = start.lerp(target, t) + Vector2.UP * sin(t * PI) * 16
	_book.scale = Vector2.ONE * (0.165 * t)
	_book.rotation = -0.6 * (1.0 - t) + 0.04 * sin(_clock * 3)
