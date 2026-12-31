extends "res://tests/basement_fixture_helpers.gd"

var menu
var page

func click(title: String) -> void:
	for btn: Button in page.find_children("*","Button",true,false):
		if btn.is_visible_in_tree() and btn.text.contains(title):
			btn.pressed.emit()
			return
	check(false,"missing button " + title)
	quit(1)


func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://story-jump.json"
	manager.reset()
	manager._booted = true
	manager.flags.story_garden_first_arrival_seen = true
	manager.flags.unrelated_quest = 12
	menu = root.get_node("InventoryMenu")._cheat_menu
	page = menu._story
	var garden := "res://levels/level_1/garden.tscn"
	manager.change_stage(garden,"garden_start",false)
	stage = await loaded(garden)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	for key in page.FILM.SCRIPT.SCENES:
		check(page.MOVIES.has(key),"film "+key)
	for stop in page.STOPS:
		var path: String = page.BASE + stop[1] + ".tscn"
		check(ResourceLoader.exists(path) and (stop[2] == "" or not page.CHECKPOINTS.find_entry(path,stop[2]).is_empty()),stop[0])
	await ticks(30)
	var state: Dictionary = manager.flags.duplicate(true)
	menu._open_menu()
	click("Tua cốt truyện")
	await ticks(4)
	await capture("stops")
	click("Cổ Thư phản bội")
	await ticks(4)
	await capture("confirm")
	click("Quay lại")
	click("Menu thử nghiệm")
	check(manager.flags == state and menu.is_open and paused,"cancel untouched")
	var options := OS.get_cmdline_user_args()
	for key: String in page.MOVIES:
		if options.has("route"): break
		menu._open_menu()
		click("Xem lại hoạt cảnh")
		click(page.MOVIES[key])
		await ticks(8)
		var opening := key in ["opening", "opening_original"]
		var film = stage.get_node_or_null("OpeningMovie" if opening else "ChapterFilm")
		check(film != null and paused and not menu.is_open,"playing "+key)
		if film == null:
			quit(1)
			return
		if opening:
			check(film.interactive == (key == "opening"), "correct replay mode " + key)
		film._finish()
		await ticks(8)
		# Ordinary gameplay frames after skipping advance the day/night clock.
		var current: Dictionary = manager.flags.duplicate(true)
		current.erase(menu.WORLD_CYCLE.KEY)
		var expected := state.duplicate(true)
		expected.erase(menu.WORLD_CYCLE.KEY)
		check(not paused and not stage.player.is_talking,"released "+key)
		check(current == expected,"replay state "+key)
	if options.has("movies"):
		done()
		return
	manager.flags.scribe_defeated = true
	await jump("Cổ Thư phản bội",garden)
	var film = stage.get_node_or_null("ChapterFilm")
	check(film != null and film.key == "book_betrayal","betrayal starts automatically")
	if film == null:
		quit(1)
		return
	film._finish()
	await ticks(5)
	check(stage.has_node("StoryChoice") and not stage.has_node("Transitions/Covenant"), "skip waits for decision")
	stage.get_node("StoryChoice").find_child("fight",true,false).pressed.emit()
	await ticks(4)
	stage.get_node("StoryChoice").find_child("confirm",true,false).pressed.emit()
	await ticks(4)
	stage.get_node("ChapterFilm")._finish()
	await ticks(12)
	check(stage.has_node("Transitions/Covenant") and manager.flags.story_book_betrayal,"final gate")
	await jump("Trận cuối",page.BASE+"finale/covenant.tscn")
	check(manager.checkpoint_id == "garden_start" and manager.flags.void_defeated and not manager.flags.scribe_defeated,"final retry")
	for i in 250:
		if stage.boss.active: break
		await ticks(1)
	check(stage.boss.active,"real fight")
	await jump("B1 gặp The Void",page.BASE+"basement_1.tscn")
	check(manager.flags.b2_secret_warden_clear and not manager.flags.void_defeated and not manager.flags.story_book_betrayal,"rewind")
	check(stage.has_node("ChapterFilm") and stage.get_node("ChapterFilm").key == "void_workshop","B1 intro")
	if stage.has_node("ChapterFilm"): stage.get_node("ChapterFilm")._finish()
	await ticks(10)
	check(manager.checkpoint_id == "b1_annex_entry","B1 checkpoint")
	check(stage.player.position.z > 35,"annex position")
	manager.load_game()
	check(manager.checkpoint_id == "b1_annex_entry" and manager.flags.unrelated_quest == 12 and not manager.flags.story_book_betrayal,"persist")
	await jump("B2 gặp Demon Slime",page.BASE+"basement_2.tscn")
	check(stage.player.position.z > 35 and manager.checkpoint_id == "b2_annex_entry","B2 annex checkpoint")
	check(stage.has_node("ChapterFilm") and stage.get_node("ChapterFilm").key == "void_descent","B2 intro")
	if stage.has_node("ChapterFilm"): stage.get_node("ChapterFilm")._finish()
	await ticks(10)
	await jump("Khu IV gặp Orbit",page.BASE+"orbit_sanctum.tscn")
	check(not manager.flags.orbit_boss_defeated and manager.flags.space_regent_defeated and manager.flags.castle_summit_chronos_defeated,"pre-Orbit powers")
	done()


func done() -> void:
	print("STORY_JUMP ",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)


func jump(title: String, path: String) -> void:
	menu._open_menu()
	click("Tua cốt truyện")
	click(title)
	click("Lưu và chuyển")
	stage = await loaded(path)
	await ticks(8)
	check(stage.scene_file_path == path and not menu.is_open and manager.flags.unrelated_quest == 12,"jump "+title)
