extends "res://tests/basement_fixture_helpers.gd"
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(func(scene: Node) -> void: scene.get_node("ArcanaRewards").set_process(false))
	root.get_node("SaveSystem").save_path = "user://n226-grand-frames.json"
	manager.reset()
	for flag in ["story_castle_first_arrival_seen","story_castle_executioner_intro_seen","story_castle_necromancer_intro_seen","castle_executioner_defeated","castle_necromancer_defeated","castle_f2_room_a","castle_f2_room_b","castle_f2_room_c"]: manager.flags[flag] = true
	var path := "res://levels/level_1/castle.tscn"
	manager.change_stage(path,"",false)
	stage = await loaded(path)
	stage.get_node("ArcanaRewards").set_process(false)
	stage.get_node("MentorGuide").hide()
	stage.get_node("MentorGuide").set_process(false)
	stage.player.invincible = true
	stage.player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"): enemy.set_physics_process(false)
	var changes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://docs/validation/low-walls-decor-grand-torches-2026-12-05/grand-attack-crop-changes.json"))
	for kind in ["solar","lunar"]:
		var actor: Node = load("res://scenes/enemies/evolved/castle_"+kind+".tscn").instantiate()
		actor.position = stage.player.global_position + Vector3(5,0,0)
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor.found_player = null
		var sprite: Sprite3D = actor.get_node("Sprite3D")
		var ap: AnimationPlayer = actor.get_node("AnimationPlayer")
		var source: String = "res://assets/monsters/arcane/evolved/wizard_grand"+kind+".png"
		check(actor.is_in_group("castle_elites") and sprite.texture.resource_path == source, "Castle keeps Grand "+kind+" skin and elite combat")
		for entry in changes:
			if entry.sheet != "wizard_grand"+kind: continue
			var animation: Animation = ap.get_animation(entry.animation)
			var time: float = animation.track_get_key_time(0,entry.frame)
			sprite.flip_h = false
			ap.play(entry.animation)
			ap.seek(time+0.00001,true)
			ap.pause()
			var rect := Rect2(entry.new_rect[0],entry.new_rect[1],entry.new_rect[2],entry.new_rect[3])
			var offset := Vector2(entry.new_offset[0],entry.new_offset[1])
			check(sprite.texture.resource_path == source and sprite.hframes == 1 and sprite.vframes == 1, "cast frame never switches to another sheet "+kind+"/"+entry.animation+"/"+str(entry.frame))
			check(sprite.region_rect.is_equal_approx(rect) and sprite.offset.is_equal_approx(offset), "native cast frame uses isolated crop and grounded center "+kind+"/"+entry.animation+"/"+str(entry.frame))
			check(Rect2(Vector2.ZERO,sprite.texture.get_size()).encloses(sprite.region_rect), "cast crop stays within source texture "+kind+"/"+entry.animation+"/"+str(entry.frame))
			if int(entry.frame) == 3:
				await capture("n226-grand-"+kind+"-"+entry.animation+"-"+str(entry.frame))
			sprite.flip_h = true
			await ticks(2)
			check(is_zero_approx(sprite.offset.x) and is_zero_approx(sprite.get_aabb().get_center().x) and sprite.region_rect.is_equal_approx(rect), "mirrored cast stays centered in its own crop "+kind+"/"+entry.animation+"/"+str(entry.frame))
			if int(entry.frame) == 5:
				await capture("n226-grand-"+kind+"-"+entry.animation+"-"+str(entry.frame)+"-mirrored")
		actor.queue_free()
		await ticks(2)
	print("N226_FRAMES_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
