extends Control
const RESCUE_KEY_ICON := preload("res://assets/npc/expansion_v1/escaped_prisoner/props/prison_key.png")
const MODEL := preload("res://ui/mini_map/model.gd")
const NAV_ART := preload("res://ui/navigation_art.gd")
const PANEL := Color("#171922")
const TEXT := Color("#eee2c6")
const GOLD := Color("#ffd779")
const GREY := Color("#969aa6")
const BLUE := Color("#78b6ff")
const GREEN := Color("#7cdc92")
const CARD_NAMES := {"basement_1":"B1", "basement_2":"B2", "basement_3":"B3",
	"garden":"Garden", "castle:0":"Time Castle F1", "castle:1":"Time Castle F2", "castle_b2":"Castle B2"}
const VIEW_ORDER := ["basement_1", "basement_2", "basement_3", "garden", "castle:0", "castle:1", "castle_b2"]

var live_map = MODEL.new()
var map = live_map
var expanded := false
var toggle := Button.new()
const MOBILE := preload("res://ui/mobile_controls.gd")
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
var _fit := 1.0
var _offset := Vector2.ZERO
var _previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var _touch_shield: Control
var _mobile_controls: Control
var _player_hud: PlayerHUD


static func attach(stage: Node3D) -> void:
	var name := stage.scene_file_path.get_file().get_basename()
	if not MODEL.TITLES.has(name):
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
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = MODEL.tutorial_complete()
	if _touch_shield != null:
		add_child(_touch_shield)
	toggle.name = "ToggleMap"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.pressed.connect(_toggle_map)
	toggle.draw.connect(_draw_header)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		toggle.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(toggle)
	cards.name = "VisitedFloors"
	cards.add_theme_constant_override("separation", 3)
	add_child(card_scroll)
	card_scroll.add_child(cards)
	card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_arrow.texture = NAV_ART.icon("player")
	_arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arrow.z_index = 4
	add_child(_arrow)
	_halo.show_behind_parent = true
	_halo.draw.connect(_draw_player_halo)
	_arrow.add_child(_halo)
	_heading = MODEL.flat(live_map.actor.forward()).normalized()
	_live_view = _current_key()
	_view = _live_view
	get_viewport().size_changed.connect(_layout)
	_layout()
	map.refresh(0.0)
	queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(_mobile_controls):
		_mobile_controls.set_map_touch_capture(false)
	if expanded:
		Input.mouse_mode = _previous_mouse_mode
	_release_preview()
	live_map.flush()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and MODEL.tutorial_complete() and event.is_action_pressed("mini_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()


func _current_key() -> String:
	return "castle:%d" % live_map.deck() if live_map.map_id == "castle" else live_map.map_id


func _release_preview() -> void:
	if map != live_map and map.stage != live_map.stage:
		map.stage.free()
	map = live_map


func _select_view(key: String) -> void:
	if not MODEL.view_unlocked(key, live_map.map_id, live_map.deck()):
		return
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
	_update_cards()
	toggle.queue_redraw()
	_arrow.visible = map == live_map
	queue_redraw()


func _toggle_map() -> void:
	expanded = not expanded
	if expanded:
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _previous_mouse_mode
		_select_view(_live_view)
	_layout()
	queue_redraw()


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
			button.custom_minimum_size = Vector2(48, 18)
			button.add_theme_font_size_override("font_size", 8)
			button.pressed.connect(_select_view.bind(key))
			cards.add_child(button)
	for i in keys.size():
		var button := cards.get_child(i) as Button
		var key := keys[i]
		var unlocked: bool = MODEL.view_unlocked(key, live_map.map_id, live_map.deck())
		button.disabled = not unlocked
		button.text = ("◆ " if key == _live_view else "🔒 " if not unlocked else "") + str(CARD_NAMES[key])
		button.tooltip_text = ""
		var edge := GOLD if key == _view else GREY.darkened(0.5)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := _frame(edge)
			style.bg_color = Color("#50422d") if key == _view else Color("#20212a") if unlocked else Color("#171820")
			button.add_theme_stylebox_override(state, style)
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			button.add_theme_color_override(color_name, GOLD if key == _view else TEXT if unlocked else GREY)


func _compact_bounds() -> Rect2:
	var viewport := get_viewport_rect().size
	var safe := MOBILE.safe_viewport_rect(get_viewport()) if _touch_shield != null else Rect2(Vector2.ZERO, viewport)
	var wide: bool = live_map.map_id.begins_with("castle") or live_map.map_id == "garden"
	var bounds := Vector2(minf(safe.size.x * 0.25, 112 if wide else 98), minf(safe.size.y * 0.30, 82))
	return Rect2(Vector2(safe.end.x - bounds.x - 6.0, safe.position.y + 6.0), bounds)


func _layout() -> void:
	var viewport := get_viewport_rect()
	if expanded:
		if _touch_shield != null:
			viewport = MOBILE.safe_viewport_rect(get_viewport())
		size = Vector2(minf(viewport.size.x - 16, 428), minf(viewport.size.y - 12, 348))
		position = viewport.position + (viewport.size - size) * 0.5
		card_scroll.position = Vector2(8, size.y - 26)
		card_scroll.size = Vector2(size.x - 16, 21)
	else:
		var bounds := _compact_bounds()
		size = bounds.size
		position = bounds.position
	# A single hit target and baseline, independent of Button font minima and container sorting.
	toggle.position = Vector2(3, 0)
	toggle.size = Vector2(size.x - 6, 18 if expanded else 12)
	toggle.queue_redraw()
	_update_cards()
	if _touch_shield != null:
		_touch_shield.position = -position
		_touch_shield.size = get_viewport_rect().size
	_sync_mobile_touch()


func _draw_header() -> void:
	var font := ThemeDB.fallback_font
	var px := 9 if expanded else 7
	var color: Color = _theme()[0]
	var mid := toggle.size.y * 0.5
	var baseline := roundf(mid + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	var title := "Đang xem · " + str(map.title()) if expanded else str(CARD_NAMES[_live_view])
	var cue := "Thu gọn" if expanded else ""
	if not MOBILE.is_mobile_device():
		cue += " · M" if expanded else "M"
	var right := toggle.size.x - 1.0 - font.get_string_size(cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	toggle.draw_string(font, Vector2(1, baseline), title, HORIZONTAL_ALIGNMENT_LEFT, right - 11, px, color)
	toggle.draw_string(font, Vector2(right, baseline), cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	var center := Vector2(right - 5, mid)
	var dy := -1.3 if expanded else 1.3
	toggle.draw_polyline(PackedVector2Array([center + Vector2(-2.6, dy), center - Vector2(0, dy), center + Vector2(2.6, dy)]), color, 1.0, true)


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
	_elapsed += delta
	if _elapsed >= 0.18:
		live_map.refresh(_elapsed)
		if map != live_map:
			map.refresh(0.0)
		_elapsed = 0.0
		queue_redraw()
	var motion := MODEL.flat(actor.velocity)
	if motion.length_squared() > 0.001:
		_heading = motion.normalized()
	_update_arrow()


func _update_arrow() -> void:
	_arrow.visible = map == live_map and _area.has_area()
	if _arrow.visible:
		_arrow.position = _point(MODEL.flat(live_map.actor.global_position))
		_arrow.visible = _area.has_point(_arrow.position)
		_arrow.rotation = _heading.angle() + PI / 2.0
		_arrow.scale = Vector2.ONE * (16.0 if expanded else 12.0) / _arrow.texture.get_width()


func _draw() -> void:
	if not map.bounds.has_area():
		return
	var theme := _theme()
	var edge: Color = theme[0]
	var body := Rect2(Vector2.ZERO, size)
	_draw_frame(body, edge)
	if expanded:
		_text(Vector2(7, size.y - 30), "Bạn  ·  Trạm lưu  ·  Lối đi  ·  Rương", 7, TEXT)
	var top := 18 if expanded else 12
	draw_line(Vector2(2, top), Vector2(size.x - 2, top), edge.darkened(0.45), 0.8)
	var margin := 6 if expanded else 2
	_area = Rect2(margin, top + 1, size.x - margin * 2, size.y - top - (41 if expanded else 3))
	var area := _area
	_fit = minf(area.size.x / map.bounds.size.x, area.size.y / map.bounds.size.y)
	_offset = area.get_center() - map.bounds.get_center() * _fit
	for tile in map.current_tiles:
		var room: Dictionary = tile.room
		var state: String = room.get("state", "")
		var color: Color = theme[1]
		if state == "locked":
			color = Color("#403e48")
		elif state == "current":
			color = color.lightened(0.18)
		elif state == "cleared" or state == "visited":
			color = color.lightened(0.07)
		else:
			color = color.darkened(0.26)
		if tile.garden_path:
			color = Color("#997e57")
		if tile.secret:
			color = color.lerp(Color("#ab8651"), 0.32)
		if tile.wall:
			color = theme[0].darkened(0.61)
		var rectangle := _box(tile.box)
		draw_rect(rectangle.grow(0.09), color)
	if map.farm_bounds.has_area():
		_draw_farm()
	for room in map.current_rooms:
		_draw_room(room)
	_draw_navigation()
	if map.map_id == "castle_b2" and GameManager.is_door_unlocked("castle_b2_cleared"):
		var steps := PackedVector2Array()
		for step in map.tower_line:
			steps.append(_point(step))
		if steps.size() > 1:
			draw_polyline(steps, Color("#b9d8fa"), 3, true)
	for marker in map.current_markers:
		_draw_marker(marker)
	_update_arrow()


func _draw_player_halo() -> void:
	# Inherit the live marker transform, so the halo never trails a moving player.
	var span := _arrow.texture.get_width()
	_halo.draw_circle(Vector2.ZERO, span * 0.35, Color("#10272e"))
	_halo.draw_arc(Vector2.ZERO, span * 0.41, 0, TAU, 20, Color("#8fe9dd"), span / 16.0, true)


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
			var flat := MODEL.flat(world)
			var at := _point(flat)
			if not _area.grow(-1.0).has_point(at):
				continue
			# A route must not disclose an unrevealed map tile.
			var discovered := false
			for tile in map.current_tiles:
				if tile.box.has_point(flat):
					discovered = true
					break
			if discovered:
				draw_circle(at, 1.0 if expanded else 0.65, color)


func _icon_width(world: Vector2) -> float:
	var nearest := INF
	var width := 16.0
	for room in map.current_rooms:
		var box: Rect2 = room.box
		var distance := world.distance_squared_to(world.clamp(box.position, box.end))
		if distance < nearest:
			nearest = distance
			width = box.size.x
	if map.current_rooms.is_empty() and map.farm_bounds.has_area():
		width = map.farm_bounds.size.x
	return clampf(width * _fit * 0.13, 5.0 if expanded else 2.5, 13.0)


func _frame(edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(0)
	return style


func _draw_frame(rect: Rect2, edge: Color) -> void:
	var cut := 5.0 if expanded else 2.0
	var points := PackedVector2Array([
		Vector2(cut, 0), Vector2(rect.size.x - cut, 0), Vector2(rect.size.x, cut),
		Vector2(rect.size.x, rect.size.y - cut), Vector2(rect.size.x - cut, rect.size.y),
		Vector2(cut, rect.size.y), Vector2(0, rect.size.y - cut), Vector2(0, cut)])
	draw_colored_polygon(points, PANEL)
	points.append(points[0])
	draw_polyline(points, edge, 1.2 if expanded else 0.85, true)


func _theme() -> Array[Color]:
	if map.map_id == "garden":
		return [Color("#9ac977"), Color("#58764a")]
	if map.map_id.begins_with("castle"):
		return [Color("#d7c594"), Color("#646783")]
	return [Color("#d8a75c"), Color("#7b6146")]


func _point(world: Vector2) -> Vector2:
	return world * _fit + _offset


func _box(world: Rect2) -> Rect2:
	return Rect2(_point(world.position), world.size * _fit)


func _text(at: Vector2, caption: String, font_size: int, color: Color = TEXT) -> void:
	draw_string(ThemeDB.fallback_font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center(at: Vector2, caption: String, font_size: int, color: Color = TEXT) -> void:
	var width := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(at - Vector2(width * 0.5, 0), caption, font_size, color)


func _poly(at: Vector2, vertices: Array[Vector2], color: Color) -> void:
	var points := PackedVector2Array()
	for vertex in vertices:
		points.append(at + vertex)
	draw_colored_polygon(points, color)


func _draw_farm() -> void:
	var border := _box(map.farm_bounds)
	draw_rect(border, Color("#303e26"))
	for plot in map.farm_plots:
		draw_rect(_box(plot).grow(-0.25), Color("#7d8d52"))
	draw_rect(border, Color("#9ac977"), false, 1.0)


func _draw_room(room: Dictionary) -> void:
	var rect := _box(room.box)
	var at := rect.get_center()
	var state: String = room.state
	if state == "current" or room.node.clear_flag == "castle_executioner_defeated":
		var edge := GREY if room.node.clear_flag == "castle_executioner_defeated" else GOLD
		draw_rect(rect, edge, false, 1.6 if expanded else 1.15)
	var cleared := GameManager.is_door_unlocked(room.node.clear_flag)
	var symbol_width := _icon_width(room.box.get_center())
	if room.boss != "" and not cleared:
		var boss_at := at - Vector2(0, minf(rect.size.y * 0.28, 8))
		draw_set_transform(boss_at, 0, Vector2.ONE * (0.55 if expanded else 0.38))
		_boss_icon(Vector2.ZERO, room.boss)
		draw_set_transform(Vector2.ZERO)
	if cleared:
		var width := maxf(2.4, symbol_width)
		draw_polyline(PackedVector2Array([at + Vector2(-0.5,0)*width, at + Vector2(-0.14,0.34)*width,
			at + Vector2(0.5,-0.38)*width]), GREEN, maxf(0.8, width * 0.22), true)
	elif state == "locked":
		draw_set_transform(rect.end - Vector2.ONE * symbol_width * 0.65, 0, Vector2.ONE * symbol_width / 6)
		_lock(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	if expanded and rect.size.x >= 36 and not cleared and room.node.name != &"Ossuary":
		var caption := String(room.node.name).replace("Room", "Phòng ")
		if room.boss != "":
			caption = {"fairy":"Dark Fairy", "executioner":"Executioner", "necromancer":"Necromancer","slime":"Demon Slime"}[room.boss]
		if rect.size.y >= 26 and ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x < rect.size.x * 0.85:
			_center(at + Vector2(0, minf(rect.size.y * 0.42, 14)), caption, 7)


func _draw_marker(marker: Dictionary) -> void:
	var world := MODEL.flat(marker.point)
	var at := _point(world)
	var done: bool = map.marker_done(marker)
	var width := _icon_width(world)
	if expanded and marker.kind in ["checkpoint", "chest", "reward_chest", "stairs", "heaven", "traveler", "prisoner", "crack", "seal", "farm"]:
		var kind: String = {"reward_chest":"chest", "heaven":"stairs", "traveler":"npc", "prisoner":"npc", "crack":"lock", "seal":"lock"}.get(marker.kind, marker.kind)
		var span := clampf(width * 2.0, 10.0, 18.0)
		draw_circle(at, span * 0.38, PANEL)
		draw_texture_rect(NAV_ART.icon("cleared" if done and kind == "chest" else kind), Rect2(at - Vector2.ONE * span / 2.0, Vector2.ONE * span), false, Color(0.65,0.7,0.76,1.0) if done and kind != "chest" else Color.WHITE)
		var caption := str(marker.info) if marker.kind in ["stairs", "heaven"] else ""
		if not caption.is_empty():
			caption = "Lối lên tháp" if marker.kind == "heaven" else caption
			var length := minf(_area.size.x, ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)
			var x := clampf(at.x, _area.position.x + length / 2, _area.end.x - length / 2)
			_center(Vector2(x, minf(_area.end.y, at.y + span * 0.45 + 6)), caption, 7)
		return
	draw_set_transform(at, 0, Vector2.ONE * width / 10.0)
	var caption := ""
	match marker.kind:
		"checkpoint":
			_poly(Vector2.ZERO, [Vector2(0,-5), Vector2(4.5,0), Vector2(0,5), Vector2(-4.5,0)], BLUE if done else GREY)
		"traveler", "prisoner":
			draw_circle(Vector2.ZERO, 5, PANEL)
			_center(Vector2(0, 4), "?" if marker.kind == "traveler" else "!", 13, GREY if done else GREEN)
		"rescue_key":
			draw_circle(Vector2.ZERO, 5.4, PANEL)
			draw_texture_rect(RESCUE_KEY_ICON, Rect2(-5, -5, 10, 10), false)
		"chest", "reward_chest":
			_chest(Vector2.ZERO, done)
			if marker.info == "basement_b1_secret":
				caption = "B1.5"
		"crack", "seal":
			_lock(Vector2.ZERO)
			caption = "B1.5" if marker.kind == "crack" else ""
		"stairs", "heaven":
			var color := BLUE if done else Color("#547b9c")
			draw_circle(Vector2.ZERO, 5, Color("#192c46"))
			draw_arc(Vector2.ZERO, 4.4, 0, TAU, 20, color, 1.7, true)
			draw_circle(Vector2.ZERO, 1.7, color)
			caption = marker.info
			if marker.kind == "heaven":
				_poly(Vector2(0,-5), [Vector2(-3,0),Vector2(0,-4),Vector2(3,0)], GOLD)
				caption = "Stair-way-to-heaven"
		"annex_task", "farm", "brew":
			draw_circle(Vector2.ZERO, 3.5, GOLD if marker.kind == "annex_task" else GREEN)
			caption = {"annex_task":marker.info, "farm":"Luống cây", "brew":"Chế thuốc"}[marker.kind]
		"merchant":
			draw_circle(Vector2.ZERO, 5, Color("#382c1c"))
			draw_arc(Vector2.ZERO, 4.1, 0, TAU, 12, GOLD, 1.5, true)
			draw_line(Vector2(0,-2),Vector2(0,2),GOLD,1.6)
			caption = "Thương nhân"
	draw_set_transform(Vector2.ZERO)
	if expanded and not caption.is_empty():
		var length := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var x := clampf(at.x, _area.position.x + length / 2, _area.end.x - length / 2)
		_center(Vector2(x, minf(_area.end.y, at.y + width * 0.55 + 7)), caption, 8)


func _lock(at: Vector2) -> void:
	draw_arc(at + Vector2(0, -1), 2.3, PI, TAU, 8, GREY, 1.2, true)
	draw_rect(Rect2(at + Vector2(-3, -1), Vector2(6, 4)), GREY)


func _chest(at: Vector2, opened: bool) -> void:
	var color := Color("#b9a891") if opened else GOLD
	draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 5)), PANEL)
	draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 5)), color, false, 1.1)
	if opened:
		draw_line(at + Vector2(-5, -2), at + Vector2(4, -6), color, 1.7)
	else:
		draw_rect(Rect2(at + Vector2(-5, -3), Vector2(10, 3)), color)
	draw_line(at + Vector2(0, -1), at + Vector2(0, 2), color, 1.3)


func _boss_icon(at: Vector2, kind: String) -> void:
	draw_circle(at, 6.2, PANEL)
	match kind:
		"slime":
			draw_circle(at, 4, Color("#abdb99"))
			draw_circle(at + Vector2(-1.6, 0), 0.8, PANEL)
			draw_circle(at + Vector2(1.6, 0), 0.8, PANEL)
		"fairy":
			var color := Color("#e7a8ff")
			_poly(at, [Vector2(0,0), Vector2(-5,-4), Vector2(-4,2), Vector2(-1,3)], color)
			_poly(at, [Vector2(0,0), Vector2(5,-4), Vector2(4,2), Vector2(1,3)], color)
		"executioner":
			var color := Color("#f5ad8d")
			draw_line(at + Vector2(-3,4), at + Vector2(2,-4), color, 1.6)
			_poly(at, [Vector2(-1,-5), Vector2(4,-4), Vector2(5,-1), Vector2(-2,-1)], color)
		"necromancer":
			var color := Color("#d1c0fe")
			draw_circle(at - Vector2(0,1), 3.8, color)
			draw_rect(Rect2(at + Vector2(-2,1), Vector2(4,3)), color)
			draw_circle(at + Vector2(-1.55,-1), 0.9, PANEL)
			draw_circle(at + Vector2(1.55,-1), 0.9, PANEL)
