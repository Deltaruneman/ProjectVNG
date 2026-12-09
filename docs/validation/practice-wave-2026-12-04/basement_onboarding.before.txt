extends Node3D
## Optional world-space practice: no modal, input capture, rewards or gate dependency.

const SIGN_REVEAL_DISTANCE := 5.0
const SIGN_HIDE_DISTANCE := 6.0
var _nearby := false
var _active_info_point := 0
var _info_points: Array[Vector3] = [Vector3(15, 3.7, 10.5), Vector3(25, 3.7, 8), Vector3(20.5, 3.7, 20)]
var step := 0
var _dummy: EnemyCharacter
var _player: Player
var _last_health := 0.0
var _board: Node3D
var _board_body: Label3D
var _goal: MeshInstance3D
var _signs: Array[Node3D] = []
var _elapsed := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup.call_deferred()

func setup() -> void:
	var stage := get_parent().get_parent() as Stage
	if stage == null:
		return
	# Keep the existing reference available behind its ? button; boards lead here.
	for guide in get_tree().get_nodes_in_group("control_guide"):
		if stage.is_ancestor_of(guide):
			guide.get("_close").pressed.emit()
	_player = stage.player
	_dummy = get_parent().get_node("TrainingDummy") as EnemyCharacter
	_info_points[1] = _dummy.position + Vector3.UP * 3.6
	# Practice HP is not a combat objective; keep its screen overlay off the hint.
	var practice_bar := _dummy.get_node("EnemyHealthBar") as Control
	practice_bar.process_mode = Node.PROCESS_MODE_DISABLED
	practice_bar.hide()
	_last_health = _dummy.health
	_dummy.health_changed.connect(_on_practice_hit)
	_board = _make_board(_info_points[0], "HƯỚNG DẪN HÀNH TRÌNH", "")
	_board_body = _board.get_node("Body")
	for point: Vector3 in [Vector3(13.5, 1.035, 13), Vector3(16, 1.035, 13), Vector3(18.5, 1.035, 13)]:
		_make_chevron(point, PI * 0.5)
	for point: Vector3 in [Vector3(20, 1.035, 17), Vector3(18, 1.035, 20), Vector3(17, 1.035, 23)]:
		_make_chevron(point, -0.35, Color("56d9c0"))
	_goal = MeshInstance3D.new()
	_goal.name = "PracticeGoal"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.15
	ring.rings = 24
	ring.ring_segments = 8
	_goal.mesh = ring
	_goal.material_override = _material(Color("ffd56b"))
	add_child(_goal)
	if GameManager.is_door_unlocked("bsm1_room2"):
		step = 3
	_update_board()

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _make_board(at: Vector3, title: String, body: String) -> Node3D:
	var board := Node3D.new()
	board.position = at
	add_child(board)
	var face := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(6.4, 2.7, 0.08)
	face.mesh = box
	face.material_override = _material(Color("241d30"))
	board.add_child(face)
	var border := MeshInstance3D.new()
	var border_box := BoxMesh.new()
	border_box.size = Vector3(6.52, 2.82, 0.06)
	border.mesh = border_box
	border.position.z = -0.04
	border.material_override = _material(Color("d4ad62"))
	board.add_child(border)
	for data in [["Title", title, Vector3(0, 0.96, 0.08), Color("ffd980"), 28], ["Body", body, Vector3(0, -0.15, 0.08), Color("f5f0e6"), 21]]:
		var label := Label3D.new()
		label.name = data[0]
		label.text = data[1]
		label.position = data[2]
		label.modulate = data[3]
		label.font_size = data[4]
		label.pixel_size = 0.009
		label.outline_size = 3
		label.shaded = false
		board.add_child(label)
	_signs.append(board)
	board.visible = false
	return board

func _make_chevron(at: Vector3, angle: float, color: Color = Color("f5c96a")) -> void:
	var arrow := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex: Vector3 in [Vector3(0, 0, 0.5), Vector3(0.35, 0, -0.35), Vector3(-0.35, 0, -0.35)]:
		mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	arrow.mesh = mesh
	var mat := _material(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arrow.material_override = mat
	arrow.position = at
	arrow.rotation.y = angle
	add_child(arrow)

func _key(action: String) -> String:
	var mobile := get_tree().get_first_node_in_group("mobile_controls") as Control
	if mobile != null and mobile.is_visible_in_tree():
		var labels: Dictionary = mobile.get("_button_labels")
		var label := labels.get(action) as Label
		if label != null:
			return label.text
	var keys: Array[String] = []
	for event in InputMap.action_get_events(action):
		var caption := ""
		if event is InputEventKey:
			caption = OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			caption = "Chuột trái"
		if not caption.is_empty() and not keys.has(caption):
			keys.append(caption)
	return " / ".join(keys) if not keys.is_empty() else action

func _update_board() -> void:
	if _board_body == null:
		return
	var instruction := ""
	match step:
		0: instruction = "BƯỚC 1/3: Đến vòng vàng, đánh thử hình nộm."
		1: instruction = "BƯỚC 2/3: Di chuyển và lướt né một lần."
		2: instruction = "BƯỚC 3/3: Mở sách, chọn nguyên tố và đọc kỹ năng."
		_: instruction = "SẴN SÀNG: Theo dấu xanh tới phòng chiến đấu."
	var controls := get_tree().get_first_node_in_group("mobile_controls") as Control
	var movement := "Joystick trái" if controls != null and controls.is_visible_in_tree() else " / ".join([_key("up").get_slice(" / ", 0), _key("left").get_slice(" / ", 0), _key("down").get_slice(" / ", 0), _key("right").get_slice(" / ", 0)])
	var titles := ["BẮT ĐẦU HÀNH TRÌNH", "TẬP CHIẾN ĐẤU", "LỐI ĐI TIẾP"]
	(_board.get_node("Title") as Label3D).text = titles[_active_info_point]
	var lines: Array[String] = [instruction]
	match _active_info_point:
		0:
			lines.append_array([
				"Di chuyển: %s | Nhảy: %s" % [movement, _key("jump")],
				"Giữ %s: chém liên tục, tự nhắm quái gần." % _key("attack"),
				"%s: lướt | %s: đỡ | %s: dùng phép" % [_key("dash"), _key("parry"), _key("skill")],
				"%s: mở sách học phép | %s: tương tác" % [_key("skill_tree"), _key("interact")],
				"Theo dấu vàng tới hình nộm, dấu xanh để đi tiếp.",
			])
		1:
			lines.append_array([
				"Giữ %s: tự nhắm và chém đủ 8 hướng." % _key("attack"),
				"%s: chạm tự nhắm phép, giữ để nhắm riêng." % _key("skill"),
				"%s: né | %s: đỡ | %s: tuyệt kỹ khi nộ đầy" % [_key("dash"), _key("parry"), _key("ultimate")],
				"%s: học phép bằng SP. Hạ quái, lên cấp để nhận SP." % _key("skill_tree"),
				"Tập an toàn tại đây. Sẵn sàng thì theo dấu xanh.",
			])
		_:
			lines.append_array([
				"Theo dấu xanh vào hành lang tới phòng chiến đấu.",
				"Hạ hết quái để mở cửa, nhận rương và chọn Ấn.",
				"%s: vật phẩm nhanh | %s: trạm lưu | %s: túi" % [_key("quick_item"), _key("interact"), _key("inventory")],
				"%s: tạm dừng. Có thể quay lại tập bất cứ lúc nào." % _key("ui_cancel"),
			])
	_board_body.text = "\n".join(lines)

func _on_practice_hit(current: float, _maximum: int) -> void:
	if current < _last_health and step == 0:
		step = 1
		_update_board()
	_last_health = current

func _process(delta: float) -> void:
	if not is_instance_valid(_player) or _board == null:
		return
	if not get_tree().paused:
		_elapsed += delta
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		for sign in _signs:
			sign.look_at(camera.global_position, Vector3.UP, true)
	if step == 1 and _player.fsm.current_state == _player.fsm.states.dash:
		step = 2
	if step == 2 and bool(_player.get_node("Hud").get("_skill_tree_is_open")):
		step = 3
	_update_board()
	var goal := _dummy.global_position if step == 0 else Vector3(17, 1, 24)
	_goal.global_position = goal + Vector3.UP * (0.06 + sin(_elapsed * 3.0) * 0.025)
	_goal.visible = _player.health > 0 and not _player.is_talking and not get_tree().paused
	var closest := 0
	var nearest_distance := INF
	for index in _info_points.size():
		var offset := _info_points[index] - _player.global_position
		var distance := Vector2(offset.x, offset.z).length()
		if distance < nearest_distance:
			nearest_distance = distance
			closest = index
	if nearest_distance <= SIGN_REVEAL_DISTANCE:
		_nearby = true
	elif nearest_distance > SIGN_HIDE_DISTANCE:
		_nearby = false
	_active_info_point = closest
	_board.position = _info_points[closest]
	_board.visible = _nearby and _player.health > 0 and not _player.is_talking and not get_tree().paused
	_dummy.get_node("TrainingDummyLabel").visible = not (_board.visible and _active_info_point == 1)
