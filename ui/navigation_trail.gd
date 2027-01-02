extends Node3D
## Reusable full-route breadcrumbs. Receives existing paths; never queries navigation.
const SHEET := preload("res://assets/effects/pixelfx/ui/navigation-trail/navigation-trail.png")
const LIMIT := 256
const SPACING := 0.75
const QUAD_SIZE := Vector2(32.0 * 0.023, 32.0 * 0.023)
const TRAIL_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.88);
varying float v_index;

void vertex() {
	v_index = INSTANCE_CUSTOM.x;
}

void fragment() {
	int tick = int(floor(mod(TIME, 1.5) * 12.0));
	int idx = int(round(v_index));
	// Keep numerator strictly positive for GLSL ES 3.0 modulo.
	int frame = (tick + 540 - (idx % 18) * 2) % 18;
	vec2 cell = vec2(float(frame % 5), float(frame / 5));
	vec2 uv = (cell + UV) / vec2(5.0, 4.0);
	vec4 tex = texture(sheet, uv);
	ALBEDO = tex.rgb * tint.rgb;
	ALPHA = tex.a * tint.a;
}
"""

static var _shader: Shader
static var _quad: QuadMesh

var points := PackedVector3Array()
var _batch: MultiMeshInstance3D
var _multimesh: MultiMesh
var _material: ShaderMaterial
var alternate := false:
	set(value):
		alternate = value
		_sync_tint()


static func _ensure_shared_resources() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = TRAIL_SHADER_CODE
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = QUAD_SIZE
		_quad.orientation = PlaneMesh.FACE_Y


static func create_warmup_instance() -> MultiMeshInstance3D:
	_ensure_shared_resources()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = 1
	mm.visible_instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	mm.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("sheet", SHEET)
	mat.set_shader_parameter("tint", Color(1.0, 1.0, 1.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_ensure_shared_resources()
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("sheet", SHEET)
	_sync_tint()
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_custom_data = true
	_multimesh.mesh = _quad
	_multimesh.instance_count = LIMIT
	_multimesh.visible_instance_count = 0
	for i in LIMIT:
		_multimesh.set_instance_custom_data(i, Color(float(i), 0.0, 0.0, 0.0))
	_batch = MultiMeshInstance3D.new()
	_batch.name = "TrailBatch"
	_batch.multimesh = _multimesh
	_batch.material_override = _material
	_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.set_meta("mentor_route_direction", true)
	_batch.visible = false
	add_child(_batch)


func _sync_tint() -> void:
	if _material != null:
		var base := Color("c69aff") if alternate else Color.WHITE
		_material.set_shader_parameter("tint", Color(base.r, base.g, base.b, 0.88))


func set_path(path: PackedVector3Array, origin: Vector3) -> void:
	points.clear()
	# Start at the closest point on the connected polyline, excluding stale behind-player nodes.
	if path.size() > 1:
		var best := INF
		var segment := 0
		var start := origin
		for i in path.size() - 1:
			var point := Geometry3D.get_closest_point_to_segment(origin, path[i], path[i+1])
			var distance := point.distance_squared_to(origin)
			if distance < best:
				best = distance
				segment = i
				start = point
		var length := start.distance_to(path[segment + 1])
		for i in range(segment + 1, path.size() - 1):
			length += path[i].distance_to(path[i + 1])
		# Keep the destination even on long routes; spread the bounded pool over
		# the whole polyline rather than clipping it after the first few metres.
		var spacing := maxf(SPACING, length / float(LIMIT - 1))
		var remaining := minf(1.0, spacing)
		for i in range(segment + 1, path.size()):
			var end := path[i]
			var distance := start.distance_to(end)
			while distance >= remaining and points.size() < LIMIT:
				start = start.move_toward(end, remaining)
				points.append(start + Vector3.UP * 0.09)
				distance -= remaining
				remaining = spacing
			remaining -= distance
			start = end
			if points.size() == LIMIT:
				break
		var destination := path[-1] + Vector3.UP * 0.09
		if points.is_empty() or points[-1].distance_to(destination) > 0.05:
			if points.size() == LIMIT:
				points[-1] = destination
			else:
				points.append(destination)
	if _multimesh == null or _batch == null:
		return
	var count := mini(points.size(), LIMIT)
	_multimesh.visible_instance_count = count
	_batch.visible = count > 0
	if count <= 0:
		return
	var min_p := points[0]
	var max_p := points[0]
	for i in count:
		var p := points[i]
		_multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	var margin := Vector3(QUAD_SIZE.x, 0.5, QUAD_SIZE.y)
	_batch.custom_aabb = AABB(min_p - margin, (max_p - min_p) + margin * 2.0)
