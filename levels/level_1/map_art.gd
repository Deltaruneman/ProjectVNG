extends Node
## Campaign presentation runs before the camera builds its wall copies.
## Keep the authored nodes, mesh transforms, triggers and physics shapes in place.
const Art := preload("res://assets/map/arcana_25d/atlas.gd")
const TimeArt := preload("res://assets/map/arcana_25d/time_castle.gd")
const GARDEN_GATE := preload("res://assets/map/arcana_25d/garden_gate.png")
const GARDEN_GATE_GLOW := preload("res://assets/map/arcana_25d/garden_gate_glow.png")
const GARDEN_GATE_WIDTH := 4.1
const CHASM := preload("res://assets/map/arcana_25d/chasm.gdshader")
const GATE := preload("res://assets/map/arcana_25d/gate.gdshader")
const UNDERGROWTH := [
	[0, 0, 1, 1, 2, 3, 8, 10, 11, 12], [0, 4, 4, 5, 6, 6, 7, 12],
	[0, 1, 5, 10, 11, 12, 13, 14, 15], [8, 9, 14]
]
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
var _runes := {}
var _gate_glows := {}
var _shadow := GradientTexture2D.new()


func _ready() -> void:
	var stage := get_parent() as Node3D
	_zone = Art.ZONES.get(stage.scene_file_path.get_file(), -1)
	if _zone < 0:
		set_process(false)
		return
	_time_castle = stage.scene_file_path.get_file() == "castle.tscn"
	_rng.seed = stage.scene_file_path.hash()
	_shadow.fill = GradientTexture2D.FILL_RADIAL
	_shadow.fill_from = Vector2(0.5, 0.5)
	_shadow.fill_to = Vector2(1.0, 0.5)
	_shadow.gradient = Gradient.new()
	_shadow.gradient.colors = PackedColorArray([Color(0.055, 0.035, 0.12, 0.72), Color(0.055, 0.035, 0.12, 0)])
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
		var arena := stage.get_node("Arena") as Node3D
		for i in range(2, 12, 2):
			var axis := Vector3(sin(i * TAU / 12), 0, -cos(i * TAU / 12))
			_cutout(arena, "obelisk", 1.35, axis * 10.7)
		var dial := stage.get_node("Arena/Platform/Surface") as MeshInstance3D
		dial.material_override.set_shader_parameter("summit_tiles", Art.GROUNDS)
		dial.material_override.set_shader_parameter("tile_region", _rect(Art.FLOORS[_zone]))
	for node: Node3D in stage.find_children("*", "Node3D", true, false):
		_dress(node)
	if _time_castle:
		TimeArt.install(self, stage)


func _courtyard(stage: Node3D) -> void:
	var yard := Node3D.new()
	yard.name = "ArrivalYard"
	stage.add_child(yard)
	yard.position = Vector3(32, 1, 0)
	stage.get_node("Transitions/MossyGate").hide()
	_cutout(stage.get_node("Transitions/Door_from_basement"), "bower", 4.55, Vector3(0, 0.04, 0.3))
	stage.get_node("Transitions/Door_from_basement/InteractiveArea3D/Prompt").text = "F: Về Hầm ngục B3"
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
	mat.set_shader_parameter("sheet", Art.GROUNDS)
	mat.set_shader_parameter("region", _rect(Art.FLOORS[_zone]))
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
		mat.set_shader_parameter("lip", Color("ac8994"))
		mat.set_shader_parameter("mist", Color("392941"))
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
			_cutout(root, SCENERY[item][0], SCENERY[item][1], root.to_local(pos))
		elif grid.name != &"B1_5Side" and _rng.randf() < (0.45 if item == "Castle wall 2m" else 0.87):
			var basis := grid.global_basis * grid.get_cell_item_basis(cell)
			var depth := 0.55 if item == "Castle wall 2m" else 1.23
			var foot := pos + basis.z * depth * _rng.randf_range(0.88, 1.04)
			_bank(root, foot, _rng.randf_range(0.85, 1.65), pos)
	grid.mesh_library = library


func _bank(root: Node3D, at: Vector3, width: float, owner_cell: Vector3) -> void:
	var group: Array = UNDERGROWTH[_zone]
	var index: int = group[_rng.randi_range(0, group.size() - 1)]
	var sprite := _sprite(root, Art.region(Art.RIM, Art.BANK[index]), width, root.to_local(at + Vector3.UP * 0.06))
	sprite.flip_h = _rng.randf() < 0.5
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
		var stone := node.get_node("PillarVisual") as MeshInstance3D
		if stone.visible:
			stone.hide()
			var icon := _cutout(node, "checkpoint", 2.1)
			_runes[icon] = stone.get_node("Runes").material_override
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
		if key == "banner":
			return
		var base := 9.0 if node.find_parent("F2") else 1.0
		var foot := Vector3(node.global_position.x, base + 0.075, node.global_position.z)
		var normal := node.global_basis.z.normalized()
		foot += Vector3(normal.x, 0, normal.z) * 0.83
		if key == "torch":
			key = "amber" if _time_castle else "brazier"
		_cutout(node, key, width, node.to_local(foot))
		return
	if _time_castle:
		TimeArt.dress(self, node, item, key, width)
	else:
		_cutout(node, key, width)


func _cutout(parent: Node3D, key: String, width: float, pos := Vector3.ZERO) -> Sprite3D:
	if key == "pillar" and _zone == Art.Zone.CASTLE:
		key = "column"
	var texture := TimeArt.texture(key) if _time_castle and TimeArt.PARTS.has(key) else Art.prop(key)
	var sprite := _sprite(parent, texture, width, pos)
	var shadow := Sprite3D.new()
	shadow.texture = _shadow
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = width * 1.16 / _shadow.get_width()
	sprite.add_child(shadow)
	shadow.scale.z = 0.54
	shadow.position.y = 0.025
	_sprites.append(sprite)
	return sprite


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
	parent.add_child(sprite)
	sprite.position = pos
	sprite.global_basis = Basis.IDENTITY
	return sprite


func _process(_delta: float) -> void:
	for glow: Sprite3D in _gate_glows:
		glow.modulate.a = (_gate_glows[glow] as MagicDoorwayVisual).energy()
	var player := get_parent().get_node_or_null("Player") as Node3D
	var camera := get_viewport().get_camera_3d()
	if not player or not camera:
		return
	var eye := camera.global_basis
	var target := player.global_position + Vector3.UP * 0.85
	for sprite in _sprites:
		if not is_instance_valid(sprite):
			continue
		var diff := sprite.global_position - target
		var fade := false
		if diff.length_squared() < 25.0 and diff.dot(eye.z) > 0.0:
			var size := sprite.texture.get_size() * sprite.pixel_size
			var y := -diff.dot(eye.y)
			fade = absf(diff.dot(eye.x)) < size.x * 0.5 + 0.25 and y > -0.3 and y < size.y + 0.3
		if _runes.has(sprite):
			var active: float = _runes[sprite].get_shader_parameter("active_mix")
			sprite.modulate = Color(0.56, 0.57, 0.72).lerp(Color.WHITE, active)
		if fade != (sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED):
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if fade else SpriteBase3D.ALPHA_CUT_DISCARD
		if fade or sprite.modulate.a < 1.0:
			sprite.modulate.a = 0.28 if fade else 1.0
