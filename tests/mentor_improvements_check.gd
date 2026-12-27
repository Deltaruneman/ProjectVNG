extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
const B2 := "res://levels/level_1/basement_2.tscn"
const B3 := "res://levels/level_1/basement_3.tscn"
var player: Node

func run() -> void:
	if not "ArcanaMentorN210" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	manager.stage_changed.connect(_suppress_reward_ui)
	root.get_node("SaveSystem").save_path = "user://mentor-fixture.json"
	manager.reset()
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	manager.flags["story_b1_clear"] = true
	manager.flags["story_b2_arrival"] = true
	manager.flags["story_b3_arrival"] = true
	manager.flags["story_basement_annex_opened"] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	manager.flags["bsm1_room2"] = true
	manager.flags["bsm1_room3"] = true
	manager.change_stage(PATH, "f1_start", false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	player = stage.player
	player.invincible = true
	player.set_physics_process(true)
	await ticks(40)
	var settings := root.get_node("GameSettings")
	check(settings.binding_text(settings.bindings["active_skill_1"][0]).contains("Z") and settings.binding_text(settings.bindings["active_skill_2"][0]).contains("X") and settings.binding_text(settings.bindings["ultimate"][0]).contains("C"), "default combat bindings are Z X C")
	check(not settings.ACTIONS.has("jump") and not settings.ACTIONS.has("active_skill_3") and not settings.ACTIONS.has("active_skill_4"), "retired actions absent from rebind menu")
	for action in ["jump","active_skill_3","active_skill_4"]:
		check(InputMap.action_get_events(action).is_empty(), "retired binding empty " + action)
	var snapshot: Dictionary = settings.snapshot()
	var original_settings_path: String = settings.settings_path
	settings.settings_path = "user://mentor-settings-migration.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("meta","version",1)
	legacy.set_value("bindings","active_skill_3",[{"key":KEY_C},{}])
	legacy.set_value("bindings","active_skill_4",[{"key":KEY_V},{}])
	legacy.set_value("bindings","ultimate",[{"key":KEY_R},{}])
	legacy.save(settings.settings_path)
	settings.load_settings()
	settings.apply_bindings()
	check(settings.bindings.ultimate[0] == {"key":KEY_C} and not settings.bindings.has("active_skill_3"), "old R/C/V controls migrate to one C ultimate with retired skills ignored")
	settings.settings_path = original_settings_path
	settings.restore(snapshot)
	var original_unlocked: Array = []
	manager.weapon_form = "wind"
	for index in 4: manager.unlocked_skills.append("active_wind_%d" % (index+1))
	original_unlocked = manager.unlocked_skills.duplicate()
	manager.skill_points = 17
	check(manager.active_skill_loadout() == ["active_wind_1","active_wind_2"], "legacy four-skill save starts with first two equipped")
	check(manager.equip_active_skill("active_wind_4",0) and manager.equip_active_skill("active_wind_3",1), "book loadout can equip advanced owned spells")
	check(player.get_active_skill_id_for_slot(1) == "active_wind_4" and player.get_active_skill_id_for_slot(2) == "active_wind_3", "actual Player resolves equipped spells")
	check(player.get_active_skill_id_for_slot(3) == "" and player.get_active_skill_id_for_slot(4) == "", "Player cannot address retired third/fourth slot")
	check(manager.equip_active_skill("active_wind_4",1) and manager.active_skill_loadout() == ["active_wind_3","active_wind_4"], "equipping occupied spell swaps slots without duplication")
	check(not manager.equip_active_skill("active_fire_1",0) and not manager.equip_active_skill("active_wind_1",2), "invalid form and third equipment slot rejected")
	check(manager.unlocked_skills == original_unlocked and manager.skill_points == 17, "equipping preserves all unlocked spells and SP")
	manager.save_game()
	manager.flags.erase("combat_loadout:wind")
	manager.load_game()
	check(manager.active_skill_loadout() == ["active_wind_3","active_wind_4"], "equipped spells survive native disk reload")
	manager.equip_active_skill("active_wind_1",0)
	manager.equip_active_skill("active_wind_2",1)
	await idle()
	for pair in [[KEY_Z,"active_wind_1"],[KEY_X,"active_wind_2"]]:
		player._active_skill_cooldowns.clear()
		await key_down(pair[0],true)
		check(player._skill_button_held, "real key press begins aim " + str(pair[0]))
		await key_down(pair[0],false)
		await ticks(50)
		check(player.get_active_skill_cooldown_for_id(pair[1]) > 0, "real key release casts equipped spell " + str(pair[1]))
		await idle()
	for action in ["active_skill_3","active_skill_4"]:
		var previous: int = player.selected_active_slot
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		Input.parse_input_event(event)
		await ticks(3)
		event.pressed = false
		Input.parse_input_event(event)
		check(player.selected_active_slot == previous and not player._skill_button_held, "retired action cannot select or cast " + action)
	await idle()
	var before_y: float = player.global_position.y
	player.jump()
	Input.action_press("jump")
	await ticks(15)
	Input.action_release("jump")
	check(player.is_on_floor() and absf(player.global_position.y-before_y) < 0.12 and not player.can_start_ground_jump(), "direct and injected jump remain grounded")
	var hud := player.get_node("Hud")
	check(hud.SLOT_COUNT == 6 and hud._skill_slot_panels.size() == 6 and hud._slot_input_action(2) == "ultimate", "HUD contains two spells then ultimate plus defense/book")
	var mobile: Node = player.get_node("Hud/MobileLayer/MobileControls")
	mobile.visible = true
	mobile._base_texture = mobile._load_pack_texture(mobile.JOYSTICK_BACKGROUND_PATH)
	mobile._handle_texture = mobile._load_pack_texture(mobile.JOYSTICK_HANDLE_PATH)
	mobile._create_joystick()
	mobile._create_action_buttons()
	mobile._layout_controls()
	await ticks(3)
	check(not mobile._button_nodes.has("jump") and not mobile._button_nodes.has("active_skill_3") and not mobile._button_nodes.has("active_skill_4"), "touch has no retired action buttons")
	check(mobile._button_labels.active_skill_1.text == "Z" and mobile._button_labels.active_skill_2.text == "X" and mobile._button_labels.ultimate.text == "C", "touch uses matching Z X C labels")
	mobile.visible = false
	var book: Node = player.get_node("Hud/SkillTreeLayer/SkillTree")
	book._choose_active_slot("active_wind_3")
	await ticks(2)
	var picker: AcceptDialog
	for child in book.get_children():
		if child is AcceptDialog and "hai ô" in child.title: picker = child
	check(picker != null and picker.visible, "actual skill book opens two-slot picker")
	if picker != null:
		await capture("mentor-equip-picker")
		var choices: Array[Button] = []
		for child in picker.find_children("*","Button",true,false):
			if child.text == "Gắn X": choices.append(child)
		check(choices.size() == 1, "picker exposes explicit X equip choice")
		if not choices.is_empty(): choices[0].pressed.emit()
	await ticks(3)
	check(manager.active_skill_loadout()[1] == "active_wind_3", "picker callback equips owned spell")
	manager.selected_ultimate_skill = "ultimate_wind_1"
	if not manager.unlocked_skills.has("ultimate_wind_1"): manager.unlocked_skills.append("ultimate_wind_1")
	player.rage = player.MAX_RAGE
	await key_down(KEY_C,true)
	await key_down(KEY_C,false)
	await ticks(2)
	check(player._ultimate_cinematic_running or player.get_ultimate_cooldown_remaining() > 0, "real C starts selected native ultimate")
	for i in 300:
		if not player._ultimate_cinematic_running: break
		await ticks(1)
	player._finish_ultimate_presentation()
	await idle()
	var fog: Node = stage.get_node("ExplorationFog")
	check(fog._floors.size() > 0 and fog.discovered.size() > 0, "native floor shroud initializes and explores spawn")
	var far := Vector3(74,1,90)
	check(not fog.is_discovered(far), "unvisited distant boss room starts concealed")
	var prop := MeshInstance3D.new()
	prop.name = "FogVisibilityProbe"
	prop.mesh = BoxMesh.new()
	stage.add_child(prop)
	prop.global_position = far
	fog._scan_visuals()
	fog._visibility_due = true
	fog._update_visuals(1.0)
	check(prop.layers == 0 and prop.process_mode != Node.PROCESS_MODE_DISABLED, "undiscovered object rendering hidden while processing remains unchanged")
	await capture("mentor-before-exploration")
	await place(far)
	player.invincible = true
	player.set_physics_process(true)
	await ticks(35)
	check(fog.is_discovered(far) and prop.layers != 0, "approach reveals actual floor and object")
	manager.save_game()
	var explored_count: int = fog.discovered.size()
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	player = stage.player
	player.invincible = true
	player.set_physics_process(true)
	fog = stage.get_node("ExplorationFog")
	await ticks(20)
	check(fog.is_discovered(far) and fog.discovered.size() >= explored_count, "exploration survives scene reload")
	var walls: GridMap = stage.get_node("B1/World/Wall")
	var floors: GridMap = stage.get_node("B1/World/Floor")
	var finder: Node = stage.get_node("B1/Pathfinder")
	finder.find_path(player.global_position,player.global_position+Vector3.RIGHT*2)
	var run_cells: Array[Vector3i] = _current_walkable_run(finder,floors)
	if run_cells.size() != 4:
		check(false,"current authored corridor has four unobstructed walkable cells")
		quit(1)
		return
	for cell in run_cells:
		check(floors.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM and finder._ids.has(cell), "current corridor retains authored floor/navigation at "+str(cell))
	var run_start: Vector3 = finder._point_of(run_cells[0])
	var run_end: Vector3 = finder._point_of(run_cells[3])
	await place(run_start)
	var helper: Node = stage.camera_rig._wall_occlusion
	await ticks(24)
	check(helper._grids.has(walls) and helper._grids[walls].active and not walls.visible, "opaque low-wall visuals replace source rendering only")
	var records: Array = helper._grids[walls].records
	check(records.size() == walls.get_used_cells().size(), "every wall collider retains one visual")
	var maximum := 0.0
	for record: Dictionary in records:
		if is_instance_valid(record.node):
			var bounds: AABB = record.node.transform * record.node.mesh.get_aabb()
			maximum = maxf(maximum,bounds.size.y)
	check(maximum <= stage.camera_rig.dungeon_wall_visual_height + 0.01 and maximum > 1.05, "wall mesh height lowered while retaining opaque presentation")
	await place(run_start)
	await idle()
	var start: Vector3 = player.global_position
	Input.action_press("right")
	await ticks(36)
	Input.action_release("right")
	await ticks(3)
	check(player.global_position.x > start.x + 2.5, "real input traverses current authored corridor east")
	var east: Vector3 = player.global_position
	Input.action_press("left")
	await ticks(36)
	Input.action_release("left")
	await ticks(3)
	check(player.global_position.x < east.x - 2.5, "real input traverses current authored corridor west")
	await place(run_start)
	await idle()
	Input.action_press("right")
	await key_down(KEY_SHIFT,true)
	await ticks(15)
	await key_down(KEY_SHIFT,false)
	Input.action_release("right")
	check(player.global_position.x > run_start.x+2.0, "native dash traverses current authored corridor")
	await idle()
	var wall_approach := Vector3.ZERO
	var closest := INF
	for record: Dictionary in records:
		var bounds: AABB = record.node.global_transform*record.node.mesh.get_aabb()
		var point := Vector3(bounds.get_center().x,start.y,bounds.get_center().z-2.0)
		var cell := floors.local_to_map(floors.to_local(point))
		if not finder._ids.has(cell): continue
		var distance := point.distance_squared_to(run_start)
		if distance < closest: closest = distance; wall_approach = point
	await place(wall_approach)
	var wall_hit: KinematicCollision3D = player.move_and_collide(Vector3(0,0,3),true)
	check(wall_hit != null, "opaque low visual retains solid high wall collision")
	check(absf(player.global_position.y - start.y) < 0.3, "current corridor retains supporting floor")
	var route: PackedVector3Array = finder.find_path(run_start,run_end)
	check(route.size()>1 and finder._ids.has(run_cells[1]), "enemy navigation follows the current authored corridor")
	await capture("mentor-corridor")
	var boss: Node = load("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate()
	stage.add_child(boss)
	boss.global_position = player.global_position + Vector3(21,0,0)
	await ticks(4)
	fog.reveal_region(AABB(boss.global_position - Vector3(4,4,4),Vector3(8,8,8)))
	fog._scan_visuals()
	fog._visibility_due = true
	fog._update_visuals(1.0)
	stage.get_node("MentorGuide")._refresh()
	check(stage.get_node("MentorGuide")._context_label.text.contains("DEMON SLIME") and not boss.get_node("BossPresentation").active, "assistant offers tactical hint before native boss intro/combat")
	await capture("mentor-preboss-hint")
	var presentation: Node = boss.get_node("BossPresentation")
	boss.get_node("Sprite3D").layers = 0
	presentation._begin()
	check(paused and boss.get_node("Sprite3D").layers != 0 and not stage.get_node("MentorGuide").visible, "native cinematic synchronously clears fog on boss before pausing and hides helper")
	await ticks(45)
	await capture("mentor-fog-boss-showcase")
	presentation._restore(false)
	boss.queue_free()
	await ticks(3)
	for size in [Vector2i(1280,720),Vector2i(720,1280),Vector2i(720,720)]:
		root.size = size
		await ticks(12)
		await capture("mentor-guide-%dx%d" % [size.x,size.y])
	var config: Resource = load("res://levels/level_1/room_1_waves.tres")
	var count := 0
	var roles: Array[String] = []
	for entry in config.waves.back().entries:
		count += entry.count
		roles.append(entry.enemy_scene.resource_path)
	check(count == 3 and roles.size() == 3, "actual B1 Room2 final wave has three actors across three existing roles")
	var wizard: Node = load("res://scenes/enemies/arcane/evil_wizard_1.tscn").instantiate()
	stage.add_child(wizard)
	wizard.global_position = player.global_position + Vector3.RIGHT * 3
	await ticks(2)
	wizard.invincible = false
	var before_effects: int = root.find_children("EnemyDeathPoof","Node2D",true,false).size()
	wizard.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, wizard.max_health + 100, player)
	check(wizard._death_feedback_played, "native lethal HurtArea damage triggers death feedback")
	var after_effects: int = root.find_children("EnemyDeathPoof","Node2D",true,false).size()
	wizard.health_changed.emit(0,wizard.max_health)
	check(after_effects == before_effects + 1 and root.find_children("EnemyDeathPoof","Node2D",true,false).size() == after_effects, "duplicate lethal signal cannot spawn a second death effect")
	await ticks(18)
	await capture("mentor-magical-death")
	for next_stage in [B2,B3]:
		manager.flags["bsm3_boss"] = true # Disable boss fight only for load/traversal layout lane.
		manager.change_stage(next_stage,"f2_start" if next_stage == B2 else "f3_start",false)
		stage = await loaded(next_stage)
		player = stage.player
		player.invincible = true
		player.set_physics_process(true)
		await ticks(25)
		check(stage.has_node("ExplorationFog") and stage.has_node("MentorGuide") and stage.camera_rig.waist_high_dungeon_walls, "fog/guide/low walls integrated " + next_stage)
		await capture("mentor-" + next_stage.get_file().get_basename())
		if next_stage == B2:
			manager.flags["story_b2_arrival"] = true
			var story: Node = stage.get_node("BasementStory")
			if story.busy:
				stage.player.finish_talk()
			var room: Node = stage.get_node("B2/Room1")
			await place(room.get_node("Trigger").global_position - Vector3.UP)
			await ticks(90)
			check(room._locked_in and room.wave_spawner._started, "native room trigger engages wave under fog")
			stage.get_node("RouteGuide")._update_goal()
			check(stage.get_node("RouteGuide")._objective._message.text.contains("Đợt") and stage.get_node("RouteGuide")._objective._message.text.contains("quái"), "objective displays native wave and remaining enemy progress")
			var shown := true
			for enemy in room.get_node("Enemies").get_children():
				if enemy is CharacterBody3D: shown = shown and not bool(enemy.get_meta("mentor_fog_hidden",false))
			check(shown, "active room enemies revealed before combat; no hidden attackers")
	manager.flags["b1_practice_v2"] = {"step":1}
	manager.flags.erase("bsm1_room2")
	manager.flags.erase("bsm1_room3")
	manager.flags.erase("story_b1_clear")
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	stage.get_node("ArcanaRewards").set_process(false)
	await ticks(15)
	check(stage.get_node("B1/Onboarding").step == 2, "legacy saved jump lesson migrates to melee without shifting later IDs")
	print("MENTOR_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func idle() -> void:
	for i in 180:
		if player.is_on_floor() and player.fsm.current_state.name.to_lower() in ["idle","run"]: return
		await ticks(1)

func key_down(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await ticks(3)


func _suppress_reward_ui(scene: Node) -> void:
	var controller := scene.get_node_or_null("ArcanaRewards")
	if controller != null: controller.set_process(false)


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false


func _current_walkable_run(finder: Node, floors: GridMap) -> Array[Vector3i]:
	var best: Array[Vector3i] = []
	var nearest := INF
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.4
	for candidate: Vector3i in finder._ids:
		var cells: Array[Vector3i] = []
		for index in 4:
			var cell := candidate+Vector3i(index,0,0)
			if not finder._ids.has(cell): break
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.collision_mask = 1
			query.transform = Transform3D(Basis.IDENTITY,finder._point_of(cell)+Vector3.UP*0.9)
			if not floors.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): break
			cells.append(cell)
		if cells.size()!=4: continue
		var point: Vector3 = finder._point_of(cells[1])
		var distance := point.distance_squared_to(Vector3(43,1,45))
		if distance<nearest: nearest=distance;best=cells
	return best
