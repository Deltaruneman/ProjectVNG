extends Node
var checks := 0
var failures := 0
var opening_cues: Array[String] = []
func check(ok: bool,label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)
func frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func wait_for(test: Callable,label: String) -> void:
	# Cold B1 shader and combat warmup can exceed 20 seconds on the desktop runner.
	var deadline := Time.get_ticks_msec()+90000
	while not test.call() and Time.get_ticks_msec()<deadline: await frames(1)
	check(test.call(),label)
	if not test.call(): get_tree().quit(1)
func choices() -> void:
	var deadline := Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		if Dialogic.current_state==Dialogic.States.AWAITING_CHOICE:
			while not Dialogic.Choices._choice_blocker.is_stopped(): await frames(1)
			await frames(3)
			return
		if Dialogic.current_state==Dialogic.States.REVEALING_TEXT: Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state==Dialogic.States.IDLE and Dialogic.current_timeline!=null: Dialogic.handle_next_event()
		await frames(2)
	check(false,"opening choice reached before timeout")
func finish_dialogue() -> void:
	for i in 160:
		if Dialogic.current_timeline==null:
			if GameManager.flags.get("story_basement_practice",false): return
			await frames(1)
			continue
		if Dialogic.current_state==Dialogic.States.REVEALING_TEXT: Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state==Dialogic.States.IDLE: Dialogic.handle_next_event()
		await frames(2)
	check(false,"accepted dialogue ends before timeout")
func capture(label: String) -> void:
	await frames(2)
	get_viewport().get_texture().get_image().save_png("user://possession-return-"+label+".png")
func saved() -> String:
	return FileAccess.get_file_as_string(SaveSystem.save_path) if SaveSystem.has_save() else ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not "ArcanaPossession-20261128" in OS.get_user_data_dir(): get_tree().quit(2); return
	run.call_deferred()

func movie_case(mode: String) -> void:
	var stage := GameManager.current_stage
	var story := stage.get_node("BasementStory")
	await frames(5)
	var movie := story.get_node_or_null("OpeningMovie")
	check(is_instance_valid(movie) and story.busy and stage.player.is_talking, "New Game movie locks the player")
	if not is_instance_valid(movie):
		get_tree().quit(1)
		return
	var player: VideoStreamPlayer = movie.video
	var button: Button = movie.skip
	if mode == "escape":
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(540, 960)
	check(player.is_playing() and player.bus == &"SFX" and Dialogic.current_timeline == null, "Video plays on SFX without a second opening")
	check(not GameManager.flags.get("story_possession", false), "Opening not recorded before completion")
	await frames(75)
	await capture("film-" + mode)
	var bounds := get_viewport().get_visible_rect()
	check(bounds.encloses(button.get_global_rect()) and button.is_visible_in_tree(), "Skip button visible inside viewport")
	check(button.text == "Bỏ qua" and button.icon == null, "opening labels the skip action")
	check(bounds.grow(0.1).encloses(player.get_global_rect()) and absf(player.size.x / player.size.y - 16.0 / 9.0) < 0.001, "Movie fits the viewport without stretching")
	if mode == "finish":
		await wait_for(func(): return stage.has_node("ChapterFilm"), "Landing hands off to interactive dialogue")
		var film = stage.get_node("ChapterFilm")
		await frames(260)
		check(film.key == "opening" and film.line == 0 and story.busy and not player.is_playing(), "First line waits with the movie stopped")
		await capture("book")
		for i in 70:
			if not is_instance_valid(film): break
			if film.line == 1 and film._subtitle.visible_characters == -1:
				await capture("hero")
			var press := InputEventMouseButton.new()
			press.position = Vector2(240, 215)
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = true
			get_viewport().push_input(press, true)
			press.pressed = false
			get_viewport().push_input(press, true)
			await frames(2)
		check(not story.busy, "Clicking through the last line releases the opening")
	elif mode == "escape":
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		get_viewport().push_input(key)
	else:
		for down in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			click.position = button.get_global_rect().get_center()
			get_viewport().push_input(click, true)
			await frames(1)
	await frames(15)
	var lesson = stage.get_node("B1/Onboarding")
	check(not story.busy and not is_instance_valid(movie) and not PauseMenu.is_open, "Movie and skip UI released without pausing")
	check(stage.player.can_interact() and stage.can_process() and stage.camera_rig.can_process(), "Movement and camera restored")
	check(GameManager.flags.get("story_possession",false) and GameManager.flags.get("story_basement_practice",false), "Both opening flags recorded")
	check(lesson.step == lesson.Lesson.MOVE and lesson._hud.visible and Dialogic.current_timeline == null, "Live MOVE tutorial starts once")
	await capture("move-" + mode)
	if failures > 0:
		get_tree().quit(1)
		return
	GameManager.return_to_main_menu()
	await wait_for(func(): return get_tree().current_scene.scene_file_path == GameManager.MAIN_MENU and not GameManager.is_changing(), "Menu after film")
	get_tree().current_scene._continue_game()
	await wait_for(func(): return not GameManager.is_changing() and is_instance_valid(GameManager.current_stage), "Continue after film")
	await frames(20)
	check(GameManager.flags.get("story_possession",false) and not GameManager.current_stage.get_node("BasementStory").busy and Dialogic.current_timeline == null, "Continue does not replay the film or dialogue")
	print("OPENING_MOVIE_RESULT ",mode," ",checks-failures,"/",checks)
	get_tree().quit(1 if failures else 0)

func run() -> void:
	var mode := "button"
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--opening="):
			mode = option.trim_prefix("--opening=")
	SaveSystem.save_path = "user://possession-return-fixture.json"
	GameManager.reset()
	SaveSystem.delete_save()
	Dialogic.signal_event.connect(func(arg: Variant):
		if arg in ["vn_08", "vn_release", "story_accept", "story_decline"]:
			opening_cues.append(str(arg)))
	GameManager.stage_changed.connect(func(stage: Stage):
		if mode == "fallback":
			stage.get_node("BasementStory").opening_path = "res://missing-opening.ogv"
		stage.player.invincible = true
		for enemy: Node in get_tree().get_nodes_in_group("enemies"): enemy.process_mode = Node.PROCESS_MODE_DISABLED)
	var menu: Control = load(GameManager.MAIN_MENU).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await frames(4)
	menu._new_game()
	await wait_for(func(): return not GameManager.is_changing() and is_instance_valid(GameManager.current_stage),"New Game completes loading")
	if mode != "fallback":
		await movie_case(mode)
		return
	await choices()
	var stage: Stage = GameManager.current_stage
	var story: Node = stage.get_node("BasementStory")
	check(story.busy and story._active=="possession" and stage.player.is_talking,"real opening timeline owns Player/world")
	check(Dialogic.Choices.get_choice_button(1).text=="Có" and Dialogic.Choices.get_choice_button(2).text=="Không","actual opening has Yes and No choices")
	await capture("choice")
	var before := saved()
	var had_save := SaveSystem.has_save()
	Dialogic.Choices.select_choice(2)
	await wait_for(func(): return get_tree().current_scene.scene_file_path==GameManager.MAIN_MENU and not GameManager.is_changing(),"No completes common loading into actual main menu")
	check(Dialogic.current_timeline==null,"No ends dialogue and leaves no root dialogue running")
	check(not GameManager.flags.get("story_possession",false),"No does not mark opening accepted")
	check(opening_cues == ["story_decline"],"No leaves before the magic transfer")
	opening_cues.clear()
	check(SaveSystem.has_save()==had_save and saved()==before,"No does not create/change checkpoint save")
	check(not get_tree().paused and GameManager.current_stage==null and not PauseMenu.is_open,"No returns usable title with no stale stage/pause")
	check(not is_instance_valid(stage),"declined stage is released")
	await capture("menu")
	menu = get_tree().current_scene
	menu._new_game()
	await wait_for(func(): return not GameManager.is_changing() and is_instance_valid(GameManager.current_stage),"New Game after refusal can load again")
	await choices()
	stage = GameManager.current_stage
	story = stage.get_node("BasementStory")
	check(story.busy and not story._accepted and not story._declined,"fresh opening offers choices again without stale decision")
	Dialogic.Choices.select_choice(1)
	await finish_dialogue()
	await frames(10)
	check(opening_cues == ["vn_08", "vn_release", "story_accept"],"Gift and release precede acceptance exactly once")
	check(GameManager.flags.get("story_basement_practice",false) and stage.get_node("ArcanaStory").picture == null,"Practice prompt ends with no leftover cinematic")
	var lesson = stage.get_node("B1/Onboarding")
	check(lesson.step == lesson.Lesson.MOVE and lesson._hud.visible,"Opening hands off to the visible movement tutorial")
	check(GameManager.flags.get("story_possession",false) and SaveSystem.has_save(),"Yes keeps normal acceptance and save")
	check(not story.busy and not stage.player.is_talking and stage.player.can_interact(),"Yes restores Player interaction")
	check(stage.process_mode!=Node.PROCESS_MODE_DISABLED and stage.camera_rig.process_mode!=Node.PROCESS_MODE_DISABLED,"Yes restores stage and camera processing")
	check(not GameManager.is_changing() and get_tree().current_scene==stage and Dialogic.current_timeline==null,"Yes remains in gameplay with finished dialogue")
	await capture("accepted")
	story._on_story_signal("story_decline")
	await frames(3)
	check(get_tree().current_scene==stage and not GameManager.is_changing(),"stray decline outside opening cannot return to title")
	GameManager.return_to_main_menu()
	await wait_for(func(): return get_tree().current_scene.scene_file_path==GameManager.MAIN_MENU and not GameManager.is_changing(),"accepted game can return to title")
	menu = get_tree().current_scene
	menu._continue_game()
	await wait_for(func(): return not GameManager.is_changing() and is_instance_valid(GameManager.current_stage),"accepted save can Continue")
	await frames(20)
	check(GameManager.flags.get("story_possession",false) and Dialogic.current_timeline==null and not GameManager.current_stage.get_node("BasementStory").busy,"Continue after Yes does not replay opening")
	print("POSSESSION_RETURN_RESULT ",checks-failures,"/",checks)
	get_tree().quit(1 if failures else 0)
