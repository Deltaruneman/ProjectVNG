extends Control
## Touch-only gameplay controls. Buttons emit the same InputMap actions as desktop.

const JOYSTICK_BACKGROUND_PATH := "res://assets/vendor/Joystick Pack/Background/Background 3 Medium.png"
const JOYSTICK_HANDLE_PATH := "res://assets/vendor/Joystick Pack/Handles/Handle 3 Medium.png"
const JOYSTICK_DIAMETER := 112.0
const JOYSTICK_DEADZONE := 0.12

const ACTION_BUTTONS := [
	{"action": "ui_cancel", "label": "PAUSE", "size": 34.0, "group": "utility", "column": 0},
	{"action": "inventory", "label": "BAG", "size": 34.0, "group": "utility", "column": 1},
	{"action": "skill_tree", "label": "TREE", "size": 34.0, "group": "utility", "column": 2},
	{"action": "quick_item", "label": "ITEM", "size": 34.0, "group": "utility", "column": 3},
	{"action": "active_skill_1", "label": "1", "size": 38.0, "group": "skills", "column": 0},
	{"action": "active_skill_2", "label": "2", "size": 38.0, "group": "skills", "column": 1},
	{"action": "active_skill_3", "label": "3", "size": 38.0, "group": "skills", "column": 2},
	{"action": "active_skill_4", "label": "4", "size": 38.0, "group": "skills", "column": 3},
	{"action": "ultimate", "label": "ULT", "size": 38.0, "group": "skills", "column": 4},
	{"action": "skill", "label": "CAST", "size": 38.0, "group": "skills", "column": 5},
	{"action": "weapon_throw", "label": "THROW", "size": 38.0, "group": "skills", "column": 6},
	{"action": "interact", "label": "USE", "size": 40.0, "group": "context", "column": 0},
	{"action": "carry", "label": "CARRY", "size": 40.0, "group": "context", "column": 1},
	{"action": "attack", "label": "ATK", "size": 54.0, "group": "combat", "column": 0},
	{"action": "jump", "label": "JUMP", "size": 44.0, "group": "combat", "column": 1},
	{"action": "dash", "label": "DASH", "size": 42.0, "group": "combat", "column": 2},
	{"action": "parry", "label": "PARRY", "size": 42.0, "group": "combat", "column": 3},
]

var _joystick_zone: Control
var _joystick_handle: TextureRect
var _joystick_vector := Vector2.ZERO
var _joystick_touch_index := -1
var _aim_touch_index := -1
var _button_nodes: Dictionary = {}
var _button_labels: Dictionary = {}
var _button_centers: Dictionary = {}
var _button_sizes: Dictionary = {}
var _base_texture: Texture2D
var _handle_texture: Texture2D


func _ready() -> void:
	add_to_group("mobile_controls")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if not visible:
		return
	_base_texture = _load_pack_texture(JOYSTICK_BACKGROUND_PATH)
	_handle_texture = _load_pack_texture(JOYSTICK_HANDLE_PATH)
	_create_joystick()
	_create_action_buttons()
	get_viewport().size_changed.connect(_layout_controls)
	_layout_controls()


func get_movement_vector() -> Vector2:
	return _joystick_vector if visible and not get_tree().paused else Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _aim_touch_index == -1 and touch.position.x >= size.x * 0.38 \
					and not _is_on_control_button(touch.position):
				_aim_touch_index = touch.index
				_update_aim_point(touch.position)
		elif touch.index == _aim_touch_index:
			_aim_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _aim_touch_index:
			_update_aim_point(drag.position)


func _load_pack_texture(path: String) -> Texture2D:
	var image := Image.new()
	var error := image.load(path)
	if error != OK:
		push_warning("MobileControls: joystick texture could not be loaded: %s" % path)
		return null
	return ImageTexture.create_from_image(image)


func _create_joystick() -> void:
	_joystick_zone = Control.new()
	_joystick_zone.name = "MovementJoystick"
	_joystick_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_joystick_zone.gui_input.connect(_on_joystick_input)
	add_child(_joystick_zone)

	var background := TextureRect.new()
	background.name = "Background"
	background.texture = _base_texture
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.modulate = Color(0.92, 0.95, 1.0, 0.58)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_zone.add_child(background)

	_joystick_handle = TextureRect.new()
	_joystick_handle.name = "Handle"
	_joystick_handle.texture = _handle_texture
	_joystick_handle.stretch_mode = TextureRect.STRETCH_SCALE
	_joystick_handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_handle.modulate = Color(0.88, 0.92, 1.0, 0.85)
	_joystick_zone.add_child(_joystick_handle)


func _create_action_buttons() -> void:
	for spec in ACTION_BUTTONS:
		var action := str(spec.action)
		var button := TouchScreenButton.new()
		button.name = "Touch_%s" % action
		button.action = action
		button.texture_normal = _base_texture
		button.texture_pressed = _handle_texture
		button.modulate = Color(0.92, 0.95, 1.0, 0.78)
		button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		var hit_shape := CircleShape2D.new()
		hit_shape.radius = 0.5
		button.shape = hit_shape
		button.shape_centered = true
		button.shape_visible = false
		add_child(button)
		_button_nodes[action] = button

		var label := Label.new()
		label.name = "Label_%s" % action
		label.text = str(spec.label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 10 if str(spec.group) != "combat" else 11)
		label.add_theme_color_override("font_color", Color("fff7df"))
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.1, 0.95))
		label.add_theme_constant_override("outline_size", 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_button_labels[action] = label


func _layout_controls() -> void:
	if _joystick_zone == null:
		return
	var viewport_size := get_viewport_rect().size
	var ui_scale := clampf(minf(viewport_size.x / 480.0, viewport_size.y / 270.0), 0.72, 1.4)
	var joystick_diameter := JOYSTICK_DIAMETER * ui_scale
	_joystick_zone.size = Vector2.ONE * joystick_diameter
	_joystick_zone.position = Vector2(10.0, viewport_size.y - joystick_diameter - 10.0)
	var handle_diameter := joystick_diameter * 0.42
	_joystick_handle.size = Vector2.ONE * handle_diameter
	_update_joystick_handle()

	for spec in ACTION_BUTTONS:
		var action := str(spec.action)
		var group := str(spec.group)
		var column := int(spec.column)
		var center := Vector2.ZERO
		var button_size := float(spec.size) * ui_scale
		match group:
			"utility":
				center = Vector2(viewport_size.x - (20.0 + 42.0 * column) * ui_scale, 20.0 * ui_scale)
			"skills":
				center = Vector2(viewport_size.x - (22.0 + 44.0 * column) * ui_scale, 76.0 * ui_scale)
			"context":
				center = Vector2(viewport_size.x - (44.0 + 56.0 * column) * ui_scale, 118.0 * ui_scale)
			"combat":
				match column:
					0: center = Vector2(viewport_size.x - 42.0 * ui_scale, viewport_size.y - 43.0 * ui_scale)
					1: center = Vector2(viewport_size.x - 96.0 * ui_scale, viewport_size.y - 99.0 * ui_scale)
					2: center = Vector2(viewport_size.x - 96.0 * ui_scale, viewport_size.y - 31.0 * ui_scale)
					_: center = Vector2(viewport_size.x - 154.0 * ui_scale, viewport_size.y - 58.0 * ui_scale)
		var button := _button_nodes[action] as TouchScreenButton
		button.position = center
		button.scale = Vector2.ONE * (button_size / maxf(float(_base_texture.get_width()) if _base_texture != null else 1.0, 1.0))
		var shape := button.shape as CircleShape2D
		shape.radius = 0.5 * maxf(float(_base_texture.get_width()) if _base_texture != null else 1.0, 1.0)
		var label := _button_labels[action] as Label
		label.position = center - Vector2.ONE * button_size * 0.5
		label.size = Vector2.ONE * button_size
		label.add_theme_font_size_override("font_size", maxi(8, roundi((10.0 if group != "combat" else 11.0) * ui_scale)))
		_button_centers[action] = center
		_button_sizes[action] = button_size


func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _joystick_touch_index == -1:
			_joystick_touch_index = touch.index
			_set_joystick_from_local(touch.position)
		elif not touch.pressed and touch.index == _joystick_touch_index:
			_reset_joystick()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joystick_touch_index:
			_set_joystick_from_local(drag.position)
	get_viewport().set_input_as_handled()


func _set_joystick_from_local(point: Vector2) -> void:
	var radius := _joystick_zone.size.x * 0.34
	var offset := (point - _joystick_zone.size * 0.5) / maxf(radius, 1.0)
	if offset.length() > 1.0:
		offset = offset.normalized()
	var strength := offset.length()
	if strength <= JOYSTICK_DEADZONE:
		_joystick_vector = Vector2.ZERO
	else:
		var remapped_strength := (strength - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE)
		_joystick_vector = offset.normalized() * remapped_strength
	_update_joystick_handle()


func _update_joystick_handle() -> void:
	if _joystick_zone == null or _joystick_handle == null:
		return
	var travel := _joystick_zone.size.x * 0.31
	_joystick_handle.position = (_joystick_zone.size - _joystick_handle.size) * 0.5 + _joystick_vector * travel


func _reset_joystick() -> void:
	_joystick_touch_index = -1
	_joystick_vector = Vector2.ZERO
	_update_joystick_handle()


func _is_on_control_button(point: Vector2) -> bool:
	if _joystick_zone.get_global_rect().has_point(point):
		return true
	for action in _button_centers:
		var radius := float(_button_sizes[action]) * 0.58
		if point.distance_to(_button_centers[action]) <= radius:
			return true
	return false


func _update_aim_point(point: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.get_parent() is CameraRig:
		(camera.get_parent() as CameraRig).set_touch_aim_screen_point(point)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("skill_tree") or event.is_echo():
		return
	var hud := get_tree().get_first_node_in_group("hud")
	var skill_tree := hud.get_node_or_null("SkillTreeLayer/SkillTree") if hud != null else null
	if skill_tree != null and skill_tree.has_method("set_open"):
		skill_tree.call("set_open", not skill_tree.visible)
		get_viewport().set_input_as_handled()
