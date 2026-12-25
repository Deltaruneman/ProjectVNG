extends Control
## Modern Space Castle regional chart matching the redesigned Arcana minimap system.
const ART := preload("res://ui/navigation_art.gd")
const MOBILE := preload("res://ui/mobile_controls.gd")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")

const TEXT := Color("#efe4cc")
const TEXT_MUTED := Color("#b2a5c8")
const GOLD := Color("#f4d68c")
const GOLD_DIM := Color("#9c7e47")
const CYAN := Color("#7ee8dd")
const VIOLET := Color("#b895f5")
const GREEN := Color("#7cdc92")
const DANGER := Color("#ff8f7c")

var stage: Node3D
var expanded := false
var _timer := 0.0
var _pulse := 0.0
var _world := Rect2()
var _area := Rect2()
var _fit := 1.0
var _origin := Vector2.ZERO
var _heading := Vector2.UP
var _header := Button.new()
var _shield := Control.new()
var _dim_scrim := ColorRect.new()
var _frame_rect := NinePatchRect.new()
var _crest := TextureRect.new()
var _overlay := Control.new()
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _hovered := false
var _hover_tip := ""
var _hover_pos := Vector2.ZERO
var _hits: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_dim_scrim.name = "ExpandedBackdropScrim"
	_dim_scrim.color = Color(0.02, 0.015, 0.055, 0.58)
	_dim_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim_scrim.show_behind_parent = true
	_dim_scrim.visible = false
	_dim_scrim.gui_input.connect(_on_scrim_input)
	add_child(_dim_scrim)

	_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_shield.hide()
	add_child(_shield)

	_frame_rect.name = "SpaceMapBorderFrame"
	_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame_rect.draw_center = false
	_frame_rect.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	_frame_rect.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	_frame_rect.scale = Vector2(0.5, 0.5)
	_frame_rect.z_index = 4
	add_child(_frame_rect)

	_crest.name = "CompassCrest"
	_crest.texture = ART.minimap_crest()
	_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest.z_index = 5
	add_child(_crest)

	_overlay.name = "SpaceMapOverlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay.z_index = 6
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)

	_header.focus_mode = Control.FOCUS_NONE
	_header.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_header.z_index = 7
	for state in ["normal", "hover", "pressed", "focus"]:
		_header.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_header.pressed.connect(_toggle_map)
	_header.mouse_entered.connect(_on_hover.bind(true))
	_header.mouse_exited.connect(_on_hover.bind(false))
	_header.draw.connect(_draw_toggle)
	add_child(_header)

	for rect: Rect2 in stage.data.rects:
		_world = rect if not _world.has_area() else _world.merge(rect)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _on_scrim_input(event: InputEvent) -> void:
	if expanded and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_map()
		get_viewport().set_input_as_handled()


func _on_hover(entered: bool) -> void:
	_hovered = entered
	_overlay.queue_redraw()
	_header.queue_redraw()


func _toggle_map() -> void:
	expanded = not expanded
	_hover_tip = ""
	if expanded:
		_previous_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_inside_tree():
			UI_FEEDBACK.play(self, "page_open", 1.05, -7.0)
	else:
		Input.mouse_mode = _previous_mouse
		if is_inside_tree():
			UI_FEEDBACK.play(self, "cancel", 1.08, -8.5)
	_layout()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("mini_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()
	elif expanded and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_map()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not expanded or not visible:
		return
	if event is InputEventMouseMotion:
		var lp := get_local_mouse_position()
		var tip := ""
		var pos := Vector2.ZERO
		var best := 12.0
		if _area.has_point(lp):
			for hit in _hits:
				var d := lp.distance_to(hit.pos)
				if d < best:
					best = d
					tip = str(hit.label)
					pos = hit.pos
		if tip != _hover_tip or pos.distance_squared_to(_hover_pos) > 1.0:
			_hover_tip = tip
			_hover_pos = pos
			_overlay.queue_redraw()


func _capture_touch(value: bool) -> void:
	if not is_instance_valid(stage) or not is_instance_valid(stage.player):
		return
	var hud := stage.player.get_node_or_null("Hud") as PlayerHUD
	if hud == null:
		return
	var mobile := hud.get_node_or_null("MobileLayer/MobileControls")
	if mobile != null:
		mobile.set_map_touch_capture(value)
		hud.set_mobile_map_layout(Rect2(position, size), value)


func _layout() -> void:
	var safe := MOBILE.safe_viewport_rect(get_viewport())
	if expanded:
		size = Vector2(minf(safe.size.x - 20.0, 312.0), minf(safe.size.y - 20.0, 208.0)).round()
		position = (safe.get_center() - size * 0.5).round()
		_dim_scrim.visible = true
		_dim_scrim.position = -position
		_dim_scrim.size = get_viewport_rect().size

		_frame_rect.texture = ART.worldmap_frame()
		_frame_rect.patch_margin_left = 38
		_frame_rect.patch_margin_right = 38
		_frame_rect.patch_margin_top = 38
		_frame_rect.patch_margin_bottom = 38
		_frame_rect.position = Vector2.ZERO
		_frame_rect.size = size * 2.0
		_crest.visible = false

		_header.position = Vector2(size.x - 63.0, 9.5)
		_header.size = Vector2(51.0, 13.0)
		_area = Rect2(12.0, 28.0, size.x - 24.0, size.y - 52.0)
	else:
		# Pure bezel-only sleek Space minimap (location name is already shown on bottom-left HUD).
		size = Vector2(minf(safe.size.x * 0.165, 68.0), minf(safe.size.y * 0.215, 56.0)).round()
		position = Vector2(safe.end.x - size.x - 5.0, safe.position.y + 5.0).round()
		_dim_scrim.visible = false

		_frame_rect.texture = ART.minimap_frame()
		_frame_rect.patch_margin_left = 18
		_frame_rect.patch_margin_right = 18
		_frame_rect.patch_margin_top = 18
		_frame_rect.patch_margin_bottom = 18
		_frame_rect.position = Vector2.ZERO
		_frame_rect.size = size * 2.0

		_crest.visible = true
		_crest.size = Vector2(8.0, 8.0)
		_crest.position = Vector2(roundf(size.x * 0.5 - 4.0), -0.5)

		_header.position = Vector2.ZERO
		_header.size = size
		_area = Rect2(4.5, 4.5, size.x - 9.0, size.y - 9.0)

	_shield.position = -position
	_shield.size = get_viewport_rect().size
	_shield.visible = expanded and MOBILE.is_mobile_device()
	mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	_overlay.position = Vector2.ZERO
	_overlay.size = size

	if _world.has_area():
		var pad := 6.0 if expanded else 2.5
		_fit = minf(maxf(4.0, _area.size.x - pad * 2.0) / _world.size.x, maxf(4.0, _area.size.y - pad * 2.0) / _world.size.y)
		_origin = _area.get_center() - _world.get_center() * _fit
	_capture_touch(expanded)
	queue_redraw()
	_overlay.queue_redraw()
	_header.queue_redraw()


func _process(delta: float) -> void:
	var actor: Player = stage.player
	visible = is_instance_valid(actor) and actor.health > 0 and not actor.is_talking \
		and not get_tree().paused and not GameManager.is_changing() and not GameManager.is_dialogue_active()
	if not visible:
		if expanded:
			_toggle_map()
		return
	var motion := Vector2(actor.velocity.x, actor.velocity.z)
	if motion.length_squared() > 0.01:
		_heading = motion.normalized()
	_pulse += delta
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.1
		queue_redraw()


func _exit_tree() -> void:
	_capture_touch(false)
	if expanded:
		Input.mouse_mode = _previous_mouse


func _point(at: Vector2) -> Vector2:
	return at * _fit + _origin


func _medallion(id: String, at: Vector2, span: float, rim: Color, tint := Color.WHITE) -> void:
	draw_circle(at, span * 0.50 + 0.6, Color(0.05, 0.04, 0.10, 0.90))
	draw_arc(at, span * 0.50 + 0.6, 0.0, TAU, 16, rim, 0.75, true)
	draw_texture_rect(ART.icon(id), Rect2(at - Vector2.ONE * (span * 0.5), Vector2.ONE * span), false, tint)


func _draw() -> void:
	_hits.clear()
	var bg_rect := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(bg_rect, Color(0.055, 0.042, 0.115, 0.96 if expanded else 0.80))
	if expanded:
		draw_rect(Rect2(5.0, 5.0, size.x - 10.0, 21.0), Color(0.088, 0.068, 0.165, 0.96))
		draw_line(Vector2(8.0, 25.5), Vector2(size.x - 8.0, 25.5), VIOLET.darkened(0.45), 0.9)
		draw_rect(Rect2(5.0, size.y - 23.0, size.x - 10.0, 18.0), Color(0.045, 0.036, 0.095, 0.94))
		draw_line(Vector2(8.0, size.y - 23.0), Vector2(size.x - 8.0, size.y - 23.0), VIOLET.darkened(0.55), 0.8)

	# Faint cosmic star-chart grid inside _area.
	var step := 16.0 if expanded else 12.0
	var grid_col := Color(0.68, 0.56, 0.94, 0.065 if expanded else 0.05)
	var gx := _area.position.x + step * 0.5
	while gx < _area.end.x:
		draw_line(Vector2(gx, _area.position.y), Vector2(gx, _area.end.y), grid_col, 0.6)
		gx += step
	var gy := _area.position.y + step * 0.5
	while gy < _area.end.y:
		draw_line(Vector2(_area.position.x, gy), Vector2(_area.end.x, gy), grid_col, 0.6)
		gy += step

	# Island silhouettes + crisp cosmic deck tiles.
	for rect: Rect2 in stage.data.rects:
		var box := Rect2(_point(rect.position), rect.size * _fit)
		draw_rect(box.grow(1.4 if expanded else 1.0), Color(0.02, 0.015, 0.05, 0.90))
	for rect: Rect2 in stage.data.rects:
		var box := Rect2(_point(rect.position), rect.size * _fit)
		draw_rect(box, Color("#3a345a"))
		draw_rect(box, Color("#60558a"), false, 0.65)

	var labels: Array = stage.data.get("labels", [])
	for i in stage.data.rooms.size():
		var rect: Rect2 = stage.data.rooms[i]
		var key := "space_zone_%d_%d" % [stage.region, i]
		var cleared := GameManager.is_door_unlocked(key)
		var here := rect.has_point(Vector2(stage.player.position.x, stage.player.position.z))
		var box := Rect2(_point(rect.position), rect.size * _fit)
		draw_rect(box, Color("#5b4e86") if here else Color("#345054") if cleared else Color("#463f6b"))
		if here:
			draw_rect(box.grow(0.8), Color(1.0, 0.85, 0.45, 0.25), false, 1.5)
		draw_rect(box, GOLD if here else (GREEN.darkened(0.25) if cleared else Color("#7d71a6")), false, 1.0 if here else 0.75)
		var icon_span := 10.5 if expanded else 6.5
		if cleared:
			draw_texture_rect(ART.icon("cleared"), Rect2(box.get_center() - Vector2.ONE * (icon_span * 0.5), Vector2.ONE * icon_span), false, Color(0.85, 1.0, 0.88, 0.9))
		elif stage._waves.has(key) and stage.groups[key] == 0:
			_medallion("goal", box.get_center(), icon_span, GOLD)
		if expanded and i + 1 < labels.size():
			_hits.append({"pos": box.get_center(), "label": str(labels[i + 1]) + (" · Đã dọn" if cleared else "")})

	# Active enemies.
	for child in stage.get_children():
		if child is EnemyCharacter and child.health > 0:
			var at := _point(Vector2(child.position.x, child.position.z))
			draw_circle(at, 2.2 if expanded else 1.4, Color("#1c1128"))
			draw_circle(at, 1.35 if expanded else 0.85, DANGER)

	# Portals & Checkpoint.
	var portal_span := 11.5 if expanded else 7.4
	var entry_pt := _point(Vector2(0, 40))
	var exit_pt := _point(Vector2(stage._exit.position.x, stage._exit.position.z))
	_medallion("portal", entry_pt, portal_span, Color("#88a8ff"))
	_medallion("portal", exit_pt, portal_span, VIOLET)
	var cp_pt := _point(Vector2(-5, 35))
	_medallion("checkpoint", cp_pt, 10.5 if expanded else 6.8, CYAN)
	if expanded:
		_hits.append({"pos": entry_pt, "label": "Cổng quay lại"})
		_hits.append({"pos": exit_pt, "label": str(labels[-1]) if not labels.is_empty() else "Cổng tiếp theo"})
		_hits.append({"pos": cp_pt, "label": "Trạm lưu Tinh Tú"})

	# Live player marker + pulsing cyan radar ring.
	var player_at := _point(Vector2(stage.player.position.x, stage.player.position.z))
	var pulse_r := (4.8 if expanded else 3.4) * (1.0 + sin(_pulse * 4.5) * 0.08)
	draw_circle(player_at, pulse_r - 0.5, Color(0.05, 0.14, 0.18, 0.86))
	draw_arc(player_at, pulse_r, 0.0, TAU, 20, CYAN, 0.8, true)
	draw_set_transform(player_at, _heading.angle() + PI / 2.0)
	var p_span := 12.5 if expanded else 8.8
	draw_texture_rect(ART.icon("player"), Rect2(-Vector2.ONE * (p_span * 0.5), Vector2.ONE * p_span), false, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_overlay() -> void:
	var font := ThemeDB.fallback_font
	if expanded:
		_overlay.draw_texture_rect(ART.icon("compass"), Rect2(10.0, 10.0, 11.0, 11.0), false, Color.WHITE)
		var title := "Space Castle · " + str(stage.data.get("title", str(stage.region + 1)))
		var px := 9
		var base := roundf(15.5 + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
		_overlay.draw_string(font, Vector2(24.0, base), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 102.0, px, GOLD)
		_draw_legend(font)
		if not _hover_tip.is_empty():
			_draw_tooltip(font, _hover_tip, _hover_pos)
	else:
		if _hovered:
			_overlay.draw_rect(Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), Color(0.86, 0.78, 1.0, 0.28), false, 1.0)
		var key_text := "+" if MOBILE.is_mobile_device() else "M"
		var kw := font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var pill_w := maxf(10.0, kw + 4.0)
		var pill_h := 9.0
		var pill_rect := Rect2(size.x - pill_w - 4.5, size.y - pill_h - 4.5, pill_w, pill_h)
		_overlay.draw_rect(pill_rect, Color(0.09, 0.07, 0.16, 0.88) if not _hovered else Color("#4a3a26"))
		_overlay.draw_rect(pill_rect, GOLD_DIM if not _hovered else GOLD, false, 0.7)
		var base := roundf(pill_rect.get_center().y + (font.get_ascent(6) - font.get_descent(6)) * 0.5)
		_overlay.draw_string(font, Vector2(pill_rect.get_center().x - kw * 0.5, base), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, GOLD)


func _draw_toggle() -> void:
	if not expanded:
		return
	var font := ThemeDB.fallback_font
	var rect := Rect2(Vector2.ZERO, _header.size)
	_header.draw_rect(rect, Color("#3a2f22") if _hovered else Color("#1c1730"))
	_header.draw_rect(rect, GOLD if _hovered else GOLD_DIM, false, 0.9)
	var cue := "Đóng" if MOBILE.is_mobile_device() else "M · Đóng"
	var px := 7
	var tw := font.get_string_size(cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := roundf(rect.size.y * 0.5 + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	_header.draw_string(font, Vector2((rect.size.x - tw) * 0.5, base), cue, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD if _hovered else TEXT)


func _draw_legend(font: Font) -> void:
	var items := [
		["player", "Bạn"],
		["checkpoint", "Trạm lưu"],
		["portal", "Cổng"],
		["goal", "Đợt quái"],
		["cleared", "Đã dọn"],
	]
	var px := 6
	var icon_sz := 7.5
	var gap := 7.0
	var max_w := size.x - 20.0
	var vis: Array = []
	var total_w := 0.0
	for item in items:
		var tw := font.get_string_size(item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var w := icon_sz + 2.5 + tw
		if total_w + w + (gap if not vis.is_empty() else 0.0) > max_w:
			break
		if not vis.is_empty():
			total_w += gap
		vis.append([item[0], item[1], w])
		total_w += w
	var yc := size.y - 14.0
	var base := roundf(yc + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	var x := (size.x - total_w) * 0.5
	for entry in vis:
		_overlay.draw_texture_rect(ART.icon(entry[0]), Rect2(x, yc - icon_sz * 0.5, icon_sz, icon_sz), false, Color.WHITE)
		_overlay.draw_string(font, Vector2(x + icon_sz + 2.5, base), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, TEXT_MUTED)
		x += float(entry[2]) + gap


func _draw_tooltip(font: Font, caption: String, anchor: Vector2) -> void:
	var px := 7
	var tw := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var box_w := tw + 10.0
	var box_h := 13.0
	var bx := clampf(anchor.x - box_w * 0.5, _area.position.x + 2.0, _area.end.x - box_w - 2.0)
	var by := anchor.y - box_h - 7.0
	if by < _area.position.y + 2.0:
		by = anchor.y + 8.0
	var r := Rect2(bx, by, box_w, box_h)
	_overlay.draw_rect(r, Color(0.06, 0.05, 0.13, 0.96))
	_overlay.draw_rect(r, GOLD, false, 0.85)
	var base := roundf(r.get_center().y + (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	_overlay.draw_string(font, Vector2(bx + 5.0, base), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GOLD)
