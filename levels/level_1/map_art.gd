extends Node
## Campaign presentation runs before the camera builds its wall copies.
## Keep the authored nodes, mesh transforms, triggers and physics shapes in place.
const Art := preload("res://assets/map/arcana_25d/atlas.gd")
const TimeArt := preload("res://assets/map/arcana_25d/time_castle.gd")
const CastleLights := preload("res://assets/map/arcana_25d/castle_lights.gd")
const GARDEN_GATE := preload("res://assets/map/arcana_25d/garden_gate.png")
const GARDEN_GATE_GLOW := preload("res://assets/map/arcana_25d/garden_gate_glow.png")
const GARDEN_GATE_WIDTH := 4.1
const GARDEN_BASEMENT_PORTAL := preload("res://levels/level_1/garden_basement_portal.gdshader")
const CHASM := preload("res://assets/map/arcana_25d/chasm.gdshader")
const GATE := preload("res://assets/map/arcana_25d/gate.gdshader")
const UNDERGROWTH := [
	[4, 5, 5, 6, 6, 8, 10, 12, 13, 14, 14, 9],
	[0, 4, 4, 5, 6, 6, 7, 12],
	[5, 6, 6, 8, 10, 12, 13, 13, 14, 9],
	[6, 13, 9]
]
const ZONE_TINT := [
	Color(0.90, 0.91, 0.96),
	Color.WHITE,
	Color(0.87, 0.85, 0.93),
	Color(0.85, 0.87, 0.95),
]
const RIM_GLOOM := Color(0.72, 0.73, 0.78)
const TOWER_FLOOR_FILL := 0.075
const LIGHT_FIXTURES := {
	# key: [color, omni_energy, omni_range, flame_y_ratio, flame_x_ratio, halo_size, pool_size, flicker_amp]
	"gothic_candelabra": [Color(1.0, 0.68, 0.30), 5.2, 10.4, 0.87, 0.0, 1.65, 4.2, 0.14],
	"iron_brazier":      [Color(1.0, 0.50, 0.18), 6.0, 11.4, 0.85, 0.0, 2.05, 5.0, 0.20],
	"brazier":           [Color(1.0, 0.50, 0.18), 6.0, 11.4, 0.78, 0.0, 2.05, 5.0, 0.20],
	"torch":             [Color(1.0, 0.54, 0.20), 5.6, 10.8, 0.82, 0.0, 1.90, 4.5, 0.18],
	"amber":             [Color(1.0, 0.60, 0.24), 5.4, 10.6, 0.55, 0.0, 1.75, 4.4, 0.15],
	"cyan":              [Color(0.36, 0.84, 0.98), 4.8, 10.2, 0.56, 0.0, 1.70, 4.2, 0.10],
	"signpost":          [Color(1.0, 0.66, 0.28), 5.2, 10.4, 0.64, 0.29, 1.45, 4.2, 0.12],
	"clock_brazier":      [Color(1.0, 0.56, 0.22), 5.8, 11.2, 0.71, 0.0,  1.95, 4.8, 0.19],
	"hourglass_torch":    [Color(1.0, 0.64, 0.26), 5.4, 10.6, 0.68, 0.0,  1.75, 4.4, 0.15],
	"sundial_candelabra": [Color(1.0, 0.70, 0.34), 5.2, 10.4, 0.82, 0.0,  1.85, 4.4, 0.14],
	"lunar_censer":       [Color(0.36, 0.84, 0.98), 5.0, 10.6, 0.55, 0.28, 1.75, 4.3, 0.12],
	"astral_brazier":     [Color(0.36, 0.82, 0.98), 5.0, 10.8, 0.68, 0.0,  1.88, 4.6, 0.16],
	"void_obelisk_lamp":  [Color(0.42, 0.78, 0.96), 4.6, 10.4, 0.79, 0.0,  1.78, 4.3, 0.11],
	"star_candelabra":    [Color(0.56, 0.88, 1.0),  4.8, 10.6, 0.70, 0.0,  1.82, 4.5, 0.10],
	"eclipse_brazier":    [Color(0.92, 0.36, 0.58), 5.2, 10.8, 0.72, 0.0,  1.92, 4.7, 0.17],
}
const BANK_MIN_SPACING_SQ := 56.25 # 7.5m between perimeter rim props
const CORRIDOR_TORCH_SPACING_SQ := 90.25 # 9.5m between hallway torches
const CLUTTER_MIN_SPACING_SQ := 17.64 # 4.2m between purely visual clutter props
const BANNER_MIN_SPACING_SQ := 64.0 # 8.0m between tattered banners
const SURFACE := preload("res://assets/map/arcana_25d/surface.gdshader")
const SKY_MASK := preload("res://levels/level_1/castle_b2/sky_ground_mask.gdshader")
const FLOORS := ["Floor", "ArenaFloor", "LandingTiles"]
const WALLS := ["Wall", "Stair-Wall", "WallsNorthSouth", "WallsEastWest",
	"ConcealedWall", "B1_5Side", "Doorway", "ConcealedShelves", "Battlements"]
# Source model -> atlas key and width in world metres.
const SCENERY := {
	"barrel_large": ["barrel", 1.05], "barrel_small_stack": ["barrels", 1.35],
	"keg_decorated": ["barrel", 1.15], "crates_stacked": ["crates", 1.85],
	"box_stacked": ["crates", 1.65], "bed_frame": ["bed", 2.05],
	"banner_patternA_red": ["banner", 1.55], "banner_thin_red": ["banner", 1.15],
	"banner_shield_red": ["banner", 1.4], "sword_shield": ["weapons", 1.32],
	"table_medium": ["desk", 1.95], "table_long_decorated_A": ["feast", 3.0],
	"table_long_tablecloth_decorated_A": ["feast", 3.0],
	"table_medium_tablecloth_decorated_B": ["desk", 2.0],
	"table_long_decorated_C": ["feast", 3.0], "table_long_broken": ["rubble", 2.6],
	"pillar_decorated": ["pillar", 1.6], "pillar": ["pillar", 1.45],
	"chair": ["chair", 0.8], "stool": ["stool", 0.72], "shelves": ["shelf", 2.0],
	"torch_mounted": ["torch", 0.72], "rubble_large": ["rubble", 1.8],
	"rubble_half": ["rubble", 1.05], "chest_gold": ["chest", 1.4],
	"Prop_WoodenFence_Single": ["fence", 2.1], "Prop_Crate": ["crate", 1.2],
	"Prop_Wagon": ["wagon", 2.9], "bush": ["apple", 2.15]
}
var _zone: int
var _time_castle := false
var _rng := RandomNumberGenerator.new()
var _sprites: Array[Sprite3D] = []
var _all_sprites: Array[Sprite3D] = []
var _rim_sprites: Dictionary = {}
var _lit_sprites: Dictionary = {}
var _flickers: Array[Dictionary] = []
var _stage_omnis: Array[OmniLight3D] = []
var _runes := {}
var _gate_glows := {}
var _garden_basement_gate: MagicDoorwayVisual
var _garden_basement_door: Node3D
var _garden_basement_surface: ShaderMaterial
var _shadow := GradientTexture2D.new()
var _glow_tex := GradientTexture2D.new()
var _pool_tex := GradientTexture2D.new()
var _bank_points: Array[Vector3] = []
var _corridor_torches: Array[Vector3] = []
var _clutter_points: Array[Vector3] = []
var _banner_points: Array[Vector3] = []
var _scenery_tint := Color.WHITE
var _night_boost := 1.0
var _fireflies: Array[Sprite3D] = []
var _firefly_brightness := 0.0
var _flicker_time := 0.0


func _ready() -> void:
	var stage := get_parent() as Node3D
	_zone = Art.ZONES.get(stage.scene_file_path.get_file(), -1)
	if _zone < 0:
		set_process(false)
		return
	_time_castle = stage.scene_file_path.get_file() == "castle.tscn"
	_rng.seed = stage.scene_file_path.hash()
	stage.get_node("WorldCycle").bind_daylight(_set_daylight)
	_shadow.fill = GradientTexture2D.FILL_RADIAL
	_shadow.fill_from = Vector2(0.5, 0.5)
	_shadow.fill_to = Vector2(1.0, 0.5)
	_shadow.gradient = Gradient.new()
	if _zone == Art.Zone.GARDEN:
		_shadow.gradient.colors = PackedColorArray([Color(0.055, 0.035, 0.12, 0.72), Color(0.055, 0.035, 0.12, 0)])
	else:
		_shadow.gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.055, 0.82), Color(0.03, 0.02, 0.055, 0)])
	_glow_tex.width = 64
	_glow_tex.height = 64
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.gradient = Gradient.new()
	_glow_tex.gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.65, 1.0])
	_glow_tex.gradient.colors = PackedColorArray([
		Color(1.0, 0.96, 0.86, 0.92), Color(1.0, 0.72, 0.36, 0.52),
		Color(0.95, 0.45, 0.16, 0.16), Color(0.9, 0.35, 0.1, 0.0)
	])
	_pool_tex.width = 64
	_pool_tex.height = 64
	_pool_tex.fill = GradientTexture2D.FILL_RADIAL
	_pool_tex.fill_from = Vector2(0.5, 0.5)
	_pool_tex.fill_to = Vector2(1.0, 0.5)
	_pool_tex.gradient = Gradient.new()
	_pool_tex.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_pool_tex.gradient.colors = PackedColorArray([
		Color(1.0, 0.78, 0.46, 0.34), Color(1.0, 0.55, 0.22, 0.14), Color(1.0, 0.4, 0.1, 0.0)
	])
	for light: OmniLight3D in stage.find_children("*", "OmniLight3D", true, false):
		if light.is_in_group(&"enemy_aura"):
			continue # A moving actor light must never be reused as a torch.
		_stage_omnis.append(light)
	for grid: GridMap in stage.find_children("*", "GridMap", true, false):
		_repaint(grid)
	if _zone == Art.Zone.GARDEN:
		_courtyard(stage)
		var grass := stage.find_child("OutsideGround", true, false) as CSGBox3D
		if grass:
			grass.hide() # Keep the collision surface below the floating island.
		var soil := _surface()
		soil.set_shader_parameter("soil", true)
		for plot in stage.get_node("FarmZone/Plots").get_children():
			if plot is CSGBox3D:
				plot.material = soil
		stage.get_node("Signs/Farm").position.y += 1.55
		for child in stage.get_node("Farm/SeedMerchant").get_children():
			if child is Label3D:
				child.position.y += 0.65
		for child in stage.get_node("BrewingTable").get_children():
			if child is Sprite3D:
				child.hide() # The potion is depicted on the cauldron itself.
	if _zone == Art.Zone.SUMMIT:
		var terrace := stage.get_node("Door_to_b2") as Node3D
		terrace.get_node("SunArch").hide()
		_cutout(terrace, "portal", 3.55)
		var landing := stage.get_node("Terrace") as Node3D
		for side in [-1.0, 1.0]:
			_cutout(landing, "sundial_candelabra", 1.15, Vector3(side * 3.35, 1.04, -6.5))
		var arena := stage.get_node("Arena") as Node3D
		for i in [2, 5, 7, 10]:
			var axis := Vector3(sin(i * TAU / 12), 0, -cos(i * TAU / 12))
			var marker_key := "obelisk" if i in [2, 10] else "gargoyle"
			_cutout(arena, marker_key, 1.38 if marker_key == "obelisk" else 1.48, axis * 10.7)
		var summit_lights := {
			1: ["clock_brazier", 1.04],
			3: ["hourglass_torch", 0.82],
			4: ["sundial_candelabra", 1.12],
			8: ["lunar_censer", 1.12],
			9: ["star_candelabra", 1.00],
			11: ["lunar_censer", 1.12],
		}
		for i: int in summit_lights:
			var axis := Vector3(sin(i * TAU / 12), 0, -cos(i * TAU / 12))
			var spec: Array = summit_lights[i]
			_cutout(arena, str(spec[0]), float(spec[1]), axis * 10.85)
		var dial := stage.get_node("Arena/Platform/Surface") as MeshInstance3D
		dial.material_override.set_shader_parameter("summit_tiles", Art.GROUNDS)
		dial.material_override.set_shader_parameter("floor_fill", TOWER_FLOOR_FILL)
		dial.material_override.set_shader_parameter("tile_region", _rect(Art.FLOORS[_zone]))
	if stage.scene_file_path.get_file() == "castle_b2.tscn":
		_decorate_castle_b2_ascent(stage)
	for node: Node3D in stage.find_children("*", "Node3D", true, false):
		_dress(node)
	if _time_castle:
		TimeArt.install(self, stage)


func _courtyard(stage: Node3D) -> void:
	var yard := Node3D.new()
	yard.name = "ArrivalYard"
	stage.add_child(yard)
	yard.position = Vector3(32, 1, 0)
	var mossy_gate := stage.get_node("Transitions/MossyGate") as MagicDoorwayVisual
	mossy_gate.hide()
	var door := stage.get_node("Transitions/Door_from_basement")
	var bower := _cutout(door, "bower", 4.55, Vector3(0, 0.04, 0.3))
	var prompt := door.get_node("InteractiveArea3D/Prompt") as Label3D
	prompt.text = "F · Về Hầm ngục B3"
	if preload("res://levels/level_1/basement_expansion/void_route.gd").unlocked():
		var portal := preload("res://levels/level_1/space_castle/space_art.gd").portal(door, Vector3(0, 0.04, 0.49), true, 2.15, true)
		portal.modulate = Color("b390ff")
		portal.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		prompt.text = "F · Tower of Void"
		var title := Label3D.new()
		title.name = "VoidTitle"
		title.text = "Tower of Void"
		title.font = preload("res://ui/pixel_theme.gd").font()
		title.position = Vector3(0, 4.2, 0.3)
		title.pixel_size = 0.011
		title.no_depth_test = true
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		title.font_size = 38
		title.outline_size = 9
		title.modulate = Color("e4cbff")
		door.add_child(title)
		title.visible = not prompt.visible
		prompt.visibility_changed.connect(func(): title.visible = not prompt.visible)
	else:
		_add_garden_basement_surface(door, mossy_gate, bower)
	stage.get_node("Signs/ToBasement").hide()
	var boards: Array = Art.WALLS[Art.Zone.GARDEN]
	for side in [-1.0, 1.0]:
		for section in range(1, 4):
			var panel := Art.region(Art.ARCHITECTURE, boards[1 if section == 1 else 0])
			_sprite(yard, panel, 4.62, Vector3(side * section * 4.5, 0.02, 2.38))
		_cutout(yard, "flowers", 1.23, Vector3(side * 3.45, 0.02, 3.7))
		_cutout(yard, "flowers", 1.32, Vector3(side * 8.35, 0.02, 11.98))
	_sprite(yard, Art.region(Art.ARCHITECTURE, boards[2]), 4.35, Vector3(0, 0.03, 3.15))
	_cutout(yard, "stall", 4.35, Vector3(-6.3, 0.03, 5.25))
	_cutout(yard, "harvest", 1.48, Vector3(-4.38, 0.03, 6.23))
	_cutout(yard, "well", 3.35, Vector3(6.95, 0.03, 4.78))
	for foot in [Vector3(-6.3, 0.75, 4.45), Vector3(6.95, 0.75, 4.45)]:
		var body := StaticBody3D.new()
		yard.add_child(body)
		body.position = foot
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.95 if foot.x < 0 else 2.7, 1.5, 1.55)
		collision.shape = box
		body.add_child(collision)


func _rect(r: Rect2) -> Vector4:
	return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)


func _surface() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	if _zone == Art.Zone.GARDEN:
		mat.set_shader_parameter("sheet", Art.GARDEN_GROUND)
		mat.set_shader_parameter("region", _rect(Art.GARDEN_GROUND_RECT))
	else:
		mat.set_shader_parameter("sheet", Art.GROUNDS)
		mat.set_shader_parameter("region", _rect(Art.FLOORS[_zone]))
		if _zone in [Art.Zone.CASTLE, Art.Zone.SUMMIT]:
			mat.set_shader_parameter("floor_fill", TOWER_FLOOR_FILL)
	return mat


func _keep_sky_mask(mat: ShaderMaterial, prior: Material) -> void:
	if prior is ShaderMaterial and prior.shader == SKY_MASK:
		mat.set_shader_parameter("mask_ascent", true)
		for param in ["sky_x_bounds", "sky_start_z"]:
			mat.set_shader_parameter(param, prior.get_shader_parameter(param))


func _paving(grid: GridMap, item: String, original: Mesh) -> Mesh:
	var mesh := original.duplicate() as Mesh
	for i in original.get_surface_count():
		var mat := _surface()
		mat.set_shader_parameter("path", item.begins_with("floor_path"))
		mat.set_shader_parameter("garden", _zone == Art.Zone.GARDEN)
		if _time_castle:
			mat.set_shader_parameter("deck_theme", 2 if grid.find_parent("F2") else 1)
		var body := grid.get_node_or_null("../WallCollision")
		if body and body.has_node("West") and body.has_node("North") and body.has_node("East") and body.has_node("South"):
			mat.set_shader_parameter("crop_floor", true)
			mat.set_shader_parameter("playable_bounds", Vector4(body.get_node("West").global_position.x,
				body.get_node("North").global_position.z, body.get_node("East").global_position.x,
				body.get_node("South").global_position.z))
		_keep_sky_mask(mat, original.surface_get_material(i))
		if mesh is PrimitiveMesh:
			mesh.material = mat
		else:
			mesh.surface_set_material(i, mat)
	return mesh


func _gap(grid: GridMap, item: String, original: Mesh, ground: float) -> PlaneMesh:
	var mat := ShaderMaterial.new()
	mat.shader = CHASM
	mat.set_shader_parameter("floor_y", ground)
	mat.set_shader_parameter("corner", item == "wall_corner")
	if _zone == Art.Zone.CASTLE:
		mat.set_shader_parameter("lip", Color("38313e"))
		mat.set_shader_parameter("mist", Color("100c18"))
	_keep_sky_mask(mat, original.surface_get_material(0))
	var plane := PlaneMesh.new()
	# Narrow sections use their own thinner safety shapes. GridMap retains
	# the authored per-item transform (half width on the 2 m ascent kit).
	var narrow := grid.name in ["WallsNorthSouth", "WallsEastWest", "ConcealedShelves", "ConcealedWall"]
	plane.size = Vector2(4.0, 1.55 if narrow else 3.42)
	plane.center_offset = Vector3.UP * 0.048
	plane.material = mat
	return plane


func _repaint(grid: GridMap) -> void:
	var wall := grid.name in WALLS
	if not wall and (grid.name not in FLOORS or _zone == Art.Zone.BASEMENT):
		return # ExplorationFog paints the basement paving under its discovery mask.
	var source := grid.mesh_library
	if source == null:
		return
	var cells := grid.get_used_cells()
	if cells.is_empty():
		return
	var library := source.duplicate() as MeshLibrary
	var ground := INF
	if wall:
		for cell in cells:
			ground = minf(ground, grid.to_global(grid.map_to_local(cell)).y)
	var used := {}
	for cell in cells:
		var id := grid.get_cell_item(cell)
		var item := source.get_item_name(id)
		if not used.has(id):
			used[id] = true
			var original := source.get_item_mesh(id)
			if not original:
				continue
			if not wall:
				library.set_item_mesh(id, _paving(grid, item, original))
			elif SCENERY.has(item) or grid.name == &"Battlements":
				library.set_item_mesh(id, null)
			elif grid.name == &"Doorway":
				# Passage frames have a walkable centre. Never paint a gap across it.
				library.set_item_mesh(id, null)
			else:
				library.set_item_mesh(id, _gap(grid, item, original, ground))
		if not wall or grid.name in ["Doorway", "Battlements"]:
			continue
		var pos := grid.to_global(grid.map_to_local(cell))
		if absf(pos.y - ground) > 0.05:
			continue # Upper courses of the Castle wall.
		# Low-wall mode hides the original grid. Attach foliage beside it,
		# but keep retractable passage decoration under its moving owner.
		var root := grid.get_parent() as Node3D if grid.name == &"Wall" else grid
		if SCENERY.has(item):
			var chosen := _medieval_variant(SCENERY[item][0], pos)
			var w: float = chosen[1] if chosen[1] > 0.0 else float(SCENERY[item][1])
			_cutout(root, chosen[0], w, root.to_local(pos))
		elif grid.name != &"B1_5Side":
			var basis := grid.global_basis * grid.get_cell_item_basis(cell)
			var depth := 0.55 if item == "Castle wall 2m" else 1.23
			var foot := pos + basis.z * depth * _rng.randf_range(0.88, 1.04)
			var corridor_wall := grid.name in [&"Wall", &"WallsNorthSouth", &"WallsEastWest", &"Stair-Wall"]
			if corridor_wall and _zone != Art.Zone.GARDEN and _find_nearby_omni(foot, 9.5) == null and _far_enough(_corridor_torches, foot, CORRIDOR_TORCH_SPACING_SQ):
				_corridor_torches.append(foot)
				var t_key := _corridor_torch_key(grid, foot)
				var t_width := _fixture_width(t_key)
				var torch_sprite := _cutout(root, t_key, t_width, root.to_local(foot + Vector3.UP * 0.04))
				if _zone == Art.Zone.BASEMENT:
					_tag_wall_visual_tree(torch_sprite, pos)
			elif _rng.randf() < (0.06 if item == "Castle wall 2m" else 0.09) and _far_enough(_bank_points, foot, BANK_MIN_SPACING_SQ):
				_bank_points.append(foot)
				_bank(root, foot, _rng.randf_range(0.68, 1.04), pos)
	grid.mesh_library = library


func _fixture_width(key: String) -> float:
	if CastleLights.CONFIG.has(key):
		return float(CastleLights.CONFIG[key][8])
	if key == "iron_brazier":
		return 0.92
	if key == "gothic_candelabra":
		return 0.84
	return 0.78


func _decorate_castle_b2_ascent(stage: Node3D) -> void:
	var sky := stage.get_node_or_null("SkyAscent") as Node3D
	var ascent := stage.get_node_or_null("TowerAscent")
	if sky == null or ascent == null:
		return
	var route: PackedVector3Array = ascent.route
	if route.size() < 4:
		return
	var beacon_root := Node3D.new()
	beacon_root.name = "AscentBeacons"
	sky.add_child(beacon_root)
	var keys := ["lunar_censer", "star_candelabra", "hourglass_torch", "lunar_censer"]
	var last_at := Vector3(1e6, 1e6, 1e6)
	var placed := 0
	for i in range(1, route.size() - 1):
		var pt := route[i]
		if pt.distance_to(last_at) < 11.5:
			continue
		var side := -1.0 if (placed % 2) == 0 else 1.0
		var pos := pt + Vector3(0.0, 0.0, 2.2) if i == 1 else pt + Vector3(side * 2.2, 0.0, 0.0)
		var key: String = keys[placed % keys.size()]
		_cutout(beacon_root, key, _fixture_width(key), beacon_root.to_local(pos))
		last_at = pt
		placed += 1
	var top := route[route.size() - 1]
	for side in [-1.0, 1.0]:
		_cutout(beacon_root, "lunar_censer", 1.12, beacon_root.to_local(top + Vector3(side * 3.1, 0.0, -1.6)))


func _corridor_torch_key(grid: GridMap, at: Vector3) -> String:
	var h := absi(int(round(at.x * 5.0)) * 23 + int(round(at.z * 5.0)) * 13)
	if _time_castle:
		if grid.find_parent("F2") != null:
			return ["lunar_censer", "cyan", "star_candelabra"][h % 3]
		return ["clock_brazier", "hourglass_torch", "sundial_candelabra", "amber"][h % 4]
	if _zone == Art.Zone.CASTLE:
		return ["clock_brazier", "sundial_candelabra", "hourglass_torch", "lunar_censer"][h % 4]
	return "iron_brazier" if h % 3 != 0 else "gothic_candelabra"


func _tag_wall_visual_tree(node: Node, owner_cell: Vector3) -> void:
	if node is VisualInstance3D:
		node.set_meta("camera_wall_visual", true)
		node.set_meta("camera_wall_cell_center", owner_cell)
	for child in node.get_children():
		_tag_wall_visual_tree(child, owner_cell)


func _far_enough(points: Array[Vector3], candidate: Vector3, min_sq: float) -> bool:
	for p in points:
		if absf(p.y - candidate.y) < 3.0 and Vector2(p.x - candidate.x, p.z - candidate.z).length_squared() < min_sq:
			return false
	return true


func _is_pure_visual_clutter(node: Node3D) -> bool:
	if node is DecorProp:
		return node.collision_size == Vector3.ZERO
	for child in node.find_children("*", "CollisionObject3D", true, false):
		return false
	var parent := node.get_parent()
	if parent != null and parent.get_node_or_null("Collision") != null:
		return false
	return true


func _medieval_variant(key: String, at: Vector3) -> Array:
	var h := absi(int(round(at.x * 7.0)) * 31 + int(round(at.z * 7.0)) * 17)
	match key:
		"pillar":
			if _zone == Art.Zone.CASTLE:
				return ["gargoyle", 1.5] if h % 3 == 0 else ["chained_column", 1.38]
			if _zone == Art.Zone.BASEMENT:
				return ["gargoyle", 1.48] if h % 4 == 0 else ["chained_column", 1.32]
		"weapons":
			return ["armor_stand", 1.15] if h % 2 == 0 else ["weapon_rack", 1.42]
		"rubble":
			if _zone == Art.Zone.BASEMENT and h % 4 == 0:
				return ["gibbet", 1.35]
		"desk":
			if _zone == Art.Zone.CASTLE and h % 3 == 0:
				return ["reliquary", 1.38]
		"feast":
			if _zone == Art.Zone.BASEMENT and h % 3 == 0:
				return ["sarcophagus", 1.65]
		"bed":
			if _zone == Art.Zone.BASEMENT:
				match h % 4:
					0: return ["sarcophagus", 1.68]
					1: return ["gibbet", 1.48]
					2: return ["weapon_rack", 1.72]
					_: return ["armor_stand", 1.38]
	return [key, -1.0]


func _bank(root: Node3D, at: Vector3, width: float, owner_cell: Vector3) -> void:
	var group: Array = UNDERGROWTH[_zone]
	var index: int = group[_rng.randi_range(0, group.size() - 1)]
	if _zone == Art.Zone.GARDEN:
		var g_sprite := _sprite(root, Art.region(Art.GARDEN_RIM, Art.GARDEN_BANK[index]), width, root.to_local(at + Vector3.UP * 0.06))
		g_sprite.flip_h = _rng.randf() < 0.5
		return
	var sprite := _sprite(root, Art.region(Art.RIM, Art.BANK[index]), width, root.to_local(at + Vector3.UP * 0.06))
	sprite.flip_h = _rng.randf() < 0.5
	sprite.modulate = _zone_tint() * RIM_GLOOM
	_rim_sprites[sprite] = true
	if index == 9:
		# Subtle dim smoldering ember glow on rim ash bowls without extra OmniLight slots.
		var ember := _make_glow_sprite(_glow_tex, width * 0.68, Color(1.0, 0.42, 0.14, 0.60))
		var ember_y := sprite.texture.get_height() * sprite.pixel_size * 0.60
		ember.offset = Vector2(0.0, ember_y / ember.pixel_size)
		ember.position = Vector3(0.0, 0.0, 0.01)
		sprite.add_child(ember)
		_flickers.append({
			"light": null, "halo": ember, "pool": null,
			"base_energy": 0.0, "color": Color(1.0, 0.42, 0.14),
			"amp": 0.22, "phase": _rng.randf() * TAU, "speed": _rng.randf_range(4.2, 6.4),
			"halo_base": 0.60, "pool_base": 0.0,
		})
	if _zone == Art.Zone.BASEMENT:
		sprite.set_meta("camera_wall_visual", true)
		sprite.set_meta("camera_wall_cell_center", owner_cell)


func _castle_gate(root: Node3D) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mesh.hide()
	for panel in [-1, 0, 1]:
		var hinge := root
		if panel != 0:
			hinge = root.get_node("LeftHinge" if panel < 0 else "RightHinge")
		var art := MeshInstance3D.new()
		var page := QuadMesh.new()
		page.size = Vector2(8.18, 7.65)
		var mat := ShaderMaterial.new()
		mat.shader = GATE
		mat.set_shader_parameter("sheet", Art.LANDMARKS)
		mat.set_shader_parameter("region", _rect(Art.FEATURES.doors))
		mat.set_shader_parameter("panel", panel)
		page.material = mat
		art.mesh = page
		hinge.add_child(art)
		art.position = Vector3(0, page.size.y * 0.5, 0.0)
		if panel != 0:
			art.position.x = -hinge.position.x


## Upright gate facing the camera. Its opening brightens with the portal's own energy.
func _garden_gate(node: Node3D) -> void:
	for part in node.get_node("PrototypeGeometry").get_children():
		if part is MeshInstance3D:
			part.hide()
	var foot := Vector3(0, 0.02, 0)
	var arch := _sprite(node, GARDEN_GATE, GARDEN_GATE_WIDTH, foot)
	var glow := _sprite(node, GARDEN_GATE_GLOW, GARDEN_GATE_WIDTH, foot)
	glow.name = "GateGlow"
	glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	glow.render_priority = 1
	glow.modulate.a = 0.0
	_gate_glows[glow] = node
	var prompt := node.get_node_or_null("../InteractiveArea3D/Prompt") as Label3D
	if prompt != null:
		# Same rule as the chests: lift along the screen, clear of the keystone.
		prompt.global_position = arch.global_position
		prompt.offset.y = (GARDEN_GATE.get_height() * arch.pixel_size + 0.42) / prompt.pixel_size


func _dress(node: Node3D) -> void:
	var model := node
	var item := node.scene_file_path.get_file().get_basename()
	if item == "chest_gold" and node.get_parent().scene_file_path.ends_with("/dungeon_chest.tscn"):
		return # FloorClearChest owns the illustrated opening animation.
	if item == "castle_main_gate" and node.has_node("PrototypeGeometry/LeftHinge"):
		_castle_gate(node.get_node("PrototypeGeometry"))
		return
	if item == "mossy_magic_doorway" and _zone == Art.Zone.BASEMENT:
		_garden_gate(node)
		return
	if node.name == &"RearWall" and node.get_parent().name == &"StairsCage":
		node.hide()
		return
	if node.name == &"SkyGateVisual" and node.has_node("GoldenCrown"):
		for child in node.get_children():
			if child is MeshInstance3D and child.name != &"MistVeil":
				child.hide()
		_cutout(node, "portal", 2.95)
		return
	if node is DecorProp and node.model != null:
		item = node.model.resource_path.get_file().get_basename()
		model = node._built.get_child(0)
	if item == "checkpoint" and node.has_node("PillarVisual/Runes"):
		# Checkpoints natively render the unified rune-stone monolith visual.
		return
	if item == "bed_floor":
		model.hide()
		return
	if not SCENERY.has(item):
		return
	var key: String = SCENERY[item][0]
	var width: float = SCENERY[item][1]
	if node.name == &"PracticeBody" and node.get_parent().name == &"TrainingDummy":
		node.get_parent().get_node("Target").hide()
		node.get_parent().get_node("Sprite3D").hide()
		node.get_parent().get_node("TrainingDummyLabel").position.y = 3.25
		key = "dummy"
		width = 1.4
	elif node.get_parent().name == &"BrewingTable":
		key = "cauldron"
		width = 1.6
	elif item == "bush" and node.get_parent().name == &"Hedge":
		node.get_node("MeshInstance3D").hide()
		if node.position.z < 2.0 and absf(node.position.x - 32.0) < 15.5:
			return
		if (node.position.z < 3 or node.position.z > 37) and (absf(node.position.x-8) < 3 or absf(node.position.x-56) < 3):
			return
		_bank(node, node.global_position, _rng.randf_range(1.1, 2.05), node.global_position)
		return
	elif item == "bush":
		width = 4.95 if node.name in ["Bush04", "Bush05"] else 3.95
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.hide()
	if model is MeshInstance3D:
		model.layers = 0
	if key in ["banner", "torch", "weapons"]:
		var base := 9.0 if node.find_parent("F2") else 1.0
		var foot := Vector3(node.global_position.x, base + 0.075, node.global_position.z)
		var normal := node.global_basis.z.normalized()
		foot += Vector3(normal.x, 0, normal.z) * 0.83
		if key == "banner":
			if _rng.randf() < 0.24 and _far_enough(_banner_points, foot, BANNER_MIN_SPACING_SQ):
				_banner_points.append(foot)
				_cutout(node, "war_banner", 1.28, node.to_local(foot))
			return
		if key == "torch":
			var has_authored_light := _find_nearby_omni(foot, 2.2) != null
			if not has_authored_light and _is_pure_visual_clutter(node) and not _far_enough(_clutter_points, foot, CLUTTER_MIN_SPACING_SQ):
				return
			_clutter_points.append(foot)
			var th := absi(int(round(foot.x * 5.0)) * 19 + int(round(foot.z * 5.0)) * 11)
			if _time_castle:
				if node.find_parent("F2") != null:
					key = ["lunar_censer", "cyan", "star_candelabra"][th % 3]
				else:
					key = ["clock_brazier", "hourglass_torch", "sundial_candelabra", "amber"][th % 4]
				width = _fixture_width(key)
			elif _zone == Art.Zone.CASTLE:
				key = ["clock_brazier", "sundial_candelabra", "hourglass_torch", "lunar_censer"][th % 4]
				width = _fixture_width(key)
			else:
				key = "iron_brazier" if _rng.randf() < 0.6 else "gothic_candelabra"
				width = 0.92 if key == "iron_brazier" else 0.84
		elif key == "weapons":
			var w_var := _medieval_variant("weapons", foot)
			key = w_var[0]
			width = w_var[1]
		_cutout(node, key, width, node.to_local(foot))
		return
	if key in ["rubble", "chair", "stool", "iron_fence"] and _is_pure_visual_clutter(node):
		if _rng.randf() > 0.38 or not _far_enough(_clutter_points, node.global_position, CLUTTER_MIN_SPACING_SQ):
			return
		_clutter_points.append(node.global_position)
	if _time_castle:
		TimeArt.dress(self, node, item, key, width)
	else:
		var chosen := _medieval_variant(key, node.global_position)
		if chosen[1] > 0.0:
			key = chosen[0]
			width = chosen[1]
		_cutout(node, key, width)


func _cutout(parent: Node3D, key: String, width: float, pos := Vector3.ZERO) -> Sprite3D:
	if key == "pillar" and _zone == Art.Zone.CASTLE:
		key = "chained_column"
	var texture: Texture2D
	if CastleLights.has(key):
		texture = CastleLights.texture(key)
	elif (_time_castle or _zone == Art.Zone.SUMMIT) and TimeArt.PARTS.has(key):
		texture = TimeArt.texture(key)
	else:
		texture = Art.prop(key)
	var sprite := _sprite(parent, texture, width, pos)
	var shadow := Sprite3D.new()
	shadow.texture = _shadow
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = width * 1.16 / _shadow.get_width()
	sprite.add_child(shadow)
	shadow.scale.z = 0.54
	shadow.position.y = 0.025
	_sprites.append(sprite)
	if LIGHT_FIXTURES.has(key):
		_attach_fixture_light(sprite, key, width)
	elif _zone == Art.Zone.GARDEN and key == "flowers":
		# Depth-tested motes only, no extra light sources or interaction areas.
		for i in 3:
			var fly := _make_glow_sprite(_glow_tex, 0.34, Color.TRANSPARENT)
			fly.name = "Firefly"
			fly.visible = _firefly_brightness > 0.0
			sprite.add_child(fly)
			_fireflies.append(fly)
	return sprite


func _find_nearby_omni(world_pos: Vector3, max_dist: float) -> OmniLight3D:
	var best: OmniLight3D = null
	var best_sq := max_dist * max_dist
	for light in _stage_omnis:
		if not is_instance_valid(light):
			continue
		var d := light.global_position - world_pos
		if absf(d.y) > 3.2:
			continue
		var sq := d.x * d.x + d.z * d.z
		if sq < best_sq:
			best_sq = sq
			best = light
	return best


func _make_glow_sprite(tex: Texture2D, world_size: float, tint_color: Color, flat := false) -> Sprite3D:
	var glow := Sprite3D.new()
	glow.texture = tex
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	glow.pixel_size = world_size / float(tex.get_width())
	glow.billboard = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	if flat:
		glow.axis = Vector3.AXIS_Y
	glow.shaded = false
	glow.no_depth_test = false
	glow.render_priority = 2 if not flat else 1
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = tex
	mat.albedo_color = tint_color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.material_override = mat
	return glow


func _attach_fixture_light(sprite: Sprite3D, key: String, width: float) -> void:
	var cfg: Array = LIGHT_FIXTURES[key]
	var color: Color = cfg[0]
	var base_energy: float = float(cfg[1])
	var omni_range: float = float(cfg[2])
	var height := sprite.texture.get_height() * sprite.pixel_size
	var flame_x := width * float(cfg[4])
	var flame_y := height * float(cfg[3])
	_lit_sprites[sprite] = true
	sprite.modulate = Color(1.08, 1.02, 0.96)
	var halo := _make_glow_sprite(_glow_tex, float(cfg[5]), Color(color.r, color.g, color.b, 0.96), false)
	# Use billboard-space offset so the glow stays pixel-locked onto the flame at any camera pitch.
	halo.offset = Vector2(flame_x / halo.pixel_size, flame_y / halo.pixel_size)
	halo.position = Vector3(0.0, 0.0, 0.02)
	sprite.add_child(halo)
	var pool := _make_glow_sprite(_pool_tex, float(cfg[6]), Color(color.r, color.g, color.b, 0.78), true)
	pool.position = Vector3(flame_x, 0.045, 0.0)
	sprite.add_child(pool)
	var world_pos := sprite.global_position + Vector3(flame_x, flame_y, 0.0)
	var light := _find_nearby_omni(world_pos, 2.2)
	if light == null:
		light = OmniLight3D.new()
		light.name = "FixtureLight"
		light.shadow_enabled = false
		light.omni_attenuation = 1.4
		sprite.add_child(light)
		light.position = Vector3(flame_x, maxf(1.25, flame_y * 0.8), 0.35)
		_stage_omnis.append(light)
	else:
		base_energy = maxf(base_energy, light.light_energy * 2.0)
		omni_range = maxf(omni_range, light.omni_range * 1.2)
	light.set_meta("light_boosted", true)
	light.light_color = color
	light.omni_range = omni_range
	light.light_energy = base_energy * _night_boost
	_flickers.append({
		"light": light, "halo": halo, "pool": pool,
		"base_energy": base_energy, "color": color,
		"amp": float(cfg[7]), "phase": _rng.randf() * TAU, "speed": _rng.randf_range(4.8, 7.6),
		"halo_base": 0.96, "pool_base": 0.78,
	})


func _zone_tint() -> Color:
	return ZONE_TINT[_zone] * _scenery_tint


func _set_daylight(tint: Color, darkness: float) -> void:
	_scenery_tint = tint
	_night_boost = lerpf(1.0, 1.24, darkness)
	_firefly_brightness = smoothstep(0.42, 0.78, darkness)
	for fly in _fireflies:
		fly.visible = _firefly_brightness > 0.0
	var base := _zone_tint()
	for sprite in _all_sprites:
		if is_instance_valid(sprite) and not _runes.has(sprite) and not _lit_sprites.has(sprite) and not _gate_glows.has(sprite):
			var color := base * RIM_GLOOM if _rim_sprites.has(sprite) else base
			sprite.modulate = Color(color, sprite.modulate.a)


func _sprite(parent: Node3D, texture: Texture2D, width: float, pos: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = "MapSprite"
	sprite.texture = texture
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = width / sprite.texture.get_width()
	sprite.offset.y = sprite.texture.get_height() * 0.5
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	sprite.modulate = _zone_tint()
	parent.add_child(sprite)
	sprite.position = pos
	sprite.global_basis = Basis.IDENTITY
	_all_sprites.append(sprite)
	return sprite


func _add_garden_basement_surface(door: Node3D, gate: MagicDoorwayVisual, bower: Sprite3D) -> void:
	var panel := QuadMesh.new()
	panel.size = bower.texture.get_size() * bower.pixel_size
	var art := MeshInstance3D.new()
	art.name = "BasementPortalSurface"
	art.mesh = panel
	art.position = bower.position
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_garden_basement_surface = ShaderMaterial.new()
	_garden_basement_surface.shader = GARDEN_BASEMENT_PORTAL
	_garden_basement_surface.set_shader_parameter("panel_height", panel.size.y)
	art.material_override = _garden_basement_surface
	door.add_child(art)
	_garden_basement_door = door
	_garden_basement_gate = gate
	_update_garden_basement_surface()


func _update_garden_basement_surface() -> void:
	if not is_instance_valid(_garden_basement_gate) or not is_instance_valid(_garden_basement_door):
		return
	var usable: bool = _garden_basement_door.transition_enabled and not _garden_basement_door.is_locked()
	_garden_basement_surface.set_shader_parameter("activation", _garden_basement_gate.energy() if usable else 0.0)


## Frustum planes face outwards. Keep a margin for the halo, ground pool and
## torch range. Only skip animation writes, never toggle a light or fog layer.
func _outside_view(point: Vector3, radius: float, planes: Array[Plane]) -> bool:
	for plane in planes:
		if plane.distance_to(point) > radius:
			return true
	return false


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var planes: Array[Plane] = []
	if camera:
		planes = camera.get_frustum()
	_update_garden_basement_surface()
	for glow: Sprite3D in _gate_glows:
		glow.modulate.a = (_gate_glows[glow] as MagicDoorwayVisual).energy()
	_flicker_time += delta
	if _firefly_brightness > 0.0:
		for i in _fireflies.size():
			var fly := _fireflies[i]
			if _outside_view(fly.global_position, 4.0, planes):
				continue
			var phase := _flicker_time * (0.8 + 0.07 * (i % 5)) + i * 2.4
			fly.position = Vector3(1.1 * sin(phase), 0.92 + 0.48 * sin(phase * 1.7), 0.52 + 0.42 * cos(phase))
			var glow := fly.material_override as StandardMaterial3D
			glow.albedo_color = Color(1.1, 1.6, 0.58, _firefly_brightness * (0.56 + 0.44 * sin(phase * 2.3)))
	for entry: Dictionary in _flickers:
		var light := entry.light as OmniLight3D
		var halo := entry.halo as Sprite3D
		if is_instance_valid(light):
			if _outside_view(light.global_position, maxf(light.omni_range, 6.0), planes):
				continue
		elif is_instance_valid(halo) and _outside_view(halo.global_position, 6.0, planes):
			continue
		var t: float = _flicker_time * float(entry.speed) + float(entry.phase)
		var wave := 0.65 * sin(t) + 0.35 * sin(t * 2.37 + 1.1)
		var mult := 1.0 + wave * float(entry.amp)
		if is_instance_valid(light):
			light.light_energy = float(entry.base_energy) * _night_boost * mult
		if is_instance_valid(halo):
			var mat := halo.material_override as StandardMaterial3D
			var c: Color = entry.color
			mat.albedo_color = Color(c.r, c.g, c.b, clampf(float(entry.halo_base) * _night_boost * mult, 0.25, 1.0))
		var pool := entry.pool as Sprite3D
		if is_instance_valid(pool):
			var pmat := pool.material_override as StandardMaterial3D
			var pc: Color = entry.color
			pmat.albedo_color = Color(pc.r, pc.g, pc.b, clampf(float(entry.pool_base) * _night_boost * mult, 0.18, 0.92))
	var player := get_parent().get_node_or_null("Player") as Node3D
	if not player or not camera:
		return
	var tint := _zone_tint()
	var eye := camera.global_basis
	var target := player.global_position + Vector3.UP * 0.85
	for sprite in _sprites:
		if not is_instance_valid(sprite):
			continue
		var diff := sprite.global_position - target
		# Daylight updates static tint separately. Always restore a previously
		# faded cutout, even after teleporting away from it.
		if diff.length_squared() >= 25.0 and sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISCARD and not _runes.has(sprite):
			continue
		var fade := false
		if diff.length_squared() < 25.0 and diff.dot(eye.z) > 0.0:
			var size := sprite.texture.get_size() * sprite.pixel_size
			var y := -diff.dot(eye.y)
			fade = absf(diff.dot(eye.x)) < size.x * 0.5 + 0.25 and y > -0.3 and y < size.y + 0.3
		if _runes.has(sprite):
			var active: float = _runes[sprite].get_shader_parameter("active_mix")
			var base_rune := Color(0.46, 0.48, 0.62).lerp(Color(0.92, 0.94, 1.0), active)
			sprite.modulate = Color(base_rune.r, base_rune.g, base_rune.b, 0.28 if fade else 1.0)
		elif _lit_sprites.has(sprite):
			sprite.modulate = Color(1.08, 1.02, 0.96, 0.28 if fade else 1.0)
		else:
			sprite.modulate = Color(tint.r, tint.g, tint.b, 0.28 if fade else 1.0)
		if fade != (sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED):
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if fade else SpriteBase3D.ALPHA_CUT_DISCARD
