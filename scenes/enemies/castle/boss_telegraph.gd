extends MeshInstance3D
## Hollow floor outlines. Pulse advances with the owning attack, including freeze/pause.
const STROKE := 0.075
const PULSE_SECONDS := 0.65
var _elapsed := 0.0
var _tint := Color.WHITE
var _material: StandardMaterial3D
var _charge_elapsed := 0.0
var _duration := 0.65
var _glow: MeshInstance3D
var _chevrons: Array[MeshInstance3D] = []
var _rune: Sprite3D
var _surface: ShaderMaterial
const MARKS := preload("res://scenes/enemies/threat_marks.png")


static func surface(span: Vector2, shape: int, tint: Color, angle := PI) -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = span
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/enemies/attack_warning.gdshader")
	mat.set_shader_parameter("marks", MARKS)
	mat.set_shader_parameter("span", span)
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("half_angle", angle)
	mat.set_shader_parameter("tint", tint)
	plane.material = mat
	return plane


func _add_surface(span: Vector2, shape: int, tint: Color, angle := PI) -> void:
	var layer := MeshInstance3D.new()
	var plane := surface(span,shape,tint,angle)
	layer.mesh = plane
	layer.position.y = -0.002
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	_surface = plane.material

func setup_rectangle(width: float,depth: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := width*0.5
	var z := depth*0.5
	var bevel := minf(width*0.18,0.18)
	var points := [Vector3(-x+bevel,0,-z),Vector3(x-bevel,0,-z),Vector3(x,0,-z+bevel),Vector3(x,0,z-bevel),Vector3(x-bevel,0,z),Vector3(-x+bevel,0,z),Vector3(-x,0,z-bevel),Vector3(-x,0,-z+bevel)]
	for index in points.size(): _stroke(outline,points[index],points[(index+1)%points.size()])
	_finish(outline,tint)
	for index in 3:
		var chevron := ImmediateMesh.new()
		chevron.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var at := lerpf(-z*0.6,z*0.6,float(index)/2.0)
		_stroke(chevron,Vector3(-x*0.58,0.002,at-0.1),Vector3(0,0.002,at+0.12))
		_stroke(chevron,Vector3(0,0.002,at+0.12),Vector3(x*0.58,0.002,at-0.1))
		chevron.surface_end()
		var mark := MeshInstance3D.new()
		mark.mesh = chevron
		mark.material_override = _material.duplicate()
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		_chevrons.append(mark)
	_add_surface(Vector2(width,depth),2,tint)
	advance(0)

func setup_ring(radius: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_arc(outline,radius,-PI,PI,64)
	_etch(outline,radius,-PI,PI,16)
	_add_surface(Vector2.ONE*radius*2.0,0,tint)
	_finish(outline,tint)

func setup_sector(radius: float,half_angle: float,tint: Color) -> void:
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_arc(outline,radius,-half_angle,half_angle,32)
	_etch(outline,radius,-half_angle,half_angle,9)
	_add_surface(Vector2.ONE*radius*2.0,1,tint,half_angle)
	_stroke(outline,Vector3.ZERO,Vector3(-sin(half_angle),0,cos(half_angle))*radius)
	_stroke(outline,Vector3.ZERO,Vector3(sin(half_angle),0,cos(half_angle))*radius)
	_finish(outline,tint)

func _etch(outline: ImmediateMesh,radius: float,start: float,end: float,count: int) -> void:
	# Broken inner goldwork and inward ticks make a cast mark, without moving its danger rim.
	for index in count:
		var a := lerpf(start,end,float(index)/count)
		var b := lerpf(start,end,float(index+1)/count)
		var inset := minf(0.2,radius*0.12)
		_arc(outline,radius-inset,a+(b-a)*0.12,b-(b-a)*0.12,3)
		var axis := Vector3(sin(a),0,cos(a))
		_stroke(outline,axis*(radius-inset*2.0),axis*(radius-inset*1.5))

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
	_glow = MeshInstance3D.new()
	_glow.mesh = outline
	_glow.scale = Vector3(1.025,1,1.025)
	_glow.position.y = -0.003
	var halo := _material.duplicate() as StandardMaterial3D
	halo.albedo_color = Color(tint.r,tint.g,tint.b,0.14)
	halo.emission_energy_multiplier = 0.5
	_glow.material_override = halo
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	advance(0)

func set_duration(seconds: float) -> void:
	_duration = maxf(seconds,0.01)
func add_charge(depth: float,boss: bool) -> void:
	_rune = Sprite3D.new()
	_rune.name = "ChargeRunes"
	_rune.texture = preload("res://assets/effects/pixelfx/arcane/rune-circle/rune-circle.png")
	_rune.hframes = 10
	_rune.vframes = 12
	_rune.offset = Vector2(0,30) # Exported pivot68,80 in136x100 cell.
	_rune.pixel_size = 0.018 if boss else 0.013
	_rune.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rune.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_rune.shaded = false
	_rune.position = Vector3(0,0.015,-depth*0.5)
	add_child(_rune)
	advance(0)

func advance(delta: float) -> void:
	_charge_elapsed += delta
	_elapsed = fmod(_elapsed+delta,PULSE_SECONDS)
	var strength := 0.5+0.5*cos(TAU*_elapsed/PULSE_SECONDS)
	_material.albedo_color = Color(_tint.r,_tint.g,_tint.b,lerpf(0.58,0.94,strength))
	_material.emission_energy_multiplier = lerpf(0.65,1.05,strength)

	var progress := clampf(_charge_elapsed/_duration,0,1)
	if _surface:
		_surface.set_shader_parameter("progress",progress)
	for index in _chevrons.size():
		var material := _chevrons[index].material_override as StandardMaterial3D
		var charge := smoothstep(float(index)*0.22,float(index)*0.22+0.4,progress)
		material.albedo_color = Color(_tint.r,_tint.g,_tint.b,lerpf(0.22,0.95,charge))
		material.emission_energy_multiplier = lerpf(0.4,1.25,charge)
	if is_instance_valid(_rune):
		_rune.frame = int(_charge_elapsed*30.0)%120
		_rune.modulate.a = lerpf(0.45,0.75,progress)
