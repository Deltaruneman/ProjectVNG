extends RefCounted
## Local coordinates for each deck. Only castle.tscn uses this set.
const Art := preload("atlas.gd")
const SHEET := preload("time_castle.png")
const STAIR_FINISH := preload("clock_stairs.gdshader")
const PARTS := {
	"sun_column": Rect2(84,25,87,210), "long_clock": Rect2(338,22,92,213),
	"sand": Rect2(579,21,121,214), "bench": Rect2(793,44,206,191),
	"moon_column": Rect2(82,278,92,213), "orrery": Rect2(313,290,142,201),
	"telescope": Rect2(559,292,164,201), "cabinet": Rect2(830,278,132,213),
	"sun": Rect2(30,542,195,196), "moon": Rect2(286,542,195,196),
	"gear": Rect2(542,542,196,197), "halo": Rect2(791,534,211,212),
	"amber": Rect2(89,791,78,210), "cyan": Rect2(345,792,78,209),
	"scrap": Rect2(536,836,207,148), "carpet": Rect2(824,794,144,205)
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
			art._cutout(upper, "lunar_censer" if side < 0 else "star_candelabra", 1.12 if side < 0 else 1.0, Vector3(x + side * 5, 1.04, 3.25))
	for side in [-1, 1]:
		art._cutout(lower, "clock_brazier", 1.06, Vector3(54 + side * 11.5, 1.08, 20.5))
		art._cutout(lower, "sundial_candelabra", 1.16, Vector3(54 + side * 11.5, 1.08, 43.5))
		art._cutout(lower, "hourglass_torch", 0.82, Vector3(90 + side * 5.2, 1.04, 11.5))
		art._cutout(lower, "clock_brazier", 1.02, Vector3(8 + side * 4.4, 1.04, 44.5))
		art._cutout(upper, "lunar_censer", 1.12, Vector3(54 + side * 10.5, 1.04, 21.5))
		art._cutout(upper, "star_candelabra", 1.00, Vector3(54 + side * 10.5, 1.04, 42.5))
	_inlay(upper, "carpet", 90, 6.5, 5)


static func _inlay(deck: Node3D, key: String, x: float, z: float, width: float, y := 1.035) -> void:
	var dial := Sprite3D.new()
	dial.name = key.capitalize() + "Inlay"
	dial.texture = texture(key)
	dial.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dial.axis = Vector3.AXIS_Y
	dial.shaded = true
	dial.pixel_size = width / dial.texture.get_width()
	dial.modulate = Color(0.68, 0.64, 0.70, 0.62 if width > 8 else 0.76)
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(dial)
	dial.position = Vector3(x, y, z)
	if key == "carpet":
		return
	var metal := StandardMaterial3D.new()
	metal.roughness = 0.75
	metal.albedo_color = Color("8a6a3e") if key == "sun" else Color("4b7480")
	metal.emission_enabled = true
	metal.emission = Color("2a1d0d") if key == "sun" else Color("112328")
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
