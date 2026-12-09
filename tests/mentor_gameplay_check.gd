extends Node3D

var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 2) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://mentor-" + label + ".png")
func _ready() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaMeleeN124":
		get_tree().quit(2)
		return
	run.call_deferred()
func run() -> void:
	SaveSystem.save_path = "user://mentor-fixture.json"
	GameManager.reset()
	await farm_checks()
	await cover_checks()
	print("MENTOR_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)

func farm_checks() -> void:
	var world := Node3D.new()
	add_child(world)
	var player := preload("res://scenes/player/player.tscn").instantiate() as Player
	player.name = "Player"
	world.add_child(player)
	player.set_physics_process(false)
	var markers := Node3D.new()
	markers.name = "Markers"
	world.add_child(markers)
	var plot := Marker3D.new()
	plot.name = "Plot_Test"
	markers.add_child(plot)
	var farm = load("res://levels/sketch/farm_controller.gd").new()
	world.add_child(farm)
	farm.data.seeds.broccoli = 2
	await frames()
	farm._open(plot)
	farm._choose(0)
	check(farm.data.seeds.broccoli == 1 and not farm.opened and not player.is_talking, "one seed plants and releases control without starting minigame")
	check(not farm._crop_ready(farm.data.plots.Plot_Test) and not farm._harvest(plot), "new crop grows and cannot be harvested early")
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	check(not farm.opened, "early harvest UI is rejected")
	farm.data.plots.Plot_Test.planted_at -= 91
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	check(player.is_talking and farm.opened and farm.timing.running, "mature crop harvest owns interaction and timing UI")
	farm.timing.set_process(false)
	farm.timing.attempt()
	check(farm.data.plots.Plot_Test.attempts == 0, "opening/held click cannot accidentally score immediately")
	farm.timing.elapsed = 0.7
	farm.timing.attempt()
	check(farm.data.plots.Plot_Test.attempts == 1 and farm.data.plots.Plot_Test.hits == 1, "green window records one successful round")
	farm._on_harvest_attempt(true)
	check(farm.data.plots.Plot_Test.attempts == 1, "stale duplicate round callback is rejected")
	farm._close()
	check(not player.is_talking and not farm.timing.running, "cancel releases player and freezes unfinished round")
	check(SaveSystem.load_data().flags.garden_farm_v1.plots.Plot_Test.attempts == 1, "completed round saved before leaving")
	farm.queue_free()
	await frames()
	farm = load("res://levels/sketch/farm_controller.gd").new()
	world.add_child(farm)
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	farm.timing.set_process(false)
	check(farm.timing.round_index == 1 and farm.data.seeds.broccoli == 1, "reload resumes second round without spending another seed")
	farm.timing.elapsed = 1.3
	farm.timing.attempt()
	farm.timing.elapsed = 1.0
	farm.timing.attempt()
	check(farm.data.produce.broccoli == 2 and not farm.data.plots.has("Plot_Test"), "three good timings grant two produce exactly once")
	farm._on_harvest_attempt(true)
	farm._harvest(plot)
	check(farm.data.produce.broccoli == 2, "duplicate finish/harvest cannot grant more produce")
	await capture("harvest-result")
	farm._close()
	farm._open(plot)
	farm._choose(0)
	farm.data.plots.Plot_Test.planted_at -= 91
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	farm.timing.set_process(false)
	for i in 3:
		farm.timing._process(2.0)
	check(farm.data.produce.broccoli == 3, "three timeouts still harvest one produce in six seconds")
	farm._close()
	farm.data.plots.Plot_Test = {"crop":"cucumber", "planted_at":Time.get_unix_time_from_system() - 91}
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	farm.timing.set_process(false)
	for i in 3:
		farm.timing._process(2.0)
	check(farm.data.produce.cucumber == 1, "old mature timestamp save uses harvest minigame")
	farm.data.produce.pineapple = 1
	farm._start_interaction()
	farm._show_panel(null, "brew")
	var before := GameManager.inventory.items.size()
	farm._brew("healing_potion")
	check(farm.data.produce.cucumber == 0 and farm.data.produce.pineapple == 0 and GameManager.inventory.items.size() > before, "harvested ingredients still brew a potion")
	farm._close()
	farm.data.seeds.spinach = 1
	farm._open(plot)
	farm._choose(2)
	farm.data.plots.Plot_Test.planted_at -= 91
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	farm.timing.set_process(false)
	farm.timing.elapsed = 0.7
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	farm._input(press)
	check(farm.data.plots.Plot_Test.attempts == 1, "remapped interact action performs timing input")
	for viewport_size in [Vector2i(480,270), Vector2i(270,480)]:
		get_window().content_scale_size = viewport_size
		await frames(3)
		farm._layout_ui()
		var bounds: Rect2 = farm.panel.get_global_rect()
		check(bounds.position.x >= 0 and bounds.position.y >= 0 and bounds.end.x <= farm.ui_root.size.x + 1 and bounds.end.y <= farm.ui_root.size.y + 1, "farm panel fits " + str(viewport_size))
	get_window().content_scale_size = Vector2i(480,270)
	await frames(3)
	farm.timing.elapsed = 1.3
	farm.timing.queue_redraw()
	await capture("timing")
	farm._close()
	farm.data.plots.Plot_Test = {"crop":"broccoli", "planted_at":Time.get_unix_time_from_system(), "timing_version":1, "attempts":1, "hits":1}
	farm._start_interaction()
	farm._show_panel(plot, "harvest")
	farm.timing.set_process(false)
	check(farm.timing.round_index == 1, "old active-tending save preserves completed rounds at harvest")
	farm._close()
	farm.data.plots.erase("Plot_Test")
	var before_conflict: Dictionary = farm.data.duplicate(true)
	var original_checkpoint: String = GameManager.checkpoint_id
	var original_stage: String = GameManager.checkpoint_stage
	GameManager.checkpoint_id = "invalid"
	GameManager.checkpoint_stage = ""
	farm._open(plot)
	farm._choose(0)
	check(farm.data == before_conflict, "checkpoint conflict cannot spend seeds or plant")
	farm._close()
	GameManager.checkpoint_id = original_checkpoint
	GameManager.checkpoint_stage = original_stage
	world.queue_free()
	await frames(4)

func cover_checks() -> void:
	for key in ["story_possession", "story_basement_practice", "story_b2_arrival", "story_b3_arrival", "story_b1_executioner_intro", "story_b2_necromancer_intro_seen"]:
		GameManager.flags[key] = true
	for floor_index in [1,2]:
		var stage := load("res://levels/level_1/basement_%d.tscn" % floor_index).instantiate() as Node3D
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		stage.get_node("BasementStory").set_process(false)
		var player := stage.get_node("Player") as Player
		player.set_physics_process(false)
		player.invincible = true
		player.finish_talk()
		for provider: RoomWaveSpawner in stage.find_children("WaveSpawner", "RoomWaveSpawner", true, false):
			provider._started = true
		await frames(4)
		var covers := stage.find_children("TacticalCover*", "Node3D", true, false)
		check(covers.size() == (2 if floor_index == 1 else 6), "authored cover count B" + str(floor_index))
		for cover: Node3D in covers:
			var p := cover.global_position
			check(cover.is_in_group("path_blockers"), "cover participates in enemy pathfinding")
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(-2, 0.8, 0), p + Vector3(2, 0.8, 0), 1)
			check(not stage.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "cover blocks aiming/projectile world ray")
			var pathfinder := stage.get_node("B%d/Pathfinder" % floor_index) as GridPathfinder
			var route := pathfinder.find_path(p + Vector3(-3,0,0), p + Vector3(3,0,0))

			check(route.size() >= 3, "enemy route can go around cover")
			player.global_position = p + Vector3(-2.5, 0.1, 0)
			player.velocity = Vector3.ZERO
			for i in 24:
				await get_tree().physics_frame
				player.velocity = Vector3(8,-1,0)
				player.move_and_slide()
			check(player.global_position.x < p.x - 1.0, "actual Player cannot walk through cover")
			player.global_position = p + Vector3(-2.5, 0.1, 2.3)
			for i in 44:
				await get_tree().physics_frame
				player.velocity = Vector3(8,-1,0)
				player.move_and_slide()
			check(player.global_position.x > p.x + 2.0, "actual Player walks around cover through side lane")
			player.global_position = p + Vector3(-2.5, 0.1, -2.3)
			player.velocity = Vector3.ZERO
			player.face_movement(Vector3.RIGHT)
			player.fsm.change_state(player.fsm.states.dash)
			for i in 13:
				await get_tree().physics_frame
				player.fsm._update(1.0 / 60.0)
				player.move_and_slide()

			check(player.global_position.x > p.x + 0.3, "actual Dash travels its full3m in the open side lane")
			player.fsm.change_state(player.fsm.states.idle)
			player.fsm._update(0.0)

		var sample: Node3D = covers[0]
		var enemy_scene := "res://scenes/enemies/skeleton/skeleton_warrior.tscn" if floor_index == 1 else "res://scenes/enemies/arcane/evil_wizard_2.tscn"
		var enemy := load(enemy_scene).instantiate() as EnemyCharacter
		enemy.position = sample.global_position + Vector3(-3, 0.1, 0)
		stage.get_node("B%d/Room%d/Enemies" % [floor_index, 2 if floor_index == 1 else 1]).add_child(enemy)
		enemy.exp_point_drop = 0
		player.global_position = sample.global_position + Vector3(3, 0.1, 0)
		player.invincible = true
		enemy.found_player = player
		for i in 360:
			await frames(1)
			if enemy.global_position.x > sample.global_position.x + 1.0:
				break
		print("ENEMY_DEBUG pos=",enemy.global_position," player=",player.global_position," target=",enemy.found_player," state=",enemy.get("state")," route=",GridPathfinder.find(enemy).find_path(enemy.global_position,player.global_position)," approach=",enemy.combat_approach_direction(player.global_position)," velocity=",enemy.velocity)
		check(enemy.global_position.x > sample.global_position.x + 1.0, "actual enemy steers around cover " + enemy_scene)
		enemy.queue_free()
		await capture("cover-b" + str(floor_index))
		stage.queue_free()
		await frames(5)
	get_tree().current_scene = self
