extends Node
const FX := preload("res://scenes/player/battle_vfx.gd")
const WARMUP := preload("res://ui/combat_warmup.gd")
var checks := 0
var failures := 0
var style_changes := 0
var preparation_steps := 0
var covered_steps := 0

func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
	print("PASS " if value else "FAIL ", label)

func _ready() -> void:
	if not "ArcanaWebPerf-20261205" in OS.get_user_data_dir():
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null # Keep the fixture alive through real scene changes.
	run.call_deferred()

func wait_loading() -> void:
	var deadline := Time.get_ticks_msec() + 60000
	while GameManager.is_changing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(not GameManager.is_changing(), "scene transition completes")
	if GameManager.is_changing():
		get_tree().quit(1)

func run() -> void:
	SaveSystem.save_path = "user://web-perf-fixture.json"
	GameManager.reset()
	var mobile := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	check(is_equal_approx(GameSettings.defaults.render_scale, 0.5 if mobile else 1.0), "device-specific fresh render scale")
	check(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items", "2D HUD retains native resolution")
	check(is_equal_approx(get_viewport().scaling_3d_scale, 0.5 if mobile else 1.0), "fresh device render scale applied to viewport")
	print("PERF device_mobile=", mobile, " default_render_scale=", GameSettings.defaults.render_scale, " applied_render_scale=", get_viewport().scaling_3d_scale)
	var previous_settings := GameSettings.snapshot()
	var previous_path: String = GameSettings.settings_path
	GameSettings.settings_path = "user://render-scale-fixture.cfg"
	GameSettings.values.render_scale = 0.75
	check(GameSettings.save_settings() == OK, "save explicit render preference")
	GameSettings.load_settings()
	check(is_equal_approx(GameSettings.values.render_scale, 0.75), "saved render preference survives mobile defaults")
	GameSettings.settings_path = previous_path
	GameSettings.restore(previous_settings)
	GameManager.flags["story_possession"] = true
	GameManager.stage_changed.connect(func(stage: Stage) -> void:
		stage.player.invincible = true)
	var started := Time.get_ticks_msec()
	GameManager.change_stage(GameManager.NEW_GAME_STAGE, "", false)
	var loader = GameManager._scene_loading
	loader._combat_warmup.progressed.connect(func(_done: int, _total: int) -> void:
		preparation_steps += 1
		if loader.busy and loader._root.visible and get_tree().paused:
			covered_steps += 1)
	await wait_loading()
	print("PERF entry_ms=", Time.get_ticks_msec() - started, " warmup_steps=", preparation_steps)
	check(loader._combat_warmup.prepared, "combat warmup completes before gameplay")
	check(preparation_steps == WARMUP.PIXEL_EFFECTS.size() + WARMUP.PVFX_EFFECTS.size() + WARMUP.SOUNDS.size() + WARMUP.SHADER_STEPS, "every curated resource and custom shader prepared")
	check(covered_steps == preparation_steps, "all preparation happens paused behind visible loading cover")
	check(not get_tree().paused and not loader.busy and not loader._root.visible, "loading releases pause and cover")
	check(loader._combat_warmup.get_child_count() == 0, "temporary render viewport freed")
	var texture_bytes := 0
	for source: String in ["pixelfx", "pvfx"]:
		var effects: Array = WARMUP.PIXEL_EFFECTS if source == "pixelfx" else WARMUP.PVFX_EFFECTS
		for id: String in effects:
			var before := Time.get_ticks_usec()
			var frames := FX.prepare_frames(source, id)
			var elapsed := Time.get_ticks_usec() - before
			check(frames != null and frames == FX.prepare_frames(source, id), "cached frames reused: " + id)
			if frames != null:
				var sheet := (frames.get_frame_texture("default", 0) as AtlasTexture).atlas
				texture_bytes += sheet.get_width() * sheet.get_height() * 4
			print("PERF cached_us=", elapsed, " effect=", id)
	print("PERF combat_texture_rgba_estimate_bytes=", texture_bytes)
	for sound: String in WARMUP.SOUNDS:
		check(FX.prepare_sound(sound) != null and FX.prepare_sound(sound) == FX.prepare_sound(sound), "cached audio reused: " + sound)
	if Dialogic.current_timeline != null:
		Dialogic.end_timeline(true)
	var stage := GameManager.current_stage
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var hud := stage.player.get_node("Hud") as PlayerHUD
	hud._skill_slot_highlight_remaining = 0.0
	hud._refresh_skill_bar()
	hud._refresh_rage_label()
	for style: StyleBoxFlat in hud._skill_slot_styles:
		style.changed.connect(func() -> void: style_changes += 1)
	var fill := hud._rage_bar.get_theme_stylebox("fill")
	fill.changed.connect(func() -> void: style_changes += 1)
	started = Time.get_ticks_usec()
	for index in 600:
		hud._refresh_skill_bar()
		hud._refresh_rage_label()
	print("PERF hud_600_refresh_us=", Time.get_ticks_usec() - started, " style_changes=", style_changes)
	if not OS.get_cmdline_user_args().has("--baseline-hud"):
		check(style_changes == 0, "idle HUD emits no redundant StyleBox changes")
	Input.action_press("dash")
	hud._refresh_skill_bar()
	check(hud._skill_slot_styles[hud.DASH_SLOT].border_width_left == 2, "pressed style updates immediately")
	Input.action_release("dash")
	hud._refresh_skill_bar()
	check(hud._skill_slot_styles[hud.DASH_SLOT].border_width_left == 1, "released style updates immediately")
	var previous_steps := preparation_steps
	GameManager.return_to_main_menu()
	await wait_loading()
	check(preparation_steps == previous_steps, "return to title skips combat preparation")
	GameManager.change_stage(GameManager.NEW_GAME_STAGE, "", false)
	await wait_loading()
	check(preparation_steps == previous_steps, "repeat entry reuses prepared combat resources")
	var previous_scene := get_tree().current_scene
	GameManager.change_stage("res://icon.svg", "", false)
	var deadline := Time.get_ticks_msec() + 12000
	while not loader._error and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(loader._error and get_tree().paused and get_tree().current_scene == previous_scene, "invalid scene retains paused outgoing stage")
	loader._cancel_failed_load()
	while loader.busy:
		await get_tree().process_frame
	check(not get_tree().paused and not GameManager.is_changing(), "failure return releases pause and transition lock")
	print("WEB_PERFORMANCE_RESULT ", checks - failures, "/", checks)
	get_tree().quit(1 if failures else 0)
