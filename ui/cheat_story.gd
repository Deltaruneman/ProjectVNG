extends VBoxContainer
## The cheat menu owns pause. Replays never use the campaign's completion callbacks.
const FILM := preload("res://dialog/chapter_film.gd")
const ENDINGS := preload("res://dialog/ending_rules.gd")
const POWERS := preload("res://scripts/divine_powers.gd")
const CHECKPOINTS := preload("res://scripts/checkpoint_registry.gd")
const BASE := "res://levels/level_1/"
const DEFAULT_TIP := "Chọn tính năng để áp dụng ngay. Tiến trình thử nghiệm vẫn được lưu."
# Each entry owns the main-path flags earned BEFORE entering it. The selected
# chapter's own intro and boss are still available after travelling back.
const STOPS := [
	["B1 · Khu hướng dẫn", "basement_1", "f1_start", ["story_possession","story_basement_practice"]],
	["B2 · Hầm ngục", "basement_2", "f2_start", ["bsm1_room1","bsm1_room2","bsm1_room3","b1_split_cleared","story_b1_executioner_intro","story_b1_clear"]],
	["B3 · Dark Fairy", "basement_3", "f3_start", ["bsm2_room1","bsm2_room2","bsm2_room3","b2_cleared","story_b2_arrival","story_b2_clear","story_b2_necromancer_intro_seen","story_b2_executioner_intro"]],
	["Garden · Lần đầu gặp bác làm vườn", "garden", "garden_start", ["story_b3_arrival","story_dark_fairy_intro","story_dark_fairy_defeat","bsm3_boss","story_basement_annex_opened"]],
	["Time · Vào lâu đài", "castle", "castle_start", ["story_garden_first_arrival_seen"]],
	["Time · Đỉnh tháp Chronos", "castle_summit", "castle_summit_start", ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","story_castle_shovel","story_castle_map","castle_executioner_defeated","castle_f2_room_a","castle_f2_room_b","castle_f2_room_c","castle_f2_cleared","castle_b2_cleared","story_castle_b2_mist_seen"]],
	["Space · Đến tháp Không Gian", "space_castle", "space_crystal", ["story_chronos_arrival","castle_summit_chronos_defeated","story_chronos_ending"]],
	["Space · Đối đầu Astral", "space_throne", "space_throne_crystal", ["story_space_arrival_seen","space_throne_seal"]],
	["Gravity · Đến tháp Trọng Lực", "orbit", "orbit_crystal", ["space_regent_defeated"]],
	["Gravity · Khu IV gặp Orbit", "orbit_sanctum", "orbit_sanctum_crystal", ["story_orbit_arrival"]],
	["Garden · Tiếng gọi Hư Không", "garden", "garden_start", ["story_orbit_intro","orbit_boss_defeated","story_orbit_ending"]],
	["Void · B2 gặp Demon Slime", "basement_2", "b2_annex_entry", ["story_void_call"]],
	["Void · B1 gặp The Void", "basement_1", "b1_annex_entry", ["story_void_descent","b2_annex_1","b2_annex_2","b2_secret_warden_open","b2_secret_warden_clear","story_void_roll"]],
	["Garden · Hầm sụp đổ", "garden", "garden_start", ["story_void_workshop","b1_annex_1","b1_annex_2","b1_secret_slime_open","story_void_imprint","story_void_ascent","void_defeated"]],
	["Garden · Cổ Thư phản bội", "garden", "garden_start", ["story_void_release"]],
	["Garden · Mở cổng Đài Giao Ước", "garden", "garden_start", ["story_book_betrayal"]],
	["Trận cuối · Cổ Thư", "finale/covenant", "", []],
]
const MOVIES := {
	"opening":"Rừng · Đánh thức Cổ Thư",
	"opening_original":"Rừng · Phim gốc",
	"basement_executioner_intro":"B1 · Cai ngục",
	"basement_1_clear":"B1 · Qua cửa hầm",
	"basement_necromancer_intro":"B2 · Pháp sư gọi hồn",
	"dark_fairy_intro":"B3 · Dark Fairy",
	"basement_annex_opened":"B3 · Cánh cửa bí mật",
	"garden_arrival":"Garden · Bác làm vườn",
	"bringer_of_death_intro":"Time · Bringer of Death",
	"castle_shovel":"Time · Chiếc xẻng",
	"nightborne_intro":"Time · NightBorne",
	"castle_map":"Time · Bản đồ",
	"chronos_arrival":"Time · Gặp Chronos",
	"chronos_ending":"Time · Tiếng chuông",
	"space_arrival":"Space · Ba tiếng gõ",
	"space_farewell":"Space · Chia tay Astral",
	"orbit_arrival":"Gravity · Hòn đá rơi ngược",
	"orbit_intro":"Gravity · Đối đầu Orbit",
	"orbit_ending":"Gravity · Lời hứa của Orbit",
	"void_call":"Garden · Tiếng gọi Hư Không",
	"void_descent":"Void · Rơi xuống hầm",
	"void_roll":"Void · Điểm danh",
	"void_workshop":"Void · Xưởng khắc ấn",
	"void_imprint":"Void · Dấu tay",
	"void_ascent":"Void · Đường trở lên",
	"void_release":"Void · Hầm sụp đổ",
	"book_betrayal":"Garden · Cổ Thư phản bội",
}

var _menu: CanvasLayer
var _scroll: ScrollContainer
var _tabs := HBoxContainer.new()
var _page := VBoxContainer.new()


func setup(menu: CanvasLayer, scroll: ScrollContainer) -> void:
	_menu = menu
	_scroll = scroll
	name = "Story"
	add_theme_constant_override("separation",8)
	add_child(_tabs)
	add_child(_page)
	_page.add_theme_constant_override("separation",8)
	_button(_tabs,"Tua cốt truyện",_choose.bind(false))
	_button(_tabs,"Xem lại hoạt cảnh",_choose.bind(true))


func _button(parent: Container, title: String, action: Callable) -> Button:
	var b: Button = _menu._make_button(title,action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.tooltip_text = title
	parent.add_child(b)
	return b


func _clear() -> void:
	for item in _page.get_children():
		_page.remove_child(item)
		item.queue_free()
	_scroll.scroll_vertical = 0


func _show_list(enabled: bool) -> void:
	_clear()
	for node in get_parent().get_children():
		if node != self: node.visible = not enabled
	_tabs.visible = not enabled


func reset() -> void:
	if _tabs.visible: return
	_show_list(false)
	_menu._notify(DEFAULT_TIP)


func _choose(replay: bool) -> void:
	_show_list(true)
	var back := _button(_page,"‹  Menu thử nghiệm",reset)
	var grid := GridContainer.new()
	grid.columns = 1 if get_viewport_rect().size.aspect() < 1.0 else 2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	_page.add_child(grid)
	if replay:
		_menu._notify("Xem lại phim rồi trở về vị trí hiện tại. Tiến trình giữ nguyên.")
		for key: String in MOVIES:
			_button(grid,MOVIES[key],_replay.bind(key))
		for key: String in ENDINGS.history(GameManager.flags):
			_button(grid,ENDINGS.TITLES[key],_replay.bind(key))
	else:
		_menu._notify("Chọn mốc để chơi tiếp. Bạn sẽ xác nhận trước khi đổi bản lưu.")
		for i in STOPS.size():
			_button(grid,"%02d  ·  %s" % [i+1,STOPS[i][0]],_confirm.bind(i))
	back.grab_focus()


func _confirm(index: int) -> void:
	_clear()
	var warning := Label.new()
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.add_theme_color_override("font_color",Color("ffdf99"))
	warning.text = "Chơi từ %s?\n\nMốc này sẽ ghi đè tiến trình truyện chính và điểm hồi sinh. Tua lùi có thể khóa lại thần lực và mở lại trận boss. Cấp độ, vật phẩm và nhiệm vụ phụ được giữ lại." % STOPS[index][0]
	_page.add_child(warning)
	var row := HBoxContainer.new()
	_page.add_child(row)
	_button(row,"Quay lại",_choose.bind(false)).grab_focus()
	_button(row,"Lưu và chuyển đến mốc",_jump.bind(index))
	_menu._notify("Muốn chỉ xem phim? Chọn Xem lại hoạt cảnh trong menu thử nghiệm.")


func _ready_to_leave() -> bool:
	if not _menu.is_open or _menu._closing or GameManager.is_changing(): return false
	var stage := GameManager.current_stage
	if not is_instance_valid(stage) or stage.player.health <= 0 or stage.player.is_talking \
			or POWERS.busy(stage.player) or stage.player._ultimate_cinematic_running \
			or stage.player.is_climbing_stairs() or Dialogic.current_timeline != null:
		_menu._notify("Hãy đợi nhân vật kết thúc hành động rồi thử lại.")
		return false
	return true


static func progress(index: int) -> Dictionary:
	# save_game merges flags with the existing file, so use explicit false for rewind.
	var flags := {"scribe_defeated":false, "story_space_farewell_pending":false}
	for step in STOPS.size():
		for flag: String in STOPS[step][3]:
			flags[flag] = step <= index
	return flags


func _jump(index: int) -> void:
	if not _ready_to_leave(): return
	var target: Array = STOPS[index]
	var path := BASE + str(target[1]) + ".tscn"
	var checkpoint := BASE + "garden.tscn" if target[2] == "" else path
	var spawn := "garden_start" if target[2] == "" else str(target[2])
	if GameManager.has_checkpoint_conflict() or CHECKPOINTS.find_entry(checkpoint,spawn).is_empty() or not ResourceLoader.exists(path):
		_menu._notify("Không thể đổi mốc. Hãy kiểm tra bản lưu và bản đồ.")
		return
	var previous := GameManager.flags.duplicate(true)
	GameManager.flags.merge(progress(index),true)
	# Drop decisions after the destination. Skipping a tower via the test
	# menu does not grant its memory or count as drawing extra power.
	var route: Dictionary = previous.get(ENDINGS.ROUTE, {})
	var retained := {}
	if GameManager.flags.story_garden_first_arrival_seen:
		retained.bread = route.get("bread", "share")
	for seal in ENDINGS.SEALS:
		if GameManager.flags.get(ENDINGS.SEALS[seal], false):
			retained[seal] = route.get(seal, "skipped")
	GameManager.flags[ENDINGS.ROUTE] = retained
	# The first physics overlap on a split floor may still point at its entrance.
	# Mark only the skipped main-path stones, never any unvisited side rooms.
	for i in index:
		var stop: Array = STOPS[i]
		CHECKPOINTS.record_saved(GameManager.flags,BASE+str(stop[1])+".tscn",stop[2])
	if not GameManager.set_checkpoint(checkpoint,spawn):
		GameManager.flags = previous
		_menu._notify("Không thể đặt điểm hồi sinh. Đã giữ nguyên tiến trình.")
		return
	# Mark the transition before releasing pause so the old map cannot run new flags.
	var arrival: String = {"b1_annex_entry":"b1_annex_from_b2","b2_annex_entry":"b2_annex_from_b3"}.get(spawn,target[2])
	GameManager.change_stage(path,arrival,false)
	_menu.close_menu()


func _replay(key: String) -> void:
	if not _ready_to_leave(): return
	var stage := GameManager.current_stage
	await _menu.close_menu()
	if not is_instance_valid(stage) or GameManager.current_stage != stage or GameManager.is_changing(): return
	if key in ["opening", "opening_original"]:
		var stream := load("res://dialog/vn/opening.ogv") as VideoStream
		if stream == null: return
		var opening_script := load("res://dialog/opening_movie.gd")
		var movie: CanvasLayer = opening_script.new()
		movie.interactive = key == "opening"
		stage.add_child(movie)
		get_tree().paused = true
		movie.video.stream = stream
		movie.video.play()
		if movie.video.is_playing(): await movie.completed
		movie.video.stop()
		movie.queue_free()
		get_tree().paused = false
	elif key in ENDINGS.history(GameManager.flags):
		var lines: Array = load("res://dialog/ending_script.gd").epilogue(key)
		FILM.new().play(stage, key, null, lines, load("res://dialog/ending_art.gd").new())
	elif key.begins_with("space_"):
		var scene: Node = load("res://levels/level_1/space_castle/space_cinematic.gd").new(key == "space_farewell")
		scene.replay_only = true
		stage.add_child(scene)
	else:
		FILM.new().play(stage,key)
