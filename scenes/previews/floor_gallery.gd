extends Node3D
## Hand-authored floor variants; all mutable state lives in an isolated preview.
const STYLE := preload("res://scenes/previews/basement_visual_style.gd")
const FLOORS := [
	{
		"title": "B1 · HẦM GIAM", "root": "B1",
		"scene": "res://levels/level_1/basement_1.tscn", "layout": "res://scenes/previews/floor_layouts/b1_crypt.tscn",
		"sample": Vector3(66, 2.5, 44), "rooms": ["Room1", "Room2", "Room3"],
		"centers": [Vector3(24, 0, 13), Vector3(66, 0, 44), Vector3(74, 0, 90)],
		"ambient": Color(0.96, 0.94, 0.90), "ambient_energy": 0.43, "torch_root": "B1",
		"floor_tint": Color.WHITE, "fill": Color("f1dab0"), "accent": Color("d1c7b6"), "torch": Color("ffb45e")
	},
	{
		"title": "B2 · KHO LƯU TRỮ", "root": "B2",
		"scene": "res://levels/level_1/basement_2.tscn", "layout": "res://scenes/previews/floor_layouts/b2_archive.tscn",
		"sample": Vector3(46, 2.5, 40), "rooms": ["Room1", "Room2", "Room3"],
		"centers": [Vector3(16, 0, 13), Vector3(46, 0, 44), Vector3(78, 0, 82)],
		"ambient": Color(0.96, 0.94, 0.90), "ambient_energy": 0.43, "torch_root": "B2",
		"floor_tint": Color.WHITE, "fill": Color("f1dab0"), "accent": Color("d1c7b6"), "torch": Color("ffb45e")
	},
	{
		"title": "B3 · ĐẠI SẢNH NGHI LỄ", "root": "B3",
		"scene": "res://levels/level_1/basement_3.tscn", "layout": "res://scenes/previews/floor_layouts/b3_ritual.tscn",
		"sample": Vector3(24, 2.5, 18), "rooms": ["BossRoom"],
		"centers": [Vector3(24, 0, 20)],
		"ambient": Color(0.96, 0.94, 0.90), "ambient_energy": 0.43, "torch_root": "B3",
		"floor_tint": Color.WHITE, "fill": Color("f1dab0"), "accent": Color("d1c7b6"), "torch": Color("ffb45e")
	}
]
var stage: Stage
var style: Node
var floor_index := 0
var candidate := true
var _busy := false
var _capture := false
var _label: Label
var _checks := 0
var _failures := 0
var _cells: Array[Vector3i] = []
var _walls: Array[Vector3i] = []
var _protected: Dictionary = {}
var _protected_after: Dictionary = {}

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		push_error("Use tools/run_visual_trial.ps1 -Gallery for isolated progress/settings")
		get_tree().quit(2)
		return
	_capture = "--capture" in OS.get_cmdline_user_args()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(270, 6)
	_label.size = Vector2(206, 34)
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", Color("f4dfac"))
	_label.add_theme_color_override("font_shadow_color", Color("100c1b"))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_label)
	_start.call_deferred()

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func _start() -> void:
	if _capture:
		await _run_checks()
	else:
		await _load_floor(0, true)

func _on_stage_exit() -> void:
	if not _busy:
		queue_free()

func _anchors(node: Node, result: Dictionary = {}) -> Dictionary:
	if node is Node3D and (node is Marker3D or str(node.name) in ["Trigger", "Entry1", "Exit1"]):
		result[str(stage.get_path_to(node))] = node.transform
	for child in node.get_children():
		_anchors(child, result)
	return result

func _load_floor(index: int, trial: bool) -> void:
	_busy = true
	_label.text = "Đang mở tầng…"
	if is_instance_valid(style):
		style.queue_free()
	if is_instance_valid(stage):
		stage.queue_free()
	await _frames(3)
	floor_index = index
	candidate = trial
	var config: Dictionary = FLOORS[index]
	SaveSystem.save_path = "user://floor-gallery-only.json"
	GameManager.reset()
	GameManager.equip_item(GameManager.grant_item("starter_blade"))
	GameManager.equip_item(GameManager.grant_item("healing_potion", 3))
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b2_arrival", "story_b3_arrival", "story_b1_clear", "story_b2_clear", "story_dark_fairy_intro"]:
		GameManager.flags[flag] = true
	stage = (load(config.scene) as PackedScene).instantiate() as Stage
	var root := stage.get_node(str(config.root)) as Node3D
	_cells.assign((root.get_node("World/Floor") as GridMap).get_used_cells())
	_walls.assign((root.get_node("World/Wall") as GridMap).get_used_cells())
	_protected = _anchors(root, {})
	# Tour setup uses existing cleared-room restore behavior to inspect full floors.
	for room_name: String in config.rooms:
		var room := root.get_node(room_name) as BasementRoom
		GameManager.flags[room.clear_flag] = true
	if trial:
		root.get_node("Decor").free() # Only this newly instantiated scene, before _ready.
		var layout := (load(config.layout) as PackedScene).instantiate() as Node3D
		layout.name = "Decor"
		root.add_child(layout)
	_protected_after = _anchors(root, {})
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.tree_exiting.connect(_on_stage_exit)
	var narrative := stage.get_node_or_null("BasementStory")
	if narrative != null:
		narrative.set_process(false)
	var rewards := stage.get_node_or_null("ArcanaRewards") as CanvasLayer
	if rewards:
		rewards.set_process(false)
		rewards.hide() # Tour-only cleared flags must not advertise unearned rewards.
	for hud in get_tree().get_nodes_in_group("hud"):
		if stage.is_ancestor_of(hud):
			var indicators := hud.get_node_or_null("EnemyIndicatorLayer") as CanvasLayer
			if indicators != null:
				indicators.hide()
	var finder := root.get_node("Pathfinder") as GridPathfinder
	if not finder.walkable_prefixes.has("Floor_"):
		print("SOURCE_PATHFINDER B", index + 1, " points=", finder.point_count(), " prefixes=", finder.walkable_prefixes)
		finder.walkable_prefixes.append("Floor_") # Preview-only compatibility, not a source fix.
		finder._astar.clear()
		finder._ids.clear()
		finder._built = false
	if trial:
		_register_cover_footprints(root.get_node("Decor"), root.get_node("World/Floor"))
	await _frames(12)
	for node in stage.find_children("*", "Node3D", true, false):
		if node.get_script() == preload("res://levels/objects/experience_point/floor_clear_chest.gd"):
			node.queue_free() # Remove tour-only restored reward visuals in this private instance.
	var story := stage.get_node_or_null("BasementStory")
	if story != null:
		story.set_process(false)
	stage.player.invincible = true
	stage.player.global_position = config.sample
	stage.player.velocity = Vector3.ZERO
	await _frames(35)
	stage.camera_rig.snap_to_target()
	if trial:
		style = STYLE.new()
		add_child(style)
		style.configure(stage, config)
	_update_label()
	_busy = false
	print("FLOOR_GALLERY_READY floor=", index + 1, " candidate=", trial)

func _register_cover_footprints(layout: Node3D, floor_map: GridMap) -> void:
	# Derived path-blocker markers only, never generated map or mesh geometry.
	# Native GridPathfinder otherwise marks only the center cell of a large prop.
	var rectangles: Array[Rect2] = []
	for child in layout.find_children("*", "Node3D", true, false):
		if child is DecorProp and child.collision_size != Vector3.ZERO:
			var prop := child as DecorProp
			var size := prop.collision_size
			var local_box := AABB(prop.collision_offset + Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
			var box: AABB = prop.global_transform * local_box
			rectangles.append(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)).grow(0.85))
	var markers := Node3D.new()
	markers.name = "CoverFootprintMarkers"
	layout.add_child(markers)
	for cell in floor_map.get_used_cells():
		var point := floor_map.to_global(floor_map.map_to_local(cell))
		for rectangle in rectangles:
			if rectangle.has_point(Vector2(point.x, point.z)):
				var marker := Marker3D.new()
				markers.add_child(marker)
				marker.global_position = point
				marker.add_to_group("path_blockers")
				break

func _update_label() -> void:
	_label.text = str(FLOORS[floor_index].title) + (" · MỚI" if candidate else " · GỐC") + "\nF1–F3: đổi tầng · F6: gốc/mới · Tham quan"

func _unhandled_key_input(event: InputEvent) -> void:
	if _busy or get_tree().paused or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_F1, KEY_F2, KEY_F3]:
		_load_floor(int(event.keycode - KEY_F1), candidate)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F6:
		_load_floor(floor_index, not candidate)
		get_viewport().set_input_as_handled()

func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print("PASS " if ok else "FAIL ", message)

func _freeze() -> void:
	stage.player.set_physics_process(false)
	for state in stage.player.fsm.get_children():
		state.set_physics_process(false)
	stage.player.face_movement(Vector3.RIGHT)
	stage.player.get_node("AnimationPlayer").pause()

func _save(name: String) -> void:
	await _frames(4)
	get_viewport().get_texture().get_image().save_png("user://" + name + ".png")

func _corridor_clear(from: Vector3, to: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.8
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, 1.98, from.z))
	query.motion = Vector3(to.x - from.x, 0, to.z - from.z)
	query.collision_mask = 1
	query.exclude = [stage.player.get_rid()]
	var fraction := stage.get_world_3d().direct_space_state.cast_motion(query)
	return fraction.size() == 2 and fraction[0] > 0.99

func _run_checks() -> void:
	for i in FLOORS.size():
		await _load_floor(i, false)
		_freeze()
		await _save("b" + str(i + 1) + "-before")
		await _load_floor(i, true)
		_freeze()
		await _save("b" + str(i + 1) + "-after")
		var config: Dictionary = FLOORS[i]
		var root := stage.get_node(str(config.root))
		_check(_protected == _protected_after, "B%d authored room/gate/spawn/reward transforms preserved" % (i + 1))
		_check(_cells == (root.get_node("World/Floor") as GridMap).get_used_cells() and _walls == (root.get_node("World/Wall") as GridMap).get_used_cells(), "B%d floor and wall cell layout preserved" % (i + 1))
		_check(style._original_library != style._trial_library and is_equal_approx(style._original_environment.ambient_light_energy, 0.3), "B%d original material/environment resources preserved" % (i + 1))
		_check(style._lights.size() >= 4 and style.shadow.surface_found, "B%d full-floor torch palette and grounded shadow active" % (i + 1))
		var pathfinder := root.get_node("Pathfinder") as GridPathfinder
		var all_routes := true
		for room_index in config.rooms.size():
			var room := root.get_node(str(config.rooms[room_index])) as BasementRoom
			var center: Vector3 = config.centers[room_index]
			for marker in room.find_children("*", "Marker3D", true, false):
				var path := pathfinder.find_path(center + Vector3.UP * 2, marker.global_position)
				if path.is_empty():
					print("ROUTE_MISSING B", i + 1, "/", room.name, "/", marker.name, " from=", center, " to=", marker.global_position)
					all_routes = false
			for gate in room.entry_gates + room.exit_gates:
				var path := pathfinder.find_path(center + Vector3.UP * 2, gate.global_position)
				if path.is_empty():
					print("ROUTE_MISSING B", i + 1, "/", room.name, "/", gate.name, " from=", center, " to=", gate.global_position)
					all_routes = false
			_check(_corridor_clear(center + Vector3(0, 0, -5), center + Vector3(0, 0, 5)), "B%d/%s real player-width capsule sweep clears central lane" % [i + 1, config.rooms[room_index]])
		_check(all_routes, "B%d native pathfinder connects room centers to every authored spawn/reward/gate" % (i + 1))
		# A real moving Player traverses the main aisle, using existing input/camera.
		var player := stage.player
		var center: Vector3 = config.centers[mini(1, config.centers.size() - 1)]
		player.global_position = center + Vector3(0, 2.5, -5)
		player.velocity = Vector3.ZERO
		player.set_physics_process(true)
		for state in player.fsm.get_children():
			state.set_physics_process(true)
		await _frames(35)
		var start := player.global_position
		Input.action_press("down")
		await _frames(70)
		Input.action_release("down")
		_check(player.global_position.z > start.z + 7.0 and player.is_on_floor(), "B%d real Player crosses intended layout aisle" % (i + 1))
		var old_size: Vector2i = get_viewport().size
		get_viewport().size = Vector2i(844, 390)
		await _frames(4)
		var hud := stage.get_node("Hud") as PlayerHUD
		var bounds := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
		var rect: Rect2 = hud._skill_bar_frame.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, hud._skill_bar_frame.size)
		_check(bounds.encloses(rect), "B%d native HUD remains inside landscape viewport" % (i + 1))
		get_viewport().size = old_size
		await _frames(3)
	# Verify actual input routing, not direct method calls, through a reload cycle.
	for keycode in [KEY_F1, KEY_F2, KEY_F3, KEY_F6, KEY_F6]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.pressed = true
		Input.parse_input_event(event)
		await _frames(1)
		while _busy:
			await _frames(1)
		var expected := 0 if keycode == KEY_F1 else (1 if keycode == KEY_F2 else 2)
		_check(floor_index == expected and is_instance_valid(stage), "actual gallery key loads expected floor " + str(keycode))
		_check(get_tree().get_nodes_in_group("player").size() == 1, "reload keeps exactly one actual Player")
	print("FLOOR_GALLERY_RESULT ", _checks - _failures, "/", _checks, " FAILURES=", _failures)
	print("FLOOR_GALLERY_OUTPUT ", OS.get_user_data_dir())
	get_tree().quit(0 if _failures == 0 else 1)
