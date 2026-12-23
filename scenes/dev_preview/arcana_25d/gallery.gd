extends Node3D
## Standalone art gallery. Keys 1–4 select a room, WASD moves the model.
const Art := preload("res://assets/map/arcana_25d/atlas.gd")
const GROUND := preload("ground.gdshader")
const HERO := preload("res://assets/characters/elemental/default_tier1_v2.png")
const HORIZONS := preload("res://assets/map/arcana_25d/horizons.png")
const GATES := ["portcullis", "bower", "doors", "portal"]
const PILLARS := ["pillar", "apple", "column", "obelisk"]
const TINT := ["263150", "204737", "442c48", "171839"]
const LIGHT := ["ff9e3c", "f6ee82", "ffc362", "4adaff"]
const IDLE := [4, 31, 32, 5, 33, 34]
const FLOOR_SIZE := Vector2(36, 20)
const START := Vector3(0, 0, 0.85)
var room: Node3D
var model: Node3D
var mage: Sprite3D
var elapsed := 0.0
var facing := 0
var shadow_material := StandardMaterial3D.new()
var horizon := Sprite3D.new()
var horizon_height := 0.36
var scenery: Array[Sprite3D] = []

func _ready() -> void:
	$Camera3D.add_child(horizon)
	horizon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	horizon.pixel_size = 1.0
	get_viewport().size_changed.connect(_fit_horizon)
	_fit_horizon()
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("090823c9"), Color("09082380"), Color("09082300")])
	fade.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var mask := GradientTexture2D.new()
	mask.gradient = fade
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(1, 0.5)
	shadow_material.albedo_texture = mask
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	model = Node3D.new()
	add_child(model)
	mage = _cutout(model, HERO, 3.2, 0, 0)
	mage.hframes = 4
	mage.vframes = 38
	mage.frame = 16
	mage.pixel_size = 0.05
	mage.offset.y = 22
	_shadow(model, 0, 0, 1.25)
	show_room(0)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		show_room(event.keycode - KEY_1)

func _process(delta: float) -> void:
	var move := Vector3(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), 0,
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
	if move != Vector3.ZERO:
		facing = 1 if move.x else (2 if move.z < 0 else 0)
		mage.flip_h = move.x < 0
		model.position = (model.position + move.normalized() * delta * 4.0).clamp(
			Vector3(-6.0, 0, -3.4), Vector3(6.0, 0, 4.0))
	elapsed += delta
	var row: int = IDLE[int(elapsed * 10) % IDLE.size()]
	if move != Vector3.ZERO:
		row = int(elapsed * 9) % 4
	mage.frame = row * 4 + facing
	$Camera3D.position = $Camera3D.position.lerp(_camera_target(), 1.0 - exp(-5.0 * delta))
	horizon.position.x = -$Camera3D.position.x * 0.35
	_keep_mage_visible()

func _keep_mage_visible() -> void:
	# Compare projected bounds so parallax at the sides of the room is included.
	var camera: Camera3D = $Camera3D
	var foot := camera.unproject_position(model.position)
	var up := camera.global_basis.y
	var head := camera.unproject_position(model.position + up * 1.42)
	var width := (foot.y - head.y) * 0.7
	var body := Rect2(head.x - width / 2, head.y, width, foot.y - head.y)
	for prop in scenery:
		var overlap := false
		if prop.position.z > model.position.z:
			var base := camera.unproject_position(prop.position)
			var unit := base.y - camera.unproject_position(prop.position + up).y
			var size := prop.texture.get_size() * unit * prop.pixel_size
			var center := base - prop.offset * unit * prop.pixel_size
			var rect := Rect2(center - size * 0.5, size)
			overlap = rect.intersects(body)
		prop.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if overlap else SpriteBase3D.ALPHA_CUT_DISCARD
		prop.modulate.a = 0.33 if overlap else 1.0

func _fit_horizon() -> void:
	# Keep the distant layer behind all cutouts while the near layers move past it.
	var viewport_size := get_viewport().get_visible_rect().size
	var span := 2.0 * 40.0 * tan(deg_to_rad($Camera3D.fov * 0.5))
	horizon.position = Vector3(0, span * (0.51 - horizon_height * 0.5), -40)
	horizon.scale = Vector3(span * viewport_size.aspect() * 1.13 / 1536.0, span * horizon_height / 252.0, 1)

func _camera_target() -> Vector3:
	return Vector3(0, 9.0, 12.4) + (model.position - START) * 0.45

func show_room(zone: int) -> void:
	if room:
		room.queue_free()
	scenery.clear()
	room = Node3D.new()
	add_child(room)
	horizon.texture = Art.region(HORIZONS, Rect2(0, zone * 256 + 2, 1536, 252))
	# The garden arch is open all the way to the floor.
	horizon_height = 0.48 if zone == Art.Zone.GARDEN else 0.36
	_fit_horizon()
	model.position = START
	facing = 0
	mage.flip_h = false
	$Camera3D.position = _camera_target()
	$Camera3D.look_at(Vector3(0, 0.75, -0.2))
	_ground(zone)
	for i in range(-5, 6):
		if zone == Art.Zone.GARDEN and i == 0:
			continue
		var section := 1 if absi(i) == 1 else 0
		var wall := Art.region(Art.ARCHITECTURE, Art.WALLS[zone][section])
		_cutout(room, wall, 3.25, i * 3.20, -4.4)
	_cutout(room, Art.region(Art.ARCHITECTURE, Art.WALLS[zone][2]), 2.6, 0, -3.35)
	_place(GATES[zone], 0, -4.0, 2.85)
	for side in [-1, 1]:
		_place(PILLARS[zone], side * 5.85, -3.45, 2.7 if zone == 1 else 1.6)
		_place(PILLARS[zone], side * 5.45, 3.75, 3.25 if zone == 1 else 1.55)
	match zone:
		Art.Zone.BASEMENT:
			for side in [-1, 1]:
				_place("brazier", side * 2.35, -3.0, 0.9)
			_place("barrel", -4.9, -2.0, 1.1)
			_place("crate", -3.95, -1.7, 0.95)
			_place("checkpoint", 4.4, -1.85, 1.5)
			_place("book", 3.05, -1.0, 0.9, 0.52)
			_place("chest", 3.8, 2.9, 1.15)
			_place("dummy", -4.0, 2.55, 1.1)
			_place("barrel", -4.65, 4.25, 1.0)
		Art.Zone.GARDEN:
			_place("stall", -4.15, -1.65, 2.65)
			_place("harvest", -3.1, -1.1, 0.92)
			_place("well", 4.65, -1.8, 2.1)
			_place("cauldron", 2.85, -0.85, 0.95)
			for side in [-1, 1]:
				_place("flowers", side * 2.25, -3.1, 0.82)
				_place("flowers", side * 4.35, 3.7, 0.92)
			for i in 3:
				_mat("plot", -3.35 + i * 1.25, 2.8, 1.23, 1.55)
		Art.Zone.CASTLE:
			_mat("rug", 0, -0.3, 3.15, 6.35)
			for side in [-1, 1]:
				_place("candles", side * 2.35, -3.0, 0.83)
				_place("banner", side * 6.95, -4.15, 1.25, 0.62)
			_place("shelf", -4.35, -1.6, 1.9)
			_place("desk", -3.6, -0.72, 1.45)
			_place("throne", 4.15, -1.4, 1.65)
			_place("bed", 4.05, 2.95, 1.55)
			_place("candles", -3.9, 2.75, 0.95)
		Art.Zone.SUMMIT:
			for side in [-1, 1]:
				_place("crystal", side * 2.35, -3.0, 0.95)
				_place("crystal", side * 4.0, 3.2, 1.05)
			_place("armillary", -4.45, -1.05, 1.7)
			_place("clock", 4.5, -1.35, 1.13)
			_place("hourglass", 3.15, -0.85, 0.86)

func _ground(zone: int) -> void:
	var material := ShaderMaterial.new()
	material.shader = GROUND
	var rect: Rect2 = Art.FLOORS[zone]
	material.set_shader_parameter("atlas", Art.GROUNDS)
	material.set_shader_parameter("region", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	material.set_shader_parameter("tint", Color(TINT[zone]))
	material.set_shader_parameter("accent", Color(LIGHT[zone]))
	material.set_shader_parameter("floor_size", FLOOR_SIZE)
	material.set_shader_parameter("tile_size", [5.6, 5.0, 4.8, 3.6][zone])
	_plane(room, material, FLOOR_SIZE, Vector3.ZERO)

func _mat(key: String, x: float, z: float, w: float, h: float) -> void:
	var tex := Art.prop(key)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex.atlas
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var scale_uv := tex.region.size / tex.atlas.get_size()
	var offset_uv := tex.region.position / tex.atlas.get_size()
	mat.uv1_scale = Vector3(scale_uv.x, scale_uv.y, 1)
	mat.uv1_offset = Vector3(offset_uv.x, offset_uv.y, 0)
	_plane(room, mat, Vector2(w, h), Vector3(x, 0.008, z))

func _shadow(parent: Node3D, x: float, z: float, width: float) -> void:
	_plane(parent, shadow_material, Vector2(width * 1.12, width * 0.56), Vector3(x, 0.016, z))

func _plane(parent: Node3D, material: Material, size: Vector2, pos: Vector3) -> void:
	var surface := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = size
	surface.mesh = mesh
	surface.material_override = material
	surface.position = pos
	parent.add_child(surface)

func _place(key: String, x: float, z: float, width: float, lift := 0.0) -> void:
	_shadow(room, x, z, width)
	var sprite := _cutout(room, Art.prop(key), width, x, z)
	sprite.offset.y += lift / sprite.pixel_size
	scenery.append(sprite)

func _cutout(parent: Node3D, tex: Texture2D, width: float, x: float, z: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.pixel_size = width / tex.get_width()
	sprite.position = Vector3(x, 0.02, z)
	sprite.offset.y = tex.get_height() / 2.0
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.5
	parent.add_child(sprite)
	return sprite
