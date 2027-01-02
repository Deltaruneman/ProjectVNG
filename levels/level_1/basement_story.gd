extends Node
## Scene-local narrative adapter; combat systems keep their own state machines.
const VOID_ROUTE := preload("basement_expansion/void_route.gd")
const Film := preload("res://dialog/chapter_film.gd")
# Their directions now appear in the adjacent film or on the actual gates.
const MERGED := ["basement_2_arrival", "basement_2_clear", "basement_3_arrival", "dark_fairy_defeat"]
const TIMELINES := "res://dialog/timelines/"
const OPENING_MOVIE_PATH := "res://dialog/opening_movie.gd"
@export_file("*.ogv") var opening_path := "res://dialog/vn/opening.ogv"
var busy := false
var _arrival: String
var _needs_possession := false
var _stage: Stage
var _old_mode := Node.PROCESS_MODE_INHERIT
var _owns_dialogue := false
var _done := false
var _accepted := false
var _declined := false
var _active := ""
var _camera: Camera3D
var _camera_transform := Transform3D.IDENTITY
var _camera_fov := 60.0
var _camera_near := 0.05
var _rig_mode := Node.PROCESS_MODE_ALWAYS
var _camera_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = get_parent() as Stage
	_arrival = GameManager.pending_spawn
	_needs_possession = _stage.has_node("B1") and GameManager.checkpoint_id.is_empty() and GameManager.player_level == 1 and GameManager.experience == 0 and not GameManager.is_door_unlocked("b1_split_cleared")
	Dialogic.signal_event.connect(_on_story_signal)

func _process(_delta: float) -> void:
	if busy or _stage == null or GameManager.current_stage != _stage or GameManager.is_changing() or get_tree().paused:
		return
	if not _stage.player.can_interact() or Dialogic.current_timeline != null:
		return
	if _stage.has_node("B1") and not GameManager.flags.get("story_possession", false):
		# Existing progressed saves retain their current body and start point.
		if not _needs_possession:
			GameManager.flags["story_possession"] = true
			GameManager.save_game()
		elif _stage.scene_file_path == "res://levels/level_1/basement_1.tscn" and ResourceLoader.exists(opening_path):
			_play_opening()
		else:
			play_event("possession", "story_possession")
		return
	var next := _next_route_event()
	if not next.is_empty():
		play_event(next[0], next[1])
		return
	if _stage.has_node("B1") and not GameManager.flags.get("story_b1_clear", false) and _b1_cleared():
		play_event("b1_clear", "story_b1_clear")

func _b1_cleared() -> bool:
	if _stage.scene_file_path == "res://levels/level_1/basement_1.tscn":
		return GameManager.is_door_unlocked("bsm1_room2") and GameManager.is_door_unlocked("bsm1_room3")
	if GameManager.is_door_unlocked("b1_split_cleared"):
		return true
	var zones := _stage.get_node_or_null("B1/EnemyZones")
	if zones == null:
		return false
	var enemy_zone_count := 0
	for zone: Node in zones.get_children():
		if not zone is EnemyZone or zone.enemy_scene == null:
			continue
		enemy_zone_count += 1
		if not zone.is_cleared():
			return false
	return enemy_zone_count > 0


## Only the split route uses these beats; legacy integrated scenes retain their text.
func _next_route_event() -> PackedStringArray:
	var candidates: Array[PackedStringArray] = []
	match _stage.scene_file_path:
		"res://levels/level_1/basement_1.tscn":
			candidates.append(PackedStringArray(["basement_practice", "story_basement_practice"]))
			if _b1_cleared():
				candidates.append(PackedStringArray(["basement_1_clear", "story_b1_clear"]))
		"res://levels/level_1/basement_2.tscn":
			candidates.append(PackedStringArray(["basement_2_arrival", "story_b2_arrival"]))
			if GameManager.is_door_unlocked("bsm2_room3"):
				candidates.append(PackedStringArray(["basement_2_clear", "story_b2_clear"]))
		"res://levels/level_1/basement_3.tscn":
			candidates.append(PackedStringArray(["basement_3_arrival", "story_b3_arrival"]))
	if _stage.has_node("B3") and GameManager.is_door_unlocked("bsm3_boss") and not VOID_ROUTE.unlocked():
		candidates.append(PackedStringArray(["basement_annex_opened", "story_basement_annex_opened"]))
	if VOID_ROUTE.unlocked() and _stage.has_node("B2"):
		if _arrival in ["b2_annex_from_b3", "b2_annex_entry"]:
			candidates.append(PackedStringArray(["void_descent", "story_void_descent"]))
		if VOID_ROUTE.opened(2) and GameManager.is_door_unlocked("b2_secret_warden_clear"):
			candidates.append(PackedStringArray(["void_roll", "story_void_roll"]))
	if _stage.has_node("B1") and VOID_ROUTE.opened(1):
		if _arrival in ["b1_annex_from_b2", "b1_annex_entry"]:
			candidates.append(PackedStringArray(["void_workshop", "story_void_workshop"]))
		if GameManager.is_door_unlocked("b1_secret_slime_open") and not GameManager.is_door_unlocked("void_defeated"):
			candidates.append(PackedStringArray(["void_imprint", "story_void_imprint"]))
	for event in candidates:
		if not GameManager.flags.get(event[1], false):
			return event
	return PackedStringArray()


## The exit owns its fade only after any outstanding floor dialogue has finished.
func prepare_departure() -> bool:
	while is_inside_tree():
		if busy or Dialogic.current_timeline != null or get_tree().paused:
			await get_tree().process_frame
			continue
		var next := _next_route_event()
		if next.is_empty():
			return true
		await play_event(next[0], next[1])
		if not GameManager.flags.get(next[1], false):
			return false
	return false

func wants_boss_story(kind: StringName) -> bool:
	return not GameManager.flags.get("story_dark_fairy_" + str(kind), false)

func play_boss_story(kind: StringName) -> void:
	while busy or Dialogic.current_timeline != null or get_tree().paused:
		await get_tree().process_frame
	await play_event("dark_fairy_" + str(kind), "story_dark_fairy_" + str(kind))


## Split-floor Executioners are separate encounters with separate seen flags.
func prepare_executioner_intro() -> bool:
	var flag := ""
	match _stage.scene_file_path:
		"res://levels/level_1/basement_1.tscn": flag = "story_b1_executioner_intro"
		"res://levels/level_1/basement_2.tscn": flag = "story_b2_executioner_intro"
		_: return true
	while is_inside_tree() and not GameManager.flags.get(flag, false):
		if busy or Dialogic.current_timeline != null or get_tree().paused or GameManager.is_changing():
			await get_tree().process_frame
			continue
		await play_event("basement_executioner_intro", flag)
		if not is_instance_valid(_stage.player) or _stage.player.health <= 0:
			return false
	return is_inside_tree()


## B2's final wave now uses the Necromancer; reuse the established intro with a
## split-floor flag so it does not consume Castle's separate story beat.
func prepare_necromancer_intro() -> bool:
	if _stage.scene_file_path != "res://levels/level_1/basement_2.tscn":
		return true
	var flag := "story_b2_necromancer_intro_seen"
	while is_inside_tree() and not GameManager.flags.get(flag, false):
		if busy or Dialogic.current_timeline != null or get_tree().paused or GameManager.is_changing():
			await get_tree().process_frame
			continue
		await play_event("basement_necromancer_intro", flag)
		if not is_instance_valid(_stage.player) or _stage.player.health <= 0:
			return false
	return is_inside_tree()

func play_mentor_hint(text: String) -> void:
	var timeline := DialogicTimeline.new()
	var line := DialogicTextEvent.new()
	line.character = load("res://dialog/characters/mentor_book.dch")
	line.text = text.replace("\n"," ")
	timeline.events = [line]
	timeline.events_processed = true
	await play_event("mentor_hint","",timeline)

func _play_opening() -> void:
	var stream := load(opening_path) as VideoStream
	if stream == null:
		play_event("possession", "story_possession")
		return
	_lock_stage("opening_movie")
	var movie: CanvasLayer = (load(OPENING_MOVIE_PATH) as Script).new()
	add_child(movie)
	movie.video.stream = stream
	movie.video.play()
	if not movie.video.is_playing():
		movie.queue_free()
		_unlock_stage()
		play_event("possession", "story_possession")
		return
	await movie.completed
	if not is_inside_tree():
		return
	movie.video.stop()
	movie.queue_free()
	# The film already includes the invitation to walk. Leave the real MOVE lesson untouched.
	GameManager.flags["story_possession"] = true
	GameManager.flags["story_basement_practice"] = true
	GameManager.save_game()
	_unlock_stage()

func _lock_stage(event: String) -> void:
	busy = true
	_done = false
	_accepted = false
	_declined = false
	_active = event
	_old_mode = _stage.process_mode
	_stage.player.start_talk()
	_stage.process_mode = Node.PROCESS_MODE_DISABLED
	_rig_mode = _stage.camera_rig.process_mode
	_stage.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	_camera = get_viewport().get_camera_3d()
	if is_instance_valid(_camera):
		_camera_transform = _camera.global_transform
		_camera_fov = _camera.fov
		_camera_near = _camera.near

func _unlock_stage() -> void:
	_restore()
	_active = ""
	busy = false

func play_event(event: String, seen_flag: String = "", timeline: DialogicTimeline = null) -> void:
	if busy or Dialogic.current_timeline != null or not is_instance_valid(_stage.player) or _stage.player.health <= 0:
		return
	if event in MERGED:
		if seen_flag != "":
			GameManager.flags[seen_flag] = true
			GameManager.save_game()
		return
	_lock_stage(event)
	if Film.SCRIPT.SCENES.has(event):
		await Film.new().play(_stage, event)
		if not is_inside_tree():
			return
		_unlock_stage()
		if seen_flag != "" and not GameManager.is_changing():
			GameManager.flags[seen_flag] = true
			GameManager.save_game()
		return
	Dialogic.Choices.use_input_action = true
	_owns_dialogue = true
	Dialogic.start(timeline if timeline != null else load(TIMELINES + event + ".dtl"))
	await Dialogic.timeline_ended
	_owns_dialogue = false
	_unlock_stage()
	if _done and (event != "possession" or _accepted) and seen_flag != "":
		GameManager.flags[seen_flag] = true
		GameManager.save_game()
	if event == "possession" and _declined:
		GameManager.return_to_main_menu.call_deferred()

func _on_story_signal(argument: String) -> void:
	if not busy:
		return
	if argument == "story_done":
		_done = true
	elif argument == "story_accept":
		_accepted = true
	elif argument == "story_decline" and _active == "possession":
		_declined = true
	elif argument == "story_ladder":
		_focus_ladder()

func _focus_ladder() -> void:
	var ladder := _stage.get_node_or_null("B1/LadderSpot_B1_B2") as Node3D
	if ladder == null or not is_instance_valid(_camera):
		return
	# The follow view may have cut away a foreground wall; clear that slice for this shot.
	_camera.near = 0.05
	# A fixed downward shot stays above the authored opening; original view is restored exactly.
	# Frame the ladder itself with a tighter shot than the fixed action follow view.
	var focus := ladder.global_position + Vector3.UP * 4.0
	var pose := Transform3D(Basis.IDENTITY, focus + Vector3(0, 6.0, 4.5)).looking_at(focus, Vector3.UP)
	_camera_tween = create_tween()
	_camera_tween.set_parallel(true)
	_camera_tween.tween_property(_camera, "global_transform", pose, 0.65).set_trans(Tween.TRANS_SINE)
	_camera_tween.tween_property(_camera, "fov", 38.0, 0.65)

func _restore() -> void:
	if is_instance_valid(_camera_tween):
		_camera_tween.kill()
	if is_instance_valid(_camera):
		_camera.global_transform = _camera_transform
		_camera.fov = _camera_fov
		_camera.near = _camera_near
	if is_instance_valid(_stage):
		_stage.process_mode = _old_mode
		if is_instance_valid(_stage.camera_rig):
			_stage.camera_rig.process_mode = _rig_mode
		if is_instance_valid(_stage.player):
			_stage.player.finish_talk()

func _exit_tree() -> void:
	if _owns_dialogue:
		Dialogic.end_timeline(true)
	if busy:
		_restore()
