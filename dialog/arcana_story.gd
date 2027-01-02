extends CanvasLayer

const STORY_SPRITES_PATH := "res://dialog/story_sprites.gd"

const Film := preload("res://dialog/chapter_film.gd")
const PICTURE_HEIGHT := 0.69 # Dialogic fallback when the opening movie is unavailable.

@onready var stage: Stage = get_parent()
var picture: TextureRect
var sprites: Control
var pending: Array[String] = []

func _ready() -> void:
	layer = 104 # Dialogic runs on 105.
	Dialogic.signal_event.connect(_on_signal)
	Dialogic.timeline_ended.connect(_clear_picture)
	set_process(false)
	match stage.scene_file_path.get_file():
		"castle.tscn":
			stage.get_node("UndeadExecutionerReward").cleared.connect(queue_scene.bind("castle_shovel"))
			stage.get_node("F2/Rooms/RoomC").cleared.connect(queue_scene.bind("castle_map"))
		"orbit.tscn":
			queue_scene("orbit_arrival")


func queue_scene(key: String) -> void:
	if not GameManager.flags.get("story_" + key, false) and not pending.has(key):
		pending.append(key)
		set_process(true)


func _process(_delta: float) -> void:
	if GameManager.current_stage != stage or GameManager.is_changing() or get_tree().paused:
		return
	if Dialogic.current_timeline != null or not stage.player.can_interact():
		return
	set_process(false)
	var key: String = pending.pop_front()
	if key == "castle_shovel":
		await play_dialogue(key)
	else:
		await Film.new().play(stage, key)
	if is_inside_tree() and not GameManager.is_changing():
		GameManager.flags["story_" + key] = true
		GameManager.save_game()
		if key == "orbit_ending" and GameManager.is_door_unlocked("orbit_boss_defeated"):
			preload("res://scripts/divine_powers.gd").announce(stage, "orbit")
		set_process(not pending.is_empty())


func play_dialogue(key: String) -> void:
	# GameManager owns Dialogic's world pause and closes it on stage changes.
	stage.player.start_talk()
	Dialogic.start(key)
	await Dialogic.timeline_ended
	if is_inside_tree():
		stage.player.finish_talk()


func _clear_picture() -> void:
	sprites = null
	if is_instance_valid(picture):
		picture.hide()
		picture.queue_free()
		picture = null

func _on_signal(arg: Variant) -> void:
	if arg == "vn_hide":
		_clear_picture()
		return
	if arg == "vn_release" and is_instance_valid(sprites):
		sprites.release_book()
		return
	var number := str(arg).trim_prefix("vn_")
	if not str(arg).begins_with("vn_") or not number.is_valid_int():
		return
	var index := int(number) - 1
	if index < 0 or index >= 39:
		return
	if not is_instance_valid(picture):
		_create_picture()
	sprites.show_beat(index)

func _create_picture() -> void:
	picture = TextureRect.new()
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.anchor_bottom = PICTURE_HEIGHT
	var backing := ColorRect.new()
	backing.color = Color.BLACK
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.show_behind_parent = true
	picture.add_child(backing)
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backing.anchor_bottom = 1.0 / PICTURE_HEIGHT
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprites = (load(STORY_SPRITES_PATH) as Script).new()
	picture.add_child(sprites)
