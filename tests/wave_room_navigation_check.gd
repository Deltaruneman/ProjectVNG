extends Node
## Prepared actual-map encounters. Player stays fixed at one authored spawn marker.
var checks := 0
var failures := 0
var attacks := 0
const MAPS := ["basement_1", "basement_2", "basement_3", "castle", "castle_b2"]

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run.call_deferred()

func on_animation(animation: StringName) -> void:
	if "attack" in str(animation) or "castspell" in str(animation) or str(animation) in ["cast", "skill"]: attacks += 1

func run() -> void:
	SaveSystem.save_path = "user://wave-navigation-fixture.json"
	Engine.time_scale = 4.0
	for map in MAPS:
		var selection := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--room="): selection = argument.trim_prefix("--room=")
		if not selection.is_empty() and not selection.begins_with(map + "/"): continue
		GameManager.reset()
		GameManager.flags["b1_practice_v2"] = {"step": 9, "flow_revision": 4}
		# The F1 static bosses are separate encounters, outside this wave fixture.
		GameManager.flags["castle_executioner_defeated"] = true
		GameManager.flags["castle_necromancer_defeated"] = true
		for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_necromancer_intro", "story_dark_fairy_intro", "story_castle_first_arrival_seen", "story_castle_executioner_intro_seen", "story_castle_necromancer_intro_seen"]:
			GameManager.flags[flag] = true
		var stage := load("res://levels/level_1/%s.tscn" % map).instantiate() as Stage
		var rooms: Array[BasementRoom] = []
		for node in stage.find_children("*", "", true, false):
			if node is BasementRoom and node.wave_spawner != null:
				node._locked_in = true
				node.wave_spawner._started = true
				node.wave_spawner._pending_spawns = 1
				rooms.append(node)
		get_tree().root.add_child(stage)
		get_tree().current_scene = stage
		await frames(12)
		if Dialogic.current_timeline != null: Dialogic.end_timeline()
		for node in stage.find_children("*", "", true, false):
			if str(node.name) in ["BasementStory", "CastleStory", "Onboarding", "MentorGuide", "FloorCracks", "ArcanaStory"]:
				node.set_process(false)
		var hero := stage.player
		hero.set_physics_process(false)
		hero.invincible = true
		hero.is_invulnerable = true
		for room in rooms:
			if not selection.is_empty() and selection != map + "/" + str(room.name): continue
			var ancestor: Node = room
			while ancestor != stage:
				if ancestor is Node3D: ancestor.show()
				ancestor = ancestor.get_parent()
			# Use the real spawner's floor/body-clearance checks. Some raw authored
			# markers overlap decor and cannot physically contain a standing player.
			var quota := 0
			for wave in room.wave_spawner.config.waves:
				var count := 0
				for entry in wave.entries: count += entry.count
				quota = maxi(quota, count)
			var points: Array[Vector3] = await room.wave_spawner._find_spawn_positions(maxi(2, quota))
			check(points.size() >= quota, map + "/" + str(room.name) + " largest wave fits inside room with original clearance/spacing")
			var first: Vector3 = points[0]
			var farthest: Vector3 = first
			for point: Vector3 in points:
				if point.distance_squared_to(first) > farthest.distance_squared_to(first): farthest = point
			hero.global_position = first
			hero.velocity = Vector3.ZERO
			stage.camera_rig.snap_to_target()
			await frames(6)
			var candidates: Dictionary = {}
			for wave in room.wave_spawner.config.waves:
				for entry in wave.entries: candidates[entry.enemy_scene.resource_path] = entry.enemy_scene
			# Exercise every authored type in every room, including bosses after their showcase.
			for path: String in candidates:
				var actor := (candidates[path] as PackedScene).instantiate() as EnemyCharacter
				actor.position = room.enemies.to_local(farthest)
				actor.exp_point_drop = 0
				if "intro_seen" in actor: actor.set("intro_seen", true)
				room.enemies.add_child(actor)
				await frames(2)
				var presentation := actor.get_node_or_null("BossPresentation")
				if presentation != null:
					presentation.call("_restore", false)
					presentation.queue_free()
					actor.set_physics_process(true)
					actor.invincible = false
					actor.set_meta("boss_intro_pending", false)
				if Dialogic.current_timeline != null: Dialogic.end_timeline(true)
				get_tree().paused = false
				stage.process_mode = Node.PROCESS_MODE_INHERIT
				hero.is_invulnerable = true
				actor.anim_player.animation_started.connect(on_animation)
				attacks = 0
				var source_shape := hero.get_node("CollisionShape3D") as CollisionShape3D
				var player_query := PhysicsShapeQueryParameters3D.new()
				player_query.shape = source_shape.shape
				player_query.transform = source_shape.global_transform
				player_query.collision_mask = 1
				player_query.margin = 0.001
				check(hero.get_world_3d().direct_space_state.intersect_shape(player_query, 1).is_empty(), map + "/" + str(room.name) + " player placement is outside static props")
				var start := actor.global_position.distance_to(hero.global_position)
				for frame in 700:
					if attacks > 0: break
					await frames(1)
				var finish := actor.global_position.distance_to(hero.global_position)
				print("NAV_DETAIL ", map, "/", room.name, "/", path.get_file(), " from=", actor.global_position, " to=", hero.global_position, " target=", actor.found_player == hero, " state=", actor.get("state"), " sight=", actor.combat_line_clear(hero.global_position), " attacks=", attacks, " physics=", actor.is_physics_processing(), " path=", actor._pursuit_path.size())
				if attacks == 0 and actor.movement_enabled:
					var navigation := preload("res://scripts/room_pursuit_navigation.gd").for_actor(actor)
					print("NAV_GRAPH points=", navigation.graph.get_point_count(), " direction=", actor.combat_approach_direction(hero.global_position, 0.1), " collider=", actor.get_node("CollisionShape3D").global_position)
				check(actor.found_player == hero and attacks > 0, map + "/" + str(room.name) + "/" + path.get_file() + " stationary player approached/attacked %.2fm -> %.2fm" % [start, finish])
				if DisplayServer.get_name() != "headless" and (failures > 0 or path.ends_with("skeleton_mage.tscn") or path.ends_with("castle_grandmage.tscn")):
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("user://navigation-%s-%s-%s.png" % [map, room.name, path.get_file().get_basename()])
				for enemy in room.enemies.get_children():
					if enemy is EnemyCharacter: enemy.queue_free()
				await frames(6)
		get_tree().current_scene = self
		stage.queue_free()
		await frames(8)
	print("WAVE_ROOM_NAVIGATION_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
