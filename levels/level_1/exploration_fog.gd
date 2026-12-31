extends Node3D
## Discovery persists even while distant cleared rooms sleep.
const REGIONS := preload("res://levels/level_1/visibility_regions.gd")
const FLOOR_CLIP_SHADER := preload("res://levels/level_1/floor_visibility.gdshader")
const MIST_SHADER := preload("res://levels/level_1/exploration_mist.gdshader")
const MAP_ART := preload("res://assets/map/arcana_25d/atlas.gd")
const MIST_DISSOLVE_SECONDS := 1.2
var _mist_initialized := false
var _regions = REGIONS.new()
var _active_region := -1
var _seal: Node3D
var _annex_regions: Dictionary = {}
var _annex_cells: Dictionary = {}
var _visible_regions: Dictionary = {}
# Visibility history and combat still use _visible_regions. Only scenery is culled.
var _render_regions: Dictionary = {}
var _region_bounds: Dictionary[int, AABB] = {}
const MIST_CHUNK := 16.0
const HIDDEN_PASSAGE := preload("res://levels/level_1/basement_expansion/hidden_passage.gd")
var _connector_doors: Array[HIDDEN_PASSAGE] = []
var _visible_connectors: Array[HIDDEN_PASSAGE] = []
var _connector_room_regions: Dictionary = {}
var _edge_floor_owners: Dictionary[Vector3i, int] = {}
var _corner_floor_owners: Dictionary[Vector3i, int] = {}
var _visited_seeds: Dictionary = {}
var _visited_key := ""
var _lights: Dictionary = {}
# Gate roots also own GridMaps, which are not VisualInstance3D nodes.
var _room3_gates: Node3D
var _room3_threshold: Node3D
var _annex_gates: Dictionary = {}
var _cinematic_actor: WeakRef
var discovered: Dictionary = {}
var _stage: Stage
var _key := ""
var _floors: Array[Dictionary] = []
var _visuals: Dictionary = {}
# Only authored walls/decor are cached. Unknown visuals remain dynamic so new
# projectile/effect types cannot accidentally inherit a static visibility policy.
var _static_visuals: Dictionary = {}
var _dynamic_visuals: Dictionary = {}
var _annex_unlocked := false
var _player_layer := 0
var _scan_timer := 0.0
var _save_timer := 0.0
var _dirty := false
const SLEEP_MARGIN := 32.0
const WAKE_MARGIN := 24.0
var _room_regions: Dictionary[BasementRoom, int] = {}
var _room_bounds: Dictionary[int, AABB] = {}
var _sleeping: Dictionary = {}
var _visibility_due := true
# Derived render mask only; never saved as exploration or used to reveal actors.
var _visible_wall_floor: Dictionary = {}

func _ready() -> void:
	_stage = get_parent() as Stage
	_key = "exploration_v1:" + _stage.scene_file_path
	_visited_key = "room_vision_v1:" + _stage.scene_file_path
	var visited: Variant = GameManager.flags.get(_visited_key,{})
	_visited_seeds = visited.duplicate(true) if visited is Dictionary else {}
	var saved: Variant = GameManager.flags.get(_key, {})
	discovered = saved.duplicate(true) if saved is Dictionary else {}
	GameManager.flags[_key] = discovered
	get_tree().node_added.connect(_on_visual_added)
	setup.call_deferred()

func _cell_key(point: Vector3) -> String:
	return "%d:%d:%d" % [floori(point.x / 2), floori(point.y / 4), floori(point.z / 2)]

func is_discovered(point: Vector3) -> bool:
	return bool(discovered.get(_cell_key(point), false))

func _discover(point: Vector3) -> void:
	var key := _cell_key(point)
	if not discovered.has(key):
		discovered[key] = true
		_dirty = true

func setup() -> void:
	for candidate in _stage.find_children("*", "GridMap", true, false):
		var grid := candidate as GridMap
		if not "floor" in str(grid.name).to_lower() or grid.mesh_library == null: continue
		var centers: Array[Vector3] = []
		for cell in grid.get_used_cells():
			var item := grid.get_cell_item(cell)
			if not grid.mesh_library.get_item_list().has(item): continue
			var mesh := grid.mesh_library.get_item_mesh(item)
			if mesh == null: continue
			var local := Transform3D(grid.get_cell_item_basis(cell), grid.map_to_local(cell)) * grid.mesh_library.get_item_mesh_transform(item)
			var bounds: AABB = grid.global_transform * local * mesh.get_aabb()
			var point := Vector3(bounds.get_center().x, bounds.end.y + 0.045, bounds.get_center().z)
			centers.append(point)
		if centers.is_empty(): continue
		var fog := Node3D.new()
		fog.name = "UnexploredFloor"
		var plane := PlaneMesh.new()
		plane.size = Vector2(grid.cell_size.x, grid.cell_size.z)
		var material := ShaderMaterial.new()
		material.shader = MIST_SHADER
		plane.material = material
		add_child(fog)
		fog.position.y = 0.65
		_build_mist_chunks(fog, plane, centers)
		var floor_data := _clip_floor(grid, centers)
		material.set_shader_parameter("visibility_mask", floor_data.mist_texture)
		material.set_shader_parameter("mask_origin", Vector2(floor_data.mask_origin))
		material.set_shader_parameter("mask_size", Vector2(floor_data.mist_image.get_size()))
		floor_data.merge({"grid":grid, "fog":fog, "points":centers, "alpha":[]})
		_floors.append(floor_data)
	_regions.build(_stage, _floors)
	for candidate in _stage.find_children("*", "Node3D", true, false):
		if candidate is BasementRoom:
			candidate.entered.connect(reveal_room.bind(candidate))
			var trigger := candidate.get_node_or_null("Trigger") as Area3D
			if trigger == null: continue
			var region: int = _regions.region_at(trigger.global_position)
			if region < 0: continue
			_room_regions[candidate as BasementRoom] = region
			_room_bounds[region] = AABB(trigger.global_position, Vector3.ZERO)
	# Use the whole floor footprint, not the room origin (often the map origin).
	for key: Vector3i in _regions.regions:
		var region: int = _regions.regions[key]
		var point: Vector3 = _regions.points[key]
		if not _region_bounds.has(region):
			_region_bounds[region] = AABB(point, Vector3.ZERO)
		else:
			_region_bounds[region] = _region_bounds[region].expand(point)
		if _room_bounds.has(region):
			_room_bounds[region] = _room_bounds[region].expand(_regions.points[key])
	for room in _room_regions:
		var region := _room_regions[room]
		for gate in room.entry_gates + room.exit_gates:
			_room_bounds[region] = _room_bounds[region].expand(gate.global_position)
	for floor: Dictionary in _floors:
		var edges: Dictionary = floor.grid.get_meta("fog_edge_owners", {})
		for edge: Vector3i in edges:
			var region: int = _regions.regions.get(edges[edge], -1)
			if _regions.points.has(edge) and region >= 0:
				_edge_floor_owners[edge] = region
		var walls := floor.grid.get_parent().get_node_or_null("Wall") as GridMap
		if walls == null or floor.grid.get_parent().name != &"World":
			continue
		for point: Vector3 in floor.points:
			var key: Vector3i = _regions.cell(point)
			var owner: int = _regions.corner_floor_owner(key, walls)
			if owner >= 0:
				_corner_floor_owners[key] = owner
	_build_annex_regions()
	_room3_gates = _stage.get_node_or_null("B1/Room3/Gates")
	_room3_threshold = _stage.get_node_or_null("B1/Room3/Trigger")
	for candidate in _stage.find_children("*", "Node3D", true, false):
		if candidate is HIDDEN_PASSAGE and candidate.reveal_connector:
			_connector_doors.append(candidate)
			var owned: Dictionary = {}
			for floor in _floors:
				if floor.grid.get_parent() != candidate.reveal_root:
					continue
				for point: Vector3 in floor.points:
					var region: int = _regions.regions.get(_regions.cell(point), -1)
					if region >= 0:
						owned[region] = true
			_connector_room_regions[candidate] = owned
		if candidate is RoomGate and "/Expansion/" in str(_stage.get_path_to(candidate)):
			_annex_gates[candidate] = candidate.visible
	_update_discovery()
	_scan_visuals()
	_update_visuals(1.0)
	_mist_initialized = true


func _build_mist_chunks(root: Node3D, plane: PlaneMesh, centers: Array[Vector3]) -> void:
	# One floor-wide MultiMesh submits every quad even if only a corner is
	# on screen. Share the shader/mask but give the renderer local bounds.
	var chunks: Dictionary = {}
	for point in centers:
		var key := Vector2i(floori(point.x / MIST_CHUNK), floori(point.z / MIST_CHUNK))
		if not chunks.has(key): chunks[key] = []
		chunks[key].append(point)
	for points: Array in chunks.values():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = plane
		multi.instance_count = points.size()
		for i in points.size():
			multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))
		for height in [0.0, 0.55]:
			var sheet := MultiMeshInstance3D.new()
			sheet.multimesh = multi
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sheet.position.y = height
			root.add_child(sheet)


func _clip_floor(grid: GridMap, points: Array[Vector3]) -> Dictionary:
	# Private render copies retain every item ID/name/shape/transform and parent.
	# Preserve authored floor beneath the translucent exploration clouds.
	var minimum := Vector2i(floori(points[0].x / 2), floori(points[0].z / 2))
	var maximum := minimum
	for point in points:
		var cell := Vector2i(floori(point.x / 2), floori(point.z / 2))
		minimum = minimum.min(cell)
		maximum = maximum.max(cell)
	var size := maximum - minimum + Vector2i.ONE
	var image := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	image.fill(Color.BLACK)
	var texture := ImageTexture.create_from_image(image)
	# Animation never delays logical discovery, actor visibility or save state.
	var mist_image := image.duplicate() as Image
	var mist_texture := ImageTexture.create_from_image(mist_image)
	var source: MeshLibrary = grid.mesh_library
	var copy := source.duplicate() as MeshLibrary
	var used: Dictionary = {}
	for cell in grid.get_used_cells(): used[grid.get_cell_item(cell)] = true
	for item: int in used:
		var original := source.get_item_mesh(item)
		if original == null: continue
		var mesh := original.duplicate() as Mesh
		for surface in mesh.get_surface_count():
			var prior := original.surface_get_material(surface) as BaseMaterial3D
			var material := ShaderMaterial.new()
			material.shader = FLOOR_CLIP_SHADER
			material.set_shader_parameter("visibility_mask", mist_texture)
			material.set_shader_parameter("mask_origin", Vector2(minimum))
			material.set_shader_parameter("mask_size", Vector2(size))
			if source.get_item_name(item) in ["Floor_UnevenBrick", "Floor_Brick"]:
				var tile: Rect2 = MAP_ART.FLOORS[MAP_ART.Zone.BASEMENT]
				material.set_shader_parameter("floor_texture", MAP_ART.GROUNDS)
				material.set_shader_parameter("paving", true)
				material.set_shader_parameter("uv_offset", tile.position / MAP_ART.GROUNDS.get_size())
				material.set_shader_parameter("uv_scale", tile.size / MAP_ART.GROUNDS.get_size())
			elif prior != null:
				material.set_shader_parameter("floor_tint", prior.albedo_color)
				material.set_shader_parameter("floor_roughness", prior.roughness)
				material.set_shader_parameter("floor_metallic", prior.metallic)
				material.set_shader_parameter("uv_scale", Vector2(prior.uv1_scale.x, prior.uv1_scale.y))
				material.set_shader_parameter("uv_offset", Vector2(prior.uv1_offset.x, prior.uv1_offset.y))
				material.set_shader_parameter("use_vertex_color", prior.vertex_color_use_as_albedo)
				material.set_shader_parameter("has_floor_texture", prior.albedo_texture != null)
				if prior.albedo_texture != null: material.set_shader_parameter("floor_texture", prior.albedo_texture)
			mesh.surface_set_material(surface, material)
		copy.set_item_mesh(item, mesh)
	grid.mesh_library = copy
	return {"library":source,"clipped_library":copy,"mask_image":image,"mask_texture":texture,"mask_origin":minimum,
		"mist_image":mist_image,"mist_texture":mist_texture,"mist_fades":{}}

func reveal_room(_room: BasementRoom) -> void:
	# Encounter triggers must not reveal an adjacent room before the threshold.
	_update_discovery()
	_visibility_due = true
	_scan_visuals()
	_update_visuals(1.0)

func reveal_region(bounds: AABB) -> void:
	# Preserve this history API for existing callers; it cannot bypass region visibility.
	for floor: Dictionary in _floors:
		if not floor.grid.is_visible_in_tree(): continue
		for point: Vector3 in floor.points:
			if bounds.has_point(Vector3(point.x,bounds.get_center().y,point.z)): _discover(point)

func _annex_side(point: Vector3) -> bool:
	if not is_instance_valid(_seal): return false
	var seal := _seal.global_position
	return point.x < seal.x and absf(point.z - seal.z) < 35.0 and point.z >= seal.z - 5.0

func _build_annex_regions() -> void:
	_seal = _stage.find_child("FairySeal", true, false) as Node3D
	if _seal == null: return
	for floor: Dictionary in _floors:
		var explicit_annex := "/Expansion/" in ("/" + str(_stage.get_path_to(floor.grid)))
		for point: Vector3 in floor.points:
			if not explicit_annex and not _annex_side(point): continue
			_annex_cells[_regions.cell(point)] = true
			var region: int = _regions.regions.get(_regions.cell(point), -1)
			if region >= 0: _annex_regions[region] = true

func _annex_accessible() -> bool:
	return is_instance_valid(_seal) and _seal.is_open


func _annex_locked(point: Vector3) -> bool:
	return is_instance_valid(_seal) and not _annex_accessible() and (_annex_side(point) or _annex_cells.has(_regions.cell(point)))

func is_visible_at(point: Vector3) -> bool:
	if _annex_locked(point): return false
	if _connector_contains(point, 3.1):
		return true
	var key: Vector3i = _regions.cell(point)
	# Some wall-end floor cells are cut out of the flood fill by a wall corner.
	# Only authored edge cells inherit visibility from the named room.
	if _edge_floor_owners.has(key): return _visible_regions.has(_edge_floor_owners[key])
	if _regions.regions.has(key): return _visible_regions.has(_regions.regions[key])
	if _regions.seams.has(key):
		for step: Vector3i in _regions.STEPS:
			if _regions.regions.has(key+step) and _visible_regions.has(_regions.regions[key+step]): return true
	return false

func _wake_room(room: BasementRoom) -> void:
	var state: Dictionary = _sleeping[room]
	_sleeping.erase(room)
	room.process_mode = state.mode
	room.visible = state.visible
	for layer in state.layers:
		if is_instance_valid(layer): layer.show()
	_visibility_due = true

func _update_rooms() -> void:
	var player_pos := _stage.player.global_position
	for room in _room_regions:
		var region := _room_regions[room]
		var asleep := _sleeping.has(room)
		# Keep encounters, camera showcases and approaching players active.
		var bounds := _room_bounds[region].grow(WAKE_MARGIN if asleep else SLEEP_MARGIN)
		if not room.is_cleared or _cinematic_actor != null or bounds.has_point(player_pos):
			if asleep: _wake_room(room)
			continue
		if asleep or not _visited_seeds.has(_regions.seed_key(region)): continue
		# CanvasLayer indicators do not inherit Node3D visibility.
		var layers: Array[CanvasLayer] = []
		for layer: CanvasLayer in room.find_children("*", "CanvasLayer", true, false):
			if layer.visible:
				layers.append(layer)
				layer.hide()
		_sleeping[room] = {"mode":room.process_mode, "visible":room.visible, "layers":layers}
		room.hide()
		room.process_mode = Node.PROCESS_MODE_DISABLED
		_visibility_due = true

func _select_region() -> bool:
	var next: int = _regions.region_at(_stage.player.global_position, _active_region)
	# Separate entered-area seeds from old radial/reveal/cinematic history.
	var stored: Variant = GameManager.flags.get(_visited_key,{})
	if stored is Dictionary: _visited_seeds.merge(stored,false)
	if next >= 0 and not _annex_locked(_stage.player.global_position):
		var seed: String = _regions.seed_key(next)
		if not _visited_seeds.has(seed):
			_visited_seeds[seed] = true
			_dirty = true
	GameManager.flags[_visited_key] = _visited_seeds
	var visible: Dictionary = {}
	for region in _regions.seeds.size():
		if bool(_visited_seeds.get(_regions.seed_key(region),false)): visible[region] = true
	# The B1 north vault opens with the room. No extra threshold crossing or F.
	var vault := _stage.get_node_or_null("B1/Expansion/RelicVaultDoor")
	if vault != null and vault.opened and _annex_accessible():
		visible[_regions.region_at(vault.global_position + Vector3.FORWARD * 5.0)] = true
	if _cinematic_actor != null:
		var actor: Node3D = _cinematic_actor.get_ref() as Node3D
		if is_instance_valid(actor) and actor.is_inside_tree():
			var focus: int = _regions.region_at(actor.global_position)
			if focus >= 0 and not _annex_locked(actor.global_position): visible[focus] = true
		else: _cinematic_actor = null
	var connectors: Array[HIDDEN_PASSAGE] = []
	for door in _connector_doors:
		if not door.opened:
			continue
		var host := _regions.region_at(door.connector_approach(3.0))
		var owned: Dictionary = _connector_room_regions[door]
		var local := door.to_local(_stage.player.global_position)
		var at_threshold := absf(local.x) < 4.0 and absf(local.z) < 4.0 and absf(local.y) < 2.0
		if not visible.has(host) and not owned.has(next) and not at_threshold:
			continue
		# Reveal only the floor components authored under this open door's
		# destination, and the short threshold between them and the cleared host.
		visible.merge(owned)
		connectors.append(door)
	for room in _sleeping:
		visible.erase(_room_regions[room])
	var render := _nearby_regions(visible, next)
	var changed := next != _active_region or visible != _visible_regions or connectors != _visible_connectors or render != _render_regions
	_render_regions = render
	_visible_connectors = connectors
	_active_region = next
	_visible_regions = visible
	return changed

func _nearby_regions(visible: Dictionary, active: int) -> Dictionary:
	# Show the whole current room and a buffer around doors. Leave cinematic
	# cameras unrestricted and allow more room for wide screens.
	var camera := get_viewport().get_camera_3d()
	if _cinematic_actor != null or camera == null or camera != _stage.camera_rig.camera:
		return visible
	var viewport_size := get_viewport().get_visible_rect().size
	var margin := maxf(22.0, 12.0 * viewport_size.x / maxf(viewport_size.y, 1.0))
	var position := _stage.player.global_position
	var result := {}
	for region: int in visible:
		if region != active and _region_bounds.has(region):
			var radius := margin + (4.0 if _render_regions.has(region) else 0.0)
			if not _region_bounds[region].grow(radius).has_point(position): continue
		result[region] = true
	return result

func _connector_contains(point: Vector3, half_width: float) -> bool:
	for door in _visible_connectors:
		var local := door.to_local(point)
		if absf(local.x) <= half_width and absf(local.z) <= 3.1 and absf(local.y) < 2.0:
			return true
	return false


## The showcase focuses only its boss region and releases it on the existing finished signal.
func reveal_encounter(actor: Node3D) -> void:
	for room in _sleeping.keys(): _wake_room(room)
	var presenter := actor.get_node_or_null("BossPresentation")
	if presenter != null and not presenter.finished.is_connected(_end_encounter):
		_cinematic_actor = weakref(actor)
		presenter.finished.connect(_end_encounter, CONNECT_ONE_SHOT)
	_select_region()
	_scan_visuals()
	_visibility_due = true
	_update_visuals(1.0)

func _end_encounter() -> void:
	_cinematic_actor = null
	if not is_inside_tree() or not is_instance_valid(_stage.player): return
	_select_region()
	_visibility_due = true
	_update_visuals(1.0)

func _clear_sight(point: Vector3) -> bool:
	var origin := _stage.player.global_position + Vector3.UP * 0.65
	var target := Vector3(point.x, origin.y, point.z)
	var query := PhysicsRayQueryParameters3D.create(origin, target, 1)
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _update_discovery() -> void:
	if not is_instance_valid(_stage.player) or GameManager.current_stage != _stage: return
	_select_region()
	# Retain old cell history separately; only entered-area seeds grant permanent vision.
	var stored: Variant = GameManager.flags.get(_key, {})
	if stored is Dictionary: discovered.merge(stored, false)
	GameManager.flags[_key] = discovered
	for floor: Dictionary in _floors:
		if not floor.grid.is_visible_in_tree(): continue
		for point: Vector3 in floor.points:
			if is_visible_at(point): _discover(point)

func _stage_visuals() -> Array[VisualInstance3D]:
	# DecorProp places imported art under internal _Built nodes. Native
	# find_children omits those, so traverse internal children explicitly.
	var visuals: Array[VisualInstance3D] = []
	var pending: Array[Node] = [_stage]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children(true):
			pending.append(child)
		if node is VisualInstance3D: visuals.append(node)
	return visuals

func _on_visual_added(node: Node) -> void:
	if not node is VisualInstance3D or not _stage.is_ancestor_of(node): return
	# Do not display a newly spawned enemy/projectile for a scan interval in a hidden room.
	# Transform/metadata setup completes before this deferred registration.
	_register_visual.call_deferred(node.get_instance_id())

func _register_visual(instance_id: int) -> void:
	var visual := instance_from_id(instance_id) as VisualInstance3D
	if not is_instance_valid(visual) or not visual.is_inside_tree(): return
	if is_ancestor_of(visual) or _stage.player.is_ancestor_of(visual) or bool(visual.get_meta("mentor_guide_visual",false)) or bool(visual.get_meta("mentor_route_direction",false)): return
	if _visuals.has(visual): return
	# A threshold can belong to the unseen neighbour. Let its gate root own
	# visibility of both the stone frame and the generated ironwork.
	var owner_node := visual.get_parent()
	var room: BasementRoom
	while owner_node != null and owner_node != _stage:
		if owner_node is BasementRoom: room = owner_node
		if _annex_gates.has(owner_node):
			return
		owner_node = owner_node.get_parent()
	_visuals[visual] = visual.layers
	if visual is Light3D and not _lights.has(visual): _lights[visual] = visual.light_cull_mask
	visual.tree_exiting.connect(_unregister_visual.bind(visual), CONNECT_ONE_SHOT)
	if _is_static_visual(visual):
		_static_visuals[visual] = visual.global_transform
		visual.visibility_changed.connect(_invalidate_visibility)
		_visibility_due = true
	else:
		_dynamic_visuals[visual] = room
	_apply_visual_visibility(visual)

func _is_static_visual(visual: VisualInstance3D) -> bool:
	if bool(visual.get_meta("camera_wall_visual", false)) or visual.is_in_group(&"floor_cracks"): return true
	var decor := false
	var ancestor: Node = visual
	while ancestor != null and ancestor != _stage:
		if ancestor is CollisionObject3D: return false
		if ancestor is DecorProp: decor = true
		ancestor = ancestor.get_parent()
	return decor

func _invalidate_visibility() -> void:
	_visibility_due = true

func _unregister_visual(visual: VisualInstance3D) -> void:
	if _static_visuals.has(visual): _visibility_due = true
	# A node can leave and re-enter the tree during reparenting. Restore its
	# authored masks before a later registration captures them again.
	visual.layers = int(_visuals[visual])
	if visual is Light3D: visual.light_cull_mask = int(_lights[visual])
	if visual.visibility_changed.is_connected(_invalidate_visibility):
		visual.visibility_changed.disconnect(_invalidate_visibility)
	_static_visuals.erase(visual)
	_dynamic_visuals.erase(visual)
	_visuals.erase(visual)
	_lights.erase(visual)

func _apply_visual_visibility(visual: VisualInstance3D) -> bool:
	var shown := _visual_is_shown(visual)
	var wanted: int = int(_visuals[visual]) if shown else 0
	if visual.layers != wanted: visual.layers = wanted
	if visual is Light3D:
		var mask: int = int(_lights[visual]) if shown else 0
		if visual.light_cull_mask != mask: visual.light_cull_mask = mask
	return shown

func is_content_visible_at(point: Vector3) -> bool:
	if _annex_locked(point): return false
	return _visible_regions.has(_regions.region_at(point))

func floor_decoration_region(point: Vector3) -> Vector2i:
	# Points with this same key can share a draw batch before and after Fairy.
	var annex := _annex_side(point) or _annex_cells.has(_regions.cell(point))
	return Vector2i(_regions.region_at(point), int(annex))

func _scan_visuals() -> void:
	for visual in _stage_visuals():
		if not _visuals.has(visual): _register_visual(visual.get_instance_id())
	# Runtime tools can reposition otherwise static decoration. Keep the existing
	# half-second scan as a fallback without re-evaluating every room each frame.
	for visual: VisualInstance3D in _static_visuals:
		if visual.global_transform != _static_visuals[visual]:
			_static_visuals[visual] = visual.global_transform
			_visibility_due = true

func _visual_is_shown(visual: VisualInstance3D) -> bool:
	# The near-seal message belongs to the visible side of the locked boundary.
	if is_instance_valid(_seal) and visual == _seal.get_node("SealLabel"): return true
	if is_instance_valid(_seal) and _seal.is_ancestor_of(visual) and bool(visual.get_meta("fairy_seal_effect",false)): return true
	var point := _visibility_point(visual)
	if _annex_locked(point): return false
	if bool(visual.get_meta("camera_wall_visual",false)):
		return _wall_borders_visible_floor(visual)
	# Room 3 gates straddle a region boundary. Show their ironwork from
	# the encounter side, while RoomGate still owns open/closed visibility.
	if _room3_gates != null and _room3_gates.is_ancestor_of(visual):
		return is_visible_at(visual.global_position) or is_content_visible_at(_room3_threshold.global_position)
	# A gate stands on a seam shared by two regions. Use both neighbours,
	# independent of which side is nearer to the snapped paving joint.
	if visual.has_meta("basement_threshold"):
		return is_visible_at(point)
	var region := _regions.region_at(point)
	return _render_regions.has(region) if _static_visuals.has(visual) else _visible_regions.has(region)

## Wall visibility uses its authored cell faces, never a nearest-room fallback.
func _wall_borders_visible_floor(visual: VisualInstance3D) -> bool:
	var center: Vector3 = visual.get_meta("camera_wall_cell_center",visual.global_position)
	if _connector_contains(center, 5.1): return true
	for owner: int in _regions.wall_owners(_regions.cell(center)):
		if _render_regions.has(owner): return true
	return false

## Keep only the floor tile beneath this revealed wall, not its mesh overhang.
func _reveal_wall_support(visual: VisualInstance3D) -> void:
	if not bool(visual.get_meta("camera_wall_visual",false)): return
	var center: Vector3 = visual.get_meta("camera_wall_cell_center",visual.global_position)
	var key: Vector3i = _regions.cell(center)
	if _regions.regions.has(key) and not _visible_regions.has(_regions.regions[key]): return
	_visible_wall_floor[_cell_key(center)] = true

func _visibility_point(visual: VisualInstance3D) -> Vector3:
	# A wall torch is mounted in an occupied cell. Read visibility from the
	# walkable side of its bracket so a seen wall does not hide its own torch.
	var ancestor: Node = visual
	while ancestor != null and ancestor != _stage:
		var prop: Node3D = ancestor as Node3D
		if ancestor is EnemyCharacter: return ancestor.global_position
		if not ancestor is DecorProp: prop = ancestor.get_node_or_null("TorchModel") as Node3D
		if prop is DecorProp and prop.model != null and prop.model.resource_path.contains("torch_mounted"):
			return prop.global_position + prop.global_basis.z*0.85
		if ancestor is DecorProp: return ancestor.global_position
		ancestor = ancestor.get_parent()
	# Tall attached sprites/labels share their floor region, not their elevated pivot.
	return Vector3(visual.global_position.x,_stage.player.global_position.y,visual.global_position.z)

func _update_visuals(_delta: float) -> void:
	# Hide the whole doorway, including authored GridMaps and camera copies;
	# child render layers alone cannot conceal the original GridMap frame.
	for gate in _annex_gates.keys():
		if not is_instance_valid(gate):
			_annex_gates.erase(gate)
			continue
		gate.visible = bool(_annex_gates[gate]) and _annex_accessible() and (is_visible_at(gate.global_position) or is_content_visible_at(gate.get_parent().global_position))
	# The seal sits on the public boundary. Keep only its separate warning;
	# hiding generated art does not disable its physical barrier.
	if is_instance_valid(_seal) and is_instance_valid(_seal._built):
		_seal._built.hide()
	var refresh_static := _visibility_due
	if refresh_static:
		_visibility_due = false
		_visible_wall_floor.clear()
		# Physics may be paused through arrival dialogue before the camera has
		# built its wall visuals. Resolve the authored wall footprint immediately.
		for key: Vector3i in _regions.world_walls:
			var wall: GridMap = _regions.world_walls[key]
			if not (wall.get_parent() as Node3D).is_visible_in_tree():
				continue
			var point: Vector3 = _regions.points[key]
			if _annex_locked(point):
				continue
			if _connector_contains(point, 5.1):
				_visible_wall_floor[_cell_key(point)] = true
				continue
			for owner: int in _regions.wall_owners(key):
				if _visible_regions.has(owner):
					_visible_wall_floor[_cell_key(point)] = true
					break
		for visual in _visuals.keys():
			var shown := _apply_visual_visibility(visual)
			if shown and visual.is_visible_in_tree(): _reveal_wall_support(visual)
	else:
		for visual: VisualInstance3D in _dynamic_visuals:
			if not _sleeping.is_empty() and _sleeping.has(_dynamic_visuals[visual]): continue
			_apply_visual_visibility(visual)
	# Moving enemies and projectiles retain per-frame visibility and targeting.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not _stage.is_ancestor_of(enemy) or not enemy is EnemyCharacter: continue
		enemy.set_meta("mentor_fog_hidden", not _visible_regions.has(_regions.region_at(enemy.global_position)))
	if refresh_static: _update_floor_masks()

func _update_floor_masks() -> void:
	for floor: Dictionary in _floors:
		floor.fog.visible = floor.grid.is_visible_in_tree()
		var mask_changed := false
		var mist_changed := false
		if floor.alpha.is_empty(): floor.alpha.resize(floor.points.size()); floor.alpha.fill(1.0)
		for i in floor.points.size():
			var point: Vector3 = floor.points[i]
			var key: Vector3i = _regions.cell(point)
			var corner_owner: int = _corner_floor_owners.get(key, -1)
			var show_corner := corner_owner >= 0 and not _edge_floor_owners.has(key) \
				and _visible_regions.has(corner_owner)
			var shown := not _annex_locked(point) and (is_visible_at(point) \
				or _visible_wall_floor.has(_cell_key(point)) or show_corner)
			var next_alpha := 0.0 if shown else 1.0
			if next_alpha == floor.alpha[i]: continue
			floor.alpha[i] = next_alpha
			var cell := Vector2i(floori(floor.points[i].x / 2), floori(floor.points[i].z / 2)) - (floor.mask_origin as Vector2i)
			(floor.mask_image as Image).set_pixelv(cell, Color.WHITE if next_alpha == 0.0 else Color.BLACK)
			mask_changed = true
			# Loaded vision/cinematic focus must be ready immediately. Restore cover
			# at once on relock; only ordinary discovery dissolves the cloud sheets.
			if not shown or not _mist_initialized or _cinematic_actor != null or get_tree().paused:
				floor.mist_fades.erase(cell)
				(floor.mist_image as Image).set_pixelv(cell, Color.WHITE if shown else Color.BLACK)
				mist_changed = true
			else:
				var current := (floor.mist_image as Image).get_pixelv(cell).r
				floor.mist_fades[cell] = Vector2(current, 0.0)
		if mask_changed: (floor.mask_texture as ImageTexture).update(floor.mask_image)
		if mist_changed: (floor.mist_texture as ImageTexture).update(floor.mist_image)

func _advance_mist(delta: float) -> void:
	if delta <= 0.0: return
	for floor: Dictionary in _floors:
		if floor.mist_fades.is_empty(): continue
		for cell: Vector2i in floor.mist_fades.keys():
			var fade: Vector2 = floor.mist_fades[cell]
			fade.y = minf(fade.y + delta, MIST_DISSOLVE_SECONDS)
			var weight := smoothstep(0.0, MIST_DISSOLVE_SECONDS, fade.y)
			var shown := lerpf(fade.x, 1.0, weight)
			(floor.mist_image as Image).set_pixelv(cell, Color(shown, shown, shown))
			if fade.y >= MIST_DISSOLVE_SECONDS:
				floor.mist_fades.erase(cell)
			else:
				floor.mist_fades[cell] = fade
		(floor.mist_texture as ImageTexture).update(floor.mist_image)

func _process(delta: float) -> void:
	if _floors.is_empty() or not is_instance_valid(_stage.player) or GameManager.current_stage != _stage: return
	if _stage.player.health <= 0 or get_tree().paused: return
	_update_rooms()
	if _select_region():
		_visibility_due = true
	var unlocked := _annex_accessible()
	var layer := floori(_stage.player.global_position.y / 4)
	if unlocked != _annex_unlocked or layer != _player_layer:
		_annex_unlocked = unlocked
		_player_layer = layer
		_visibility_due = true
	_scan_timer -= delta
	_save_timer += delta
	if _scan_timer <= 0:
		_scan_timer = 0.5
		_scan_visuals()
	if _visibility_due: _update_discovery()
	_update_visuals(delta)
	_advance_mist(delta)
	if _dirty and _save_timer >= 4.0:
		_save_timer = 0.0
		_dirty = false
		GameManager.save_game()

func _exit_tree() -> void:
	for room in _sleeping.keys():
		if is_instance_valid(room) and room.is_inside_tree(): _wake_room(room)
	for floor: Dictionary in _floors:
		if is_instance_valid(floor.grid) and floor.grid.mesh_library == floor.clipped_library:
			floor.grid.mesh_library = floor.library
	for gate in _annex_gates:
		if is_instance_valid(gate): gate.visible = bool(_annex_gates[gate])
	for visual in _visuals.keys():
		if is_instance_valid(visual): visual.layers = int(_visuals[visual])
	for light in _lights:
		if is_instance_valid(light): light.light_cull_mask = int(_lights[light])
