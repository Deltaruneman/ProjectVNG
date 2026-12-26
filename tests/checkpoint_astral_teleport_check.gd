extends Node
## Verifies proximity checkpoint auto-activation, unified Space Castle crystal visual,
## and Portal of Astral teleportation to any visited area's checkpoint.

const POWERS := preload("res://scripts/divine_powers.gd")
const PROPS_SHEET := preload("res://assets/map/arcana_25d/props.png")
const CHECKPOINT_REGION := Rect2(32, 344, 249, 264)
const MAP := "res://levels/level_1/"

var stage: Stage
var passed := 0
var failed := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		get_tree().quit(3)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(180.0, true).timeout.connect(func() -> void: get_tree().quit(2))
	run.call_deferred()


func tick(n: int = 4) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func wait_stage(suffix: String) -> Stage:
	for i in 700:
		await get_tree().process_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) \
				and GameManager.current_stage.scene_file_path.ends_with(suffix):
			await tick(8)
			return GameManager.current_stage
	return null


func quiet_stage(s: Stage) -> void:
	if not is_instance_valid(s):
		return
	s.player.invincible = true
	for guide in get_tree().get_nodes_in_group("control_guide"):
		guide._close.pressed.emit()
	var story := s.get_node_or_null("BasementStory")
	if story != null:
		story.set_process(false)
	var mentor := s.get_node_or_null("MentorGuide")
	if mentor != null:
		mentor.set("_automatic_dialogue", false)
	for i in 120:
		if Dialogic.current_timeline == null:
			break
		Dialogic.end_timeline(true)
		await tick(2)


func verify_unified_crystal(cp: Node3D, label: String) -> void:
	var pillar := cp.get_node("PillarVisual") as MeshInstance3D
	var monolith := cp.get_node_or_null("MonolithVisual") as Sprite3D
	check(not pillar.visible, label + ": legacy 3D pillar hidden")
	check(monolith != null and monolith.visible, label + ": unified rune-stone monolith visible")
	if monolith != null and monolith.texture is AtlasTexture:
		var atlas := monolith.texture as AtlasTexture
		check(atlas.atlas == PROPS_SHEET and atlas.region == CHECKPOINT_REGION, label + ": monolith uses unified old checkpoint atlas region")
	else:
		check(false, label + ": monolith uses unified old checkpoint atlas region")
	check(cp.get_node_or_null("CheckpointSaveVFX") != null, label + ": Ori save VFX controller attached")
	check(cp.get_node_or_null("MapSprite") == null, label + ": no duplicate MapArt monolith sprite")


func press_f(echo := false) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F
		key.pressed = pressed
		key.echo = echo and pressed
		Input.parse_input_event(key)
		await tick(2)


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://checkpoint-astral-check.json"
	get_tree().current_scene = null
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_space_arrival_seen"] = true
	for key in ["possession", "basement_practice", "b1_clear", "b2_arrival", "b2_clear", "b3_arrival", "garden_first_arrival_seen", "garden_before_castle", "castle_first_arrival_seen"]:
		GameManager.flags["story_" + key] = true
	GameManager.flags["b1_practice_v2"] = {"step": 9}
	GameManager.flags["bsm1_room1"] = true

	# 1. Garden: unified Space Castle crystal + proximity auto-activation without F.
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement", false)
	stage = await wait_stage("garden.tscn")
	check(stage != null, "loaded garden.tscn")
	if stage == null:
		get_tree().quit(2)
		return
	await quiet_stage(stage)
	var garden_cp := stage.get_node("Transitions/Checkpoint_garden") as Area3D
	verify_unified_crystal(garden_cp, "Garden")
	check(GameManager.checkpoint_id.is_empty(), "Garden arrival does not pre-activate checkpoint before walking near")
	stage.player.health = 1.0
	stage.player.global_position = garden_cp.global_position + Vector3(0, 0.05, 1.45)
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await tick(10)
	check(garden_cp.overlaps_body(stage.player), "player overlaps Garden checkpoint proximity zone")
	check(GameManager.checkpoint_id == "garden_start" and GameManager.checkpoint_stage == MAP + "garden.tscn", "walking near Garden checkpoint auto-activates without pressing F")
	check(is_equal_approx(stage.player.health, stage.player.max_health), "auto-activation heals player to full health")
	check(not garden_cp._prompt.visible, "feedback takes priority over prompt")
	check(garden_cp._feedback.visible and garden_cp._feedback.text == "Đã lưu · Hồi đầy máu", "activation feedback displays")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://unified_cp_garden.png")

	# Verify camera occlusion fades unified MonolithVisual cleanly.
	stage.player.global_position = garden_cp.global_position + Vector3(0, 0.05, -1.6)
	stage.camera_rig.snap_to_target()
	await get_tree().create_timer(0.45, true).timeout
	var garden_monolith := garden_cp.get_node("MonolithVisual") as Sprite3D
	check(garden_monolith.modulate.a < 0.4, "Garden monolith fades when occluding player")

	# A saved stone waits for a fresh interact press.
	stage.player.global_position = garden_cp.global_position + Vector3(0, 0.05, 4.5)
	await tick(6)
	stage.player.health = 1.0
	stage.player.global_position = garden_cp.global_position + Vector3(0, 0.05, 1.45)
	await tick(8)
	check(stage.player.health == 1 and garden_cp._prompt.visible and garden_cp._prompt.text.contains("F"), "return waits for F with visible prompt")
	stage.camera_rig.snap_to_target()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://checkpoint_return.png")
	await press_f(true)
	check(stage.player.health == 1, "key echo cannot heal")
	await press_f()
	check(stage.player.health == stage.player.max_health, "F heals at a saved stone")
	stage.player.health = 1
	await tick(10)
	check(stage.player.health == 1, "remaining near a saved stone does not heal again")
	await press_f()
	check(stage.player.health == stage.player.max_health, "new F press heals without leaving")

	# 2. Basement 1: unified crystal + auto-activation.
	GameManager.change_stage(MAP + "basement_1.tscn", "", true)
	stage = await wait_stage("basement_1.tscn")
	check(stage != null, "loaded basement_1.tscn")
	await quiet_stage(stage)
	var b1_cp := stage.get_node("B1/Checkpoint_start") as Area3D
	verify_unified_crystal(b1_cp, "Basement 1")
	stage.player.global_position = b1_cp.global_position + Vector3(0, 0.05, 1.45)
	await tick(10)
	check(GameManager.checkpoint_id == "f1_start", "walking near B1 checkpoint auto-activates f1_start")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://unified_cp_b1.png")

	# 3. Space Castle I: unified crystal without duplicate Islands/Crystal prop.
	GameManager.change_stage(MAP + "space_castle.tscn", "space_entry", true)
	stage = await wait_stage("space_castle.tscn")
	check(stage != null, "loaded space_castle.tscn")
	await quiet_stage(stage)
	var space_cp := stage.get_node("WestCheckpoint") as Area3D
	verify_unified_crystal(space_cp, "Space Castle I")
	var duplicate_crystals := 0
	for child in stage.get_node("Islands").get_children():
		if child is Sprite3D and child.global_position.distance_to(space_cp.global_position) < 0.5:
			duplicate_crystals += 1
	check(duplicate_crystals == 0, "Space Castle has no duplicate crystal sprite over WestCheckpoint")
	stage.player.global_position = space_cp.global_position + Vector3(0, 0.05, 1.45)
	await tick(10)
	check(GameManager.checkpoint_id == "space_crystal", "walking near Space Castle checkpoint auto-activates space_crystal")

	# 4. Portal of Astral: only visited areas are listed; teleport works across areas!
	GameManager.flags["space_regent_defeated"] = true
	check(POWERS.equip("astral"), "equip Portal of Astral")
	# Reset visited checkpoints to a strict known set (only B1 + Garden + Space I; NOT Castle F2 or Space III).
	GameManager.flags.erase("story_castle_first_arrival_seen")
	GameManager.flags.erase("story_b2_arrival")
	GameManager.flags.erase("story_b3_arrival")
	GameManager.flags.erase("space_regent_defeated")
	# Keep astral unlocked via direct flag while checking non-inferred unvisited annex:
	GameManager.flags["space_regent_defeated"] = true
	var portal = stage.player.astral_power
	var destinations: Array[Dictionary] = portal.available_destinations()
	var ids: Array[String] = []
	for d in destinations:
		ids.append(str(d.id))
	check("f1_start" in ids and "garden_start" in ids and "space_crystal" in ids, "visited checkpoints appear in Astral destinations")
	check("b2_annex_entry" not in ids, "unvisited B2 annex checkpoint is excluded")
	check(not portal.teleport_to(MAP + "basement_2.tscn", "b2_annex_entry"), "teleport_to rejects unvisited checkpoint")

	# Open Astral menu via real E key, cancel without cooldown, then re-open and teleport to Garden.
	var press := InputEventAction.new()
	press.action = "core_of_time"
	press.pressed = true
	Input.parse_input_event(press)
	await tick(4)
	check(portal.active and get_tree().paused and stage.has_node("AstralTeleportMenu"), "E opens AstralTeleportMenu and pauses cleanly")
	var close_btn := stage.get_node("AstralTeleportMenu").find_child("CloseButton", true, false) as Button
	check(close_btn != null, "AstralTeleportMenu has CloseButton")
	close_btn.pressed.emit()
	await tick(4)
	check(not portal.active and not get_tree().paused and portal.cooldown <= 0.0, "CloseButton cancels Astral menu without cooldown")

	# Teleport from Space Castle to Garden via area dropdown + map pin click, preserving HP!
	stage.player.health = 2.0
	check(portal.activate(), "Astral map opens for teleport")
	await tick(4)
	var map_menu := stage.get_node("AstralTeleportMenu")
	var dropdown := map_menu.find_child("AreaDropdownButton", true, false) as Button
	check(dropdown != null, "Area dropdown tab exists in Astral map")
	dropdown.pressed.emit()
	await tick(2)
	var garden_area := map_menu.find_child("Area_garden", true, false) as Button
	check(garden_area != null, "Garden area appears in dropdown tab")
	garden_area.pressed.emit()
	await tick(4)
	var garden_btn := map_menu.find_child("Dest_garden_start", true, false) as Button
	check(garden_btn != null, "Garden checkpoint pin present on Astral map")
	garden_btn.pressed.emit()
	stage = await wait_stage("garden.tscn")
	check(stage != null, "Portal of Astral teleports from Space Castle to Garden")
	if stage != null:
		await quiet_stage(stage)
		var spawn_pos: Vector3 = (stage.get_node("Transitions/Checkpoint_garden/Spawn") as Node3D).global_position
		check(stage.player.global_position.distance_to(spawn_pos) < 0.7, "player spawns at Garden checkpoint Spawn marker")
		await tick(20)
		check(is_equal_approx(stage.player.health, 2.0), "teleport preserves player health")
		check(GameManager.checkpoint_id == "space_crystal", "return to saved Garden does not replace Space respawn")

	# Also test teleporting to Castle F2 (once visited) -> verifies F2 floor visibility!
	GameManager.record_visited_checkpoint(MAP + "castle.tscn", "castle_f2_start")
	check(stage.player.astral_power.teleport_to(MAP + "castle.tscn", "castle_f2_start"), "Portal of Astral teleports to visited Castle F2")
	stage = await wait_stage("castle.tscn")
	check(stage != null, "loaded castle.tscn at F2")
	if stage != null:
		await quiet_stage(stage)
		check(stage.player.global_position.y > 7.5 and stage.current_level() == 1, "Castle F2 teleport places player on F2 and reveals upper floor")
		verify_unified_crystal(stage.get_node("F2/Transitions/Checkpoint_f2"), "Castle F2")

	# The ranked B3 stone uses the same interaction without rewriting its rank on repeat.
	GameManager.flags["b2_cleared"] = true
	GameManager.flags["story_b3_arrival"] = true
	GameManager.change_stage(GameManager.B3_STAGE, "b3_down", false)
	stage = await wait_stage("basement_b3.tscn")
	check(stage != null, "loaded ranked B3")
	if stage != null:
		await quiet_stage(stage)
		var ranked := stage.get_node("B3/Checkpoint_b3") as Area3D
		stage.player.global_position = ranked.global_position + Vector3.BACK
		await tick(10)
		check(GameManager.has_supported_b3_checkpoint(), "ranked B3 first contact saves")
		stage.player.global_position = ranked.global_position + Vector3.BACK * 4.5
		await tick(6)
		stage.player.health = 1
		stage.player.global_position = ranked.global_position + Vector3.BACK
		await tick(10)
		check(stage.player.health == 1 and ranked._prompt.visible, "ranked B3 re-entry waits for F")
		await press_f()
		check(stage.player.health == stage.player.max_health and GameManager.has_supported_b3_checkpoint(), "ranked B3 F heals without moving respawn")

	print("CHECKPOINT_ASTRAL_RESULT ", passed, "/", passed + failed, " FAILURES=", failed)
	get_tree().quit(0 if failed == 0 else 1)
