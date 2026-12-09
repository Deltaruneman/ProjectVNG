extends MeshInstance3D
## Hollow floor outlines. Pulse advances with the owning attack, including freeze/pause.
const STROKE := 0.09
const PULSE_SECONDS := 0.65
var _elapsed := 0.0
var _tint := Color.WHITE
var _material: StandardMaterial3D

func setup_rectangle(width: float,depth: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := width*0.5
	var z := depth*0.5
	_quad(outline,Vector3(-x,0,-z),Vector3(x,0,-z),Vector3(x,0,-z+STROKE),Vector3(-x,0,-z+STROKE))
	_quad(outline,Vector3(-x,0,z-STROKE),Vector3(x,0,z-STROKE),Vector3(x,0,z),Vector3(-x,0,z))
	_quad(outline,Vector3(-x,0,-z+STROKE),Vector3(-x+STROKE,0,-z+STROKE),Vector3(-x+STROKE,0,z-STROKE),Vector3(-x,0,z-STROKE))
	_quad(outline,Vector3(x-STROKE,0,-z+STROKE),Vector3(x,0,-z+STROKE),Vector3(x,0,z-STROKE),Vector3(x-STROKE,0,z-STROKE))
	_finish(outline,tint)

func setup_ring(radius: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_arc(outline,radius,-PI,PI,64)
	_finish(outline,tint)

func setup_sector(radius: float,half_angle: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_arc(outline,radius,-half_angle,half_angle,32)
	_stroke(outline,Vector3.ZERO,Vector3(-sin(half_angle),0,cos(half_angle))*radius)
	_stroke(outline,Vector3.ZERO,Vector3(sin(half_angle),0,cos(half_angle))*radius)
	_finish(outline,tint)

func _arc(outline: ImmediateMesh,radius: float,start: float,end: float,segments: int) -> void:
	var inner := maxf(0,radius-STROKE)
	for i in segments:
		var a := lerpf(start,end,float(i)/float(segments))
		var b := lerpf(start,end,float(i+1)/float(segments))
		var da := Vector3(sin(a),0,cos(a))
		var db := Vector3(sin(b),0,cos(b))
		_quad(outline,da*inner,da*radius,db*radius,db*inner)

func _stroke(outline: ImmediateMesh,a: Vector3,b: Vector3) -> void:
	var tangent := (b-a).normalized()
	var side := Vector3(-tangent.z,0,tangent.x)*STROKE*0.5
	_quad(outline,a-side,b-side,b+side,a+side)

func _quad(outline: ImmediateMesh,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	outline.surface_set_normal(Vector3.UP)
	for vertex in [a,b,c,a,c,d]: outline.surface_add_vertex(vertex)

func _finish(outline: ImmediateMesh,tint: Color) -> void:
	outline.surface_end()
	mesh = outline
	_tint = tint
	_elapsed = 0
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.emission_enabled = true
	_material.emission = tint
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	advance(0)

func advance(delta: float) -> void:
	_elapsed = fmod(_elapsed+delta,PULSE_SECONDS)
	var strength := 0.5+0.5*cos(TAU*_elapsed/PULSE_SECONDS)
	_material.albedo_color = Color(_tint.r,_tint.g,_tint.b,lerpf(0.22,0.95,strength))
	_material.emission_energy_multiplier = lerpf(0.7,1.3,strength)
