extends CanvasLayer

const StorySprites := preload("res://dialog/story_sprites.gd")

const Conversation := preload("res://scripts/conversation.gd")
const PICTURE_HEIGHT := 0.69 # Leave the lower third for Dialogic.
const BOXED_ASIDES := "res://dialog/timelines/boxed_asides.dtl"
const ASIDE_LABELS := ["warden", "team", "spell", "castle_b2", "Hall", "Armory",
	"Archives", "Observatory", "Sanctum", "treasure", "night"]

@onready var stage: Stage = get_parent()
var picture: TextureRect
var sprites: StorySprites
var pending: Array[String] = []

func _ready() -> void:
	layer = 104 # Dialogic runs on 105.
	Dialogic.signal_event.connect(_on_signal)
	Dialogic.timeline_ended.connect(_clear_picture)
	set_process(false)
	match stage.scene_file_path.get_file():
		"basement_1.tscn":
			stage.get_node("B1/Expansion/SlimeArena/DemonSlime").set_meta(&"story_before_wave", "aside_slime")
			stage.get_node("B1/Room2").set_meta(&"story_before_wave", "aside_art")
		"basement_2.tscn":
			stage.get_node("B2/Expansion/SealedArena/Warden").entered.connect(queue_scene.bind("warden"))
		"basement_3.tscn":
			stage.get_node("B3/OvergrownPassage/BlockingWeb2").tree_exiting.connect(_web_removed)
			stage.get_node("B3/ExitToGarden/MagicDoorway").activated.connect(queue_scene.bind("aside_portal"))
		"castle.tscn":
			stage.get_node("UndeadExecutionerReward").cleared.connect(queue_scene.bind("castle_shovel"))
			stage.get_node("F2/Rooms/RoomC").cleared.connect(queue_scene.bind("castle_map"))
			stage.get_node("F2/Rooms/RoomA").cleared.connect(queue_scene.bind("team"))
			stage.get_node("F2/Rooms/RoomB").cleared.connect(queue_scene.bind("spell"))
		"castle_b2.tscn":
			for secret in stage.get_node("SecretRooms").get_children():
				var interaction := secret.get_node_or_null("Treasure/InteractiveArea3D") as InteractiveArea3D
				if interaction:
					interaction.interacted.connect(queue_scene.bind("treasure"))
			for room in stage.get_node("Rooms").get_children():
				room.cleared.connect(queue_scene.bind(str(room.name)))
			queue_scene("castle_b2")

func _web_removed() -> void:
	if is_inside_tree() and not GameManager.is_changing() and stage.get_node("B3/OvergrownPassage/BlockingWeb2").broken:
		queue_scene("aside_web")

func before_wave(key: String) -> bool:
	while is_inside_tree() and not GameManager.is_changing() and stage.player.health > 0.0:
		if GameManager.flags.get("story_" + key, false):
			return true
		if Dialogic.current_timeline == null and stage.player.can_interact() and not get_tree().paused:
			await _play_aside(key)
			return is_inside_tree() and not GameManager.is_changing() and stage.player.health > 0.0
		await get_tree().process_frame
	return false

func _play_aside(key: String) -> void:
	var flag := "story_" + key
	if GameManager.flags.get(flag, false):
		return
	# The original asides were consumed at presentation, including a skipped line.
	GameManager.flags[flag] = true
	GameManager.save_game()
	await Conversation.play("res://dialog/timelines/" + key + ".dtl", stage.player)

func _seen_flag(key: String) -> String:
	return ("story_aside_" if key in ASIDE_LABELS else "story_") + key

func queue_scene(key: String) -> void:
	if not GameManager.flags.get(_seen_flag(key), false) and not pending.has(key):
		pending.append(key)
		set_process(true)

func _process(_delta: float) -> void:
	if GameManager.is_changing() or Dialogic.current_timeline != null or not stage.player.can_interact():
		return
	set_process(false)
	var key: String = pending.pop_front()
	if key.begins_with("aside_"):
		await _play_aside(key)
	elif key in ASIDE_LABELS:
		GameManager.flags[_seen_flag(key)] = true
		GameManager.save_game()
		await Conversation.play(BOXED_ASIDES, stage.player, null, key)
	else:
		await Conversation.play("res://dialog/timelines/" + key + ".dtl", stage.player)
		if is_inside_tree():
			GameManager.flags["story_" + key] = true
			GameManager.save_game()
	if is_inside_tree():
		set_process(not pending.is_empty())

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
	sprites = StorySprites.new()
	picture.add_child(sprites)
