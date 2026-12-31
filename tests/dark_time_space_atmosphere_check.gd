extends Node3D

const ART := preload("res://assets/map/arcana_25d/atlas.gd")
const TIME_ART := preload("res://assets/map/arcana_25d/time_castle.gd")
const CASTLE_LIGHTS := preload("res://assets/map/arcana_25d/castle_lights.gd")
const SPACE_ART := preload("res://levels/level_1/space_castle/space_art.gd")

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)


func wait_frames(n: int = 8) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func load_stage(path: String, spawn: String) -> Stage:
	GameManager.change_stage(path, spawn, false)
	for i in 900:
		await get_tree().process_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == path:
			await wait_frames(12)
			return GameManager.current_stage
	return null


func capture(out_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://" + out_name)


func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		push_error("Run this fixture only in a disposable ArcanaVisualTrial project.")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(120.0, true).timeout.connect(func() -> void: get_tree().quit(2))
	run.call_deferred()


func _validate_atlas_rects(sheet: Texture2D, rects: Dictionary, label: String) -> void:
	check(sheet != null, label + " sheet loads")
	if sheet == null:
		return
	var img := sheet.get_image()
	var w := img.get_width()
	var h := img.get_height()
	check(w >= 512 and h >= 512, "%s dimensions valid (%dx%d)" % [label, w, h])
	var all_in_bounds := true
	var all_non_empty := true
	for key: String in rects:
		var r: Rect2 = rects[key]
		if r.position.x < 0 or r.position.y < 0 or r.end.x > w or r.end.y > h or r.size.x < 16 or r.size.y < 16:
			all_in_bounds = false
			print("OUT_OF_BOUNDS ", label, " ", key, " ", r, " sheet=", Vector2i(w, h))
			continue
		var opaque := 0
		for py in range(int(r.position.y), int(r.end.y), 4):
			for px in range(int(r.position.x), int(r.end.x), 4):
				if img.get_pixel(px, py).a > 0.5:
					opaque += 1
		if opaque < 8:
			all_non_empty = false
			print("EMPTY_CUTOUT ", label, " ", key, " opaque=", opaque)
	check(all_in_bounds, label + " all Rect2 cuts stay within texture bounds")
	check(all_non_empty, label + " all Rect2 cuts contain opaque sprite pixels")


func check_tower_ambient(stage: Stage) -> void:
	var cycle := stage.get_node("WorldCycle")
	var env := (stage.get_node("WorldEnvironment") as WorldEnvironment).environment
	var expected := lerpf(0.38, 0.30, cycle.darkness)
	check(is_equal_approx(env.ambient_light_energy, expected),
		"%s keeps soft ambient fill at the current hour (energy=%.3f)" % [stage.scene_file_path.get_file(), env.ambient_light_energy])


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://dark-time-space-atmosphere-check.json"
	get_tree().current_scene = null
	GameManager.reset()
	GameManager._booted = true
	for flag in [
		"story_possession", "story_basement_practice", "story_b1_clear",
		"story_b2_arrival", "story_b2_clear", "story_b3_arrival",
		"story_garden_first_arrival_seen", "story_garden_before_castle", "story_space_arrival_seen",
		"story_castle_first_arrival_seen", "story_castle_executioner_intro_seen",
		"story_castle_necromancer_intro_seen", "story_castle_b2",
		"story_aside_castle_b2", "story_aside_night", "story_chronos_arrival",
		"castle_executioner_defeated", "castle_necromancer_defeated",
		"castle_b2_hall", "castle_b2_armory", "castle_b2_archives",
		"castle_b2_observatory", "castle_b2_sanctum", "castle_b2_cleared",
		"castle_summit_chronos_defeated",
	]:
		GameManager.flags[flag] = true
	GameManager.flags["b1_practice_v2"] = {"step": 9}

	# 1. Validate regenerated atlases & Rect2 bounds
	_validate_atlas_rects(TIME_ART.SHEET, TIME_ART.PARTS, "time_castle.png")
	_validate_atlas_rects(CASTLE_LIGHTS.sheet(), CASTLE_LIGHTS.PARTS, "castle_lights.png")
	_validate_atlas_rects(SPACE_ART.SHEET, SPACE_ART.CUTS, "space.png")
	check(ART.HORIZONS != null and ART.HORIZONS.get_width() == 1536 and ART.HORIZONS.get_height() == 1024, "horizons.png keeps exact 1536x1024 layout")

	# 2. Basement retains the local aura alongside the brighter ambient light.
	var b1 := await load_stage("res://levels/level_1/basement_1.tscn", "f1_start")
	check(b1 != null, "Basement B1 loads")
	if b1 != null:
		b1.player.invincible = true
		check(b1.player.get_node_or_null("PlayerAuraLight") != null, "Basement keeps PlayerAuraLight")
		await capture("shot_basement.png")

	# 3. Time Castle (castle.tscn F1 + F2)
	var castle := await load_stage("res://levels/level_1/castle.tscn", "castle_start")
	check(castle != null, "Time Castle loads")
	if castle != null:
		castle.player.invincible = true
		var sun := castle.get_node_or_null("Sun") as DirectionalLight3D
		check(sun != null and sun.light_energy <= 0.35, "Time Castle Sun dimmed for gloomy mood (energy=%.3f)" % (sun.light_energy if sun else -1.0))
		check_tower_ambient(castle)
		check(castle.player.get_node_or_null("PlayerAuraLight") != null, "Time Castle mounts Basement PlayerAuraLight")
		check(castle.player.get_node_or_null("PlayerLightPool") != null, "Time Castle mounts Basement PlayerLightPool")
		var omnis := castle.find_children("*", "OmniLight3D", true, false)
		check(omnis.size() >= 10, "Time Castle mounts flickering lantern OmniLights (count=%d)" % omnis.size())
		await capture("shot_castle_f1_entry.png")
		castle.player.global_position = Vector3(54, 1.2, 32)
		castle.camera_rig.snap_to_target()
		await wait_frames(10)
		await capture("shot_castle_f1_arena.png")
		castle.player.global_position = Vector3(54, 9.2, 32)
		castle.camera_rig.snap_to_target()
		await wait_frames(10)
		await capture("shot_castle_f2_lunar.png")

	# 4. Castle B2 + Sky Ascent
	var b2 := await load_stage("res://levels/level_1/castle_b2.tscn", "")
	check(b2 != null, "Castle B2 loads")
	if b2 != null:
		b2.player.invincible = true
		check_tower_ambient(b2)
		var sky := b2.get_node("SkyAscent")
		check((sky.sky_color as Color).v < 0.2, "Castle B2 SkyAscent uses dark nocturnal storm color")
		var sun_b2 := b2.get_node_or_null("Sun") as DirectionalLight3D
		check(sun_b2 != null and sun_b2.light_energy <= 0.35, "Castle B2 Sun dimmed (energy=%.3f)" % (sun_b2.light_energy if sun_b2 else -1.0))
		var stair_mat: StandardMaterial3D = b2.get_node("TowerFlights/Flight3_tiles").mesh_library.get_item_mesh(4).surface_get_material(0)
		check(stair_mat.roughness < 0.25 and stair_mat.clearcoat_enabled and stair_mat.metallic > 0.1, "Castle B2 stairs preserve polished PBR test contract")
		check(b2.player.get_node_or_null("PlayerAuraLight") != null and b2.player.get_node_or_null("PlayerLightPool") != null, "Castle B2 mounts Basement player glow")
		check(b2.get_node_or_null("SkyAscent/AscentBeacons") != null, "Castle B2 mounts AscentBeacons light fixtures")
		await capture("shot_castle_b2_entry.png")
		b2.player.global_position = Vector3(52, 21.5, -38)
		b2.camera_rig.snap_to_target()
		await wait_frames(35)
		await capture("shot_castle_b2_sky.png")

	# 5. Castle Summit
	var summit := await load_stage("res://levels/level_1/castle_summit.tscn", "summit_from_b2")
	check(summit != null, "Castle Summit loads")
	if summit != null:
		summit.player.invincible = true
		var sun_s := summit.get_node_or_null("Sun") as DirectionalLight3D
		check(sun_s != null and sun_s.light_energy <= 0.35, "Castle Summit Sun dimmed (energy=%.3f)" % (sun_s.light_energy if sun_s else -1.0))
		check_tower_ambient(summit)
		var s_omnis := summit.find_children("*", "OmniLight3D", true, false)
		check(s_omnis.size() >= 8, "Castle Summit mounts perimeter gothic time light fixtures (count=%d)" % s_omnis.size())
		check(summit.player.get_node_or_null("PlayerAuraLight") != null and summit.player.get_node_or_null("PlayerLightPool") != null, "Castle Summit mounts Basement player glow")
		summit.player.global_position = Vector3(0, 1.2, 6.5)
		summit.camera_rig.snap_to_target()
		await wait_frames(12)
		await capture("shot_castle_summit.png")

	# 6. Space Castle Region 0 (Bến Tinh Vân)
	var space0 := await load_stage("res://levels/level_1/space_castle.tscn", "space_entry")
	check(space0 != null, "Space Castle Region 0 loads")
	if space0 != null:
		space0.player.invincible = true
		var sun_sp := space0.get_node_or_null("Sun") as DirectionalLight3D
		var env_sp := (space0.get_node("WorldEnvironment") as WorldEnvironment).environment
		check(sun_sp != null and sun_sp.light_energy <= 0.32, "Space Castle Sun dimmed (energy=%.3f)" % (sun_sp.light_energy if sun_sp else -1.0))
		check(env_sp.ambient_light_energy <= 0.30, "Space Castle ambient dimmed (energy=%.3f)" % env_sp.ambient_light_energy)
		check(space0.player.get_node_or_null("PlayerAuraLight") != null, "Space Castle mounts Basement PlayerAuraLight")
		check(space0.player.get_node_or_null("PlayerLightPool") != null, "Space Castle mounts Basement PlayerLightPool")
		var sp_omnis := space0.find_children("*", "OmniLight3D", true, false)
		check(sp_omnis.size() >= 12, "Space Castle mounts flickering gothic astral light fixtures (count=%d)" % sp_omnis.size())
		await capture("shot_space_dock.png")
		space0.player.global_position = Vector3(0, 1.2, 18.0)
		space0.camera_rig.snap_to_target()
		await wait_frames(10)
		await capture("shot_space_room.png")

	# 7. Space Castle Throne (Astral Regent arena)
	var throne := await load_stage("res://levels/level_1/space_throne.tscn", "space_throne_entry")
	check(throne != null, "Space Castle Throne loads")
	if throne != null:
		throne.player.invincible = true
		var th_omnis := throne.find_children("*", "OmniLight3D", true, false)
		check(th_omnis.size() >= 10, "Space Castle Throne mounts arena astral light fixtures (count=%d)" % th_omnis.size())
		check(throne.player.get_node_or_null("PlayerAuraLight") != null and throne.player.get_node_or_null("PlayerLightPool") != null, "Space Castle Throne mounts Basement player glow")
		throne.player.global_position = Vector3(0, 1.2, 6.0)
		throne.camera_rig.snap_to_target()
		await wait_frames(12)
		await capture("shot_space_throne.png")

	# 8. Garden (must remain bright & cozy)
	# Begin this daylight check at noon, independent of the previous stages' load times.
	var clock := GameManager.cycle_state()
	clock.elapsed = GameManager.WORLD_CYCLE.CYCLE_SECONDS * 0.25
	clock.night = false
	GameManager.flags[GameManager.WORLD_CYCLE.KEY] = clock
	var garden := await load_stage("res://levels/level_1/garden.tscn", "garden_start")
	check(garden != null, "Garden loads cleanly")
	if garden != null:
		var env_g := (garden.get_node("WorldEnvironment") as WorldEnvironment).environment
		check(env_g.ambient_light_energy >= 0.50, "Garden retains bright daytime ambient (energy=%.3f)" % env_g.ambient_light_energy)
		check(garden.player.get_node_or_null("PlayerAuraLight") == null, "Garden keeps ActorLighting disabled")
		await capture("shot_garden.png")

	print("DARK_TIME_SPACE_CHECK_SUMMARY checks=%d failures=%d" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
