extends Node
const FX := preload("res://scenes/player/battle_vfx.gd")
const WARMUP := preload("res://ui/combat_warmup.gd")
const CORE := preload("res://scenes/player/arcane_combat_core.gd")
const FEEDBACK := preload("res://ui/ui_feedback.gd")
const COIN := preload("res://levels/objects/experience_point/gold_coin.tscn")
const ORB := preload("res://levels/objects/experience_point/exp_point.tscn")
const NUMBERS := preload("res://ui/combat_damage_number.gd")
const SHOT := preload("res://scenes/enemies/skeleton/skeleton_bullet.gd")
const SHOT_SCENE := preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")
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
	var deadline := Time.get_ticks_msec() + 120000
	while GameManager.is_changing() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(not GameManager.is_changing(), "scene transition completes")
	if GameManager.is_changing():
		get_tree().quit(1)

# Report wall-clock intervals, since process delta can be clamped during a stall.
# Run the actual visual creation path without issuing a damaging attack.
func measure_burst(stage: Stage, id: String) -> void:
	for attempt in 2:
		var host := Node3D.new()
		stage.add_child(host)
		await get_tree().process_frame
		var start := Time.get_ticks_usec()
		CORE.spawn_pixelfx_burst(host, id, stage.player.global_position, 3.0)
		var setup := Time.get_ticks_usec() - start
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		print("PERF burst=", id, " attempt=", attempt + 1, " setup_us=", setup,
			" frame_us=", Time.get_ticks_usec() - start)
		host.queue_free()
		await get_tree().process_frame

func measure_pickups(stage: Stage) -> void:
	var signals := {"gold": 0, "inventory": 0, "skills": 0}
	var on_gold := func(_balance: int, delta: int) -> void: signals.gold += delta
	var on_inventory := func() -> void: signals.inventory += 1
	var on_skills := func() -> void: signals.skills += 1
	GameManager.gold_changed.connect(on_gold)
	GameManager.inventory_changed.connect(on_inventory)
	GameManager.skill_progress_changed.connect(on_skills)
	for attempt in 2:
		await get_tree().process_frame
		var coins: Array[GoldCoinPickup] = []
		var gold := GameManager.gold
		var xp := GameManager.experience
		var start := Time.get_ticks_usec()
		for index in 8:
			var coin := COIN.instantiate() as GoldCoinPickup
			stage.add_child(coin)
			coin.global_position = stage.player.global_position
			coins.append(coin)
		var orb := ORB.instantiate() as ExpPointPickup
		stage.add_child(orb)
		orb.global_position = stage.player.global_position
		var spawned := Time.get_ticks_usec()
		for coin in coins:
			coin._collect(stage.player)
			coin._collect(stage.player)
		var picked := Time.get_ticks_usec()
		var skill_count_after_gold: int = signals.skills
		orb._collect(stage.player)
		orb._collect(stage.player)
		var collected := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		print("PERF pickups=", attempt, " spawn_us=", spawned - start, " coins_us=", picked - spawned,
			" orb_us=", collected - picked, " frame_us=", Time.get_ticks_usec() - start)
		check(GameManager.gold == gold + 40 and GameManager.experience == xp + GameManager.PROGRESSION.EXP_PER_POINT, "eight coins and one orb award exactly once")
		check(signals.gold == 40 * (attempt + 1) and signals.inventory == 8 * (attempt + 1), "gold and inventory observers receive each pickup")
		check(skill_count_after_gold == attempt and signals.skills == attempt + 1, "only EXP notifies skill observers")
		check(int(SaveSystem.load_data().get("gold", -1)) == GameManager.gold, "pickup balance persisted")
		check(not is_instance_valid(orb) and not is_instance_valid(coins[0]), "collected areas removed")
		await get_tree().create_timer(0.5).timeout
	GameManager.gold_changed.disconnect(on_gold)
	GameManager.inventory_changed.disconnect(on_inventory)
	GameManager.skill_progress_changed.disconnect(on_skills)
	var balance := GameManager.gold
	check(GameManager.award_gold(3, "fixture-unique") and not GameManager.award_gold(3, "fixture-unique"), "named gold cannot be awarded twice")
	var saved := SaveSystem.load_data()
	check(int(saved.gold) == balance + 3 and "fixture-unique" in saved.collected_exp_points, "gold-only save persists amount and claim immediately")
	for kind in ["level_up", "checkpoint_save", "upgrade", "cooldown_ready", "heal"]:
		var start := Time.get_ticks_usec()
		var stream := FEEDBACK._sound_stream(kind)
		print("PERF sound=", kind, " prepare_us=", Time.get_ticks_usec() - start)
		check(stream != null and stream == FEEDBACK._sound_stream(kind), "feedback stream cached: " + kind)
		await get_tree().process_frame

func check_feedback_pool(stage: Stage) -> void:
	var voices := FEEDBACK._voices
	check(voices.size() == FEEDBACK.VOICE_COUNT, "bounded voice pool available")
	for kind in FEEDBACK.GAMEPLAY_SOUNDS:
		check(FEEDBACK._streams.has(kind), "shared sound prepared: " + kind)
	for i in FEEDBACK.VOICE_COUNT + 1:
		FEEDBACK.play(stage, "coin_pickup", 1.0, -18.0, "SFX")
	var playing := 0
	for voice in voices:
		if voice.playing and voice.stream == FEEDBACK._streams.coin_pickup:
			playing += 1
	check(playing == FEEDBACK.VOICE_COUNT, "overlapping pickup cues occupy distinct voices")
	var quietest := 0.0
	var loudest := -80.0
	for voice in voices:
		quietest = minf(quietest, voice.volume_db)
		loudest = maxf(loudest, voice.volume_db)
	check(is_equal_approx(loudest, -18.0), "first pickup retains requested volume")
	check(quietest < -24.0 if OS.has_feature("web") else is_equal_approx(quietest, -18.0), "only Web attenuates stacked pickup sounds")
	await get_tree().process_frame
	check(get_tree().root.has_node("UIFeedbackAudio"), "overflow uses transient audio player")
	await get_tree().create_timer(1.0).timeout
	check(not get_tree().root.has_node("UIFeedbackAudio"), "overflow player reclaimed")
	# Gameplay may be playing another cue in slot zero already.
	var idle: AudioStreamPlayer
	for voice in voices:
		if not voice.playing:
			idle = voice
			break
	FEEDBACK.play(stage, "pickup", 1.0, -12.0, "UI")
	check(idle != null and idle.playing and idle.stream == FEEDBACK._streams.pickup and idle.volume_db == -12.0, "idle voice reused with new cue and gain")

func check_reuse(stage: Stage) -> void:
	var hero := stage.player
	NUMBERS.show_hit(hero, 100, true)
	var label = get_tree().get_first_node_in_group(NUMBERS.GROUP)
	check(label != null, "visible hit creates a label")
	if label != null:
		label._process(NUMBERS.LIFETIME)
		check(not label.is_inside_tree(), "expired hit leaves the scene")
		NUMBERS.show_heal(hero, 3)
		check(label.is_inside_tree() and label.text == "+" + NUMBERS.STATS.text(3.0) and not label.is_critical and label.is_heal and not label.has_meta("lost_health") and label.self_modulate == Color.WHITE, "healing reuses hit label without critical state")
		for i in NUMBERS.MAX_NUMBERS + 4:
			NUMBERS.show_callout(hero, str(i), Color.WHITE)
		var live := get_tree().get_nodes_in_group(NUMBERS.GROUP)
		check(live.size() == NUMBERS.MAX_NUMBERS and live.back().text == str(NUMBERS.MAX_NUMBERS + 3), "same-frame burst keeps newest labels within cap")
		for item in live:
			item._process(NUMBERS.LIFETIME)

	var host := Node3D.new()
	stage.add_child(host)
	var origin := hero.global_position + Vector3.UP * 20.0
	var shot := SHOT.spawn(host, SHOT_SCENE)
	shot.global_position = origin
	shot.add_to_group("hostile_projectiles")
	var area := shot.get_node("HitArea3D") as HitArea3D
	area.attacker = hero
	check(shot.destroy_by_melee() and area.projectile_consumed and not shot.destroy_by_melee(), "pooled shot disarms immediately and only once")
	await get_tree().process_frame
	check(not shot.is_inside_tree() and not shot.is_in_group("hostile_projectiles") and area.attacker == null, "retired shot detached and source cleared")
	var again := SHOT.spawn(host, SHOT_SCENE)
	again.global_position = origin
	again.add_to_group("hostile_projectiles")
	check(again == shot and area.monitoring and not area.projectile_consumed and again._expiry.time_left > 0.0, "reuse restores monitoring and lifetime")
	again.linear_velocity = Vector3.RIGHT
	again.parry_from_player(hero)
	await get_tree().process_frame
	check(again.linear_velocity.x < 0.0 and area.collision_mask == 16 and not again.destroy_by_melee(), "reflected pooled shot travels back and resists melee")
	again._consume()
	await get_tree().process_frame
	check(not is_instance_valid(again), "reflected shot cannot enter the spare list")
	var expiry := SHOT.spawn(host, SHOT_SCENE)
	expiry.global_position = origin
	expiry.add_to_group("hostile_projectiles")
	expiry._expiry.start(0.01)
	await get_tree().create_timer(0.1).timeout
	check(is_instance_valid(expiry) and not expiry.is_inside_tree(), "timeout returns ordinary shot")
	host.free()
	check(not is_instance_valid(expiry), "scene exit frees spare bodies")

	var slash := FX.enemy_cleave(hero, hero.global_position, Vector3.RIGHT, 2.0, Color.RED)
	await get_tree().create_timer(1.0).timeout
	var next := FX.enemy_cleave(hero, hero.global_position, Vector3.LEFT, 3.0)
	check(is_instance_valid(next) and slash == next and next.frame == 0 and next.modulate == Color.WHITE, "cleave replays from frame zero with fresh tint")
	var lighting := stage.get_node("WorldCycle/ActorLighting")
	var torch := OmniLight3D.new()
	stage.add_child(torch)
	await get_tree().process_frame
	check(lighting._env_lights.count(torch) == 1, "new environmental light registered once")
	stage.remove_child(torch)
	check(not lighting._env_lights.has(torch), "light removed without full stage rescan")
	torch.free()
	var art := stage.get_node("MapArt")
	var planes := stage.get_viewport().get_camera_3d().get_frustum()
	check(not art._outside_view(hero.global_position, 0.0, planes) and art._outside_view(origin + Vector3.RIGHT * 500.0, 6.0, planes), "flicker volume keeps player area and skips distant decorations")


func run() -> void:
	SaveSystem.save_path = "user://web-perf-fixture.json"
	GameManager.reset()
	if OS.has_feature("web"):
		check(ProjectSettings.get_setting_with_override("audio/driver/output_latency") == 85, "Web requests a larger audio buffer")
		print("PERF audio_rate=", AudioServer.get_mix_rate(), " output_latency_s=", AudioServer.get_output_latency())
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
	GameManager.flags["story_basement_practice"] = true
	GameManager.stage_changed.connect(func(stage: Stage) -> void:
		stage.player.invincible = true)
	var started := Time.get_ticks_msec()
	GameManager.change_stage(GameManager.NEW_GAME_STAGE, "", false)
	var loader = GameManager._scene_loading
	# Dialogue can acquire a new pause before the next process frame.
	loader.finished.connect(func(success: bool) -> void:
		if success:
			check(not get_tree().paused and not loader.busy and not loader._root.visible, "loading releases pause and cover"))
	loader._combat_warmup.progressed.connect(func(_done: int, _total: int) -> void:
		preparation_steps += 1
		if loader.busy and loader._root.visible and get_tree().paused:
			covered_steps += 1)
	await wait_loading()
	print("PERF entry_ms=", Time.get_ticks_msec() - started, " warmup_steps=", preparation_steps)
	check(loader._combat_warmup.prepared, "combat warmup completes before gameplay")
	var common_steps := WARMUP.PIXEL_EFFECTS.size() + WARMUP.PVFX_EFFECTS.size() + WARMUP.SOUNDS.size() + WARMUP.SHADER_STEPS
	var first_wave_fx := ["bosses/reaper-scythe-wave", "bosses/reaper-void-spikes"]
	check(preparation_steps == common_steps + first_wave_fx.size(), "B1 prepares common and configured wave effects once")
	for id in first_wave_fx + ["pickups/gold-coin", "pickups/gold-burst", "pickups/exp-orb", "melee/enemy-cleave", "ui/skill-select", "ui/skill-upgrade", "explosions/plasma-explosion"]:
		check(FX._pixel_frames_cache.has(id), "cached before gameplay probe: " + id)
	check(not FX._pixel_frames_cache.has("fire/meteor") and not FX._pixel_frames_cache.has("bosses/necro-skull-bolt") and not FX._pixel_frames_cache.has("bosses/slime-magma-wave"), "starter B1 skips heavy weapon and B2 bosses")
	check(covered_steps == preparation_steps, "all preparation happens paused behind visible loading cover")
	check(loader._combat_warmup.get_child_count() == 0, "temporary render viewport freed")
	var retained_id: int = loader._combat_warmup._warning_material.get_instance_id()
	var halo_id: int = loader._combat_warmup._warning_halo.get_instance_id()
	var warning := WARMUP.TELEGRAPH.new()
	warning.setup_rectangle(1.25, 2.0, Color.RED)
	check(warning.material_override != loader._combat_warmup._warning_material, "attacks own their animated material")
	warning.free()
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
	for i in 5:
		await get_tree().process_frame
	await measure_burst(stage, "pickups/gold-burst")
	var hud := stage.player.get_node("Hud") as PlayerHUD
	hud._skill_slot_highlight_remaining = 0.0
	hud._refresh_skill_bar()
	hud._refresh_rage_label()
	for style: StyleBoxFlat in hud._skill_slot_styles:
		style.changed.connect(func() -> void: style_changes += 1)
	var rage_state := hud._rage_ready_state
	started = Time.get_ticks_usec()
	for index in 600:
		hud._refresh_skill_bar()
		hud._refresh_rage_label()
	print("PERF hud_600_refresh_us=", Time.get_ticks_usec() - started, " style_changes=", style_changes)
	if not OS.get_cmdline_user_args().has("--baseline-hud"):
		check(style_changes == 0, "idle HUD emits no redundant StyleBox changes")
		check(hud._rage_ready_state == rage_state, "idle HUD retains rage readiness")
	Input.action_press("dash")
	hud._refresh_skill_bar()
	check(hud._skill_slot_styles[hud.DASH_SLOT].border_width_left == 2, "pressed style updates immediately")
	Input.action_release("dash")
	hud._refresh_skill_bar()
	check(hud._skill_slot_styles[hud.DASH_SLOT].border_width_left == 1, "released style updates immediately")
	await measure_pickups(stage)
	await check_feedback_pool(stage)
	await check_reuse(stage)
	var first_voice := FEEDBACK._voices[0]
	var previous_steps := preparation_steps
	GameManager.return_to_main_menu()
	await wait_loading()
	check(preparation_steps == previous_steps, "return to title skips combat preparation")
	GameManager.change_stage(GameManager.NEW_GAME_STAGE, "", false)
	await wait_loading()
	check(preparation_steps == previous_steps, "repeat entry reuses prepared combat resources")
	check(loader._combat_warmup._warning_material.get_instance_id() == retained_id and loader._combat_warmup._warning_halo.get_instance_id() == halo_id, "both warning materials kept through title and reentry")
	check(FEEDBACK._voices.size() == FEEDBACK.VOICE_COUNT and FEEDBACK._voices[0] == first_voice, "same voice pool after title and reentry")
	var common_frames: SpriteFrames = FX._pixel_frames_cache.get("pickups/gold-coin")
	check(GameManager.inventory.equip(GameManager.inventory.grant("fire_grimoire")), "equip meteor weapon")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills.assign(["active_fire_1"])
	GameManager.flags["story_b2_arrival"] = true
	GameManager.change_stage("res://levels/level_1/basement_2.tscn", "", false)
	await wait_loading()
	var second_wave_fx := ["fire/magma-sigil", "fire/meteor", "fire/fire-charge", "fire/flame-pillar", "bosses/necro-skull-bolt", "bosses/necro-soul-nova", "bosses/slime-magma-wave", "fire/fireball"]
	for id in second_wave_fx:
		check(FX._pixel_frames_cache.has(id), "B2 cache populated: " + id)
	check(preparation_steps == previous_steps + second_wave_fx.size() and covered_steps == preparation_steps, "only new effects drawn under paused cover, shared sigil deduplicated")
	for id in first_wave_fx:
		check(not FX._pixel_frames_cache.has(id) and not FX._pixel_frames_cache.has(id + ":metadata"), "B1-only cache pair released: " + id)
	check(not FX._pixel_frames_cache.has("explosions/small-explosion"), "inactive staff explosion excluded")
	check(common_frames != null and FX._pixel_frames_cache.get("pickups/gold-coin") == common_frames, "global cache identity preserved")
	check(loader._combat_warmup.get_child_count() == 0, "incremental viewport freed")
	stage = GameManager.current_stage
	if Dialogic.current_timeline != null:
		Dialogic.end_timeline(true)
	for i in 5:
		await get_tree().process_frame
	await measure_burst(stage, "fire/meteor")
	await measure_burst(stage, "fire/flame-pillar")
	check(not get_tree().paused, "B2 running before failed transition")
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
