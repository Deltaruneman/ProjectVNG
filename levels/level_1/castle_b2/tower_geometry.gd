extends RefCounted
const ARCH := preload("res://levels/level_1/castle_b2/architecture.gd")
const WIDTH := 3.6

static func build(parent: Node3D) -> PackedVector3Array:
	var route := PackedVector3Array([Vector3(40,1,-18)])
	var flights := Node3D.new()
	flights.name = "TowerFlights"
	parent.add_child(flights)
	for i in 6:
		var a := route[-1]
		var b := Vector3(64 if i%2 == 0 else 40,9+i*8,a.z)
		var heading := Vector3(b.x-a.x,0,b.z-a.z).normalized()
		var ramp_a := a+heading*(WIDTH*0.5 if i > 0 else 0.0)
		var ramp_b := b-heading*(3.0 if i == 5 else WIDTH*0.5)
		_flight(flights,ramp_a,ramp_b,i)
		if ramp_a != a: route.append(ramp_a)
		route.append(ramp_b)
		route.append(b)
		if i < 5:
			var next := Vector3(b.x,b.y,b.z-10.0)
			_landing(flights,b,next,"Landing%d"%i)
			route.append(next)
	var top := Vector3(36,49,route[-1].z)
	_landing(flights,route[-1],top,"TopLanding",6)
	route.append(top)
	return route

static func _flight(parent: Node3D,a: Vector3,b: Vector3,index: int) -> void:
	var root := Node3D.new()
	root.name = "Flight%d"%(index+1)
	root.set_meta("start_height",a.y)
	parent.add_child(root)
	var forward := (b-a).normalized()
	var side := Vector3.UP.cross(forward).normalized()
	var up := forward.cross(side).normalized()
	var basis := Basis(side,up,forward)
	var mid := (a+b)*0.5
	ARCH.body(root,mid-up*0.13,Vector3(WIDTH,0.26,a.distance_to(b)),256,basis)
	for sign in [-1.0,1.0]:
		ARCH.body(root,mid+side*sign*(WIDTH*0.5+0.1)+up*4,Vector3(0.22,8,a.distance_to(b)-4.5),256,basis)
		# Open the camera-facing balustrade visually; the safety collision remains.
		if (side*sign).z > 0.0: continue
		for j in range(1,6):
			ARCH.prop(root,a.lerp(b,float(j)/6)+side*sign*(WIDTH*0.5+0.1),"barrier",Vector3.ZERO,atan2(-(b-a).z,(b-a).x))
	var steps := MultiMeshInstance3D.new()
	steps.name = "StoneSteps"
	steps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := BoxMesh.new()
	mesh.size = Vector3(WIDTH,0.18,Vector2(b.x-a.x,b.z-a.z).length()/48.0+0.01)
	mesh.material = ARCH.material(Color(0.39,0.4,0.43))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = 48
	var heading := Basis(Vector3.UP,atan2((b-a).x,(b-a).z))
	for j in 48:
		var point := a.lerp(b,(float(j)+0.5)/48)
		point.y = lerpf(a.y,b.y,float(j+1)/48)-0.1
		multi.set_instance_transform(j,Transform3D(heading,point))
	steps.multimesh = multi
	root.add_child(steps)

static func _landing(parent: Node3D,a: Vector3,b: Vector3,label: String,width: float = WIDTH) -> void:
	var root := Node3D.new()
	root.name = label
	root.set_meta("start_height",a.y)
	parent.add_child(root)
	var along_x := absf(b.x-a.x) > 0.1
	var size := Vector3(absf(b.x-a.x)+width,0.3,width) if along_x else Vector3(width,0.3,absf(b.z-a.z)+width)
	var center := (a+b)*0.5-Vector3.UP*0.15
	ARCH.box(root,center,size,Color(0.46,0.45,0.43))
	ARCH.body(root,center,size,256)
	if not along_x:
		for sign in [-1.0,1.0]:
			ARCH.body(root,(a+b)*0.5+Vector3(sign*(width*0.5+0.1),4,0),Vector3(0.22,8,maxf(0.5,absf(a.z-b.z)-3.6)),256)
