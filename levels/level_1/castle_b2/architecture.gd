extends RefCounted
## Native Castle B2 architecture helpers. No source maps or mesh libraries are generated.
const KKD := preload("res://assets/meshes/KKD_library.tres")
const MVP := preload("res://assets/meshes/MVP_library.tres")
const MODEL_DIR := "res://assets/vendor/KayKit_Dungeon/Assets/gltf/"

static func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.9
	return result

static func body(parent: Node3D,at: Vector3,size: Vector3,layer: int = 1,basis: Basis = Basis.IDENTITY) -> StaticBody3D:
	var result := StaticBody3D.new()
	result.collision_layer = layer
	result.collision_mask = 0
	result.transform = Transform3D(basis,at)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	result.add_child(shape)
	parent.add_child(result)
	return result

static func box(parent: Node3D,at: Vector3,size: Vector3,color: Color) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color)
	result.mesh = mesh
	result.position = at
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	return result

static func floor_map(parent: Node3D,label: String,rects: Array,tile: int = 26) -> GridMap:
	var floor := GridMap.new()
	floor.name = label
	floor.mesh_library = MVP
	floor.cell_size = Vector3(2,2,2)
	if tile == 24: floor.position.y = -1.0 # Brick collision is1m taller than uneven brick.
	for rect: Rect2 in rects:
		for x in range(floori(rect.position.x/2),ceili(rect.end.x/2)):
			for z in range(floori(rect.position.y/2),ceili(rect.end.y/2)):
				floor.set_cell_item(Vector3i(x,0,z),tile)
	parent.add_child(floor)
	return floor

static func mesh_prop(parent: Node3D,at: Vector3,item: int,yaw: float = 0.0) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = KKD.get_item_mesh(item)
	result.transform = Transform3D(Basis(Vector3.UP,yaw),at)*KKD.get_item_mesh_transform(item)
	parent.add_child(result)
	return result

static func prop(parent: Node3D,at: Vector3,model: String,collision: Vector3 = Vector3.ZERO,yaw: float = 0.0) -> DecorProp:
	var result := DecorProp.new()
	result.model = load(MODEL_DIR+model+".gltf") as PackedScene
	result.collision_size = collision
	result.position = at
	result.rotation.y = yaw
	parent.add_child(result)
	return result

static func sign(parent: Node3D,at: Vector3,text: String,font_size: int = 26) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.outline_size = 6
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	parent.add_child(label)
	return label

static func torch(parent: Node3D,at: Vector3,yaw: float = 0.0) -> void:
	prop(parent,at,"torch_mounted",Vector3.ZERO,yaw)
	var light := OmniLight3D.new()
	light.position = at+Vector3.UP*1.5
	light.light_color = Color(1.0,0.64,0.28)
	light.light_energy = 1.3
	light.omni_range = 9
	parent.add_child(light)

static func walls(parent: Node3D,rect: Rect2,openings: Dictionary) -> void:
	for side in ["N","S","W","E"]:
		var horizontal: bool = side in ["N","S"]
		var length: float = rect.size.x if horizontal else rect.size.y
		var intervals: Array = [Vector2(0,length)]
		if bool(openings.get(side,false)):
			intervals = [Vector2(0,(length-8)*0.5),Vector2((length+8)*0.5,length)]
		for interval: Vector2 in intervals:
			if interval.y <= interval.x: continue
			var center := (interval.x+interval.y)*0.5
			var at := Vector3(rect.position.x+center,1,rect.position.y if side == "N" else rect.end.y) if horizontal else Vector3(rect.position.x if side == "W" else rect.end.x,1,rect.position.y+center)
			_wall(parent,at,interval.y-interval.x,horizontal)

static func _wall(parent: Node3D,at: Vector3,length: float,horizontal: bool) -> void:
	var size := Vector3(length,4,0.45) if horizontal else Vector3(0.45,4,length)
	body(parent,at+Vector3.UP*2,size)
	var guard := size
	guard.y = 8
	body(parent,at+Vector3.UP*4,guard,256) # Player-only upper safety wall; camera sees actual4m wall.
	var count := maxi(1,roundi(length/4))
	for i in count:
		var offset := (float(i)+0.5)*length/float(count)-length*0.5
		mesh_prop(parent,at+Vector3(offset if horizontal else 0,0,0 if horizontal else offset),182,0 if horizontal else PI*0.5)
