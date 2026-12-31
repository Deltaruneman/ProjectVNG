extends Node3D
const CYCLE := preload("res://scripts/world_cycle.gd")
var stage: Stage
var checks := 0
var failures := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	SaveSystem.save_path = "user://n160-cycle-fixture.json"
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func set_time(value: float) -> void:
	var data := GameManager.cycle_state()
	data.elapsed = value
	data.night = value >= CYCLE.PHASE_SECONDS
	GameManager.flags[CYCLE.KEY] = data
	GameManager.world_cycle_changed.emit()
func load_stage(path: String, clear_for_walk: bool = false) -> void:
	GameManager.set_process(false)
	if is_instance_valid(stage):
		stage.queue_free()
		await frames(4)
	GameManager.reset()
	GameManager._booted = true
	# Keep the pre-wave asides from pausing the live clock and carrying into later fixtures.
	for flag in ["story_aside_art", "story_aside_slime", "story_aside_warden"]:
		GameManager.flags[flag] = true
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b1_clear", "story_b2_clear", "story_b2_arrival", "story_b3_arrival", "story_garden_arrival", "story_garden_first_arrival_seen", "story_garden_before_castle", "story_dark_fairy_intro"]:
		GameManager.flags[flag] = true
	stage = (load(path) as PackedScene).instantiate() as Stage
	if clear_for_walk:
		for node in stage.find_children("*", "Node3D", true, false):
			if node is BasementRoom:
				GameManager.flags[node.clear_flag] = true
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	for name in ["BasementStory", "GardenStory"]:
		var story := stage.get_node_or_null(name)
		if story != null: story.set_process(false)
	stage.player.invincible = true
	await frames(12)
func count_item(id: String) -> int:
	var count := 0
	for item: Dictionary in GameManager.inventory.items.values():
		if item.definition == id: count += int(item.get("count", 1))
	return count
func capture(name: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n160-" + name + ".png")
func corridor_clear(from: Vector3, to: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.8
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, 1.98, from.z))
	query.motion = Vector3(to.x - from.x, 0, to.z - from.z)
	query.collision_mask = 1
	query.exclude = [stage.player.get_rid()]
	var result := stage.get_world_3d().direct_space_state.cast_motion(query)
	return result.size() == 2 and result[0] > 0.99
func _run() -> void:
	var data := CYCLE.read({})
	check(not data.night and data.elapsed == 0.0 and CYCLE.CYCLE_SECONDS == 300.0, "old save defaults day and full cycle is300seconds")
	CYCLE.advance(data, 149.99)
	check(not data.night, "day lasts through149.99seconds")
	CYCLE.advance(data, 0.02)
	check(data.night and absf(data.elapsed - 150.01) < 0.001, "night starts at150seconds")
	CYCLE.advance(data, 149.99)
	check(not data.night and is_zero_approx(data.elapsed) and data.phase_index == 2, "one complete300second cycle returns to day")
	CYCLE.advance(data, 750.0)
	check(data.night and data.phase_index == 7, "large delta wraps all crossed phase boundaries")
	check(CYCLE.read({CYCLE.KEY: {"elapsed": "invalid"}}).elapsed == 0.0, "malformed elapsed defaults safely")
	check(CYCLE.read({CYCLE.KEY: {"night": true}}).elapsed == 150.0, "phase-only legacy state migrates to night boundary")
	await load_stage("res://levels/level_1/basement_1.tscn")
	check(stage.get_node("B1/Decor").get_meta("layout_version", 0) == 1 and not GameManager.flags.has("bsm1_room2"), "actual campaign scene has new authored layout with uncleared combat rooms")
	GameManager.set_process(true)
	var before := float(GameManager.cycle_state().elapsed)
	await frames(35)
	check(GameManager.cycle_state().elapsed > before + 0.4, "clock advances on rendered frames without clearing a room")
	get_tree().paused = true
	before = float(GameManager.cycle_state().elapsed)
	await frames(12)
	check(GameManager.cycle_state().elapsed == before, "pause freezes the live clock")
	get_tree().paused = false
	stage.player.start_talk()
	before = float(GameManager.cycle_state().elapsed)
	await frames(10)
	check(GameManager.cycle_state().elapsed == before, "dialogue/talk state freezes the clock")
	stage.player.finish_talk()
	check(InventoryMenu.open_menu(), "actual inventory opens for clock guard")
	await frames(3)
	before = float(GameManager.cycle_state().elapsed)
	await frames(10)
	check(GameManager.cycle_state().elapsed == before, "actual inventory menu freezes the clock")
	InventoryMenu.close_menu()
	for i in 90:
		await frames()
		if not InventoryMenu.is_open: break
	await frames(3)
	check(not InventoryMenu.is_open and GameManager.cycle_state().elapsed > before, "closing inventory resumes the clock")
	GameManager.set_process(false)
	set_time(17.25)
	GameManager.record_cycle_room_clear("fixture:one")
	GameManager.record_cycle_room_clear("fixture:two")
	check(GameManager.cycle_state().elapsed == 17.25, "room clears do not advance or schedule the clock")
	set_time(183.25)
	GameManager.save_game()
	GameManager.flags.erase(CYCLE.KEY)
	GameManager.load_game()
	check(GameManager.is_night() and absf(GameManager.cycle_state().elapsed - 183.25) < 0.001, "save/load preserves live elapsed and phase")
	var checkpoint := GameManager._capture_checkpoint_progress()
	GameManager._checkpoint_progress = checkpoint
	set_time(201.0)
	GameManager._restore_checkpoint_progress()
	check(GameManager.cycle_state().elapsed == 201.0, "clock persists with world flags across inventory checkpoint rollback")
	# Real AI instances, no invented Tank scene: existing wizard_2 is the heavy role.
	set_time(0.0)
	var warrior := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	var mage := preload("res://scenes/enemies/skeleton/skeleton_mage.tscn").instantiate() as EnemyCharacter
	var heavy := preload("res://scenes/enemies/arcane/evil_wizard_2.tscn").instantiate() as EnemyCharacter
	for actor in [warrior, mage, heavy]:
		stage.get_node("B1/Room2/Enemies").add_child(actor)
		actor.position = Vector3(72, 1, 48)
		actor.set_physics_process(false)
	await frames(4)
	var base_speed := warrior.movement_speed
	var base_cooldown: float = warrior.get("attack_cooldown")
	var mage_cooldown: float = mage.get("attack_cooldown")
	var heavy_hp := heavy.max_health
	set_time(150.0)
	await frames(3)
	check(is_equal_approx(warrior.movement_speed, base_speed * 1.2) and is_equal_approx(warrior.get("attack_cooldown"), base_cooldown * 1.15), "night knight approaches faster with longer recovery")
	check(is_equal_approx(mage.get("attack_cooldown"), mage_cooldown * 1.25), "night mage casts less frequently")
	check(heavy.max_health == roundi(heavy_hp * 0.75), "existing heavy role has lower night HP")
	var damaged := heavy.health - 2.0
	heavy.health = damaged
	set_time(0.0)
	check(heavy.max_health == heavy_hp and heavy.health == damaged, "phase reversal never heals a damaged heavy")
	warrior.apply_skill_slow(10.0, 0.5)
	set_time(150.0)
	check(is_equal_approx(warrior.movement_speed, base_speed * 1.2 * 0.5), "night profile preserves active slow multiplier")
	warrior._skill_slow_remaining = 0
	warrior._update_skill_slow(1.0)
	set_time(0.0)
	var room := stage.get_node("B1/Room2") as BasementRoom
	room.wave_spawner.mark_completed()
	stage.player.position = Vector3(66, 1, 40)
	await frames(3)
	if not room._locked_in: room._on_body_entered(stage.player)
	check(room._locked_in and not room.night_at_entry, "real room locks day combat profile on entry")
	set_time(149.95)
	GameManager.set_process(true)
	await frames(12)
	GameManager.set_process(false)
	check(GameManager.is_night() and not room.night_at_entry and str(warrior.get_meta("phase_profile")) == "knight_day", "live clock crosses to night during combat without changing its existing profile")
	var later_wave := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	room.enemies.add_child(later_wave)
	later_wave.set_physics_process(false)
	await frames(3)
	check(str(later_wave.get_meta("phase_profile")) == "knight_day", "later waves retain the encounter entry phase after sky changes")
	var cycle_node := stage.get_node("WorldCycle")
	cycle_node._process(6.1)
	var dusk_energy: float = cycle_node._environment.ambient_light_energy
	set_time(225.0)
	check(cycle_node._environment.ambient_light_energy < dusk_energy and not room.night_at_entry, "illumination dims from sunset to midnight while encounter stays on day")
	# Reward phase is fixed at first entry, independent of later clock flips.
	set_time(150.0)
	GameManager.capture_room_phase("fixture_night_chest")
	set_time(0.0)
	GameManager.capture_room_phase("fixture_night_chest")
	GameManager.capture_room_phase("fixture_day_chest")
	set_time(150.0)
	check(GameManager.chest_has_night_herb("fixture_night_chest") and not GameManager.chest_has_night_herb("fixture_day_chest"), "first-entry chest eligibility cannot reroll when changing phase")
	var chest := preload("res://levels/objects/experience_point/floor_clear_chest.tscn").instantiate()
	chest.chest_id = "fixture_night_chest"
	chest.offscreen_indicator_enabled = false
	stage.add_child(chest)
	chest.position = Vector3(66, 1, 44)
	chest._open()
	var saved: Dictionary = GameManager.flags["chest_loot:fixture_night_chest"]
	check(saved.items.count("moon_herb") == 1, "actual night chest persists exactly one moon herb before animation")
	await frames(55)
	var herb_drops := 0
	for drop in get_tree().get_nodes_in_group("chest_drops"):
		if is_instance_valid(drop) and drop.item_id == "moon_herb":
			herb_drops += 1
			drop._collect(stage.player)
	await frames(3)
	check(count_item("moon_herb") == 1, "actual persisted chest pickup grants the moon herb")
	preload("res://levels/objects/experience_point/floor_clear_chest.gd").restore_pending(stage)
	await frames(3)
	check(count_item("moon_herb") == 1 and herb_drops <= 1, "restoring pending chest drops cannot duplicate a claimed herb")
	await load_stage("res://levels/level_1/garden.tscn")
	var farm := stage.get_node("Farm")
	stage.player.global_position = stage.get_node("RestPoint").global_position
	await frames(8)
	check(not GameManager.is_night(), "Garden begins from same shared day state")
	var garden_cycle := stage.get_node("WorldCycle")
	var art := stage.get_node("MapArt")
	var paint: Control = stage.get_node("GameplayBackdrop")._root
	var dawn := paint.modulate
	set_time(75.0)
	var noon := paint.modulate
	var noon_energy: float = stage.get_node("Sun").light_energy
	check(noon != dawn and not art._fireflies[0].visible, "Garden brightens from dawn to noon with fireflies hidden")
	var rest_area := stage.get_node("RestPoint/Interaction") as Area3D
	print("REST_DIAGNOSTIC position=", stage.player.position, " overlaps=", rest_area.get_overlapping_bodies().has(stage.player), " can_interact=", stage.player.can_interact(), " guard=", GameManager._phase_change_allowed(), " timeline=", Dialogic.current_timeline != null, " talking=", stage.player.is_talking, " menu=", stage.player._is_gameplay_menu_open())
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	Input.parse_input_event(event)
	await frames(3)
	check(GameManager.is_night(), "real Garden rest interaction jumps to next phase boundary")
	garden_cycle._process(6.1)
	var sunset := paint.modulate
	check(sunset != noon and sunset != dawn and sunset.r > sunset.b, "rest blends to a warm sunset")
	set_time(225.0)
	check(paint.modulate.b > paint.modulate.r and stage.get_node("Sun").light_energy < noon_energy and art._fireflies[0].visible, "midnight cools the horizon, dims sunlight and reveals fireflies")
	var gold := GameManager.gold
	var herb := GameManager.grant_item("moon_herb")
	check(GameManager.sell_trade_item(herb) and GameManager.gold == gold + 10, "night ingredient sells through existing trade without kill Gold")
	GameManager.grant_item("moon_herb")
	farm.data.produce["pineapple"] = 1
	farm._save()
	farm._start_interaction()
	farm._show_panel(null, "brew")
	var potions := count_item("healing_potion")
	farm._brew_moon()
	check(count_item("moon_herb") == 0 and farm._produce_count("pineapple") == 0 and count_item("healing_potion") == potions + 2, "actual Garden recipe atomically consumes herb+pineapple and grants two potions")
	farm._brew_moon()
	check(count_item("healing_potion") == potions + 2, "duplicate recipe activation cannot mint potions")
	await capture("moon-brewing")
	farm._close()
	await frames(4)
	# Production floor layouts: no gallery adapter, no floor material replacement.
	for number in 3:
		await load_stage("res://levels/level_1/basement_%d.tscn" % (number + 1), true)
		var root := stage.get_node("B%d" % (number + 1))
		var floor_map := root.get_node("World/Floor") as GridMap
		var finder := root.get_node("Pathfinder") as GridPathfinder
		check(root.get_node("Decor").get_meta("layout_version", 0) == 1 and finder.point_count() > 0, "B%d actual main layout has working native navigation" % (number + 1))
		check(floor_map.mesh_library == preload("res://assets/meshes/MVP_library.tres"), "B%d uses original floor library without per-floor filter materials" % (number + 1))
		var rooms := ["Room1", "Room2", "Room3"] if number < 2 else ["BossRoom"]
		for room_name in rooms:
			var combat_room := root.get_node(room_name) as BasementRoom
			var center := combat_room.get_node("Trigger").position as Vector3
			check(corridor_clear(center + Vector3(0, 0, -5), center + Vector3(0, 0, 5)), "B%d/%s physical player-width central lane clear" % [number + 1, room_name])
			var connected := true
			for marker in combat_room.find_children("*", "Marker3D", true, false):
				connected = connected and not finder.find_path(center, marker.global_position).is_empty()
			for gate in combat_room.entry_gates + combat_room.exit_gates:
				connected = connected and not finder.find_path(center, gate.global_position).is_empty()
			check(connected, "B%d/%s native paths reach authored spawns/rewards/gates" % [number + 1, room_name])
		var representative := root.get_node("Room2" if number < 2 else "BossRoom")
		var center := representative.get_node("Trigger").position as Vector3
		stage.player.position = center + Vector3(0, 2.5, -5)
		stage.player.velocity = Vector3.ZERO
		await frames(35)
		var start := stage.player.position
		Input.action_press("down")
		await frames(70)
		Input.action_release("down")
		check(stage.player.position.z > start.z + 7.0 and stage.player.is_on_floor(), "B%d real Player traverses authored aisle" % (number + 1))
		stage.player.set_physics_process(false)
		stage.player.face_movement(Vector3.RIGHT)
		stage.camera_rig.snap_to_target()
		set_time(75.0)
		var presentation := stage.get_node("WorldCycle")
		presentation._process(6.1)
		check(presentation._environment.ambient_light_color.is_equal_approx(Color(0.84, 0.83, 0.86)), "B%d uses neutral basement light at noon" % (number + 1))
		check(is_equal_approx(presentation._environment.ambient_light_energy, 0.46), "B%d reaches noon illumination" % (number + 1))
		await capture("b%d-day" % (number + 1))
		set_time(225.0)
		presentation._process(6.1)
		check(is_equal_approx(presentation._environment.ambient_light_energy, 0.33), "B%d reaches midnight illumination" % (number + 1))
		await capture("b%d-night" % (number + 1))
	print("N160_GAMEPLAY_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	print("N160_OUTPUT ", OS.get_user_data_dir())
	get_tree().quit(0 if failures == 0 else 1)
