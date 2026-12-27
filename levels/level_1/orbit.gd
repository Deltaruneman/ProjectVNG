extends Stage

enum Relic { ARCH, ORRERY, FLOWERS, LAMP }
const Arch := preload("castle_b2/architecture.gd")
const CYAN := Color("54dbfa")
# Northwest X/Z, size, elevation. Each group includes its approach bridges.
const FLOORS := [
	[0,36,30,28,0], [30,46,12,8,0],
	[42,34,40,32,10], [50,0,24,22,10], [58,22,8,12,10], [82,46,4,8,10],
	[100,46,4,8,6], [104,33,40,34,6], [144,46,10,8,6],
	[154,36,32,28,14]
]
var ferry := Node3D.new()
var crossing := false
var safe := Vector3(6,0.2,50)


func _ready() -> void:
	for floor_data in FLOORS:
		var span := Vector2(floor_data[2], floor_data[3])
		var center := Vector3(floor_data[0]+span.x/2, floor_data[4], floor_data[1]+span.y/2)
		_slab($Islands, center, span)
		if span.x > 20:
			_cliffs(center, span)
	_wall(42,0,10)
	_wall(154,6,14)
	$Islands.add_child(ferry)
	_slab(ferry, Vector3.ZERO, Vector2(8,8))
	ferry.position = Vector3(90,10,50)
	for gate in [$Return, $Exit]:
		_prop(Relic.ARCH,gate.position,5.0)
	_prop(Relic.ORRERY,Vector3(62,10,43),6.4)
	_prop(Relic.FLOWERS,Vector3(58,10,44),3.5)
	for z in [45,55]:
		_prop(Relic.LAMP,Vector3(142,6,z),3.5)
	_prop(Relic.FLOWERS,Vector3(177,14,48),3.5)
	_prop(Relic.ARCH,Vector3(60,10,7),6.0)
	super._ready()
	$MentorGuide.hide()
	$MentorGuide.set_process(false)
	var sky := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("100822"),Color("301352"),Color("59268A")])
	gradient.offsets = PackedFloat32Array([0.0,0.5,1.0])
	var tint := GradientTexture2D.new()
	tint.gradient = gradient
	tint.fill_to = Vector2.DOWN
	sky.texture = tint
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$GameplayBackdrop.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_physics_priority = 50
	process_priority = 110


func _process(_delta: float) -> void:
	# The shared rig restores its standard distance each physics tick.
	var view: Camera3D = camera_rig.camera
	view.global_position += view.global_basis.z * 23.0
	if crossing and player.rotation.z > 0.001:
		var camera: Camera3D = camera_rig.camera
		var focus := player.global_position
		var angle := -player.rotation.z * 0.55
		camera.global_position = focus + (camera.global_position-focus).rotated(Vector3.UP,angle)
		camera.look_at(focus)
		camera.rotate_object_local(Vector3.BACK,player.rotation.z*0.35)


func _slab(parent: Node3D, center: Vector3, span: Vector2) -> void:
	var size := Vector3(span.x,2,span.y)
	Arch.body(parent,center-Vector3.UP,size)
	Arch.box(parent,center-Vector3.UP,size,Color("392c58"))
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	var mat := ShaderMaterial.new()
	mat.shader = preload("orbit_art/masonry.gdshader")
	mat.set_shader_parameter("span",span)
	mat.set_shader_parameter("bridge",parent != ferry and minf(span.x,span.y)<=8)
	mat.set_shader_parameter("ferry",parent == ferry)
	plane.material = mat
	surface.mesh = plane
	surface.position = center+Vector3.UP*0.012
	parent.add_child(surface)


func _prop(kind: Relic, at: Vector3, width: float) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = preload("orbit_art/relics.png")
	sprite.hframes = 2
	sprite.vframes = 2
	sprite.frame = kind
	var pixels := sprite.texture.get_width()/2.0
	sprite.pixel_size = width/pixels
	sprite.offset.y = pixels*(0.42 if kind==Relic.FLOWERS else 0.46)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = at
	$Islands.add_child(sprite)


func _cliffs(center: Vector3, span: Vector2) -> void:
	for side in [-1,1]:
		# Stagger basalt teeth under the exposed edges.
		for axis in [0,1]:
			var count := int(span[axis]/2)
			for i in count:
				var depth := 3.0+absf(sin(i*7.0+center.x))*5.0
				var shift := 2*i+1-span[axis]/2
				var rim: float = side*(span[1-axis]/2-0.8)
				var at := center+Vector3(shift if axis==0 else rim,-depth/2-0.25,rim if axis==0 else shift)
				# Keep the west faces of the two gravity walls visible.
				if axis == 1 and side == -1 and center.x in [62.0,170.0] and absf(at.z-50.0) < 5.0:
					continue
				Arch.box($Islands,at,Vector3(1.92,depth,1.92),Color("453360"))

func _wall(x: float, bottom: float, top: float) -> void:
	for row in range(int(bottom),int(top)):
		for z in range(46,54,2):
			Arch.box($Islands,Vector3(x+0.5,row+0.5,z+1),Vector3(1,0.97,1.97),Color("594879"))
	for z in [46,54]:
		Arch.box($Islands,Vector3(x,(bottom+top)/2,z),Vector3(0.18,top-bottom,0.15),CYAN)
	for row in range(int(bottom)+1,int(top),2):
		for sign_z in [-1,1]:
			var stroke := Arch.box($Islands,Vector3(x-0.05,row,50+sign_z*0.46),Vector3(0.1,0.16,1.1),CYAN)
			stroke.rotation.x = sign_z*0.5


func _physics_process(_delta: float) -> void:
	if crossing:
		return
	var pos := player.position
	var direction := signf(pos.x-safe.x)
	if absf(pos.z-50) < 3.8:
		for seam in [Vector3(42,0,10),Vector3(154,6,14)]:
			if absf(pos.x-seam.x)<0.9 and direction*(seam.x-safe.x)>0:
				_climb(seam,direction,pos.z)
				return
		if (direction>0 and absf(pos.x-86)<0.9) or (direction<0 and absf(pos.x-100)<0.9):
			_ride(direction)
			return
	for slab in FLOORS:
		var bounds := Rect2(slab[0],slab[1],slab[2],slab[3])
		if bounds.has_point(Vector2(pos.x,pos.z)) and absf(pos.y-slab[4])<2:
			safe = pos
			$Guide/Hint.text = "→  Cổng quỹ đạo" if pos.x>154 else "→  Vách trọng lực" if pos.x<42 or pos.x>100 else "→  Đảo di động     ↑  Đài quan sát"
			return
	player.position = safe
	player.velocity = Vector3.ZERO


func _start_crossing() -> Tween:
	crossing = true
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	return create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _finish() -> void:
	safe = player.position
	player.set_physics_process(true)
	crossing = false


func _climb(seam: Vector3, direction: float, z: float) -> void:
	var lower := Vector3(seam.x-0.65,seam.y+0.1,z)
	var upper := Vector3(lower.x,seam.z+0.1,z)
	var tween := _start_crossing()
	$Guide/Hint.text = "Đổi hướng trọng lực"
	tween.tween_property(player,"position",lower if direction>0 else upper,0.22)
	tween.parallel().tween_property(player,"rotation:z",PI/2,0.22)
	tween.tween_property(player,"position",upper if direction>0 else lower,(seam.z-seam.y)/5)
	var landing := upper if direction>0 else lower
	landing.x = seam.x+direction*1.6
	tween.tween_property(player,"position",landing,0.3)
	tween.parallel().tween_property(player,"rotation:z",0.0,0.3)
	tween.tween_callback(_finish)


func _ride(direction: float) -> void:
	var west := Vector3(90,10,50)
	var east := Vector3(96,6,50)
	var start := west if direction>0 else east
	var end := east if direction>0 else west
	var tween := _start_crossing()
	$Guide/Hint.text = "Đảo đang chuyển quỹ đạo"
	if ferry.position != start:
		tween.tween_property(ferry,"position",start,1.6)
	var offset := Vector3(0,0.1,0)
	tween.tween_property(player,"position",start+offset,0.7)
	var mid := (start+end)/2+Vector3(0,2,3)
	for point in [mid,end]:
		tween.tween_property(ferry,"position",point,1.15)
		tween.parallel().tween_property(player,"position",point+offset,1.15)
	tween.tween_property(player,"position",end+offset+Vector3(direction*5.5,0,0),0.7)
	tween.tween_callback(_finish)
