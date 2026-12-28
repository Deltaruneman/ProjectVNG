extends "res://tests/space_regions_check.gd"
## Render in a disposable ArcanaVisualTrial project. Uses the inherited save guard.
const Film := preload("res://dialog/chapter_film.gd")
const Space := preload("res://levels/level_1/space_castle/space_cinematic.gd")


func run() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(960, 540)
	SaveSystem.save_path = "user://chapter-films.json"
	GameManager.reset()
	GameManager._booted = true
	get_tree().current_scene = null
	GameManager.change_stage(BASE + "garden.tscn", "garden_sealed")
	await travel("garden")
	if failed:
		get_tree().quit(1)
		return
	await _inspect("garden_arrival")
	check(GameManager.flags.get("story_garden_first_arrival_seen", false), "new arrival saved")
	for key: String in Film.SCRIPT.SCENES:
		if key == "garden_arrival":
			continue
		if key.begins_with("space_"):
			var ending := key == "space_farewell"
			GameManager.flags[Space.PENDING] = ending
			stage.add_child(Space.new(ending))
			await frames(5)
		else:
			Film.new().play(stage, key)
		await _inspect(key)
	check(GameManager.flags.get(Space.ARRIVAL, false) and not GameManager.flags.get(Space.PENDING, true), "Space flags complete")
	for escape in [true, false]:
		var film := Film.new()
		film.play(stage, "chronos_ending")
		await frames(5)
		if escape:
			var event := InputEventKey.new()
			event.keycode = KEY_ESCAPE
			event.pressed = true
			get_viewport().push_input(event)
		else:
			for down in [true, false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = film._skip.get_global_rect().get_center()
				click.pressed = down
				get_viewport().push_input(click, true)
				await frames(1)
		await frames(5)
		check(not is_instance_valid(film) and not get_tree().paused and stage.player.can_interact() and not PauseMenu.is_open, "skip restores controls, escape=" + str(escape))
	print("CHAPTER_FILM_RESULT ", passed, "/", passed + failed)
	get_tree().quit(1 if failed else 0)


func _inspect(key: String) -> void:
	var film := stage.get_node_or_null("ChapterFilm") as Film
	check(film != null and film.key == key and stage.player.is_talking and get_tree().paused and Dialogic.current_timeline == null, key + " owns input")
	if film == null:
		return
	var seen := {}
	var shots := {}
	var fits := true
	for i in 900:
		await get_tree().process_frame
		if not is_instance_valid(film) or film._closed:
			break
		if not seen.has(film.line) and film._subtitle.modulate.a > 0.95:
			seen[film.line] = true
			fits = fits and film._subtitle.get_line_count() <= 2 and film._subtitle.get_combined_minimum_size().y < 65
		var sample_time := 1.82 if film.shot == "palm" else (3.21 if film.shot == "reverse" else 0.72)
		if not shots.has(film.shot) and film.since_cut > sample_time:
			shots[film.shot] = true
			if OS.get_cmdline_user_args().has("shots"):
				await shot(key + "-" + film.shot)
		# Advance the film clock alone so the stage and input timing remain native.
		if is_instance_valid(film) and not film._closed:
			film._process(0.12)
	await frames(5)
	check(seen.size() == Film.SCRIPT.SCENES[key].size() and fits, key + " every subtitle fits")
	check(not stage.has_node("ChapterFilm") and not get_tree().paused and stage.player.can_interact(), key + " natural finish")
