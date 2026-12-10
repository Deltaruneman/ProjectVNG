extends Node3D

## Review only: 1 open, 2 close, R reverse mid-swing, C front/gameplay camera.
@onready var gate: Node3D = $MainGate
@onready var front_camera: Camera3D = $FrontCamera
@onready var gameplay_camera: Camera3D = $GameplayCamera
@onready var status: Label = $CanvasLayer/Status

var gameplay_view := false

func _ready() -> void:
	front_camera.look_at(Vector3(0, 3.3, 0))
	gameplay_camera.look_at(Vector3(0, 2.6, 0))
	front_camera.current = true
	_build_context()
	gate.state_changed.connect(_update_status.unbind(1))
	_update_status()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1: gate.open()
		KEY_2: gate.close()
		KEY_R:
			if gate.state in ["open", "opening"]:
				gate.close()
			else:
				gate.open()
		KEY_C: set_gameplay_view(not gameplay_view)

func set_gameplay_view(value: bool) -> void:
	gameplay_view = value
	front_camera.current = not value
	gameplay_camera.current = value
	_update_status()

func _update_status() -> void:
	status.text = "MAIN GATE · %s   |   1 Mở  2 Đóng  R Đảo  C Camera (%s)" % [gate.state, "gameplay" if gameplay_view else "chính diện"]

func _build_context() -> void:
	var floor_stone := _mat(Color("686a61"))
	var wall_stone := _mat(Color("69717b"))
	var grass := _mat(Color("3e5f42"))
	for x in range(-5, 6):
		for z in range(-4, 6):
			var mat: Material = grass if abs(x) > 3 and (z + x) % 3 == 0 else floor_stone
			_box("WalkableStone", Vector3(float(x) * 2.0, -0.15, float(z) * 2.0), Vector3(1.98, 0.30, 1.98), mat)
	for side in [-1, 1]:
		var x := float(side) * 5.72
		_box("CastleWallWing", Vector3(x, 2.70, -0.25), Vector3(4.75, 5.40, 1.0), wall_stone)
		for row in 5:
			_box("WallCourse", Vector3(x, 0.65 + float(row) * 1.02, 0.29), Vector3(4.75, 0.065, 0.05), _mat(Color("525d68")))
	var proxy := MeshInstance3D.new()
	proxy.name = "PlayerHeightProxy_1_6m"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.30
	capsule.height = 1.60
	capsule.material = _mat(Color("c39a6c"))
	proxy.mesh = capsule
	proxy.position = Vector3(-3.85, 0.80, 2.2)
	add_child(proxy)
	var tag := Label3D.new()
	tag.name = "ScaleLabel"
	tag.text = "Player 1.6 m"
	tag.font_size = 36
	tag.pixel_size = 0.012
	tag.position = Vector3(-3.85, 2.05, 2.2)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)

func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.96
	return mat

func _box(label: String, position: Vector3, size: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	item.mesh = mesh
	item.position = position
	add_child(item)
