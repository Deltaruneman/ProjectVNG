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
	# With fixed FPS the inherited 900 ticks can pass before threaded loading finishes.
	var deadline := Time.get_ticks_msec() + 90000
	while GameManager.is_changing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	await travel("garden")
	if failed:
		get_tree().quit(1)
		return
	await _inspect("garden_arrival")
	check(stage.has_node("StoryChoice") and get_tree().paused, "bread is a player choice")
	stage.get_node("StoryChoice").find_child("share", true, false).pressed.emit()
	await frames(4)
	await _inspect("bread")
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
	await _expressions()
	await _read_inputs()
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


func _expressions() -> void:
	var original_form := GameManager.weapon_form
	var original_skills := GameManager.unlocked_skills
	var samples := {}
	for rows: Array in Film.SCRIPT.SCENES.values():
		for row: Array in rows:
			if row[1] not in [Film.SCRIPT.GIRL, Film.SCRIPT.BOOK]:
				continue
			var mood: int = row[4] if row.size() > 4 else 0
			var index := mood + (6 if row[1] == Film.SCRIPT.BOOK else 0)
			if not samples.has(index):
				samples[index] = row
	check(samples.size() == 12, "both speakers have six authored expressions")
	if samples.size() != 12:
		return
	var spell: Array = Film.SCRIPT.SCENES.opening.filter(func(row: Array) -> bool: return row[0] == "first_light")
	for slot in 9:
		var element: String = "" if not slot else ["fire", "ice", "lightning", "wind"][(slot - 1) / 2]
		var evolved := slot > 0 and slot % 2 == 0
		GameManager.weapon_form = element
		GameManager.unlocked_skills = []
		if evolved:
			GameManager.unlocked_skills.append("ultimate_" + element + "_2")
		var lines := []
		for i in (12 if slot == 0 else 6):
			lines.append(samples[i])
		var film := Film.new()
		film.play(stage, "expressions", null, lines)
		await frames(2)
		var expected_sheet := preload("res://ui/the_unknow_visuals.gd").sheet(element, 2 if evolved else 1)
		check(film._art.hero_sheet == expected_sheet, "stage gameplay sprite %d" % slot)
		for i in lines.size():
			film._process(1.5)
			if film._subtitle.visible_characters >= 0:
				_click()
			var texture := film._portrait.texture as AtlasTexture
			var expected := "book" if i >= 6 else ("base" if slot == 0 else element)
			var y := (i % 6) / 3 + (2 if evolved else 0)
			var rect := Rect2((i % 3) * 256, y * 256, 256, 256)
			check(texture != null and texture.atlas.resource_path.ends_with("/" + expected + "_faces.png")
				and texture.region == rect and not texture.get_image().is_invisible(), "portrait %d mood %d" % [slot, i])
			if OS.get_cmdline_user_args().has("faces"):
				await shot("face-%d-%d" % [slot, i])
			_click()
		await frames(3)
		var magic := Film.new()
		magic.play(stage, "magic", null, [spell.front()])
		await frames(2)
		magic._process(2.0)
		check(magic._art.hero_sheet == expected_sheet and magic._art.shot == "first_light", "magic gameplay sprite %d" % slot)
		if OS.get_cmdline_user_args().has("faces"):
			await shot("spell-%d" % slot)
		_click()
		await frames(3)
	GameManager.weapon_form = original_form
	GameManager.unlocked_skills = original_skills


func _click() -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = Vector2(240, 80)
		click.pressed = down
		get_viewport().push_input(click, true)


func _read_inputs() -> void:
	var film := Film.new()
	film.play(stage, "basement_1_clear")
	await frames(2)
	check(film._skip.text == "Bỏ qua" and not film._hint.visible, "silent shot has skip but no reading hint")
	film._process(2.5)
	film._process(0.15)
	check(film.line == 1 and film._subtitle.visible_characters > 0, "silent shot leads to partial text")
	_click()
	check(film.line == 1 and film._subtitle.visible_characters == -1, "one click reveals only")
	film._process(12.0)
	check(film.line == 1 and film._shade.modulate.a == 0, "full text waits")
	_click()
	check(film.line == 2 and film._subtitle.visible_characters == 0, "second click advances one line")
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = Vector2(150, 190)
		touch.pressed = down
		get_viewport().push_input(touch, true)
		var emulated := InputEventMouseButton.new()
		emulated.device = InputEvent.DEVICE_ID_EMULATION
		emulated.button_index = MOUSE_BUTTON_LEFT
		emulated.position = touch.position
		emulated.pressed = down
		get_viewport().push_input(emulated, true)
	check(film.line == 2 and film._subtitle.visible_characters == -1, "tap reveals once")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	get_viewport().push_input(space)
	space.echo = true
	get_viewport().push_input(space)
	check(film.line == 3 and film._subtitle.visible_characters == 0, "space advances and ignores repeats")
	film._process(12.0)
	check(not film._closed and film._shade.modulate.a == 0 and film._subtitle.visible_characters == -1, "last line stays readable")
	_click()
	await frames(4)
	check(not is_instance_valid(film) and not get_tree().paused, "last click releases pause")
	get_window().size = Vector2i(540, 960)
	await frames(4)
	film = Film.new()
	film.play(stage, "opening")
	await frames(5)
	var bounds := get_viewport().get_visible_rect().grow(0.1)
	check(bounds.encloses(film._skip.get_global_rect()) and bounds.encloses(film._frame.get_global_rect()), "portrait layout fits")
	var skip_touch := InputEventScreenTouch.new()
	skip_touch.position = film._skip.get_global_rect().get_center()
	skip_touch.pressed = true
	get_viewport().push_input(skip_touch, true)
	await frames(4)
	check(not is_instance_valid(film) and not get_tree().paused and stage.player.can_interact(), "touch skips whole chapter")
	get_window().size = Vector2i(960, 540)
	await frames(4)


func _inspect(key: String) -> void:
	var film := stage.get_node_or_null("ChapterFilm") as Film
	check(film != null and film.key == key and stage.player.is_talking and get_tree().paused and Dialogic.current_timeline == null, key + " owns input")
	if film == null:
		return
	var seen := {}
	var expected_lines := film._rows.size()
	var shots := {}
	var fits := true
	for i in 900:
		await get_tree().process_frame
		if not is_instance_valid(film) or film._closed:
			break
		if not seen.has(film.line) and (film._subtitle.text.is_empty() or film._subtitle.visible_characters == -1):
			seen[film.line] = true
			if film._subtitle.get_line_count() > 2 or film._subtitle.get_combined_minimum_size().y > 52:
				print("overflow ", key, " ", film.line, " ", film._subtitle.text)
				fits = false
		var sample_time := 1.82 if film.shot == "palm" else (3.21 if film.shot == "reverse" else 0.72)
		if not shots.has(film.shot) and film.since_cut > sample_time:
			shots[film.shot] = true
			if OS.get_cmdline_user_args().has("shots"):
				await shot(key + "-" + film.shot)
				# Text can finish revealing during capture. Inspect it before clicking.
				continue
		# Advance the film clock alone so the stage and input timing remain native.
		if is_instance_valid(film) and not film._closed:
			if film._subtitle.visible_characters == -1 and film.since_cut > sample_time:
				_click()
			else:
				film._process(0.24)
	await frames(5)
	check(seen.size() == expected_lines and fits, key + " every subtitle fits")
	if key != "garden_arrival":
		check(not stage.has_node("ChapterFilm") and not get_tree().paused and stage.player.can_interact(), key + " reader finish")
