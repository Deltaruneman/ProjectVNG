extends Node3D
## Flying book guide. Presentation only: no combat body, navigation or pause lease.
const HINT_SECONDS := 3.0
const BOOK_ROOT := "res://assets/ui/craftpix-net-809047-free-animated-magic-book-pixel-art-asset-pack/PNG/"
const BOSSES := preload("res://scripts/boss_catalog.gd")
var _stage: Stage
var _sprite: AnimatedSprite3D
var _speech_text := ""
var _context_label: Label3D
var _automatic_dialogue := false
var _spoken_hints: Dictionary = {}
var _name_label: Label3D
var _replay_label: Label3D
var _timer := 0.0
var _elapsed := 0.0
var _shown_hints: Dictionary = {}
var _hint_id := ""
var _hint_remaining := 0.0
var _hint_eligible := false
var _flight: Tween
var _arriving := false
var _tutorial_active := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent() as Stage
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "FlyingBook"
	_sprite.set_meta("mentor_guide_visual", true)
	_sprite.sprite_frames = _book_frames()
	_sprite.pixel_size = 0.005
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = false
	_sprite.no_depth_test = true
	add_child(_sprite)
	_sprite.animation_finished.connect(func() -> void:
		if _sprite.animation == "appear": _sprite.play("pages"))
	_context_label = _speech_label("ContextHint",24,Color("fff3d2"))
	_context_label.position.y = 1.25
	_context_label.width = 420
	_context_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label = _speech_label("Name",18,Color("f1d481"))
	_name_label.text = "NGƯỜI GIỮ SÁCH"
	_name_label.position.y = -1.15
	_replay_label = _speech_label("Replay",20,Color("b8eeff"))
	_replay_label.position.y = 0.95
	visible = false
	_refresh()

func _speech_label(title: String, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = title
	label.set_meta("mentor_guide_visual", true)
	label.font = load("res://assets/fonts/Noto/NotoSans.ttf")
	label.font_size = font_size
	label.pixel_size = 0.0095
	label.modulate = color
	label.outline_size = 7
	label.outline_modulate = Color("171222")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	return label

func _book_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for data in [["appear","Open_book.png",4,3,18.0,false],["pages","Turning_pages_left.png",4,4,14.0,true]]:
		var sheet := load(BOOK_ROOT + str(data[1])) as Texture2D
		var animation := str(data[0])
		frames.add_animation(animation)
		frames.set_animation_speed(animation,float(data[4]))
		frames.set_animation_loop(animation,bool(data[5]))
		var columns := int(data[2])
		var rows := int(data[3])
		var size := Vector2(sheet.get_width() / columns, sheet.get_height() / rows)
		for index in columns * rows:
			var texture := AtlasTexture.new()
			texture.atlas = sheet
			texture.region = Rect2(Vector2(index % columns, index / columns) * size, size)
			frames.add_frame(animation, texture)
	return frames

func _follow_target() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var side := camera.global_basis.x if camera != null else Vector3.RIGHT
	var view := get_viewport().get_visible_rect().size
	var distance := 1.25 if view.y > view.x else 1.8
	return _stage.player.global_position - side * distance + Vector3.UP * 2.15

func _fly_out() -> void:
	if _flight != null and _flight.is_valid(): _flight.kill()
	global_position = _stage.player.global_position + Vector3.UP * 0.8
	scale = Vector3.ONE * 0.15
	_arriving = true
	_sprite.play("appear")
	_flight = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_flight.set_parallel(true)
	_flight.tween_property(self,"global_position",_follow_target(),0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flight.tween_property(self,"scale",Vector3.ONE,0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flight.chain().tween_callback(func() -> void: _arriving = false)

func _process(delta: float) -> void:
	if not is_instance_valid(_stage) or not is_instance_valid(_stage.player): return
	var paused := get_tree().paused
	if not paused:
		_elapsed += delta
		if _hint_eligible and _hint_remaining > 0.0:
			_hint_remaining = maxf(0.0, _hint_remaining - delta)
		if not _arriving:
			global_position = global_position.lerp(_follow_target(),1.0-exp(-7.0*delta))
		_sprite.position.y = sin(_elapsed * 3.1) * 0.12
		_sprite.rotation.z = sin(_elapsed * 1.8) * 0.055
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.1
		_refresh()
	_context_label.visible = visible and not _tutorial_active and _hint_remaining > 0.0 and not owns_dialogue()
	_maybe_speak()
	if not _tutorial_active and _hint_remaining <= 0.0: visible = false

func _refresh() -> void:
	if not is_instance_valid(_stage) or not is_instance_valid(_stage.player): return
	var player := _stage.player
	var story := _stage.get_node_or_null("BasementStory")
	if story != null and story.busy and story._active == "mentor_hint":
		visible = true
		_replay_label.hide()
		return
	var practice: Node = _stage.get_node_or_null("B1/Onboarding")
	_tutorial_active = practice != null and practice.is_practice_active()
	if _tutorial_active and practice._hud == null:
		visible = false
		return
	var eligible: bool = player.can_interact() and not get_tree().paused and not player._ultimate_cinematic_running
	var text := "Theo dấu vàng đến mục tiêu. Hạ hết quái để mở cửa." if _stage.has_node("RouteGuide") else "Quan sát vùng báo đòn, lướt né rồi phản công."
	var id := text
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not candidate is EnemyCharacter or not _stage.is_ancestor_of(candidate) or candidate.health <= 0 or not BOSSES.is_boss(candidate): continue
		var intro: Node = candidate.get_node_or_null("BossPresentation")
		if intro != null and intro.active: eligible = false
	if _tutorial_active:
		text = str(practice._hud._hint.text)
		id = "practice:" + str(practice.step)
	else:
		var boss: EnemyCharacter
		var distance := 28.0
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if not candidate is EnemyCharacter or not _stage.is_ancestor_of(candidate) or candidate.health <= 0 or not BOSSES.is_boss(candidate): continue
			var offset: Vector3 = candidate.global_position - player.global_position
			if absf(offset.y) > 4 or Vector2(offset.x,offset.z).length() >= distance: continue
			if not candidate.is_visible_in_tree() or bool(candidate.get_meta("mentor_fog_hidden",false)): continue
			distance = Vector2(offset.x,offset.z).length()
			boss = candidate
		if boss != null:
			text = "Sắp gặp " + str(BOSSES.profile(boss)[0]) + ".\nLướt ra ngoài vùng báo sáng. Đợi đòn kết thúc rồi phản công."
		elif _stage.has_node("B1") and not GameManager.is_door_unlocked("bsm1_room2"):
			text = "Chém để giữ khoảng trống, lướt né vùng báo đòn. Hai phép ở Z / X; đủ nộ dùng C."
		id = text
	eligible = eligible and Dialogic.current_timeline == null
	var was_visible := visible
	_present_hint(text,eligible,id)
	visible = eligible and (_tutorial_active or _hint_remaining > 0.0)
	if visible and not was_visible: _fly_out()
	_replay_label.visible = visible and _tutorial_active and _hint_remaining <= 0.0 and practice.mentor_replay_allowed()
	if _replay_label.visible: _replay_label.text = practice._key("interact") + " · Nhắc lại"
	_speech_text = text
	_context_label.text = text

func _present_hint(text: String, eligible: bool, id: String = "") -> void:
	if id == "": id = text
	if id != _hint_id:
		_hint_id = id
		_hint_remaining = 0.0
	if eligible and not _shown_hints.has(id):
		_shown_hints[id] = true
		_hint_remaining = HINT_SECONDS
		if visible: _sprite.play("pages")
	_hint_eligible = eligible
	visible = eligible and _hint_remaining > 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("interact") or not visible or owns_dialogue(): return
	var practice: Node = _stage.get_node_or_null("B1/Onboarding")
	if practice == null or not practice.mentor_replay_allowed(): return
	_speak()
	get_viewport().set_input_as_handled()

func owns_dialogue() -> bool:
	var story := _stage.get_node_or_null("BasementStory") if is_instance_valid(_stage) else null
	return story != null and story.busy and story._active == "mentor_hint"

func _maybe_speak() -> void:
	if not _automatic_dialogue or _arriving or not visible or not _hint_eligible or owns_dialogue() or _spoken_hints.has(_hint_id): return
	if not _tutorial_active: return # Brief contextual hints never interrupt active room combat.
	_speak()

func _speak() -> void:
	var story := _stage.get_node_or_null("BasementStory")
	if story == null or story.busy or Dialogic.current_timeline != null or get_tree().paused or not _stage.player.can_interact(): return
	var practice := _stage.get_node_or_null("B1/Onboarding")
	if practice != null and practice.is_practice_active() and not practice.mentor_dialogue_allowed(): return
	_spoken_hints[_hint_id] = true
	_hint_remaining = 0.0
	_sprite.play("pages")
	await story.play_mentor_hint(_speech_text)
