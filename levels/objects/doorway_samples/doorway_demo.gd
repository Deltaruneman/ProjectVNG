extends Node3D
## Review scene only. Keys: 1 toggle castle, 2/3 toggle portals, R reverse all.

@onready var castle = $CastleDoorway
@onready var magic_left = $MagicInactive
@onready var magic_right = $MagicActive


func _ready() -> void:
	_make_floor()
	_make_scale_proxy()
	_make_label("CASTLE · 1: open / close", Vector3(-7.2, 4.7, 0))
	_make_label("MAGIC · 2: activate", Vector3(0, 4.7, 0))
	_make_label("MAGIC · 3: deactivate", Vector3(7.2, 4.7, 0))
	var overlay := Label.new()
	overlay.name = "DemoControls"
	overlay.text = "DOORWAY REVIEW     1 Castle     2 Left portal     3 Right portal     R Reverse all"
	overlay.position = Vector2(20, 18)
	overlay.add_theme_font_size_override("font_size", 20)
	$CanvasLayer.add_child(overlay)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1:
			_toggle_castle()
		KEY_2:
			_toggle_magic(magic_left)
		KEY_3:
			_toggle_magic(magic_right)
		KEY_R:
			_toggle_castle()
			_toggle_magic(magic_left)
			_toggle_magic(magic_right)


func _toggle_castle() -> void:
	if castle.state in ["open", "opening"]:
		castle.close()
	else:
		castle.open()


func _toggle_magic(portal: Node3D) -> void:
	if portal.state in ["active", "activating"]:
		portal.deactivate()
	else:
		portal.activate()


func _make_floor() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("544f4b")
	material.roughness = 0.96
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(24, 0.30, 8)
	floor_mesh.material = material
	var floor_visual := MeshInstance3D.new()
	floor_visual.name = "DemoFloor"
	floor_visual.mesh = floor_mesh
	floor_visual.position = Vector3(0, -0.16, 0)
	add_child(floor_visual)
	var floor_body := StaticBody3D.new()
	floor_body.name = "DemoFloorCollision"
	add_child(floor_body)
	var floor_collider := CollisionShape3D.new()
	floor_collider.shape = BoxShape3D.new()
	floor_collider.shape.size = Vector3(24, 0.30, 8)
	floor_collider.position = Vector3(0, -0.16, 0)
	floor_body.add_child(floor_collider)


func _make_label(value: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.name = value
	label.text = value
	label.font_size = 36
	label.pixel_size = 0.014
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos
	add_child(label)


func _make_scale_proxy() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("c79960")
	var proxy := MeshInstance3D.new()
	proxy.name = "PlayerHeightProxy_1_6m"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.33
	capsule.height = 1.6
	capsule.material = material
	proxy.mesh = capsule
	proxy.position = Vector3(-4.2, 0.8, 1.3)
	add_child(proxy)
	_make_label("1.6 m", Vector3(-4.2, 2.0, 1.3))
