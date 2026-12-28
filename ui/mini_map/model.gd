extends RefCounted
## UI projection of authored geometry and existing gameplay state.
const TITLES := {
	"basement_1": "BASEMENT 1", "basement_2": "BASEMENT 2", "basement_3": "BASEMENT 3",
	"garden": "GARDEN", "castle": "Tower of Time", "castle_b2": "Tower of Time B2",
}
const FOG_KEY := "exploration_v1:"
const VOID_ROUTE := preload("res://levels/level_1/basement_expansion/void_route.gd")
const FAIRY_PASSAGE := preload("res://levels/level_1/basement_expansion/fairy_passage.gd")
const SECRET_WALL := preload("res://levels/level_1/secret_wall.gd")
const RESCUE := preload("res://scripts/b3_rescue_quest.gd")
const BOSSES := {
	"void_defeated": "void", "b2_secret_warden_clear": "slime",
	"bsm1_room3": "executioner", "bsm2_room3": "necromancer", "bsm3_boss": "fairy",
	"castle_executioner_defeated": "executioner", "castle_f2_room_c": "necromancer",
}
# These are scene doorway references, not new prerequisites. A closed upstream
# gate can make the next room unreachable while that room's own entry is open.
const APPROACH := {
	"bsm1_room2": ["B1/Room1/Gates/Exit1"],
	"bsm1_room3": ["B1/Room2/Gates/Exit1"],
	"bsm2_room2": ["B2/Room1/Gates/Exit1"],
	"bsm2_room3": ["B2/Room2/Gates/Exit1"],
	"castle_f2_room_b": ["F2/Rooms/RoomA/Gates/Exit"],
	"castle_f2_room_c": ["F2/Rooms/RoomB/Gates/Exit"],
	"castle_b2_armory": ["Rooms/Hall/Gate_W"],
	"castle_b2_archives": ["Rooms/Hall/Gate_E", "Rooms/Observatory/Gate_E", "Rooms/Sanctum/Gate_S"],
	"castle_b2_observatory": ["Rooms/Hall/Gate_N", "Rooms/Archives/Gate_N", "Rooms/Sanctum/Gate_W"],
	"castle_b2_sanctum": ["Rooms/Hall/Gate_N", "Rooms/Hall/Gate_E"],
}
const EXITS := {
	"basement_1": {"B1/ExitToB2": "B2", "B1/Expansion/SlimeArena/ExitToGarden": "Garden"},
	"basement_2": {"B2/ExitToB3": "B3", "B2/Expansion/ToAnnexB1": "The Void II"},
	"basement_3": {"B3/ExitToGarden": "Garden"},
	"garden": {"Transitions/Door_from_basement": "B3", "Transitions/Door_to_castle": "Tower of Time F1", "Transitions/SpaceGate": "Tower of Space", "Transitions/SealedGate": "Niêm phong"},
	"castle": {"F1/Transitions/Door_from_garden": "Garden", "F1/Stairs/AutoClimb": "F2", "F2/StairsDown": "F1", "F2/Transitions/Door_to_next": "Tower of Time B2"},
	"castle_b2": {"Transitions/Door_from_castle": "Tower of Time F2"},
}

var stage: Node3D
var actor: Node3D
var map_id: String
var history_key: String
var floor_tiles: Array[Dictionary] = []
var rooms: Array[Dictionary] = []
var _walls := {}
var markers: Array[Dictionary] = []
var current_tiles: Array[Dictionary] = []
var current_markers: Array[Dictionary] = []
var current_rooms: Array[Dictionary] = []
var bounds := Rect2()
var fixed_bounds: Dictionary = {}
var tower_line := PackedVector2Array()
var farm_bounds := Rect2()
var farm_plots: Array[Rect2] = []
var active_room: Dictionary
var _seal: Node3D
var preview_floor := -1
var _reveal_flags := {}
var _exit_owners := {}
var _dirty := false
var _seconds := 0.0


# A browsed scene stays outside the tree. Its gameplay callbacks never run.
func setup(owner_stage: Node3D, selected_floor := -1) -> void:
	preview_floor = selected_floor
	stage = owner_stage
	actor = stage.get("player") if selected_floor < 0 else null
	map_id = stage.scene_file_path.get_file().get_basename()
	history_key = FOG_KEY + stage.scene_file_path
	_seal = stage.find_child("FairySeal", true, false) as Node3D
	for node in stage.find_children("*", "Node3D", true, false):
		if node.get("reveal_root") is Node3D:
			_reveal_flags[node.reveal_root] = node.flag
		if node is GridMap and "floor" in String(node.name).to_lower():
			_read_floor(node)
		elif node is GridMap and "wall" in String(node.name).to_lower() and node.mesh_library != null:
			var transform := _world(node)
			for cell: Vector3i in node.get_used_cells():
				var mesh_name: String = node.mesh_library.get_item_name(node.get_cell_item(cell))
				if mesh_name.begins_with("wall") and not "doorway" in mesh_name and not "gated" in mesh_name:
					_walls[cell_key(transform * node.map_to_local(cell))] = true
		elif node is BasementRoom:
			_read_room(node)
		elif node.has_method("_is_current"):
			_marker(node, "checkpoint", node.id)
		elif node.get("chest_id") != null:
			_marker(node, "chest", str(node.get("chest_id")))

	var hidden := stage.get_node_or_null("B1_5")
	if hidden != null:
		_reveal_flags[hidden] = SECRET_WALL.OPEN_FLAG
	var destinations: Dictionary = EXITS[map_id]
	for path: String in destinations:
		var door := stage.get_node_or_null(path) as Node3D
		if door != null:
			var label: String = destinations[path]
			if map_id == "garden" and path == "Transitions/SealedGate" and not door.is_locked():
				label = "Tower of Gravity"
			if map_id == "garden" and path == "Transitions/Door_from_basement" and VOID_ROUTE.unlocked():
				label = "Tower of Void"
			_marker(door, "stairs", label)
	_marker(_seal, "seal")
	match map_id:
		"basement_1":
			_marker(stage.get_node("B1/Traveler"), "traveler")
			_marker(stage.get_node("B1/HiddenGate_B1_5/HurtArea3D"), "crack")
		"basement_3":
			_marker(stage.get_node("B3/PrisonerRescue"), "prisoner")
		"garden":
			_marker(stage.get_node_or_null("Signs/Farm"), "farm")
			var farm: Node3D = stage.get_node("Farm")
			_marker(farm, "merchant", "", farm.merchant_position)
			_read_garden()
			_marker(stage.get_node_or_null("BrewingTable"), "brew")
		"castle_b2":
			for step: Node3D in stage.get_node("TowerAscent/RoutePoints").get_children():
				tower_line.append(flat(_world(step).origin))
			_marker(stage.get_node("TowerGate"), "heaven")
	var merchant := stage.get_node_or_null("FloorMerchant") as Node3D
	_marker(merchant, "merchant")
	for tile: Dictionary in floor_tiles:
		tile.room = {}
		tile.wall = _walls.has(tile.key)
		tile.reveal = _reveal_for(tile.source)
		for room: Dictionary in rooms:
			if room.deck == tile.deck and room.box.has_point(flat(tile.point)):
				tile.room = room
				break
	for marker: Dictionary in markers:
		marker.reveal = _reveal_for(marker.parent)
	for room: Dictionary in rooms:
		room.reveal = _reveal_for(room.node)
	_mark_annex_floor_islands()
	for tile: Dictionary in floor_tiles:
		var level: int = tile.deck
		fixed_bounds[level] = tile.box if not fixed_bounds.has(level) else fixed_bounds[level].merge(tile.box)


func _reveal_for(node: Node) -> String:
	while node != null and node != stage:
		if _reveal_flags.has(node):
			return _reveal_flags[node]
		node = node.get_parent()
	return ""


func _world(node: Node3D) -> Transform3D:
	if node.is_inside_tree():
		return node.global_transform
	var result := node.transform
	var parent := node.get_parent_node_3d()
	while parent != null:
		result = parent.transform * result
		parent = parent.get_parent_node_3d()
	return result


func _read_floor(grid: GridMap) -> void:
	var tile_size := Vector2(grid.cell_size.x, grid.cell_size.z)
	var layer := _floor_number(grid)
	var path := "/" + String(stage.get_path_to(grid))
	var transform := _world(grid)
	var secret := "/B1_5/" in path or "/RelicVault/" in path or "/ForgottenCache/" in path or "/SecretRooms/" in path
	var excluded: Array = grid.get_meta("mini_map_floor_exclusions", [])
	for cell: Vector3i in grid.get_used_cells():
		# Authored floor support outside the playable footprint can be omitted
		# from the map in GridMap coordinates, for both live and browsed stages.
		if excluded.any(func(rect: Rect2i) -> bool: return rect.has_point(Vector2i(cell.x, cell.z))):
			continue
		# B1 shares a strip of support tiles with the concealed cache. Only
		# the cache floor should draw that strip, after its own discovery.
		if path == "/B1/World/Floor" and cell.x >= 0 and cell.x <= 6 and cell.z in range(30, 35):
			continue
		var world := transform * grid.map_to_local(cell)
		var box := Rect2(flat(world) - tile_size * 0.5, tile_size)
		var path_tile := map_id == "garden" and grid.mesh_library != null and "path" in grid.mesh_library.get_item_name(grid.get_cell_item(cell)).to_lower()
		floor_tiles.append({"source":grid, "cell":cell, "deck":layer, "point":world, "box":box, "key":cell_key(world), "annex":"/Expansion/" in path or _annex_area(world), "secret":secret, "garden_path":path_tile})


func _mark_annex_floor_islands() -> void:
	if map_id not in ["basement_1", "basement_2"]:
		return
	var main_floor := stage.get_node_or_null("B1/World/Floor" if map_id == "basement_1" else "B2/World/Floor") as GridMap
	if main_floor == null:
		return
	var candidates := {}
	var annex_cells := {}
	for tile: Dictionary in floor_tiles:
		if tile.source != main_floor:
			continue
		if tile.annex:
			annex_cells[tile.cell] = true
		else:
			candidates[tile.cell] = tile
	var remaining := candidates.duplicate()
	var groups: Array[Array] = []
	var directions := [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
	while not remaining.is_empty():
		var seed: Vector3i = remaining.keys()[0]
		remaining.erase(seed)
		var group: Array = [seed]
		var pending: Array = [seed]
		while not pending.is_empty():
			var cell: Vector3i = pending.pop_back()
			for direction: Vector3i in directions:
				var next := cell + direction
				if remaining.has(next):
					remaining.erase(next)
					group.append(next)
					pending.append(next)
		groups.append(group)
	if groups.is_empty():
		return
	groups.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	# Preserve the continuous main route and its entrance corridor. Only disconnected
	# pieces of this same GridMap that meet hidden Annex floor belong to Annex.
	for index in range(1, groups.size()):
		var group: Array = groups[index]
		var touches_annex := false
		for cell: Vector3i in group:
			for direction: Vector3i in directions:
				if annex_cells.has(cell + direction):
					touches_annex = true
					break
			if touches_annex:
				break
		if touches_annex:
			for cell: Vector3i in group:
				candidates[cell].annex = true


func _read_garden() -> void:
	var shape := stage.get_node_or_null("FarmZone/FarmArea/CollisionShape3D") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		var area: AABB = _world(shape) * AABB(-shape.shape.size * 0.5, shape.shape.size)
		farm_bounds = Rect2(flat(area.position), flat(area.size))
	var plots := stage.get_node_or_null("FarmZone/Plots")
	if plots != null:
		for plot in plots.get_children():
			if plot is CSGBox3D:
				var extent := flat(plot.size)
				farm_plots.append(Rect2(flat(_world(plot).origin) - extent * 0.5, extent))


func _read_room(room: BasementRoom) -> void:
	for gate: RoomGate in room.exit_gates:
		if gate != null:
			_exit_owners[gate] = room.clear_flag
	if room.clear_reward != null and not room.clear_reward_chest_id.is_empty():
		_marker(room.clear_reward, "reward_chest", room.clear_reward_chest_id)
		markers.back()["boss_clear"] = room.clear_flag if BOSSES.has(room.clear_flag) else ""
	var trigger := room.get_node_or_null("Trigger") as Area3D
	if trigger == null:
		return
	for shape in trigger.get_children():
		if shape is CollisionShape3D and shape.shape is BoxShape3D:
			var area: AABB = _world(shape) * AABB(-shape.shape.size * 0.5, shape.shape.size)
			rooms.append({"node":room, "world":area, "box":Rect2(flat(area.position), flat(area.size)),
				"deck":_floor_number(room), "boss":BOSSES.get(room.clear_flag, ""),
				"annex":"/Expansion/" in String(stage.get_path_to(room))})
			return


func _marker(node: Node3D, kind: String, info := "", local_offset := Vector3.ZERO) -> void:
	if node != null:
		markers.append({"node":node, "parent":node.get_parent(), "kind":kind, "point":_world(node) * local_offset,
			"deck":_floor_number(node), "info":info})


func _floor_number(node: Node) -> int:
	while node != stage and node != null:
		if node.name == &"F2" or node.name == &"NecromancerEncounter":
			return 1
		node = node.get_parent()
	return 0


func deck() -> int:
	if preview_floor >= 0:
		return preview_floor
	return int(stage.call("current_level")) if map_id == "castle" else 0


func title() -> String:
	var result: String = TITLES[map_id]
	return result + (" F%d" % (deck() + 1) if map_id == "castle" else "")


static func scene_path(id: String) -> String:
	return "res://levels/level_1/%s.tscn" % id


static func tutorial_complete() -> bool:
	var progress: Variant = GameManager.flags.get("b1_practice_v2", {})
	# Step 9 is the persisted DONE ID. New intermediate lessons use IDs 10–12.
	if progress is Dictionary and int(progress.get("step", -1)) == 9:
		return true
	return GameManager.is_door_unlocked("bsm1_room1") or GameManager.is_door_unlocked("bsm1_room2") \
		or GameManager.is_door_unlocked("bsm1_room3") or bool(GameManager.flags.get("story_b1_clear", false))


static func view_unlocked(key: String, live_id: String, live_deck: int) -> bool:
	if key == ("castle:%d" % live_deck if live_id == "castle" else live_id):
		return true
	match key:
		"basement_1": return tutorial_complete()
		"basement_2": return GameManager.is_door_unlocked("bsm1_room3")
		"basement_3": return GameManager.is_door_unlocked("bsm2_room3")
		"garden": return GameManager.is_door_unlocked("bsm3_boss")
		"castle:0": return not GameManager.flags.get(FOG_KEY + scene_path("castle"), {}).is_empty()
		"castle:1": return GameManager.is_door_unlocked("castle_executioner_defeated")
		"castle_b2": return GameManager.is_door_unlocked("castle_f2_cleared")
	return false


# Existing exploration keys contain the vertical band as their second component.
# Read the F2 elevation from the authored floor transform, including for older saves.
static var _upper_band := -1
static func visited_views(live_id: String, live_deck: int) -> Array[String]:
	var result: Array[String] = []
	for id: String in TITLES:
		var history: Dictionary = GameManager.flags.get(FOG_KEY + scene_path(id), {})
		if id != "castle":
			if id == live_id or not history.is_empty():
				result.append(id)
			continue
		var visited := [live_id == id and live_deck == 0, live_id == id and live_deck == 1]
		if not history.is_empty():
			if _upper_band < 0:
				var packed: PackedScene = load(scene_path(id))
				var state := packed.get_state()
				for i in state.get_node_count():
					if state.get_node_path(i) == ^"./F2":
						for j in state.get_node_property_count(i):
							if state.get_node_property_name(i,j) == &"transform":
								var transform: Transform3D = state.get_node_property_value(i,j)
								_upper_band = floori(transform.origin.y / 4.0)
								break
						break
			for key: String in history:
				var parts := key.split(":")
				if parts.size() == 3 and _upper_band >= 0:
					visited[int(parts[1].to_int() >= _upper_band)] = true
				if visited[0] and visited[1]:
					break
		for level in 2:
			if visited[level]:
				result.append("castle:%d" % level)
	return result


func _annex_area(position: Vector3) -> bool:
	# The Annex connectors and main route share one GridMap. The seal separates
	# the western corridor from the main route; the northwest spawn stays visible.
	if _seal == null:
		return false
	var seal := _world(_seal).origin
	return position.x < seal.x and absf(position.z - seal.z) < 35.0 and position.z >= seal.z - 5.0


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func cell_key(point: Vector3) -> String:
	return "%d:%d:%d" % [floori(point.x / 2), floori(point.y / 4), floori(point.z / 2)]


func refresh(delta: float) -> void:
	var history: Dictionary = GameManager.flags.get(history_key, {})
	var annex_open := _seal != null and (bool(_seal.is_open) if preview_floor < 0 else VOID_ROUTE.opened(1 if map_id == "basement_1" else 2))
	var level := deck()
	var live := preview_floor < 0
	var position := actor.global_position if live else Vector3.INF
	current_tiles.clear()
	current_markers.clear()
	current_rooms.clear()
	active_room = {}
	# Chests can queue_free after setup (including restored/opened chests). Their
	# parent remains alive, so checking only marker.parent is insufficient.
	for index in range(markers.size() - 1, -1, -1):
		var marker: Dictionary = markers[index]
		if not is_instance_valid(marker.node) or not is_instance_valid(marker.parent):
			markers.remove_at(index)
		elif marker.node.is_queued_for_deletion() or marker.parent.is_queued_for_deletion():
			markers.remove_at(index)
	var room_seen := {}
	bounds = fixed_bounds.get(level, Rect2())
	for item: Dictionary in rooms:
		if item.deck == level and (not item.annex or annex_open) and _revealed(item.reveal):
			current_rooms.append(item)
			if item.world.has_point(position):
				active_room = item
	for tile: Dictionary in floor_tiles:
		if tile.deck != level or not _revealed(tile.reveal) or (tile.annex and not annex_open):
			continue
		if live and not map_id.begins_with("basement") and actor.call("is_on_floor") \
				and absf(position.y - tile.point.y) < 2.0 and tile.box.has_point(flat(position)) and not history.has(tile.key):
			history[tile.key] = true
			GameManager.flags[history_key] = history
			_dirty = true
		if not tile.room.is_empty() and history.has(tile.key):
			room_seen[tile.room.node] = true
		current_tiles.append(tile)
		_expand(tile.box)
	for item: Dictionary in current_rooms:
		item["state"] = room_state(item.node, item == active_room, room_seen.has(item.node))
	for marker: Dictionary in markers:
		if marker.deck != level or not is_instance_valid(marker.parent) or not _revealed(marker.reveal) or (_is_annex(marker.node) and not annex_open):
			continue
		if marker.kind == "crack" and GameManager.is_door_unlocked(SECRET_WALL.OPEN_FLAG):
			continue
		if marker.kind == "annex_task" and not annex_open:
			continue
		if marker.kind == "reward_chest" and (not _reward_exists(marker) or (not marker.boss_clear.is_empty() and _reward_claimed(marker.info))):
			continue
		if marker.kind == "seal" and annex_open:
			continue
		if marker.kind == "stairs":
			if not is_instance_valid(marker.node):
				continue
			if marker.node is FAIRY_PASSAGE and not marker.node.is_unlocked():
				continue
		current_markers.append(marker)
	if map_id == "basement_3" and RESCUE.key_pending() and RESCUE.state().has("key_landing"):
		# Persisted landing comes from the live drop or its restored fallback.
		# No item node reference survives collection or a scene change.
		var landing := RESCUE.saved_landing(Vector3.ZERO)
		if not live or position.distance_to(landing) > 2.8:
			current_markers.append({"kind": "rescue_key", "point": landing, "info": ""})
	if _dirty:
		_seconds += delta
		if _seconds >= 1.0:
			flush()


func _revealed(flag: String) -> bool:
	return flag.is_empty() or GameManager.is_door_unlocked(flag)


func _is_annex(node: Node) -> bool:
	return map_id.begins_with("basement") and "/Expansion/" in ("/" + String(stage.get_path_to(node)))


func _reward_claimed(chest_id: String) -> bool:
	var state: Variant = GameManager.flags.get("chest_loot:" + chest_id, {})
	if not state is Dictionary or not state.get("items", []) is Array or not state.get("claimed", []) is Array:
		return false
	var items: Array = state.get("items", [])
	var claimed: Array = state.get("claimed", [])
	for index in items.size() + 10:
		if not claimed.has(str(index)):
			return false
	return true


func flush() -> void:
	if _dirty and GameManager.current_stage == stage:
		GameManager.save_game()
	_dirty = false
	_seconds = 0.0


func _expand(rect: Rect2) -> void:
	bounds = rect if not bounds.has_area() else bounds.merge(rect)


func room_state(room: BasementRoom, here: bool, seen: bool) -> String:
	if here:
		return "current"
	if GameManager.is_door_unlocked(room.clear_flag):
		return "cleared"
	var paths: Array = APPROACH.get(room.clear_flag, [])
	var closed := not paths.is_empty()
	for path: String in paths:
		var gate := stage.get_node_or_null(path) as RoomGate
		closed = closed and gate != null and not _gate_open(gate)
	if closed:
		return "locked"
	return "visited" if seen else "unknown"


func _gate_open(gate: RoomGate) -> bool:
	if preview_floor < 0:
		return gate.is_open
	if _exit_owners.has(gate):
		return GameManager.is_door_unlocked(_exit_owners[gate])
	return gate.start_open


func _reward_exists(marker: Dictionary) -> bool:
	if marker_done(marker):
		return true
	if preview_floor >= 0 and not marker.boss_clear.is_empty():
		return GameManager.is_door_unlocked(marker.boss_clear)
	for child in marker.node.get_children():
		if child.get("chest_id") == marker.info:
			return true
	return false


func marker_done(marker: Dictionary) -> bool:
	match marker.kind:
		"rescue_key":
			return false
		"checkpoint":
			if preview_floor < 0:
				return marker.node.call("_is_current")
			if GameManager.is_checkpoint_reference(stage.scene_file_path, marker.info):
				return GameManager.checkpoint_matches(stage.scene_file_path, marker.info)
			return GameManager.checkpoint_stage == stage.scene_file_path and GameManager.checkpoint_id == marker.info
		"chest", "reward_chest":
			return GameManager.flags.has("chest_loot:" + marker.info)
		"traveler":
			return GameManager.is_door_unlocked(str(marker.node.get("reward_flag")))
		"prisoner":
			return RESCUE.phase() == "complete"
		"heaven":
			return GameManager.is_door_unlocked("castle_b2_cleared")
		"stairs":
			if marker.node is FAIRY_PASSAGE: return marker.node.is_unlocked()
			var required := str(marker.node.get("required_clear_flag")) if marker.node.get("required_clear_flag") != null else ""
			if marker.node.get("locked") == true:
				required = str(marker.node.get("unlock_flag"))
			if marker.node.name == &"AutoClimb":
				var gate := stage.get_node_or_null("F1/ArenaGates/Stairs") as RoomGate
				return gate == null or _gate_open(gate)
			return required.is_empty() or GameManager.is_door_unlocked(required)
	return false
