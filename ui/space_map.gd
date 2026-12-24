extends Control
## Space chart projects authored islands; no straight-line route across chasms.
const ART := preload("res://ui/navigation_art.gd")
const MOBILE := preload("res://ui/mobile_controls.gd")
var stage: Node3D
var expanded := false
var _timer := 0.0
var _world := Rect2()
var _area := Rect2()
var _fit := 1.0
var _origin := Vector2.ZERO
var _heading := Vector2.UP
var _header := Button.new()
var _shield := Control.new()
var _previous_mouse := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_shield.hide()
	add_child(_shield)
	_header.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus"]:
		_header.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_header.pressed.connect(_toggle_map)
	add_child(_header)
	for rect: Rect2 in stage.data.rects:
		_world = rect if not _world.has_area() else _world.merge(rect)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _toggle_map() -> void:
	expanded = not expanded
	if expanded:
		_previous_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _previous_mouse
	_layout()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("mini_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()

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
	size = Vector2(minf(safe.size.x - 16, 360), minf(safe.size.y - 16, 330)) if expanded else Vector2(minf(safe.size.x * 0.25, 110), minf(safe.size.y * 0.32, 90))
	position = safe.get_center() - size * 0.5 if expanded else Vector2(safe.end.x - size.x - 6, safe.position.y + 6)
	_header.position = Vector2(2,0)
	_header.size = Vector2(size.x-4,16 if expanded else 12)
	_shield.position = -position
	_shield.size = get_viewport_rect().size
	_shield.visible = expanded
	mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	_area = Rect2(6,20 if expanded else 15,size.x-12,size.y-(43 if expanded else 20))
	_fit = minf(_area.size.x / _world.size.x, _area.size.y / _world.size.y)
	_origin = _area.get_center() - _world.get_center() * _fit
	_capture_touch(expanded)
	queue_redraw()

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

func _icon(id: String, at: Vector2, span: float, color := Color.WHITE) -> void:
	draw_texture_rect(ART.icon(id),Rect2(at - Vector2.ONE * span * 0.5,Vector2.ONE * span),false,color)

func _draw() -> void:
	draw_style_box(_frame(),Rect2(Vector2.ZERO,size))
	var font := ThemeDB.fallback_font
	var title := "Space Castle · " + str(stage.region + 1)
	var cue := "Thu gọn" if expanded else "M" if not MOBILE.is_mobile_device() else "+"
	draw_string(font,Vector2(5,11),title,HORIZONTAL_ALIGNMENT_LEFT,size.x-25,8,Color("ebdbba"))
	draw_string(font,Vector2(size.x-(35 if expanded else 12),11),cue,HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("d8b879"))
	draw_line(Vector2(3,14),Vector2(size.x-3,14),Color("736180"),0.8)
	for rect: Rect2 in stage.data.rects:
		draw_rect(Rect2(_point(rect.position),rect.size*_fit),Color("44405f"))
	for i in stage.data.rooms.size():
		var rect: Rect2 = stage.data.rooms[i]
		var key := "space_zone_%d_%d" % [stage.region,i]
		var cleared := GameManager.is_door_unlocked(key)
		var here := rect.has_point(Vector2(stage.player.position.x,stage.player.position.z))
		var box := Rect2(_point(rect.position),rect.size*_fit)
		draw_rect(box,Color("655a83") if here else Color("465d5b") if cleared else Color("514a70"))
		draw_rect(box,Color("f4d58c") if here else Color("82799e"),false,0.8)
		if cleared:
			_icon("cleared",box.get_center(),12 if expanded else 7)
		elif stage._waves.has(key) and stage.groups[key] == 0:
			_icon("goal",box.get_center(),12 if expanded else 7)
	for child in stage.get_children():
		if child is EnemyCharacter and child.health > 0:
			var at := _point(Vector2(child.position.x,child.position.z))
			draw_circle(at,2.3 if expanded else 1.5,Color("20162d"))
			draw_circle(at,1.5 if expanded else 0.9,Color("ff997f"))
	for point in [Vector2(0,40),Vector2(stage._exit.position.x,stage._exit.position.z)]:
		_icon("portal",_point(point),16 if expanded else 9)
	_icon("checkpoint",_point(Vector2(-5,35)),16 if expanded else 9)
	var player_at := _point(Vector2(stage.player.position.x,stage.player.position.z))
	draw_circle(player_at,4,Color("10272e"))
	draw_arc(player_at,4.3,0,TAU,20,Color("8fe9dd"),0.8,true)
	draw_set_transform(player_at,_heading.angle()+PI/2)
	_icon("player",Vector2.ZERO,16 if expanded else 12)
	draw_set_transform(Vector2.ZERO)
	if expanded:
		draw_string(font,Vector2(7,size.y-9),"Bạn · Trạm lưu · Cổng dịch chuyển · Quái",HORIZONTAL_ALIGNMENT_LEFT,size.x-14,7,Color("c5b6d3"))

func _frame() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("151224")
	style.border_color = Color("bd9c70")
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style
