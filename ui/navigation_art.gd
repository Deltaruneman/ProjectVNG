extends RefCounted
## Shared original navigation atlas. Lazy regions reuse one imported texture.
const SHEET := preload("res://assets/ui/navigation/navigation_atlas.png")
const CELLS := {"route":0, "alternate":1, "player":2, "goal":3,
	"checkpoint":4, "chest":5, "boss":6, "stairs":7,
	"npc":8, "lock":9, "cleared":10, "compass":11,
	"spark":12, "alternate_spark":13, "portal":14, "farm":15}
static var _regions: Dictionary = {}

static func icon(id: String) -> AtlasTexture:
	if not _regions.has(id):
		var index: int = CELLS.get(id, 0)
		var cell := SHEET.get_size() / 4.0
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * cell, cell)
		texture.filter_clip = true
		_regions[id] = texture
	return _regions[id]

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
