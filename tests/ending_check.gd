extends "res://tests/space_regions_check.gd"
## Exercise actual Garden choices with prepared boss flags, never a user's campaign.
const R := preload("res://dialog/ending_rules.gd")
const FILM := preload("res://dialog/chapter_film.gd")
var guide
var visits := {}
var captured := {}
var art_ok := true


func run() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(960, 540)
	SaveSystem.save_path = "user://seven.json"
	GameManager.reset()
	GameManager._booted = true
	var flags := {R.ROUTE: {"bread":"share", "time":"memory", "space":"memory", "gravity":"memory", "void":"memory"}}
	check(R.forgive(flags) == "true", "four memories unlock release")
	flags[R.HISTORY] = ["true"]
	flags[R.PLUS] = true
	check(R.forgive(flags) == "true", "missing prisoner")
	flags.b3_prisoner_rescue = {"phase":"complete"}
	check(R.forgive(flags) == "name", "secret eligible")
	flags[R.ROUTE].bread = "keep"
	check(R.forgive(flags) == "true", "bread required for hidden name")
	flags[R.ROUTE].bread = "share"
	flags[R.PLUS] = false
	check(R.forgive(flags) == "true", "ordinary replay keeps true ending")
	flags[R.PLUS] = true
	flags[R.HISTORY] = ["loop"]
	check(R.forgive(flags) == "true", "loop alone cannot bypass first true ending")
	flags[R.ROUTE].time = "power"
	check(not R.choices("judgment", flags).has("god") and R.forgive(flags) == "loop", "one mark insufficient")
	flags[R.ROUTE].gravity = "power"
	check(R.choices("judgment", flags).has("god"), "second opens god")
	check(not R.choices("book_betrayal", flags).has("home"), "no shortcut without rift")
	check(R.next_event({"story_book_betrayal":true}) == "" and R.next_event({"scribe_defeated":true}) == "judgment", "legacy gate and completed saves")
	check(R.next_event({R.ROUTE:{"ending":"loop"}}) == "epilogue", "interrupted reel resumes")
	get_tree().current_scene = null
	GameManager.change_stage(BASE + "garden.tscn", "garden_start", false)
	var deadline := Time.get_ticks_msec() + 90000
	while GameManager.is_changing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	await travel("garden")
	if not stage:
		get_tree().quit(1)
		return
	guide = get_tree().get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	await frames(12)
	GameManager.set_checkpoint(stage.scene_file_path, "garden_start")
	for ending in ["guardian","home","broken","god","loop","true","secret"]:
		if ending != "guardian":
			var seen := R.history(GameManager.flags)
			GameManager.reset()
			GameManager._booted = true
			GameManager.current_stage = stage
			GameManager.flags = {R.HISTORY:seen, R.PLUS:ending == "secret"}
			if ending == "secret":
				GameManager.flags.b3_prisoner_rescue = {"phase":"complete"}
			GameManager.set_checkpoint(stage.scene_file_path, "garden_start")
		await _branch(ending)
		if failed:
			get_tree().quit(1)
			return
	check(R.history(GameManager.flags).size() == 7 and art_ok, "seven endings retained, subtitles fit")
	check(visits.size() >= 7, "visited all reels")
	var before: Dictionary = GameManager.flags[R.ROUTE].duplicate(true)
	var menu := InventoryMenu._cheat_menu
	menu._open_menu()
	await frames(20)
	menu._story._replay("secret")
	for i in 90:
		await frames(1)
		if stage.has_node("ChapterFilm"): break
	var replay := stage.get_node_or_null("ChapterFilm") as FILM
	check(replay != null and replay.key == "secret", "unlocked ending replay")
	if replay:
		replay._finish()
	await frames(6)
	check(GameManager.flags[R.ROUTE] == before and not get_tree().paused, "replay leaves choices unchanged")
	await _menu()
	print("ENDING_RESULT ", passed, "/", passed+failed)
	get_tree().quit(0 if failed == 0 else 1)


func _branch(key: String) -> void:
	var story := stage.get_node("GardenStory")
	var gate := stage.get_node_or_null("Transitions/Covenant")
	if gate:
		gate.queue_free()
		await frames(3)
	var is_early := key in ["guardian","home"]
	var chosen := {"garden_arrival":"keep" if key == "broken" else "share",
		"time":"power" if key in ["god","loop"] else "memory",
		"space":"rift" if key == "home" else "memory",
		"gravity":"power" if key == "god" else "memory", "void":"memory",
		"book_betrayal":key if is_early else "fight",
		"judgment":key if key in ["god","broken"] else "forgive", "name":"name"}
	var canceled := false
	var event := ""
	var completed := false
	for i in 145:
		await frames(3)
		var film := stage.get_node_or_null("ChapterFilm") as FILM
		if film:
			if film.key == key:
				visits[key] = true
			if key in ["secret","broken","home","god"] or film.key == key or not captured.has(film.key):
				await _read(film)
			else:
				film._finish()
			continue
		var page := stage.get_node_or_null("StoryChoice")
		if page:
			var decision := R.next_event(GameManager.flags)
			var action := str(chosen.get(decision, ""))
			if page.find_child("garden", true, false):
				action = "garden"
				completed = true
			elif page.find_child("confirm", true, false):
				action = "confirm" if canceled else "back"
				canceled = true
			elif page.find_child("name", true, false):
				action = "name"
			var button := page.find_child(action,true,false) as Button
			if button == null:
				check(false,"missing choice " + action + " on " + decision)
				return
			if action == "rift" or (key == "god" and action == "god"):
				await _capture(action)
			if action == "share" and key == "guardian":
				var touch := InputEventScreenTouch.new()
				touch.pressed = true
				touch.position = button.get_global_rect().get_center()
				get_viewport().push_input(touch, true)
			elif action == "fight":
				var input := InputEventKey.new()
				input.keycode = KEY_ENTER
				input.pressed = true
				get_viewport().push_input(input)
				input.pressed = false
				get_viewport().push_input(input)
			else:
				button.pressed.emit()
			continue
		if completed: break
		if stage.has_node("Transitions/Covenant") and not GameManager.flags.get("scribe_defeated",false):
			check(not is_early and GameManager.flags.story_book_betrayal, key + " duel only after refusal")
			# Simulate return from the separate combat fixture.
			stage.get_node("Transitions/Covenant").queue_free()
			GameManager.unlock_door("scribe_defeated")
		event = R.next_event(GameManager.flags)
		if event.is_empty():
			for seal in R.SEALS:
				if not GameManager.flags.get(R.SEALS[seal], false):
					GameManager.unlock_door(R.SEALS[seal])
					break
		story.set_process(true)
	check(completed and canceled and not get_tree().paused and not stage.player.is_talking, key + " confirm/back and release")
	GameManager.load_game()
	var state: Dictionary = GameManager.flags.get(R.ROUTE, {})
	check(state.get("ending") == key and key in R.history(GameManager.flags) and R.next_event(GameManager.flags) == "", key + " persists without repeating")
	check(GameManager.flags.get("scribe_defeated",false) != is_early, key + " correct boss state")
	check(state.get("space") == chosen.space and state.get("bread") == chosen.garden_arrival, key + " keeps early choices")


func _read(film: FILM) -> void:
	captured[film.key] = true
	while not film._closed:
		film._process(0.75)
		if film._closed: break
		film._reveal()
		await get_tree().process_frame
		if film._subtitle.get_line_count() > 2:
			print("OVERFLOW ", film.key, " ", film._subtitle.text)
			art_ok = false
		if film.shot in ["cabbage","still","knock_god","friends","ashes","signature","guardian","starport","drawing","again","tear","seal"]:
			await _capture(film.shot)
		film._next()


func _capture(key: String) -> void:
	if DisplayServer.get_name() == "headless" or captured.has("img" + key): return
	captured["img" + key] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://" + key + ".png")


func _menu() -> void:
	GameManager.return_to_main_menu()
	for i in 4000:
		await get_tree().process_frame
		if not GameManager.is_changing(): break
	await frames(40)
	var menu := get_tree().current_scene
	if not menu or not menu.has_method("_ask_new_game"):
		check(false, "menu loaded")
		return
	menu._ask_new_game()
	await frames(4)
	await _capture("plus")
	var page := menu.get_node("StoryChoice")
	page.find_child("plus",true,false).pressed.emit()
	await frames(5)
	check(menu.confirmation_panel.visible and GameManager.flags.has(R.ROUTE), "NG+ waits for overwrite confirmation")
	menu._confirm_new_game()
	await frames(44)
	var data := SaveSystem.load_data()
	check(data.flags.get(R.PLUS,false) and R.history(data.flags).size() == 7 and not data.flags.has(R.ROUTE) and data.player_level == 1, "fresh NG+ saves history only")
	var deadline := Time.get_ticks_msec() + 90000
	while GameManager.is_changing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	await frames(10)
	check(is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == GameManager.NEW_GAME_STAGE, "NG+ arrives at B1")
