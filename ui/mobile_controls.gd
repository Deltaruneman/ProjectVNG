extends Control
## Touch-only gameplay controls. Buttons emit the same InputMap actions as desktop.

const JOYSTICK_BACKGROUND_PATH := "res://assets/ui/mobile_arcana_v1/joystick-base.png"
const JOYSTICK_HANDLE_PATH := "res://assets/ui/mobile_arcana_v1/joystick-handle.png"
const BUTTON_NORMAL_PATH := "res://assets/ui/mobile_arcana_v1/button-normal.png"
const BUTTON_PRESSED_PATH := "res://assets/ui/mobile_arcana_v1/button-pressed.png"
const JOYSTICK_DIAMETER := 100.0
const JOYSTICK_DEADZONE := 0.12
const ATTACK_AIM_DEADZONE := 0.3

const ACTION_BUTTONS := [
	{"action": "ui_cancel", "label": "DỪNG", "size": 34.0, "group": "utility", "column": 0},
	{"action": "inventory", "label": "TÚI", "size": 34.0, "group": "utility", "column": 1},
	{"action": "skill_tree", "label": "SÁCH", "size": 34.0, "group": "utility", "column": 2},
	{"action": "quick_item", "label": "ĐỒ", "size": 34.0, "group": "utility", "column": 3},
	{"action": "active_skill_1", "label": "1", "size": 38.0, "group": "skills", "column": 0},
	{"action": "active_skill_2", "label": "2", "size": 38.0, "group": "skills", "column": 1},
	{"action": "active_skill_3", "label": "3", "size": 38.0, "group": "skills", "column": 2},
	{"action": "active_skill_4", "label": "4", "size": 38.0, "group": "skills", "column": 3},
	{"action": "ultimate", "label": "ULT", "size": 38.0, "group": "skills", "column": 4},
	{"action": "skill", "label": "PHÉP", "size": 38.0, "group": "skills", "column": 5},
	{"action": "weapon_throw", "label": "NÉM", "size": 38.0, "group": "skills", "column": 6},
	{"action": "interact", "label": "DÙNG", "size": 40.0, "group": "context", "column": 0},
	{"action": "carry", "label": "MANG", "size": 40.0, "group": "context", "column": 1},
	{"action": "attack", "label": "ĐÁNH", "size": 62.0, "group": "combat", "column": 0},
	{"action": "jump", "label": "NHẢY", "size": 44.0, "group": "combat", "column": 1},
	{"action": "dash", "label": "LƯỚT", "size": 42.0, "group": "combat", "column": 2},
	{"action": "parry", "label": "ĐỠ", "size": 42.0, "group": "combat", "column": 3},
]

var _repeat_attack_held := false
var _attack_touch_index := -1
var _attack_vector := Vector2.ZERO
var _attack_touch_origin := Vector2.ZERO
var _attack_handle: TextureRect
var _has_focus := true

var _joystick_zone: Control
var _joystick_handle: TextureRect
var _joystick_vector := Vector2.ZERO
var _joystick_touch_index := -1
var _aim_touch_index := -1
var _button_nodes: Dictionary = {}
var _button_labels: Dictionary = {}
var _button_icons: Dictionary = {}
var _button_badges: Dictionary = {}
var _button_cooldowns: Dictionary = {}
var _presentation_hud: Node
var _more_button: TouchScreenButton
var _more_label: Label
var _more_expanded := false
var _button_centers: Dictionary = {}
var _button_sizes: Dictionary = {}
var _base_texture: Texture2D
var _handle_texture: Texture2D
var _button_texture: Texture2D
var _button_pressed_texture: Texture2D


func _ready() -> void:
	# Child _ready runs before the duplicate HUD can free itself. Do not let its
	# touch surface enter the input group or steal a finger even for that frame.
	var actor := get_tree().get_first_node_in_group("player")
	if actor != null and not actor.is_ancestor_of(self) and actor.has_node("Hud/MobileLayer/MobileControls"):
		hide()
		return
	add_to_group("mobile_controls")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = is_mobile_device()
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
	if not _mobile_combat_available() or _joystick_zone == null:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed or touch.canceled:
			if touch.index == _attack_touch_index:
				_end_repeat_attack()
				get_viewport().set_input_as_handled()
			if touch.index == _joystick_touch_index:
				_reset_joystick()
				get_viewport().set_input_as_handled()
			if touch.index == _aim_touch_index:
				_aim_touch_index = -1
			return
		if _joystick_touch_index == -1 and _joystick_zone.get_global_rect().has_point(touch.position):
			_joystick_touch_index = touch.index
			_set_joystick_from_local(touch.position - _joystick_zone.global_position)
			get_viewport().set_input_as_handled()
		elif _attack_touch_index == -1 and touch.position.distance_to(_button_centers.attack) <= float(_button_sizes.attack) * 0.5:
			_attack_touch_index = touch.index
			_attack_touch_origin = touch.position
			_begin_repeat_attack()
			_update_attack_drag(touch.position)
			get_viewport().set_input_as_handled()
		elif _aim_touch_index == -1 and touch.position.x >= size.x * 0.38 and not _is_on_control_button(touch.position):
			_aim_touch_index = touch.index
			_update_aim_point(touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _attack_touch_index:
			_update_attack_drag(drag.position)
			get_viewport().set_input_as_handled()
		elif drag.index == _joystick_touch_index:
			_set_joystick_from_local(drag.position - _joystick_zone.global_position)
			get_viewport().set_input_as_handled()
		elif drag.index == _aim_touch_index:
			_update_aim_point(drag.position)


func get_attack_vector() -> Vector2:
	return _attack_vector if _mobile_combat_available() and _repeat_attack_held else Vector2.ZERO


func _update_attack_drag(point: Vector2) -> void:
	var radius := float(_button_sizes.attack) * 0.5
	# Landing anywhere on ATK is auto aim; only travel from that landing aims.
	var offset: Vector2 = (point - _attack_touch_origin) / radius
	_attack_vector = offset.normalized() if offset.length() > ATTACK_AIM_DEADZONE else Vector2.ZERO
	if _attack_handle != null:
		_attack_handle.visible = _repeat_attack_held and _attack_vector != Vector2.ZERO
		_attack_handle.position = _button_centers.attack + offset.limit_length() * radius * 0.65 - _attack_handle.size * 0.5

static func is_mobile_device() -> bool:
	# Web exports do not inherit the native "mobile" feature tag.
	# A touchscreen laptop is still a desktop: touch capability alone is insufficient.
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func _load_pack_texture(path: String) -> Texture2D:
	# Imported resources survive PCK/Web export; raw Image.load(PNG) does not.
	return load(path) as Texture2D


func _create_joystick() -> void:
	_joystick_zone = Control.new()
	_joystick_zone.name = "MovementJoystick"
	_joystick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joystick_zone)

	var background := TextureRect.new()
	background.name = "Background"
	background.texture = _base_texture
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.modulate = Color(1.0, 1.0, 1.0, 0.72)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_zone.add_child(background)

	_joystick_handle = TextureRect.new()
	_joystick_handle.name = "Handle"
	_joystick_handle.texture = _handle_texture
	_joystick_handle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_joystick_handle.stretch_mode = TextureRect.STRETCH_SCALE
	_joystick_handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_handle.modulate = Color(1.0, 1.0, 1.0, 0.95)
	_joystick_zone.add_child(_joystick_handle)


func _create_action_buttons() -> void:
	_button_texture = _load_pack_texture(BUTTON_NORMAL_PATH)
	_button_pressed_texture = _load_pack_texture(BUTTON_PRESSED_PATH)
	for spec in ACTION_BUTTONS:
		var action := str(spec.action)
		var button := TouchScreenButton.new()
		button.name = "Touch_%s" % action
		button.action = "" if action == "attack" else action
		if action == "attack":
			button.pressed.connect(_begin_repeat_attack)
			button.released.connect(_end_repeat_attack)
		button.texture_normal = _button_texture
		button.texture_pressed = _button_pressed_texture
		button.modulate = Color(1.0, 1.0, 1.0, 0.9)
		button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		var hit_shape := CircleShape2D.new()
		hit_shape.radius = 0.5
		button.shape = hit_shape
		button.shape_centered = true
		button.shape_visible = false
		add_child(button)
		# ATK retains its finger outside the original circle.
		if action == "attack":
			button.set_process_input(false)
		_button_nodes[action] = button

		var icon := TextureRect.new()
		icon.name = "Icon_%s" % action
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		_button_icons[action] = icon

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
		for kind in ["Badge", "Cooldown"]:
			var detail := Label.new()
			detail.name = "%s_%s" % [kind, action]
			detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
			detail.add_theme_color_override("font_color", Color("f4dfac"))
			detail.add_theme_color_override("font_outline_color", Color("190e23"))
			detail.add_theme_constant_override("outline_size", 2)
			detail.hide()
			add_child(detail)
			if kind == "Badge":
				_button_badges[action] = detail
			else:
				_button_cooldowns[action] = detail

	_attack_handle = TextureRect.new()
	_attack_handle.name = "AttackAimHandle"
	_attack_handle.texture = _handle_texture
	_attack_handle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_attack_handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attack_handle.modulate = Color(1.0, 0.85, 0.5, 0.9)
	_attack_handle.hide()
	add_child(_attack_handle)
	_more_button = TouchScreenButton.new()
	_more_button.name = "MoreControls"
	_more_button.texture_normal = _button_texture
	_more_button.texture_pressed = _button_pressed_texture
	_more_button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	var more_shape := CircleShape2D.new()
	more_shape.radius = float(_button_texture.get_width()) * 0.5
	_more_button.shape = more_shape
	_more_button.pressed.connect(_toggle_more_controls)
	add_child(_more_button)
	_more_label = Label.new()
	_more_label.text = "+"
	_more_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_more_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_more_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more_label.add_theme_color_override("font_color", Color("f4dfac"))
	add_child(_more_label)


func _toggle_more_controls() -> void:
	_more_expanded = not _more_expanded
	_more_label.text = "−" if _more_expanded else "+"


func _is_primary_action(action: String) -> bool:
	if action in ["ui_cancel", "inventory", "skill_tree", "attack", "jump", "dash", "interact", "active_skill_1"]:
		return true
	if action in ["active_skill_2", "active_skill_3", "active_skill_4", "ultimate"] and is_instance_valid(_presentation_hud):
		var data: Dictionary = _presentation_hud.call("get_mobile_action_presentation", action)
		return data.get("icon") != null
	return false

func _layout_controls() -> void:
	if _joystick_zone == null:
		return
	_cancel_touches()
	var viewport_size := get_viewport_rect().size
	var ui_scale := clampf(minf(viewport_size.x / 480.0, viewport_size.y / 270.0), 0.72, 1.4)
	var portrait := viewport_size.y > viewport_size.x
	if portrait:
		ui_scale = maxf(ui_scale, 1.6)
	var joystick_diameter := JOYSTICK_DIAMETER * ui_scale
	_joystick_zone.size = Vector2.ONE * joystick_diameter
	_joystick_zone.position = Vector2(10.0, viewport_size.y - joystick_diameter - 25.0)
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
				if action == "quick_item":
					center.x -= 42.0 * ui_scale
			"skills":
				center = Vector2(viewport_size.x - (22.0 + 44.0 * (column % 4)) * ui_scale, (70.0 + 44.0 * (column / 4)) * ui_scale)
			"context":
				center = Vector2(viewport_size.x - (206.0 + 50.0 * column) * ui_scale, viewport_size.y - 100.0 * ui_scale)
				if portrait:
					center.y = viewport_size.y - (JOYSTICK_DIAMETER * ui_scale + 25.0 + button_size * 0.5 + 8.0)
			"combat":
				match column:
					0: center = Vector2(viewport_size.x - 35.0 * ui_scale, viewport_size.y - 48.0 * ui_scale)
					1: center = Vector2(viewport_size.x - 38.0 * ui_scale, viewport_size.y - 108.0 * ui_scale)
					2: center = Vector2(viewport_size.x - 93.0 * ui_scale, viewport_size.y - 46.0 * ui_scale)
					_: center = Vector2(viewport_size.x - 101.0 * ui_scale, viewport_size.y - 102.0 * ui_scale)
		if portrait and action == "quick_item":
			center = Vector2(viewport_size.x - 156.0 * ui_scale, viewport_size.y - (JOYSTICK_DIAMETER * ui_scale + 25.0 + 20.0 * ui_scale + 8.0))
		var button := _button_nodes[action] as TouchScreenButton
		button.position = center - Vector2.ONE * button_size * 0.5
		button.scale = Vector2.ONE * (button_size / maxf(float(_button_texture.get_width()) if _button_texture != null else 1.0, 1.0))
		var shape := button.shape as CircleShape2D
		shape.radius = 0.5 * maxf(float(_button_texture.get_width()) if _button_texture != null else 1.0, 1.0)
		var label := _button_labels[action] as Label
		label.position = center - Vector2.ONE * button_size * 0.5
		label.size = Vector2.ONE * button_size
		label.add_theme_font_size_override("font_size", maxi(8, roundi((10.0 if group != "combat" else 11.0) * ui_scale)))
		_button_centers[action] = center
		_button_sizes[action] = button_size
	_attack_handle.size = Vector2.ONE * 22.0 * ui_scale
	_more_button.position = Vector2(viewport_size.x - 163.0 * ui_scale, 3.0 * ui_scale)
	_more_button.scale = Vector2.ONE * 34.0 * ui_scale / float(_button_texture.get_width())
	_more_label.position = _more_button.position
	_more_label.size = Vector2.ONE * 34.0 * ui_scale
	_more_label.add_theme_font_size_override("font_size", roundi(22.0 * ui_scale))
	_refresh_button_visuals()


func _refresh_button_visuals() -> void:
	if not is_instance_valid(_presentation_hud):
		var ancestor := get_parent()
		while ancestor != null:
			if ancestor.has_method("get_mobile_action_presentation"):
				_presentation_hud = ancestor
				break
			ancestor = ancestor.get_parent()
	if not is_instance_valid(_presentation_hud):
		return
	for spec in ACTION_BUTTONS:
		var action := str(spec.action)
		if not _button_centers.has(action):
			continue
		var data: Dictionary = _presentation_hud.call("get_mobile_action_presentation", action)
		var center: Vector2 = _button_centers[action]
		var diameter := float(_button_sizes[action])
		var icon := _button_icons[action] as TextureRect
		icon.texture = data.get("icon") as Texture2D
		icon.size = Vector2.ONE * diameter * 0.5
		icon.position = center - icon.size * 0.5 - Vector2(0.0, diameter * 0.08)
		var cooldown := str(data.get("cooldown", ""))
		icon.modulate = Color(0.45, 0.38, 0.5) if not cooldown.is_empty() or bool(data.get("dim", false)) else Color.WHITE
		icon.visible = _button_nodes[action].visible and icon.texture != null
		var label := _button_labels[action] as Label
		label.visible = _button_nodes[action].visible and action not in ["inventory", "skill_tree"]
		if action in ["inventory", "skill_tree"]:
			icon.size = Vector2.ONE * diameter * 0.65
			icon.position = center - icon.size * 0.5
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if icon.texture != null else VERTICAL_ALIGNMENT_CENTER
		label.position = center - Vector2(diameter * 0.5, diameter * 0.43)
		label.size = Vector2(diameter, diameter * 0.86)
		label.add_theme_font_size_override("font_size", maxi(8, roundi(diameter * (0.21 if icon.texture != null else 0.25))))
		var badge := _button_badges[action] as Label
		badge.text = str(data.get("badge", ""))
		badge.size = Vector2(diameter * 0.42, diameter * 0.3)
		badge.position = center - Vector2(diameter * 0.5, diameter * 0.5)
		badge.add_theme_font_size_override("font_size", maxi(8, roundi(diameter * 0.22)))
		badge.visible = _button_nodes[action].visible and not badge.text.is_empty() and (icon.texture != null or action in ["skill_tree", "quick_item"])
		var timer := _button_cooldowns[action] as Label
		timer.text = cooldown
		timer.size = Vector2(diameter, diameter * 0.65)
		timer.position = center - Vector2(diameter * 0.5, diameter * 0.42)
		timer.add_theme_font_size_override("font_size", maxi(10, roundi(diameter * 0.3)))
		timer.visible = _button_nodes[action].visible and not cooldown.is_empty()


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
		if not _button_nodes[action].visible:
			continue
		var radius := float(_button_sizes[action]) * 0.58
		if point.distance_to(_button_centers[action]) <= radius:
			return true
	if _more_button != null and _more_label.get_global_rect().has_point(point):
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


func _mobile_combat_available() -> bool:
	if not _has_focus or not is_visible_in_tree() or get_tree().paused:
		return false
	var actor := get_tree().get_first_node_in_group("player") as Player
	return actor != null and actor.health > 0 and not actor.is_talking and not actor._is_gameplay_menu_open()

func _begin_repeat_attack() -> void:
	if not _mobile_combat_available():
		return
	_repeat_attack_held = true
	if _button_nodes.has("attack"):
		_button_nodes.attack.texture_normal = _button_pressed_texture
	Input.action_press("attack")

func _end_repeat_attack() -> void:
	if _repeat_attack_held:
		Input.action_release("attack")
	_repeat_attack_held = false
	if _button_nodes.has("attack"):
		_button_nodes.attack.texture_normal = _button_texture
	_attack_touch_index = -1
	_attack_touch_origin = Vector2.ZERO
	_attack_vector = Vector2.ZERO
	if _attack_handle != null:
		_attack_handle.hide()

func _physics_process(delta: float) -> void:
	var available := _mobile_combat_available()
	if _joystick_zone != null:
		_joystick_zone.visible = available
	if _more_button != null:
		_more_button.visible = available
		_more_label.visible = available
	for action: String in _button_nodes:
		# Utility panels and pause remain tappable while gameplay is blocked.
		var enabled := (available and (_more_expanded or _is_primary_action(action))) or (is_visible_in_tree() and _has_focus and action in ["ui_cancel", "inventory", "skill_tree"])
		_button_nodes[action].visible = enabled
		if action == "attack":
			_button_nodes[action].set_process_input(false)
		_button_labels[action].visible = enabled
	_refresh_button_visuals()
	if not available:
		_cancel_touches()
		return

func _cancel_touches() -> void:
	_end_repeat_attack()
	_reset_joystick()
	_aim_touch_index = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_has_focus = false
		_cancel_touches()
		# Hiding a TouchScreenButton releases its native InputMap action.
		for button: TouchScreenButton in _button_nodes.values():
			button.hide()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_has_focus = true


func _exit_tree() -> void:
	_cancel_touches()
