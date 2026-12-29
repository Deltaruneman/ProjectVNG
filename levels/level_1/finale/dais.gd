extends Node3D
## Five independent islands share the camera, never the campaign's room clears.
const ARCH := preload("../castle_b2/architecture.gd")
const SKY := preload("../space_castle/space_art.gd")
const GRAV := preload("../orbit_art/gravity_vfx.gd")
const ART := preload("res://assets/map/arcana_25d/atlas.gd")
const TIME := preload("res://assets/map/arcana_25d/time_castle.gd")
const COLORS := [Color("793680"), Color("9b6452"), Color("dba047"), Color("409dda"), Color("b661c5")]
var seal: ShaderMaterial
var sky: ShaderMaterial
var _fracture: Tween


static func center(index: int) -> Vector3:
	return Vector3(52 * index, 1, 0)


func build(backdrop: CanvasLayer) -> void:
	var nebula := ColorRect.new()
	nebula.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky = ShaderMaterial.new()
	sky.shader = preload("cosmos.gdshader")
	sky.set_shader_parameter("frenzy",0.0)
	nebula.material = sky
	backdrop.add_child(nebula)
	nebula.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index in 5:
		var room := Node3D.new()
		room.name = ["Covenant", "Basement", "Time", "Space", "Gravity"][index]
		room.position = center(index)
		add_child(room)
		var surface := MeshInstance3D.new()
		var tile := PlaneMesh.new()
		tile.size = Vector2(18,18)
		var mat := ShaderMaterial.new()
		match index:
			0:
				seal = mat
				mat.shader = preload("rift.gdshader")
				mat.set_shader_parameter("engraving",preload("seal.png"))
				mat.set_shader_parameter("split",0.0)
				mat.set_shader_parameter("ascend",0.0)
			1, 2:
				var basement := index == 1
				var rect: Rect2 = ART.FLOORS[ART.Zone.BASEMENT if basement else ART.Zone.SUMMIT]
				mat.shader = preload("res://assets/map/arcana_25d/surface.gdshader") if basement else preload("../castle_b2/summit_dial.gdshader")
				mat.set_shader_parameter("sheet" if basement else "summit_tiles", ART.GROUNDS)
				mat.set_shader_parameter("region" if basement else "tile_region", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
				if not basement: mat.set_shader_parameter("chaos_amount",0.75)
			3:
				mat.shader = preload("../space_castle/star_floor.gdshader")
				mat.set_shader_parameter("span",tile.size)
				mat.set_shader_parameter("kind",0)
			4:
				mat.shader = preload("../orbit_art/masonry.gdshader")
				mat.set_shader_parameter("span",tile.size)
				mat.set_shader_parameter("ferry",true)
		tile.material = mat
		surface.mesh = tile
		room.add_child(surface)
		ARCH.body(room, Vector3.DOWN * 0.5, Vector3(18,1,18))
		ARCH.box(room, Vector3.DOWN * 0.76, Vector3(17.99,1.47,17.99), Color("39233f"))
		for side in [-1,1]:
			ARCH.body(room, Vector3(side*9.04,4,0), Vector3(0.22,12,18.2))
			ARCH.body(room, Vector3(0,4,side*9.04), Vector3(18.2,12,0.22))
			for z in [-8.4,0.0,8.4]:
				var p := Vector3(9.2*side,0,z)
				match index:
					0:
						SKY.prop(room,"spire",p,2.3)
						SKY.fixture(room,"eclipse_brazier",p+Vector3(-0.55*side,0,0.6))
					1:
						_prop(room,ART.prop("chained_column"),p,1.40)
						_prop(room,ART.prop("iron_brazier"),p + Vector3(-0.55*side,0,0.58),1.1)
					2:
						_prop(room,TIME.texture("sun_column" if side == 1 else "moon_column"),p,1.8)
						SKY.fixture(room,"hourglass_torch",p+Vector3(-0.56*side,0,0.6))
					3:
						SKY.prop(room,"crystal",p,2.7)
						SKY.fixture(room,"void_obelisk_lamp",p + Vector3(-0.55*side,0,0.6))
					4:
						GRAV.relic(room,GRAV.Relic.ORRERY if z == 0 else GRAV.Relic.LAMP,p,3.1,true)
		if index == 3:
			SKY.prop(room, "planet", Vector3(0,1,-11), 6.8)
		elif index == 4:
			GRAV.relic(room, GRAV.Relic.ARCH, Vector3(0,0,-9.5),5.0,true)
		elif index == 0:
			SKY.prop(room,"arch",Vector3(0,0,-9.5),5.8)
			_prop(room,TIME.texture("sand"),Vector3(-5,0,-9.1),2.65)
			GRAV.relic(room,GRAV.Relic.ORRERY,Vector3(5,0,-9.1),3.6,true)
			for side in [-1,1]:
				_prop(room,ART.prop("war_banner"),Vector3(side*9.7,0,-4.6),1.9)
				SKY.prop(room,"crystal",Vector3(side*9.8,0,4.6),2.6)
		elif index == 2:
			_prop(room,TIME.texture("long_clock"),Vector3(0,0,-9),2.7)
			for side in [-1,1]:
				_prop(room,TIME.texture("sand"),Vector3(side*4,0,-9),2.0)
				var crest := _prop(room,TIME.texture("sun" if side == 1 else "moon"),Vector3(side*4.5,0.03,0),5)
				crest.axis = Vector3.AXIS_Y
				crest.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				crest.offset = Vector2.ZERO
		else:
			_prop(room,ART.prop("portcullis"),Vector3(0,0,-9),5.6)
			for side in [-1,1]:
				SKY.fixture(room,"iron_brazier",Vector3(side*3,0,-9))
				for i in range(4):
					var item: String = ["war_banner","armor_stand","weapon_rack","gothic_candelabra"][i]
					_prop(room,ART.prop(item),Vector3(side*10.1,0,-6.4+i*4.25),1.85)
				for i in [-1,1]:
					var segment := ART.region(ART.ARCHITECTURE,ART.WALLS[ART.Zone.BASEMENT][0])
					_prop(room,segment,Vector3(side*(5.5+2.0*i),0,-10.0),5.5)
	sky.set_shader_parameter("dust", COLORS[0])


func _prop(room: Node3D, texture: Texture2D, at: Vector3, width: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = width / texture.get_width()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.offset.y = texture.get_height() * 0.5
	sprite.position = at
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	room.add_child(sprite)
	return sprite


func split(axis: Vector2, crossed: bool) -> void:
	if _fracture: _fracture.kill()
	seal.set_shader_parameter("axis",axis)
	seal.set_shader_parameter("crossed",crossed)
	_fracture = create_tween()
	_fracture.tween_property(seal,"shader_parameter/split",1.0,0.11)
	_fracture.tween_interval(0.45)
	_fracture.tween_property(seal,"shader_parameter/split",0.0,0.48)


func ascend() -> void:
	create_tween().tween_property(seal,"shader_parameter/ascend",1.0,1.3)
	create_tween().tween_property(sky,"shader_parameter/frenzy",1.0,1.3)
