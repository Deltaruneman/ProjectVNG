extends CanvasLayer

const StorySprites := preload("res://dialog/story_sprites.gd")

const Conversation := preload("res://scripts/conversation.gd")
const PICTURE_HEIGHT := 0.69 # Leave the lower third for Dialogic.
const CHAMBERS := {
	"Hall": "Cuốn Sổ — Cậu cũng mới đổi tạo hình. Có đứa nào nói gì đâu.",
	"Armory": "Elemental — Cái xẻng vừa tay quá. Chắc lúc vẽ, họ nghĩ tới người làm vườn.",
	"Archives": "Cuốn Sổ — Tôi biết cậu đang nghĩ gì. Đừng để tôi lên kệ.",
	"Observatory": "Elemental — Còn cái nào đang rơi hay đó là hình nền?",
	"Sanctum": "Elemental — Đợi tí. Lần này để cửa tự làm việc của nó.",
}

@onready var stage: Stage = get_parent()
var picture: TextureRect
var sprites: StorySprites
var subtitle: Label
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
			stage.get_node("B2/Expansion/SealedArena/Warden").entered.connect(say.bind("warden", "Cuốn Sổ — Thấy lưỡi hái thì cúi. Cái xẻng thì hỏi ông bên lâu đài."))
		"basement_3.tscn":
			stage.get_node("B3/OvergrownPassage/BlockingWeb2").tree_exiting.connect(_web_removed)
			stage.get_node("B3/ExitToGarden/MagicDoorway").activated.connect(queue_scene.bind("aside_portal"))
		"castle.tscn":
			stage.get_node("UndeadExecutionerReward").cleared.connect(queue_scene.bind("castle_shovel"))
			stage.get_node("F2/Rooms/RoomC").cleared.connect(queue_scene.bind("castle_map"))
			stage.get_node("F2/Rooms/RoomA").entered.connect(say.bind("team", "Elemental — Nhìn màu để biết ai cùng đội được không?\nCuốn Sổ — Đội của cậu có màu của cậu."))
			stage.get_node("F2/Rooms/RoomB").entered.connect(say.bind("spell", "Elemental — Tôi vừa mất dạng sau một đòn phép.\nCuốn Sổ — Kệ. Nó cũng mất dấu cậu."))
		"castle_b2.tscn":
			stage.get_node("TowerAscent").interacted.connect(_stairs)
			for secret in stage.get_node("SecretRooms").get_children():
				var interaction := secret.get_node_or_null("Treasure/InteractiveArea3D") as InteractiveArea3D
				if interaction:
					interaction.interacted.connect(say.bind("treasure", "Cuốn Sổ — Đồ thưởng đấy.\nElemental — Cho tôi một nhịp. Ở dưới hầm cũng có đồ sáng, nhưng nó bắn lại."))
			for room in stage.get_node("Rooms").get_children():
				room.cleared.connect(say.bind(str(room.name), CHAMBERS[str(room.name)]))
			say("castle_b2", "Elemental — B2 nữa à?\nCuốn Sổ — B2 của lâu đài.\nElemental — Ừ, thấy rồi. Ở dưới kia lính còn đi lọt cửa.")

func _stairs() -> void:
	if not stage.player.is_climbing_stairs() or GameManager.flags.get("story_aside_ninja", false):
		return
	say("ninja", "Elemental — Ninja này không biết Rasengan à?\nCuốn Sổ — Cậu thấy nó đâu mà biết?")
	await get_tree().create_timer(4.0, false).timeout
	if is_inside_tree() and stage.player.is_climbing_stairs():
		say("invisible", "Elemental — Tôi có thấy đâu.\nCuốn Sổ — Thế là nó giỏi rồi.")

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

func say(key: String, text: String) -> void:
	var flag := "story_aside_" + key
	if GameManager.flags.get(flag, false):
		return
	GameManager.flags[flag] = true
	if is_instance_valid(subtitle):
		subtitle.queue_free()
	subtitle = Label.new()
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override("outline_size", 5)
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.text = text
	add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	subtitle.anchor_left = 0.12
	subtitle.anchor_right = 0.88
	subtitle.position.y = 54
	if key in ["ninja", "invisible"]:
		subtitle.position.y = 100
	var tween := subtitle.create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(subtitle, "modulate:a", 0.0, 0.3)
	tween.tween_callback(subtitle.queue_free)

func queue_scene(key: String) -> void:
	if not GameManager.flags.get("story_" + key, false) and not pending.has(key):
		pending.append(key)
		set_process(true)

func _process(_delta: float) -> void:
	if GameManager.is_changing() or Dialogic.current_timeline != null or not stage.player.can_interact():
		return
	set_process(false)
	var key: String = pending.pop_front()
	if key.begins_with("aside_"):
		await _play_aside(key)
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
