extends Control
const RESCUE_KEY_ICON := preload("res://assets/npc/expansion_v1/escaped_prisoner/props/prison_key.png")
const MODEL := preload("res://ui/mini_map/model.gd")
const NAV_ART := preload("res://ui/navigation_art.gd")
const MOBILE := preload("res://ui/mobile_controls.gd")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")

const PANEL_DARK := Color(0.20, 0.11, 0.16, 0.80)
const PANEL_EXPANDED := Color(0.20, 0.11, 0.16, 0.96)
const TEXT := Color("#fff0c4")
const TEXT_MUTED := Color("#dcba93")
const GOLD := Color("#ffda93")
const GOLD_DIM := Color("#b16f40")
const GREY := Color("#7c8094")
const CYAN := Color("#7ee8dd")
const BLUE := Color("#78b6ff")
const GREEN := Color("#7cdc92")
const DANGER := Color("#eb7d8d")

const CARD_NAMES := {
	"basement_1": "B1",
	"basement_2": "B2",
	"basement_3": "B3",
	"garden": "Vườn",
	"castle:0": "Tháp F1",
	"castle:1": "Tháp F2",
	"castle_b2": "Tháp B2",
}
const SHORT_TITLES := {
	"basement_1": "Hầm ngục · B1",
	"basement_2": "Hầm ngục · B2",
	"basement_3": "Hầm ngục · B3",
	"garden": "Khu vườn Cổ đại",
	"castle:0": "Tháp Thời Gian · Tầng 1",
	"castle:1": "Tháp Thời Gian · Tầng 2",
	"castle_b2": "Tháp Thời Gian · Hầm B2",
}
const BOSS_LABELS := {
	"fairy": "Dark Fairy",
	"executioner": "Executioner",
	"necromancer": "Necromancer",
	"slime": "Demon Slime",
	"void": "The Void",
}
const VIEW_ORDER := ["basement_1", "basement_2", "basement_3", "garden", "castle:0", "castle:1", "castle_b2"]

var live_map = MODEL.new()
var map = live_map
var expanded := false
var toggle := Button.new()
var cards := HBoxContainer.new()
var card_scroll := ScrollContainer.new()
var _view := ""
var _live_view := ""
var _card_keys: Array[String] = []
var _heading := Vector2.DOWN
var _arrow := Sprite2D.new()
var _halo := Node2D.new()
var _area := Rect2()
var _elapsed := 0.0
var _pulse := 0.0
var _fit := 1.0
var _offset := Vector2.ZERO
var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var _touch_shield: Control
var _mobile_controls: Control
var _player_hud: PlayerHUD

var _dim_scrim := ColorRect.new()
var _canvas := Control.new()
var _frame_rect := NinePatchRect.new()
var _crest := TextureRect.new()
var _overlay := Control.new()
var _hover_compact := false
var _hover_tip := ""
var _hover_pos := Vector2.ZERO
var _marker_hits: Array[Dictionary] = []


static func attach(stage: Node3D) -> void:
	var stage_name := stage.scene_file_path.get_file().get_basename()
	if not MODEL.TITLES.has(stage_name):
		return
	var layer := CanvasLayer.new()
	layer.name = "MiniMapHUD"
	layer.layer = 28
	stage.add_child(layer)
	var panel := new()
	panel.map.setup(stage)
	if MOBILE.is_mobile_device():
		var shield := Control.new()
		shield.name = "ExpandedMapTouchShield"
		shield.mouse_filter = Control.MOUSE_FILTER_STOP
		shield.hide()
		panel._touch_shield = shield
		panel._player_hud = stage.get_node_or_null("Player/Hud") as PlayerHUD
		if panel._player_hud != null:
			panel._mobile_controls = panel._player_hud.get_node_or_null("MobileLayer/MobileControls")
	layer.add_child(panel)


func _ready() -> void:
	theme = preload("res://ui/pixel_theme.gd").hud_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = MODEL.tutorial_complete()

	# Translucent backdrop scrim shown behind expanded modal (clicking outside collapses map).
	_dim_scrim.name = "ExpandedBackdropScrim"
	_dim_scrim.color = Color(0.02, 0.02, 0.055, 0.56)
	_dim_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim_scrim.show_behind_parent = true
	_dim_scrim.visible = false
	_dim_scrim.gui_input.connect(_on_scrim_input)
	add_child(_dim_scrim)

	if _touch_shield != null:
		add_child(_touch_shield)

	# Hardware-clipped map cartography surface inside _area.
	_canvas.name = "MapViewport"
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_cartography)
	add_child(_canvas)

	# Live player marker stays a direct child of panel so _area.has_point(_arrow.position) holds.
	_arrow.texture = NAV_ART.icon("player")
	_arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arrow.z_index = 4
	add_child(_arrow)
	_halo.show_behind_parent = true
	_halo.draw.connect(_draw_player_halo)
	_arrow.add_child(_halo)

	# 2x-density pixel-art 9-slice frame overlay.
	_frame_rect.name = "MapBorderFrame"
	_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame_rect.draw_center = false
	_frame_rect.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	_frame_rect.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	_frame_rect.scale = Vector2(0.5, 0.5)
	_frame_rect.z_index = 5
	add_child(_frame_rect)

	# Compact top-center gold compass diamond crest.
	_crest.name = "CompassCrest"
	_crest.texture = NAV_ART.minimap_crest()
	_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest.z_index = 6
	add_child(_crest)

	# Chrome overlay (compact bottom location pill, edge objective pip, expanded header, legend, hover tooltip).
	_overlay.name = "MapChromeOverlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay.z_index = 7
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	# Interactive toggle button (covers full compact minimap or sits at top-right of expanded header).
	toggle.name = "ToggleMap"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.z_index = 8
	toggle.pressed.connect(_toggle_map)
	toggle.mouse_entered.connect(_on_toggle_hover.bind(true))
	toggle.mouse_exited.connect(_on_toggle_hover.bind(false))
	toggle.draw.connect(_draw_toggle)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		toggle.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(toggle)

	# Floor-switcher tabs for expanded view.
	cards.name = "VisitedFloors"
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 3)
	card_scroll.name = "FloorTabScroll"
	card_scroll.z_index = 8
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	card_scroll.add_child(cards)
	add_child(card_scroll)

	_heading = MODEL.flat(live_map.actor.forward()).normalized()
	_live_view = _current_key()
	_view = _live_view
	get_viewport().size_changed.connect(_layout)
	_layout()
	map.refresh(0.0)
	_redraw_all()


func _exit_tree() -> void:
	if is_instance_valid(_mobile_controls):
		_mobile_controls.set_map_touch_capture(false)
	if expanded:
		Input.mouse_mode = _previous_mouse_mode
	_release_preview()
	live_map.flush()


func _on_scrim_input(event: InputEvent) -> void:
	if expanded and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_map()
		get_viewport().set_input_as_handled()


func _on_toggle_hover(entered: bool) -> void:
	_hover_compact = entered
	_overlay.queue_redraw()
	toggle.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and MODEL.tutorial_complete() and event.is_action_pressed("mini_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()
	elif expanded and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_map()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not expanded or not visible:
		return
	if event is InputEventMouseMotion:
		var local_pos := get_local_mouse_position()
		_update_hover_tooltip(local_pos)


func _update_hover_tooltip(local_pos: Vector2) -> void:
	var best_tip := ""
	var best_pos := Vector2.ZERO
	var best_dist := 11.0
	if _area.has_point(local_pos):
		var canvas_pos := local_pos - _area.position
		for entry in _marker_hits:
			var pt: Vector2 = entry.pos
			var d := canvas_pos.distance_to(pt)
			if d < best_dist:
				best_dist = d
				best_tip = str(entry.label)
				best_pos = pt + _area.position
	if best_tip != _hover_tip or best_pos.distance_squared_to(_hover_pos) > 1.0:
		_hover_tip = best_tip
		_hover_pos = best_pos
		_overlay.queue_redraw()


func _current_key() -> String:
	return "castle:%d" % live_map.deck() if live_map.map_id == "castle" else live_map.map_id


func _release_preview() -> void:
	if map != live_map and map.stage != live_map.stage:
		map.stage.free()
	map = live_map


func _select_view(key: String) -> void:
	if not MODEL.view_unlocked(key, live_map.map_id, live_map.deck()):
		return
	var changed := key != _view
	_release_preview()
	_view = key
	if key != _live_view:
		var id := key.get_slice(":", 0)
		var stage: Node3D = live_map.stage
		if id != live_map.map_id:
			var scene: PackedScene = load(MODEL.scene_path(id))
			stage = scene.instantiate()
		map = MODEL.new()
		map.setup(stage, key.get_slice(":", 1).to_int() if id == "castle" else 0)
	map.refresh(0.0)
	_hover_tip = ""
	if changed and expanded and is_inside_tree():
		UI_FEEDBACK.play(self, "tab", 1.05, -8.0)
	_update_cards()
	_arrow.visible = map == live_map
	_redraw_all()


func _toggle_map() -> void:
	expanded = not expanded
	_hover_tip = ""
	if expanded:
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree():
			UI_FEEDBACK.play(self, "page_open", 1.05, -7.0)
	else:
		Input.mouse_mode = _previous_mouse_mode
		_select_view(_live_view)
		if is_inside_tree():
			UI_FEEDBACK.play(self, "cancel", 1.08, -8.5)
	_layout()
	_redraw_all()


func _sync_mobile_touch() -> void:
	if not is_instance_valid(_touch_shield):
		return
	var captured := expanded and visible
	_touch_shield.visible = captured
	mouse_filter = Control.MOUSE_FILTER_STOP if captured else Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_mobile_controls):
		_mobile_controls.set_map_touch_capture(captured)
	if is_instance_valid(_player_hud):
		_player_hud.set_mobile_map_layout(_compact_bounds(), captured)


func _update_cards() -> void:
	card_scroll.visible = expanded
	if not expanded:
		return
	var keys: Array[String] = []
	for key in VIEW_ORDER:
		keys.append(key)
	if keys != _card_keys:
		for child in cards.get_children():
			cards.remove_child(child)
			child.queue_free()
		_card_keys = keys
		for key in keys:
			var button := Button.new()
			button.name = key.replace(":", "_")
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.custom_minimum_size = Vector2(30, 15)
			button.add_theme_font_size_override("font_size", 7)
			button.add_theme_constant_override("h_separation", 2)
			button.add_theme_constant_override("icon_max_width", 8)
			button.expand_icon = false
			button.pressed.connect(_select_view.bind(key))
			cards.add_child(button)
	var lock_tex := NAV_ART.icon("lock")
	for i in keys.size():
		var button := cards.get_child(i) as Button
		var key := keys[i]
		var unlocked: bool = MODEL.view_unlocked(key, live_map.map_id, live_map.deck())
		var is_viewed := key == _view
		var is_live := key == _live_view
		button.disabled = not unlocked
		button.icon = null if unlocked else lock_tex
		button.text = ("• " if is_live else "") + str(CARD_NAMES[key])
		button.tooltip_text = ""
		var edge := GOLD if is_viewed else (GOLD_DIM if is_live else Color("#3c3952"))
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := StyleBoxFlat.new()
			if is_viewed:
				style.bg_color = Color("#3e3121")
			elif not unlocked:
				style.bg_color = Color("#12131c")
			elif state == "hover":
				style.bg_color = Color("#27253a")
			else:
				style.bg_color = Color("#1a1929")
			style.border_color = edge.lightened(0.18) if state == "hover" and unlocked else edge
			style.set_border_width_all(1)
			style.set_corner_radius_all(2)
			style.content_margin_left = 4
			style.content_margin_right = 4
			style.content_margin_top = 1
			style.content_margin_bottom = 1
			button.add_theme_stylebox_override(state, style)
		var fg := GOLD if is_viewed else (TEXT if unlocked else Color("#67657a"))
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			button.add_theme_color_override(color_name, fg)


func _compact_bounds() -> Rect2:
	var viewport := get_viewport_rect().size
	var safe := MOBILE.safe_viewport_rect(get_viewport()) if _touch_shield != null else Rect2(Vector2.ZERO, viewport)
	var wide: bool = live_map.map_id.begins_with("castle") or live_map.map_id == "garden"
	# Pure bezel-only modern HUD radar footprint (location name is already shown on bottom-left HUD).
	var bounds := Vector2(
		minf(safe.size.x * 0.165, 74.0 if wide else 70.0),
		minf(safe.size.y * 0.21, 54.0)
	)
	return Rect2(Vector2(safe.end.x - bounds.x - 5.0, safe.position.y + 5.0), bounds)


func _layout() -> void:
	var viewport := get_viewport_rect()
	if expanded:
		if _touch_shield != null:
			viewport = MOBILE.safe_viewport_rect(get_viewport())
		var target_w := minf(viewport.size.x - 24.0, 336.0)
		var target_h := minf(viewport.size.y - 22.0, 214.0)
		size = Vector2(target_w, target_h)
		position = (viewport.position + (viewport.size - size) * 0.5).round()

		_dim_scrim.visible = true
		_dim_scrim.position = -position
		_dim_scrim.size = get_viewport_rect().size

		_area = Rect2(10.0, 27.0, size.x - 20.0, size.y - 68.0)
		_frame_rect.texture = NAV_ART.worldmap_frame()
		_frame_rect.patch_margin_left = 38
		_frame_rect.patch_margin_right = 38
		_frame_rect.patch_margin_top = 38
		_frame_rect.patch_margin_bottom = 38
		_frame_rect.position = Vector2.ZERO
		_frame_rect.size = size * 2.0
		_crest.visible = false

		toggle.position = Vector2(size.x - 63.0, 9.5)
		toggle.size = Vector2(51.0, 13.0)

		card_scroll.position = Vector2(12.0, size.y - 24.0)
		card_scroll.size = Vector2(size.x - 24.0, 16.0)
	else:
		var bounds := _compact_bounds()
		size = bounds.size.round()
		position = bounds.position.round()

		_dim_scrim.visible = false
		_area = Rect2(3.5, 3.5, size.x - 7.0, size.y - 7.0)
		_frame_rect.texture = NAV_ART.minimap_frame()
		_frame_rect.patch_margin_left = 18
		_frame_rect.patch_margin_right = 18
		_frame_rect.patch_margin_top = 18
		_frame_rect.patch_margin_bottom = 18
		_frame_rect.position = Vector2.ZERO
		_frame_rect.size = size * 2.0

		_crest.visible = true
		_crest.size = Vector2(8.0, 8.0)
		_crest.position = Vector2(roundf(size.x * 0.5 - 4.0), -0.5)

		# Clicking anywhere on the compact minimap opens the expanded map.
		toggle.position = Vector2.ZERO
		toggle.size = size

	_canvas.position = _area.position
	_canvas.size = _area.size
	_overlay.position = Vector2.ZERO
	_overlay.size = size
	_update_cards()
	if _touch_shield != null:
		_touch_shield.position = -position
		_touch_shield.size = get_viewport_rect().size
	_sync_mobile_touch()
	_redraw_all()


func _redraw_all() -> void:
	_compute_projection()
	queue_redraw()
	_canvas.queue_redraw()
	_overlay.queue_redraw()
	toggle.queue_redraw()
	_update_arrow()


func _process(delta: float) -> void:
	var actor: Player = live_map.actor
	visible = MODEL.tutorial_complete() and is_instance_valid(actor) and actor.health > 0.0 and not get_tree().paused \
			and not GameManager.is_changing() and not GameManager.is_dialogue_active() and not actor.is_talking
	if not visible:
		if expanded and _touch_shield != null:
			_toggle_map()
		return
	if _live_view != _current_key():
		var following := _view == _live_view
		_live_view = _current_key()
		if following or _view == _live_view:
			_select_view(_live_view)
	_pulse += delta
	_elapsed += delta
	if _elapsed >= 0.14:
		live_map.refresh(_elapsed)
		if map != live_map:
			map.refresh(0.0)
		_elapsed = 0.0
		_redraw_all()
	var motion := MODEL.flat(actor.velocity)
	if motion.length_squared() > 0.001:
		_heading = motion.normalized()
	_compute_projection()
	_update_arrow()
	_halo.queue_redraw()


func _compute_projection() -> void:
	if not map.bounds.has_area() or not _area.has_area():
		return
	var pad := 6.0 if expanded else 2.0
	var inner_w := maxf(4.0, _area.size.x - pad * 2.0)
	var inner_h := maxf(4.0, _area.size.y - pad * 2.0)
	var bounds: Rect2 = map.bounds
	var full_fit := minf(inner_w / maxf(bounds.size.x, 1.0), inner_h / maxf(bounds.size.y, 1.0))
	if expanded or map != live_map or not is_instance_valid(live_map.actor):
		_fit = full_fit
		_offset = _area.get_center() - bounds.get_center() * _fit
	else:
		# Modern local player-centered radar zoom in compact mode (eliminates wasted black void).
		var radar_fit := minf(inner_w / 38.0, inner_h / 28.0)
		_fit = clampf(radar_fit, full_fit, maxf(full_fit * 2.35, 2.15))
		var focus := MODEL.flat(live_map.actor.global_position)
		var half_world := (_area.size * 0.5) / _fit
		var padded: Rect2 = bounds.grow(2.5)
		var min_cx: float = padded.position.x + half_world.x
		var max_cx: float = padded.end.x - half_world.x
		var min_cy: float = padded.position.y + half_world.y
		var max_cy: float = padded.end.y - half_world.y
		var cx: float = bounds.get_center().x if min_cx >= max_cx else clampf(focus.x, min_cx, max_cx)
		var cy: float = bounds.get_center().y if min_cy >= max_cy else clampf(focus.y, min_cy, max_cy)
		_offset = _area.get_center() - Vector2(cx, cy) * _fit


func _update_arrow() -> void:
	_arrow.visible = map == live_map and _area.has_area() and map.bounds.has_area() and is_instance_valid(live_map.actor)
	if _arrow.visible:
		_arrow.position = _point(MODEL.flat(live_map.actor.global_position))
		_arrow.visible = _area.grow(-1.0).has_point(_arrow.position)
		_arrow.rotation = _heading.angle() + PI / 2.0
		var px_size := 13.0 if expanded else 9.5
		_arrow.scale = Vector2.ONE * px_size / maxf(1.0, float(_arrow.texture.get_width()))


func _draw() -> void:
	if not map.bounds.has_area():
		return
	var theme := _theme()
	var bg_rect := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var bg_color: Color = theme[2] if expanded else Color(theme[2].r, theme[2].g, theme[2].b, 0.78)
	draw_rect(bg_rect, bg_color)
	if expanded:
		# Subtle darker header bar and footer tray behind tabs/legend.
		draw_rect(Rect2(5.0, 5.0, size.x - 10.0, 21.0), Color(0.085, 0.075, 0.135, 0.96))
		draw_line(Vector2(8.0, 25.5), Vector2(size.x - 8.0, 25.5), theme[0].darkened(0.38), 0.9)
		draw_rect(Rect2(5.0, size.y - 40.0, size.x - 10.0, 35.0), Color(0.045, 0.046, 0.082, 0.92))
		draw_line(Vector2(8.0, size.y - 40.0), Vector2(size.x - 8.0, size.y - 40.0), theme[0].darkened(0.50), 0.8)


func _draw_cartography() -> void:
	if not map.bounds.has_area() or not _area.has_area():
		return
	_marker_hits.clear()
	var theme := _theme()
	var accent: Color = theme[0]
	var floor_base: Color = theme[1]

	# Subtle cartography coordinate gridlines.
	var grid_step := 16.0 if expanded else 12.0
	var grid_col := Color(accent.r, accent.g, accent.b, 0.055 if expanded else 0.045)
	var gx := fmod(_offset.x - _area.position.x, grid_step)
	if gx < 0.0:
		gx += grid_step
	while gx < _area.size.x:
		_canvas.draw_line(Vector2(gx, 0.0), Vector2(gx, _area.size.y), grid_col, 0.6)
		gx += grid_step
	var gy := fmod(_offset.y - _area.position.y, grid_step)
	if gy < 0.0:
		gy += grid_step
	while gy < _area.size.y:
		_canvas.draw_line(Vector2(0.0, gy), Vector2(_area.size.x, gy), grid_col, 0.6)
		gy += grid_step

	# Pass 1: Crisp dark dungeon silhouette / outer bevel behind floor tiles.
	var silhouette_grow := 1.45 if expanded else 1.15
	var silhouette_col := Color(0.015, 0.016, 0.032, 0.90)
	for tile in map.current_tiles:
		var r := _canvas_box(tile.box)
		if r.end.x < -4.0 or r.position.x > _area.size.x + 4.0 or r.end.y < -4.0 or r.position.y > _area.size.y + 4.0:
			continue
		_canvas.draw_rect(r.grow(silhouette_grow), silhouette_col)

	# Pass 2: Discovered floor tiles with refined biome palette.
	for tile in map.current_tiles:
		var r := _canvas_box(tile.box)
		if r.end.x < -2.0 or r.position.x > _area.size.x + 2.0 or r.end.y < -2.0 or r.position.y > _area.size.y + 2.0:
			continue
		var room: Dictionary = tile.room
		var state: String = room.get("state", "")
		var color: Color = floor_base
		if state == "locked":
			color = floor_base.darkened(0.46).lerp(Color("#2b2938"), 0.45)
		elif state == "current":
			color = floor_base.lightened(0.20)
		elif state == "cleared":
			color = floor_base.lightened(0.06)
		elif state == "visited":
			color = floor_base.lightened(0.10)
		else:
			color = floor_base.darkened(0.20)
		if tile.garden_path:
			color = Color("#9b8259")
		if tile.secret:
			color = color.lerp(Color("#d4a14c"), 0.36)
		if tile.wall:
			color = accent.darkened(0.58)
		_canvas.draw_rect(r.grow(0.12), color)

	if map.farm_bounds.has_area():
		_draw_farm()

	for room in map.current_rooms:
		_draw_room(room)

	_draw_navigation()

	if map.map_id == "castle_b2" and GameManager.is_door_unlocked("castle_b2_cleared"):
		var steps := PackedVector2Array()
		for step in map.tower_line:
			steps.append(_canvas_point(step))
		if steps.size() > 1:
			_canvas.draw_polyline(steps, Color(0.72, 0.87, 1.0, 0.32), 4.0 if expanded else 2.2, true)
			_canvas.draw_polyline(steps, Color("#c7e4ff"), 1.6 if expanded else 1.0, true)

	for marker in map.current_markers:
		_draw_marker(marker)

	# Subtle inner edge shadow vignette for recessed depth.
	var vig := Color(0.01, 0.01, 0.025, 0.36)
	_canvas.draw_rect(Rect2(0.0, 0.0, _area.size.x, 2.5), vig)
	_canvas.draw_rect(Rect2(0.0, _area.size.y - 2.5, _area.size.x, 2.5), vig)
	_canvas.draw_rect(Rect2(0.0, 0.0, 2.0, _area.size.y), vig)
	_canvas.draw_rect(Rect2(_area.size.x - 2.0, 0.0, 2.0, _area.size.y), vig)


func _draw_overlay() -> void:
	var font := preload("res://ui/pixel_theme.gd").font()
	var theme := _theme()
	var accent: Color = theme[0]
	if expanded:
		# Top header: compass icon + stage title.
		var compass_tex := NAV_ART.icon("compass")
		_overlay.draw_texture_rect(compass_tex, Rect2(10.0, 10.0, 11.0, 11.0), false, Color.WHITE)
		var title := str(SHORT_TITLES.get(_view, map.title()))
		var px := 9
		var baseline := roundf(15.5 + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
		_overlay.draw_string(font, Vector2(24.0, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 102.0, px, GOLD)

		# Visual pixel-art icon legend strip above floor tabs.
		_draw_expanded_legend(font)

		# Hover tooltip pill in expanded mode.
		if not _hover_tip.is_empty():
			_draw_hover_tooltip(font, _hover_tip, _hover_pos)
	else:
		# Compact edge objective indicator pip when active RouteGuide objective is outside compact radar.
		_draw_compact_objective_pip()

		# Compact subtle hover rim highlight.
		if _hover_compact:
			_overlay.draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), Color(1.0, 0.92, 0.68, 0.25), false, 1.0)

		# Subtle corner [M] keycap badge tucked neatly inside bottom-right of bezel (no duplicate location text).
		var key_text := "+" if MOBILE.is_mobile_device() else "M"
		var kw := font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var pill_w := maxf(10.0, kw + 4.0)
		var pill_h := 9.0
		var pill_rect := Rect2(size.x - pill_w - 4.5, size.y - pill_h - 4.5, pill_w, pill_h)
		_overlay.draw_rect(pill_rect, Color(0.08, 0.08, 0.13, 0.88) if not _hover_compact else Color("#4a3a26"))
		_overlay.draw_rect(pill_rect, GOLD_DIM if not _hover_compact else GOLD, false, 0.7)
		var base := roundf(pill_rect.get_center().y + (font.get_ascent(6) - font.get_descent(6)) * 0.5)
		_overlay.draw_string(font, Vector2(pill_rect.get_center().x - kw * 0.5, base), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, GOLD)


func _draw_toggle() -> void:
	if not expanded:
		return
	var font := preload("res://ui/pixel_theme.gd").font()
	var rect := Rect2(Vector2.ZERO, toggle.size)
	var bg := Color("#3a2f22") if _hover_compact else Color("#1c1a2c")
	var edge := GOLD if _hover_compact else GOLD_DIM
	toggle.draw_rect(rect, bg)
	toggle.draw_rect(rect, edge, false, 0.9)
	var cue := "Đóng" if MOBILE.is_mobile_device() else "M · Đóng"
	var px := 7
	var tw := font.get_string_size(cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := roundf(rect.size.y * 0.5 + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	toggle.draw_string(font, Vector2((rect.size.x - tw) * 0.5, base), cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD if _hover_compact else TEXT)


func _draw_expanded_legend(font: Font) -> void:
	var items := [
		["player", "Bạn"],
		["checkpoint", "Trạm lưu"],
		["merchant", "Thương nhân"],
		["stairs", "Lối đi"],
		["chest", "Rương"],
		["boss", "Boss"],
	]
	var px := 6
	var icon_sz := 7.5
	var gap := 7.0
	var max_w := size.x - 20.0
	var visible_items: Array = []
	var total_w := 0.0
	for item in items:
		var tw := font.get_string_size(item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var item_w := icon_sz + 2.5 + tw
		if total_w + item_w + (gap if not visible_items.is_empty() else 0.0) > max_w:
			break
		if not visible_items.is_empty():
			total_w += gap
		visible_items.append([item[0], item[1], item_w])
		total_w += item_w
	var y_center := size.y - 32.0
	var base := roundf(y_center + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	var x := (size.x - total_w) * 0.5
	for entry in visible_items:
		var tex := NAV_ART.icon(entry[0])
		_overlay.draw_texture_rect(tex, Rect2(x, y_center - icon_sz * 0.5, icon_sz, icon_sz), false, Color.WHITE)
		_overlay.draw_string(font, Vector2(x + icon_sz + 2.5, base), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, TEXT_MUTED)
		x += float(entry[2]) + gap


func _draw_hover_tooltip(font: Font, caption: String, anchor: Vector2) -> void:
	var px := 7
	var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box_w := tw + 10.0
	var box_h := 13.0
	var bx := clampf(anchor.x - box_w * 0.5, _area.position.x + 2.0, _area.end.x - box_w - 2.0)
	var by := anchor.y - box_h - 7.0
	if by < _area.position.y + 2.0:
		by = anchor.y + 8.0
	var r := Rect2(bx, by, box_w, box_h)
	_overlay.draw_rect(r, Color(0.06, 0.055, 0.11, 0.96))
	_overlay.draw_rect(r, GOLD, false, 0.85)
	var base := roundf(r.get_center().y + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	_overlay.draw_string(font, Vector2(bx + 5.0, base), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD)


func _draw_compact_objective_pip() -> void:
	if map != live_map or not is_instance_valid(live_map.stage):
		return
	var guide: Node = live_map.stage.get_node_or_null("RouteGuide")
	if guide == null:
		return
	var target_node: Variant = guide.get("current_target")
	if not (target_node is Node3D) or not is_instance_valid(target_node):
		return
	var world_pt := MODEL.flat((target_node as Node3D).global_position)
	var screen_pt := _point(world_pt)
	if _area.grow(-2.0).has_point(screen_pt):
		return
	var center := _area.get_center()
	var dir := (screen_pt - center).normalized()
	if dir.length_squared() < 0.001:
		return
	var half := _area.size * 0.5 - Vector2(3.5, 3.5)
	var tx := half.x / maxf(absf(dir.x), 0.0001)
	var ty := half.y / maxf(absf(dir.y), 0.0001)
	var edge_pt := center + dir * minf(tx, ty)
	var perp := Vector2(-dir.y, dir.x)
	var tri := PackedVector2Array([
		edge_pt + dir * 2.4,
		edge_pt - dir * 1.6 + perp * 2.2,
		edge_pt - dir * 1.6 - perp * 2.2,
	])
	_overlay.draw_colored_polygon(tri, GOLD)
	_overlay.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color("#16101e"), 0.7, true)


func _draw_player_halo() -> void:
	# Inherit live marker transform so halo stays perfectly locked to player icon.
	var span := float(_arrow.texture.get_width())
	var pulse_scale := 1.0 + sin(_pulse * 4.5) * 0.08
	_halo.draw_circle(Vector2.ZERO, span * 0.36, Color(0.05, 0.14, 0.18, 0.85))
	_halo.draw_arc(Vector2.ZERO, span * 0.43 * pulse_scale, 0.0, TAU, 20, Color(0.56, 0.94, 0.88, 0.88), span / 15.0, true)


func _draw_navigation() -> void:
	if map != live_map:
		return
	var guide: Node = live_map.stage.get_node_or_null("RouteGuide")
	if guide == null:
		return
	for key in ["_arrow", "_annex_arrow"]:
		var arrow := guide.get(key) as Node3D
		if not is_instance_valid(arrow) or not arrow.visible:
			continue
		var trail := arrow.get_node_or_null("NavigationTrail")
		if trail == null:
			continue
		var color := Color("#c69aff") if key == "_annex_arrow" else GOLD
		for world: Vector3 in trail.points:
			var flat_pt := MODEL.flat(world)
			var at := _canvas_point(flat_pt)
			if at.x < 1.0 or at.y < 1.0 or at.x > _area.size.x - 1.0 or at.y > _area.size.y - 1.0:
				continue
			var discovered := false
			for tile in map.current_tiles:
				if tile.box.has_point(flat_pt):
					discovered = true
					break
			if discovered:
				_canvas.draw_circle(at, 1.05 if expanded else 0.75, color)


func _draw_farm() -> void:
	var border := _canvas_box(map.farm_bounds)
	_canvas.draw_rect(border, Color("#24331d"))
	for plot in map.farm_plots:
		_canvas.draw_rect(_canvas_box(plot).grow(-0.25), Color("#6f8a4b"))
	_canvas.draw_rect(border, Color("#9ac977"), false, 0.9)


func _draw_medallion_icon(at: Vector2, tex: Texture2D, span: float, rim_color: Color, tint := Color.WHITE, bg_alpha := 0.88) -> void:
	var radius := span * 0.50
	_canvas.draw_circle(at, radius + 0.6, Color(0.05, 0.055, 0.095, bg_alpha))
	_canvas.draw_arc(at, radius + 0.6, 0.0, TAU, 16, rim_color, 0.75, true)
	_canvas.draw_texture_rect(tex, Rect2(at - Vector2.ONE * (span * 0.5), Vector2.ONE * span), false, tint)


func _draw_room(room: Dictionary) -> void:
	var rect := _canvas_box(room.box)
	if rect.end.x < -8.0 or rect.position.x > _area.size.x + 8.0 or rect.end.y < -8.0 or rect.position.y > _area.size.y + 8.0:
		return
	var at := rect.get_center()
	var state: String = room.state
	var cleared := GameManager.is_door_unlocked(room.node.clear_flag)
	var is_exec: bool = str(room.node.clear_flag) == "castle_executioner_defeated"

	if state == "current":
		_canvas.draw_rect(rect.grow(0.8), Color(1.0, 0.85, 0.45, 0.24), false, 1.6)
		_canvas.draw_rect(rect, GOLD, false, 1.1 if expanded else 0.95)
	elif is_exec:
		_canvas.draw_rect(rect, GREY, false, 0.9)
	elif expanded:
		_canvas.draw_rect(rect, Color(1.0, 1.0, 1.0, 0.12), false, 0.6)

	var icon_span := clampf(minf(rect.size.x, rect.size.y) * 0.40, 7.5 if expanded else 5.5, 13.0 if expanded else 9.0)

	if room.boss != "" and not cleared:
		var boss_icon_id := "boss_" + str(room.boss)
		var boss_span := clampf(icon_span + 1.5, 9.0 if expanded else 7.0, 14.5 if expanded else 10.0)
		var boss_at := at - Vector2(0.0, minf(rect.size.y * 0.14, 4.0)) if expanded else at
		_draw_medallion_icon(boss_at, NAV_ART.icon(boss_icon_id), boss_span, DANGER)
		if expanded:
			_marker_hits.append({"pos": boss_at, "label": "Boss · " + str(BOSS_LABELS.get(room.boss, room.boss))})
	elif cleared:
		var chk_span := clampf(icon_span * 0.75, 5.5 if expanded else 4.5, 9.0 if expanded else 6.5)
		_canvas.draw_texture_rect(NAV_ART.icon("cleared"), Rect2(at - Vector2.ONE * (chk_span * 0.5), Vector2.ONE * chk_span), false, Color(0.85, 1.0, 0.88, 0.85))
	elif state == "locked":
		var lock_span := clampf(icon_span * 0.78, 6.0 if expanded else 5.0, 9.5 if expanded else 7.0)
		var lock_at := Vector2(rect.end.x - lock_span * 0.65, rect.end.y - lock_span * 0.65)
		_draw_medallion_icon(lock_at, NAV_ART.icon("lock"), lock_span, GREY, Color(0.85, 0.85, 0.92, 0.9))

	# Clean, non-overlapping room caption in expanded view only for roomy boxes.
	if expanded and rect.size.x >= 40.0 and rect.size.y >= 26.0 and not cleared and room.node.name != &"Ossuary":
		var caption := String(room.node.name).replace("Room", "Phòng ")
		if room.boss != "":
			caption = str(BOSS_LABELS.get(room.boss, caption))
		var tw := preload("res://ui/pixel_theme.gd").font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		if tw < rect.size.x - 6.0:
			var label_y := rect.end.y - 3.0
			_canvas.draw_string(preload("res://ui/pixel_theme.gd").font(), Vector2(at.x - tw * 0.5, label_y), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.95, 0.90, 0.78, 0.82))


func _marker_icon_and_label(marker: Dictionary, done: bool) -> Array:
	var kind: String = marker.kind
	match kind:
		"checkpoint":
			var saved := done
			if not saved and is_instance_valid(marker.node):
				saved = GameManager.is_checkpoint_saved(map.stage.scene_file_path, str(marker.info))
			var rim := CYAN if done else (BLUE if saved else GREY)
			var tint := Color.WHITE if (done or saved) else Color(0.68, 0.74, 0.84, 0.92)
			var tip := "Trạm lưu · Đang kích hoạt" if done else ("Trạm lưu · Đã lưu" if saved else "Trạm lưu")
			return [NAV_ART.icon("checkpoint"), rim, tint, tip]
		"merchant":
			return [NAV_ART.icon("merchant"), GOLD, Color.WHITE, "Thương nhân"]
		"brew":
			return [NAV_ART.icon("brew"), GREEN, Color.WHITE, "Bàn chế thuốc"]
		"farm":
			return [NAV_ART.icon("farm"), GREEN, Color.WHITE, "Luống dược thảo"]
		"chest", "reward_chest":
			var tex := NAV_ART.icon("cleared") if done else NAV_ART.icon("chest")
			var rim := GREEN.darkened(0.2) if done else GOLD
			var tip := "Rương báu · Đã mở" if done else "Rương báu"
			return [tex, rim, Color(0.85, 0.95, 0.86, 0.88) if done else Color.WHITE, tip]
		"crack":
			return [NAV_ART.icon("crack"), Color("#f0ad4e"), Color.WHITE, "Khe nứt bí mật"]
		"seal":
			return [NAV_ART.icon("lock"), Color("#c095ff"), Color.WHITE, "Phong ấn"]
		"traveler":
			return [NAV_ART.icon("npc"), GREY if done else GREEN, Color(0.7, 0.75, 0.8, 0.85) if done else Color.WHITE, "Lữ khách"]
		"prisoner":
			return [NAV_ART.icon("npc"), GREY if done else GREEN, Color(0.7, 0.75, 0.8, 0.85) if done else Color.WHITE, "Tù nhân"]
		"rescue_key":
			return [RESCUE_KEY_ICON, GOLD, Color.WHITE, "Chìa khóa ngục"]
		"heaven":
			return [NAV_ART.icon("heaven"), Color("#a8e6ff"), Color.WHITE, "Lối lên Đỉnh Tháp"]
		"stairs":
			var info := str(marker.info)
			var is_space := info.contains("Space")
			var tex := NAV_ART.icon("portal") if is_space else NAV_ART.icon("stairs")
			var rim := Color("#a888ff") if is_space else (BLUE if done else GREY)
			return [tex, rim, Color.WHITE if done else Color(0.72, 0.76, 0.84, 0.9), "Lối đi → " + info]
		"annex_task":
			return [NAV_ART.icon("goal"), GOLD, Color.WHITE, str(marker.info)]
	return [NAV_ART.icon("goal"), GOLD, Color.WHITE, str(marker.info)]


func _draw_marker(marker: Dictionary) -> void:
	var world := MODEL.flat(marker.point)
	var at := _canvas_point(world)
	if at.x < -8.0 or at.y < -8.0 or at.x > _area.size.x + 8.0 or at.y > _area.size.y + 8.0:
		return
	var done: bool = map.marker_done(marker)
	var meta := _marker_icon_and_label(marker, done)
	var tex: Texture2D = meta[0]
	var rim: Color = meta[1]
	var tint: Color = meta[2]
	var tip: String = meta[3]
	var span := 10.5 if expanded else 7.2
	if marker.kind in ["stairs", "heaven", "checkpoint"]:
		span = 11.5 if expanded else 7.8
	_draw_medallion_icon(at, tex, span, rim, tint)
	if expanded:
		_marker_hits.append({"pos": at, "label": tip})
		# Only draw crisp short exit labels on stairs/heaven markers so labels NEVER overlap!
		if marker.kind in ["stairs", "heaven"]:
			var cap := "Đỉnh tháp" if marker.kind == "heaven" else str(marker.info)
			if not cap.is_empty():
				var tw := preload("res://ui/pixel_theme.gd").font().get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
				var lx := clampf(at.x - tw * 0.5, 2.0, _area.size.x - tw - 2.0)
				var ly := at.y + span * 0.5 + 7.0
				if ly > _area.size.y - 2.0:
					ly = at.y - span * 0.5 - 2.0
				_canvas.draw_rect(Rect2(lx - 2.0, ly - 6.5, tw + 4.0, 8.0), Color(0.04, 0.045, 0.08, 0.80))
				_canvas.draw_string(preload("res://ui/pixel_theme.gd").font(), Vector2(lx, ly), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, TEXT)


func _theme() -> Array[Color]:
	# [accent_edge, floor_base, backdrop_dark]
	if map.map_id == "garden":
		return [Color("#98ca74"), Color("#4d6b43"), Color("#0a120d")]
	if map.map_id.begins_with("castle"):
		return [Color("#dfca96"), Color("#565b7b"), Color("#0d0c1a")]
	return [Color("#dca95c"), Color("#6e5842"), Color("#0b0c15")]


func _point(world: Vector2) -> Vector2:
	return world * _fit + _offset


func _canvas_point(world: Vector2) -> Vector2:
	return _point(world) - _area.position


func _canvas_box(world: Rect2) -> Rect2:
	return Rect2(_canvas_point(world.position), world.size * _fit)
