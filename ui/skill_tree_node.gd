extends Control
class_name SkillTreeNode

signal activated
signal hover_changed(source: Control, title: String, description: String, color: Color)

const NODE_SIZE := Vector2(108.0, 116.0)
const LARGE_NODE_SIZE := Vector2(132.0, 132.0)
const PIXEL_ICONS := {
	"sword": ["...#...", "..###..", "...#...", "...#...", "...#...", "..###..", ".##.##."],
	"spark": ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	"heart": [".##.##.", "#######", "#######", ".#####.", "..###..", "...#...", "......."],
	"shield": [".#####.", "#######", "#######", ".#####.", "..###..", "...#...", "...#..."],
	"leaf": ["...##..", "..####.", ".######", "#######", ".#####.", "..###..", "...#..."],
	"boot": ["..###..", "..###..", "..###..", "..###..", "..#####", ".######", "#######"],
	"wing": ["#......", "##.....", "####...", "######.", ".#####.", "..###..", "...#..."],
}

var icon_text := "✦"
var icon_texture: Texture2D = null
var title_text := ""
var detail_title := ""
var description_text := ""
var action_label := "HỌC KỸ NĂNG"
var action_callback: Callable = Callable()
var rank_text := ""
var accent_color := Color("83d9ed")
var available := false
var reachable := false
var action_available := false
var purchased := false
var selected := false
var focused := false
var prominent_icon := false
var locked := false
var layout_size := NODE_SIZE
var _hovered := false


func _ready() -> void:
	custom_minimum_size = layout_size
	size = layout_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			grab_focus()
			activated.emit()
			accept_event()
	elif event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_SPACE):
			activated.emit()
			accept_event()


func _on_mouse_entered() -> void:
	_hovered = true
	queue_redraw()
	hover_changed.emit(self, detail_title, description_text, accent_color)


func _on_mouse_exited() -> void:
	_hovered = false
	queue_redraw()
	hover_changed.emit(self, "", "", accent_color)


func _draw() -> void:
	var center := Vector2(size.x * 0.5, 51.0 if prominent_icon else 44.0)
	var base_radius := 45.0 if prominent_icon else 38.0
	var radius := base_radius
	var element_ink := Color("795933").lerp(accent_color.darkened(0.5), 0.3)
	var fill := Color("d8c18c")
	var border := Color("aa9165")
	if available:
		fill = Color("ead8a9")
		border = element_ink
	elif reachable:
		fill = Color("dfcea4")
		border = Color("8a704d")
	else:
		fill = Color("c8c0ad")
		border = Color("817a69")
		element_ink = Color("6f6858")

	if selected:
		fill = Color("e9cb86")
		border = Color("795125")
	if _hovered or focused or has_focus():
		fill = fill.lightened(0.08)
		border = Color("624025")
	if purchased:
		fill = Color("ffe173").lightened(0.08 if _hovered or focused or has_focus() else 0.0)
		border = Color("dca51c")
		element_ink = Color("8a5c12")
		draw_circle(center, radius + 7.0, Color(1.0, 0.76, 0.14, 0.16))
		draw_arc(center, radius + 3.0, 0.0, TAU, 64, Color("ffd64a"), 2.0, true)
	draw_circle(center, radius, fill)
	draw_arc(center, radius, 0.0, TAU, 64, border, 2.0 if available or purchased else (1.6 if reachable else 1.0), true)
	draw_arc(center, radius - 4.0, 0.0, TAU, 64, Color(border, 0.35), 1.0, true)
	if selected or focused or has_focus():
		draw_arc(center, radius + 4.0, 0.0, TAU, 64, border, 1.5, true)
		for index in 4:
			var direction := Vector2.from_angle(float(index) * PI * 0.5)
			draw_line(center + direction * (radius + 2.0), center + direction * (radius + 7.0), border, 2.0, true)
	var font: Font = ThemeDB.fallback_font
	if icon_texture != null:
		var icon_size := Vector2.ONE * (68.0 if prominent_icon else 58.0)
		var tint := Color(1.0, 0.94, 0.8) if available or purchased else (Color(0.88, 0.80, 0.64) if reachable else Color(0.65, 0.57, 0.44, 0.6))
		draw_texture_rect(icon_texture, Rect2(center - icon_size * 0.5, icon_size), false, tint)
	elif PIXEL_ICONS.has(icon_text):
		_draw_pixel_icon(center, element_ink)
	else:
		var icon_font_size := 24 if prominent_icon else 20
		draw_string(font, Vector2(0.0, center.y + 7.0), icon_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, icon_font_size, element_ink)
	if locked:
		_draw_lock(center + Vector2(28.0, 27.0))
	var rank_y := 109.0 if prominent_icon else 97.0
	var title_y := 127.0 if prominent_icon else 115.0
	# Keep graph lines from crossing the two lines of text below the icon.
	for line in [[rank_y, rank_text, 16], [title_y, title_text, 18]]:
		draw_string_outline(font, Vector2(0, line[0]), line[1], HORIZONTAL_ALIGNMENT_CENTER, size.x, line[2], 3, Color("ead9ab"))
	draw_string(font, Vector2(0.0, rank_y), rank_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("604326"))
	draw_string(font, Vector2(0.0, title_y), title_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color("382619") if reachable or purchased else Color("6f5940"))


func _draw_pixel_icon(center: Vector2, color: Color) -> void:
	var pattern: Array = PIXEL_ICONS[icon_text]
	var cell := 5.0
	var origin := center - Vector2(17.5, 17.5)
	for y in pattern.size():
		var row: String = pattern[y]
		for x in row.length():
			if row.substr(x, 1) == "#":
				draw_rect(Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell)), color)


func _draw_lock(center: Vector2) -> void:
	var ink := Color("4c3829")
	draw_rect(Rect2(center + Vector2(-6.0, -1.0), Vector2(12.0, 9.0)), ink)
	draw_rect(Rect2(center + Vector2(-3.0, -7.0), Vector2(6.0, 8.0)), Color("d8c18c"))
	draw_rect(Rect2(center + Vector2(-2.0, -6.0), Vector2(4.0, 6.0)), ink)
