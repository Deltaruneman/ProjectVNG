extends RefCounted
## Shared original navigation atlas and pixel-art map UI assets. Lazy regions reuse imported textures.
const SHEET := preload("res://assets/ui/navigation/navigation_atlas.png")
const EXTRA_SHEET_PATH := "res://assets/ui/navigation/map_markers_extra.png"
const MINIMAP_FRAME_PATH := "res://assets/ui/navigation/minimap_frame.png"
const MINIMAP_CREST_PATH := "res://assets/ui/navigation/minimap_crest.png"
const WORLDMAP_FRAME_PATH := "res://assets/ui/navigation/worldmap_frame.png"
const CELLS := {"route":0, "alternate":1, "player":2, "goal":3,
	"checkpoint":4, "chest":5, "boss":6, "stairs":7,
	"npc":8, "lock":9, "cleared":10, "compass":11,
	"spark":12, "alternate_spark":13, "portal":14, "farm":15}
const EXTRA_CELLS := {
	"merchant": Vector2i(0, 0),
	"brew": Vector2i(1, 0),
	"crack": Vector2i(2, 0),
	"heaven": Vector2i(3, 0),
	"boss_slime": Vector2i(0, 1),
	"boss_fairy": Vector2i(1, 1),
	"boss_executioner": Vector2i(2, 1),
	"boss_necromancer": Vector2i(3, 1),
}
const EXTRA_FALLBACK := {
	"merchant": "npc",
	"brew": "farm",
	"crack": "lock",
	"heaven": "stairs",
	"boss_slime": "boss",
	"boss_fairy": "boss",
	"boss_executioner": "boss",
	"boss_necromancer": "boss",
}
static var _regions: Dictionary = {}
static var _textures: Dictionary = {}


static func _imported_ready(path: String) -> bool:
	if OS.has_feature("standalone") or OS.has_feature("web"):
		return true
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return false
	var cfg := ConfigFile.new()
	if cfg.load(import_path) != OK:
		return false
	var ctex := str(cfg.get_value("remap", "path", ""))
	return not ctex.is_empty() and FileAccess.file_exists(ctex)


static func _load_texture(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path] as Texture2D
	var tex: Texture2D = null
	if _imported_ready(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_textures[path] = tex
	return tex


static func icon(id: String) -> AtlasTexture:
	if not _regions.has(id):
		var texture := AtlasTexture.new()
		var extra_sheet := _load_texture(EXTRA_SHEET_PATH) if EXTRA_CELLS.has(id) else null
		if EXTRA_CELLS.has(id) and extra_sheet != null:
			var coord: Vector2i = EXTRA_CELLS[id]
			var cell := Vector2(extra_sheet.get_width() / 4.0, extra_sheet.get_height() / 2.0)
			texture.atlas = extra_sheet
			texture.region = Rect2(Vector2(coord.x, coord.y) * cell, cell)
		else:
			var resolved: String = EXTRA_FALLBACK.get(id, id)
			var index: int = CELLS.get(resolved, 0)
			var cell := SHEET.get_size() / 4.0
			texture.atlas = SHEET
			texture.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell)
		texture.filter_clip = true
		_regions[id] = texture
	return _regions[id]


static func minimap_frame() -> Texture2D:
	return _load_texture(MINIMAP_FRAME_PATH)


static func minimap_crest() -> Texture2D:
	return _load_texture(MINIMAP_CREST_PATH)


static func worldmap_frame() -> Texture2D:
	return _load_texture(WORLDMAP_FRAME_PATH)


static func marker(ring: bool, alternate := false) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := Vector2(2.6, 2.6) if ring else Vector2(1.5, 1.9)
	# Texture top points +Z, preserving existing guide yaw convention.
	for uv: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
		mesh.surface_set_uv(uv)
		mesh.surface_add_vertex(Vector3((uv.x-0.5)*span.x,0,(0.5-uv.y)*span.y))
	mesh.surface_end()
	result.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Spatial materials use the underlying RID; AtlasTexture regions are 2D-only.
	var index: int = CELLS["goal" if ring else "alternate" if alternate else "route"]
	material.albedo_texture = SHEET
	material.uv1_scale = Vector3(0.25, 0.25, 1.0)
	material.uv1_offset = Vector3((index % 4) * 0.25, floori(index / 4.0) * 0.25, 0.0)
	material.albedo_color = Color("ca92ff") if ring and alternate else Color.WHITE
	material.no_depth_test = not ring
	result.material_override = material
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.set_meta("mentor_route_direction", not ring)
	return result
