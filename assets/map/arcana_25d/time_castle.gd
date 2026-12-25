extends RefCounted
## Local coordinates for each deck. Only castle.tscn uses this set.
const Art := preload("atlas.gd")
const SHEET := preload("time_castle.png")
const STAIR_FINISH := preload("clock_stairs.gdshader")
const PARTS := {
	"sun_column": Rect2(88,5,141,297), "long_clock": Rect2(389,2,165,299),
	"sand": Rect2(673,0,230,305), "bench": Rect2(940,23,323,269),
	"moon_column": Rect2(80,316,161,299), "orrery": Rect2(340,311,261,303),
	"telescope": Rect2(658,319,252,296), "cabinet": Rect2(951,313,312,300),
	"sun": Rect2(6,623,305,289), "moon": Rect2(320,625,302,287),
	"gear": Rect2(634,624,307,290), "halo": Rect2(948,618,315,300),
	"amber": Rect2(63,928,179,289), "cyan": Rect2(389,926,166,291),
	"scrap": Rect2(624,989,305,224), "carpet": Rect2(951,936,300,279)
}


static func texture(key: String) -> AtlasTexture:
	return Art.region(SHEET, PARTS[key])


static func dress(art: Node, node: Node3D, item: String, key: String, width: float) -> void:
	var upper := node.find_parent("F2") != null
	var h := absi(int(round(node.global_position.x * 7.0)) * 31 + int(round(node.global_position.z * 7.0)) * 17)
	match key:
		"pillar":
			if h % 3 == 0:
				key = "gargoyle"
				width = 1.48
			elif h % 3 == 1:
				key = "chained_column"
				width = 1.38
			else:
				key = "moon_column" if upper else "sun_column"
				width = 1.55
		"shelf":
			key = "long_clock" if node.name == &"Shelves1" else ("reliquary" if h % 2 == 0 else "sand")
			if key == "reliquary":
				width = 1.45
		"feast":
			key = "bench"
		"bed":
			key = {"Bed1": "telescope", "Bed2": "cabinet", "Bed3": "orrery"}.get(node.name, "telescope")
			width = 2.15
		"desk":
			key = "reliquary" if h % 2 == 0 else "cabinet"
			if key == "reliquary":
				width = 1.45
		"rubble":
			key = "scrap"
		"barrel":
			if item == "keg_decorated":
				key = "armor_stand" if h % 2 == 0 else ("orrery" if upper else "sand")
				width = 1.25 if key == "armor_stand" else 1.65
	var sprite: Sprite3D = art._cutout(node, key, width)
	if (key == "bench" and node.position.x > 90) or (key == "telescope" and node.name == &"Bed4"):
		sprite.flip_h = true


static func install(art: Node, stage: Node3D) -> void:
	stage.get_node("OutsideGround").hide()
	var lower := stage.get_node("F1") as Node3D
	var upper := stage.get_node("F2") as Node3D
	var stairs := ShaderMaterial.new()
	stairs.shader = STAIR_FINISH
	lower.get_node("Stairs/Mesh/stairs_long").material_override = stairs
	_inlay(lower, "sun", 90, 6.6, 5.3)
	# The raised arena tiles sit above the surrounding hall.
	_inlay(lower, "sun", 54, 32, 12, 1.081)
	_inlay(lower, "carpet", 87, 32, 6.6)
	_inlay(lower, "carpet", 8, 47.5, 4.8)
	_inlay(upper, "moon", 8, 23.5, 6)
	for x in [22, 54, 90]:
		_inlay(upper, "moon", x, 32, 10.5)
	for x in [22, 90]:
		for side in [-1, 1]:
			art._cutout(upper, "gothic_candelabra", 0.88, Vector3(x + side * 5, 1.04, 3.25))
	_inlay(upper, "carpet", 90, 6.5, 5)


static func _inlay(deck: Node3D, key: String, x: float, z: float, width: float, y := 1.035) -> void:
	var dial := Sprite3D.new()
	dial.name = key.capitalize() + "Inlay"
	dial.texture = texture(key)
	dial.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dial.axis = Vector3.AXIS_Y
	dial.pixel_size = width / dial.texture.get_width()
	dial.modulate = Color(0.56, 0.52, 0.55, 0.52 if width > 8 else 0.68)
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(dial)
	dial.position = Vector3(x, y, z)
	if key == "carpet":
		return
	var metal := StandardMaterial3D.new()
	metal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	metal.albedo_color = Color("b5915a") if key == "sun" else Color("5f8b96")
	for minute in [false, true]:
		var pivot := Node3D.new()
		dial.add_child(pivot)
		pivot.rotation.y = -0.6 if minute else 1.8
		var hand := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(width * (0.009 if minute else 0.016), 0.014, width * (0.38 if minute else 0.25))
		shape.material = metal
		hand.mesh = shape
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(hand)
		hand.position = Vector3(0, 0.028 if minute else 0.012, -shape.size.z * 0.4)
		var turn := pivot.create_tween().set_loops()
		turn.tween_property(pivot, "rotation:y", -TAU, 60.0 if minute else 720.0).as_relative()
