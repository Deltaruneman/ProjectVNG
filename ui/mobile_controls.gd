extends Control
## Touch-only gameplay controls. Buttons emit the same InputMap actions as desktop.

const JOYSTICK_BACKGROUND_PATH := "res://assets/ui/mobile_arcana_v1/joystick-base.png"
const JOYSTICK_HANDLE_PATH := "res://assets/ui/mobile_arcana_v1/joystick-handle.png"
const BUTTON_NORMAL_PATH := "res://assets/ui/mobile_arcana_v1/button-normal.png"
const BUTTON_PRESSED_PATH := "res://assets/ui/mobile_arcana_v1/button-pressed.png"
const JOYSTICK_DIAMETER := 76.0
const JOYSTICK_DEADZONE := 0.12
const ATTACK_AIM_DEADZONE := 0.3
const FARM_CONTROLLER_PATH := "res://levels/sketch/farm_controller.gd"
const FLOOR_MERCHANT_PATH := "res://levels/objects/floor_merchant.gd"
const TUTORIAL_INTERACT_ICON := preload("res://assets/ui/hud_symbols/check-v1.png")
const TUTORIAL_PARRY_ICON := preload("res://assets/ui/arcana/icon-shield.png")

const ACTION_BUTTONS := [
	{"action": "inventory", "label": "TÚI", "size": 34.0, "group": "utility", "column": 1},
	{"action": "skill_tree", "label": "SÁCH", "size": 34.0, "group": "utility", "column": 2},
	{"action": "quick_item", "label": "ĐỒ", "size": 34.0, "group": "utility", "column": 3},
	{"action": "active_skill_1", "label": "Z", "size": 44.0, "group": "skills", "column": 0},
	{"action": "active_skill_2", "label": "X", "size": 44.0, "group": "skills", "column": 1},
	{"action": "ultimate", "label": "C", "size": 48.0, "group": "skills", "column": 2},
	{"action": "core_of_time", "label": "THẦN LỰC", "size": 43.0, "group": "skills", "column": 3},
	{"action": "interact", "label": "DÙNG", "size": 40.0, "group": "context", "column": 0},
	{"action": "carry", "label": "MANG", "size": 40.0, "group": "context", "column": 1},
	{"action": "attack", "label": "ĐÁNH", "size": 66.0, "group": "combat", "column": 0},
	{"action": "dash", "label": "LƯỚT", "size": 42.0, "group": "combat", "column": 2},
	{"action": "defend", "label": "THỦ", "size": 42.0, "group": "combat", "column": 3},
]

var _context_sources: Array[WeakRef] = []
var _map_captures_touch := false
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
var _button_presentations: Dictionary = {}
var _charge_progress := 0.0
var _attack_color := Color.WHITE
var _last_controls_frame := -1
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
var _tutorial_action := ""
var _tutorial_highlight: TextureRect
var _tutorial_tween: Tween
var _tutorial_pressed := false


func _ready() -> void:
	theme = preload("res://ui/pixel_theme.gd").hud_theme()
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
	_tutorial_highlight = TextureRect.new()
	_tutorial_highlight.name = "TutorialHighlight"
	_tutorial_highlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tutorial_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_highlight.self_modulate = Color(1.0, 0.73, 0.22, 0.96)
	_tutorial_highlight.z_index = -1
	_tutorial_highlight.hide()
	add_child(_tutorial_highlight)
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
		if _joystick_touch_index == -1 and touch.position.x < size.x * 0.42 \
				and touch.position.y > size.y * 0.38 and not _is_on_control_button(touch.position):
			_joystick_zone.global_position = touch.position - _joystick_zone.size * 0.5
			_joystick_zone.show()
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


static func safe_viewport_rect(viewport: Viewport) -> Rect2:
	var view := viewport.get_visible_rect()
	if OS.has_feature("mobile"):
		var device_safe := viewport.get_screen_transform().affine_inverse() * Rect2(DisplayServer.get_display_safe_area())
		if view.intersects(device_safe):
			return view.intersection(device_safe)
	return view


func set_map_touch_capture(captured: bool) -> void:
	if _map_captures_touch == captured:
		return
	_map_captures_touch = captured
	# Hide native TouchScreenButtons synchronously. They handle raw touch
	# before Control nodes receive the emulated mouse event.
	_refresh_controls()


func map_captures_touch() -> bool:
	return _map_captures_touch


func _load_pack_texture(path: String) -> Texture2D:
	# Retain authored dimensions so touch shapes and drag origins never change.
	var size := (load(path) as Texture2D).get_size()
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var pressed := path == BUTTON_PRESSED_PATH or path == JOYSTICK_HANDLE_PATH
	var face := Color("832526") if pressed else Color("321d28")
	if path == JOYSTICK_BACKGROUND_PATH:
		face.a = 0.65
	var colors := [Color("29161e"), Color("d49850"), Color("491e24"), face]
	# Quantize the silhouette before resizing to keep a stepped pixel edge.
	for y in 32:
		for x in 32:
			var distance := Vector2(x - 15.5, y - 15.5).length()
			if distance > 16.0:
				continue
			var color: Color = colors[mini(3, int(16 - distance))]
			if distance > 13.0 and distance <= 15.0 and y < 8:
				color = Color("ffda93")
			image.set_pixel(x, y, color)
	image.resize(int(size.x), int(size.y), Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


func _create_joystick() -> void:
	_joystick_zone = Control.new()
	_joystick_zone.name = "MovementJoystick"
	_joystick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joystick_zone)

	var background := TextureRect.new()
	background.name = "Background"
	background.texture = _base_texture
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.self_modulate = Color(1.0, 1.0, 1.0, 0.84)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_zone.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_joystick_zone.modulate.a = 0.62
	background.draw.connect(func() -> void:
		var radius := background.size.x * 0.5
		for i in 8:
			var axis := Vector2.RIGHT.rotated(i * TAU / 8.0)
			var point := background.size * 0.5 + axis * radius * 0.84
			var wing := axis.orthogonal() * radius * 0.10
			var base := point - axis * radius * 0.13
			background.draw_colored_polygon(PackedVector2Array([point, base + wing, base - wing]), Color("ffda93"))
	)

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
			detail.add_theme_color_override("font_color", Color("ffda93"))
			detail.add_theme_color_override("font_outline_color", Color("321d28"))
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
	_more_label.add_theme_color_override("font_color", Color("ffda93"))
	add_child(_more_label)
	_watch_context_sources()


func _toggle_more_controls() -> void:
	_more_expanded = not _more_expanded
	_more_label.text = "−" if _more_expanded else "+"


func set_tutorial_action(action: String) -> void:
	_tutorial_action = action


func _refresh_tutorial_highlight(available: bool) -> void:
	if _tutorial_highlight == null:
		return
	var is_move := _tutorial_action == "move" and _joystick_touch_index != -1
	var button := _button_nodes.get(_tutorial_action) as TouchScreenButton
	_tutorial_highlight.visible = available and (is_move or (button != null and button.visible))
	if not _tutorial_highlight.visible:
		return
	var center: Vector2
	var diameter: float
	if is_move:
		center = _joystick_zone.position + _joystick_zone.size * 0.5
		diameter = _joystick_zone.size.x
	else:
		center = _button_centers[_tutorial_action]
		diameter = _button_sizes[_tutorial_action]
	_tutorial_highlight.texture = _base_texture if is_move else _button_texture
	_tutorial_highlight.size = Vector2.ONE * diameter * 1.28
	_tutorial_highlight.pivot_offset = _tutorial_highlight.size * 0.5
	_tutorial_highlight.position = center - _tutorial_highlight.pivot_offset
	var pressed := _joystick_touch_index != -1 if is_move else Input.is_action_pressed(_tutorial_action)
	if pressed == _tutorial_pressed:
		return
	_tutorial_pressed = pressed
	if _tutorial_tween != null:
		_tutorial_tween.kill()
	_tutorial_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tutorial_tween.tween_property(_tutorial_highlight, "scale", Vector2.ONE * (0.93 if pressed else 1.0), 0.1)


func _is_primary_action(action: String) -> bool:
	if action in ["inventory", "skill_tree", "quick_item", "attack", "dash", "defend", "interact", "active_skill_1"]:
		return true
	if action in ["active_skill_2", "ultimate"] and is_instance_valid(_presentation_hud):
		var data: Dictionary = _presentation_hud.call("get_mobile_action_presentation", action)
		return data.get("icon") != null
	return false

func _layout_controls() -> void:
	if _joystick_zone == null:
		return
	_button_presentations.clear()
	# A rotated/resized viewport must not leave native skill/item actions held.
	_cancel_touches()
	for button: TouchScreenButton in _button_nodes.values():
		button.hide()
	var viewport_size := get_viewport_rect().size
	var portrait := viewport_size.y > viewport_size.x
	var ui_scale := clampf(minf(viewport_size.x / 480.0, viewport_size.y / 270.0), 0.72, 1.4)
	if portrait:
		ui_scale = minf(1.6, viewport_size.x / 340.0)
	# Portrait reserves a separate bottom band for the utility dock. Both
	# combat and movement sit above it so neither thumb covers menu buttons.
	var bottom_band := 54.0 * ui_scale if portrait else 0.0
	var attack_center := viewport_size - Vector2(42.0 * ui_scale, 55.0 * ui_scale + bottom_band)
	var dock_center := Vector2(viewport_size.x * 0.5, viewport_size.y - 22.0 * ui_scale)
	if not portrait:
		dock_center.x = minf(dock_center.x, attack_center.x - 240.0 * ui_scale)
	var joystick_diameter := JOYSTICK_DIAMETER * ui_scale
	_joystick_zone.size = Vector2.ONE * joystick_diameter
	_joystick_zone.position = Vector2(12.0 * ui_scale, viewport_size.y - joystick_diameter - 25.0 * ui_scale - bottom_band)
	_joystick_handle.size = Vector2.ONE * joystick_diameter * 0.42
	_update_joystick_handle()

	for spec in ACTION_BUTTONS:
		var action := str(spec.action)
		var group := str(spec.group)
		var column := int(spec.column)
		var center := Vector2.ZERO
		var button_size := float(spec.size) * ui_scale
		match group:
			"utility":
				center = dock_center + Vector2((column - 2) * 40.0 * ui_scale, 0.0)
			"skills":
				# MOBA arc: skill 1 left of ATK, skill 2 upper-left, ultimate
				# at the top. Keep the equipped skills close to the right thumb.
				var arc_offsets := [Vector2(-80, -46), Vector2(-55, -105), Vector2(5, -124), Vector2(-13, -62)]
				center = attack_center + arc_offsets[column] * ui_scale
			"context":
				center = Vector2(viewport_size.x * 0.5, viewport_size.y - (262.0 + 50.0 * column if portrait else 76.0 + 50.0 * column) * ui_scale)
			"combat":
				match action:
					"attack": center = attack_center
					"dash": center = attack_center + Vector2(-67, 29) * ui_scale
					"defend": center = attack_center + Vector2(-115, 29) * ui_scale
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
	_more_button.position = dock_center + Vector2(63.0, -17.0) * ui_scale
	_more_button.scale = Vector2.ONE * 34.0 * ui_scale / float(_button_texture.get_width())
	_more_label.position = _more_button.position
	_more_label.size = Vector2.ONE * 34.0 * ui_scale
	_more_label.add_theme_font_size_override("font_size", roundi(22.0 * ui_scale))
	# Restore availability immediately after hiding native buttons to release
	# their touch ownership. Desktop controls are still created only on mobile.
	_refresh_controls()

func _draw() -> void:
	if _charge_progress <= 0.0 or not _button_nodes.attack.visible:
		return
	var radius := float(_button_sizes.attack) * 0.5 + 2.0
	var color := Color("fff2b2") if _charge_progress >= 1.0 else _attack_color
	draw_arc(_button_centers.attack, radius, -PI / 2, TAU * _charge_progress - PI / 2, 48, color, 3.0, true)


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
		var pressed: bool = _repeat_attack_held if action == "attack" else _button_nodes[action].is_pressed()
		var presentation := [data, _button_nodes[action].visible, _tutorial_action == action, pressed]
		if _button_presentations.get(action) == presentation:
			continue
		_button_presentations[action] = presentation
		var highlight := pressed or _tutorial_action == action
		_button_nodes[action].modulate.a = 0.86 if highlight else 0.43
		_button_labels[action].modulate.a = 1.0 if highlight else 0.76
		_button_badges[action].modulate.a = 1.0 if highlight else 0.76
		var center: Vector2 = _button_centers[action]
		var diameter := float(_button_sizes[action])
		var icon := _button_icons[action] as TextureRect
		icon.texture = data.get("icon") as Texture2D
		if icon.texture == null and action == _tutorial_action:
			if action == "interact": icon.texture = TUTORIAL_INTERACT_ICON
			if action == "defend": icon.texture = TUTORIAL_PARRY_ICON
		icon.size = Vector2.ONE * diameter * 0.5
		icon.position = center - icon.size * 0.5 - Vector2(0.0, diameter * 0.08)
		var cooldown := str(data.get("cooldown", ""))
		var low_mana := bool(data.get("low_mana", false))
		if action == "attack":
			_charge_progress = float(data.get("charge", 0.0))
			_attack_color = preload("res://scenes/player/arcane_combat_core.gd").element_color(str(data.get("element", "")))
			queue_redraw()
		if action in ["attack", "active_skill_1", "active_skill_2", "ultimate", "core_of_time"]:
			# Animate only the art. Scaling TouchScreenButton would move its hit area.
			icon.pivot_offset = icon.size * 0.5
			var timer_label := _button_cooldowns[action] as Label
			var ready_now := cooldown.is_empty() and not timer_label.text.is_empty() and timer_label.visible
			if pressed or ready_now:
				var tint := _attack_color if action == "attack" else Color("ffe09a")
				_button_nodes[action].self_modulate = Color("ff7468") if low_mana and pressed else tint
			else:
				_button_nodes[action].self_modulate = Color.WHITE
			if icon.has_meta(&"pulse"):
				(icon.get_meta(&"pulse") as Tween).kill()
				icon.remove_meta(&"pulse")
			if pressed:
				icon.scale = Vector2.ONE * 0.89
			elif ready_now or icon.scale != Vector2.ONE:
				if ready_now:
					icon.scale = Vector2.ONE * 1.22
				var pulse := icon.create_tween()
				icon.set_meta(&"pulse", pulse)
				pulse.tween_property(icon, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				pulse.tween_property(_button_nodes[action], "self_modulate", Color.WHITE, 0.10)
				pulse.tween_callback(icon.remove_meta.bind(&"pulse"))
		icon.modulate = Color(0.45, 0.38, 0.5) if not cooldown.is_empty() or bool(data.get("dim", false)) else Color.WHITE
		icon.modulate.a = 1.0 if highlight else 0.72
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
	if _joystick_zone != null:
		_joystick_zone.hide()
	_joystick_vector = Vector2.ZERO
	_update_joystick_handle()


func _is_on_control_button(point: Vector2) -> bool:
	if _joystick_zone.visible and _joystick_zone.get_global_rect().has_point(point):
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
	if _map_captures_touch or not _has_focus or not is_visible_in_tree() or get_tree().paused:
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

func _watch_context_sources() -> void:
	if get_tree().node_added.is_connected(_track_context_source):
		return
	get_tree().node_added.connect(_track_context_source)
	_index_context_subtree(get_tree().root)


func _index_context_subtree(node: Node) -> void:
	_track_context_source(node)
	for child: Node in node.get_children():
		_index_context_subtree(child)


func _track_context_source(node: Node) -> void:
	var script := node.get_script() as Script
	if node is InteractiveArea3D or (script != null and script.resource_path in [FARM_CONTROLLER_PATH, FLOOR_MERCHANT_PATH]):
		_context_sources.append(weakref(node))


func _context_actions_available() -> Dictionary:
	var result := {"interact": false, "carry": false}
	var actor := get_tree().get_first_node_in_group("player") as Player
	if actor == null or actor.fsm == null:
		return result
	var carry_state := actor.fsm.states.get("carry") as PlayerCarryState
	if carry_state != null:
		result.carry = (actor.fsm.current_state == carry_state and is_instance_valid(carry_state.carried)) \
			or (actor.fsm.current_state.name.to_lower() in ["idle", "run"] and carry_state._find_target() != null)
	# F already cancels automatic stairs, even though can_interact() is false.
	if actor.is_climbing_stairs():
		result.carry = false
		result.interact = true
		return result
	if not actor.can_interact():
		return result
	for index in range(_context_sources.size() - 1, -1, -1):
		var source := _context_sources[index].get_ref() as Node
		if not is_instance_valid(source) or not source.is_inside_tree():
			_context_sources.remove_at(index)
			continue
		if source is InteractiveArea3D:
			var area := source as InteractiveArea3D
			if area.is_visible_in_tree() and area.interact_input_action == "interact" \
					and area.is_processing_unhandled_input() and area.overlaps_body(actor) and area._someone_can_interact():
				result.interact = true
				return result
		else:
			# Farm's canonical prompt distinguishes actionable empty/ripe plots
			# and merchants from growing crops; no farming rules are duplicated.
			var hint := source.get("hint") as Label3D
			if source.get("player") == actor and is_instance_valid(hint) and hint.is_visible_in_tree() and hint.text.begins_with("F:"):
				result.interact = true
				return result
	return result

func _physics_process(_delta: float) -> void:
	# Keep input availability in the physics phase without repeating HUD work on catch-up steps.
	var frame := Engine.get_process_frames()
	if _joystick_zone == null or frame == _last_controls_frame:
		return
	_last_controls_frame = frame
	_refresh_controls()

func _refresh_controls() -> void:
	var available := _mobile_combat_available()
	var context := _context_actions_available() if available else {"interact": false, "carry": false}
	if _joystick_zone != null:
		_joystick_zone.visible = available and _joystick_touch_index != -1
	if _more_button != null:
		_more_button.visible = available
		_more_label.visible = available
		_more_button.modulate.a = 0.86 if _more_button.is_pressed() else 0.43
		_more_label.modulate.a = 0.76
	for action: String in _button_nodes:
		var enabled := available and (_more_expanded or _is_primary_action(action))
		# B1 pauses between waves until the player acknowledges the book cue.
		if action == "skill_tree" and _tutorial_action == action and get_tree().paused:
			enabled = _has_focus and is_visible_in_tree() and not _map_captures_touch
		if action == "core_of_time":
			enabled = available and not preload("res://scripts/divine_powers.gd").equipped().is_empty()
		if action in ["interact", "carry"]:
			enabled = available and bool(context[action])
		_button_nodes[action].visible = enabled
		if action == "attack":
			_button_nodes[action].set_process_input(false)
		_button_labels[action].visible = enabled and action not in ["inventory", "skill_tree"]
	_refresh_button_visuals()
	_refresh_tutorial_highlight(available)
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
