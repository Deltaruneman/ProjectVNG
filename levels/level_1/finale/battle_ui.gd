extends CanvasLayer
const FONT := preload("res://ui/ui_fonts.gd")
const GOLD := Color("ffda83")
var canvas := Control.new()
var title := Label.new()
var detail := Label.new()
var message := Label.new()
var eclipse := 0.0
var warp := 0.0
var clock := 0.0
var _card: Tween


func _ready() -> void:
	layer = 23
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw)
	for label in [title,detail,message]:
		canvas.add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", FONT.TITLE if label == title else FONT.BODY)
		label.add_theme_color_override("font_outline_color",Color("160b23"))
		label.add_theme_constant_override("outline_size",4)
		label.add_theme_color_override("font_color",Color.WHITE if label == detail else GOLD)
		label.clip_text = true
		label.hide()
	canvas.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := canvas.size
	for label in [title,detail,message]:
		var fs := clampi(int(s.x/48),11,22)
		if label == title: fs = roundi(fs*1.7)
		label.add_theme_font_size_override("font_size",fs)
		label.size = Vector2(s.x,fs*2.0)
		var y := 0.66 if label == title else (0.74 if label == detail else 0.188)
		label.position = Vector2(0,s.y*y-fs)


func hint(text: String) -> void:
	message.text = text
	message.visible = not text.is_empty()


func card(text: String, second: String, duration: float) -> void:
	hint("")
	if _card: _card.kill()
	title.text = text
	detail.text = second
	_card = create_tween().set_parallel()
	for label in [title,detail]:
		label.show()
		label.modulate.a = 0
		_card.tween_property(label,"modulate:a",1.0,0.22)
		_card.tween_property(label,"modulate:a",0.0,0.24).set_delay(duration-0.24)
		_card.tween_callback(label.hide).set_delay(duration)


func _process(delta: float) -> void:
	clock += delta
	canvas.queue_redraw()


func _draw() -> void:
	var s := canvas.size
	if eclipse > 0:
		canvas.draw_rect(Rect2(Vector2.ZERO,s),Color(0.045,0.0,0.11,0.26*eclipse))
	if warp > 0.001:
		canvas.draw_rect(Rect2(Vector2.ZERO,s),Color(0.03,0.01,0.09,warp))
		for i in 78:
			var ray := Vector2.RIGHT.rotated(i*2.4+clock*0.6)
			var r := fposmod(i*0.236+clock*1.28,1.0)
			var p := s*0.5 + ray*r*r*s.length()*0.56
			canvas.draw_line(p,p+ray*r*65,Color(0.9,0.52+0.36*sin(i),1.0,warp*r),1.5)
	if title.visible:
		var a := title.modulate.a
		var h := s.y*0.575
		canvas.draw_rect(Rect2(0,h,s.x,s.y*0.235), Color(0.03,0.012,0.088,0.82*a))
		for y in [h,h+s.y*0.235]:
			canvas.draw_line(Vector2(0,y),Vector2(s.x,y),Color(GOLD,0.8*a),1.0)
			var p := Vector2(s.x*0.5,y)
			canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,0),p+Vector2(0,-4),p+Vector2(8,0),p+Vector2(0,4)]),Color(GOLD,a))
	if message.visible:
		var w := minf(s.x,message.get_theme_font("font").get_string_size(message.text,HORIZONTAL_ALIGNMENT_LEFT,-1,message.get_theme_font_size("font_size")).x+24.0)
		canvas.draw_rect(Rect2((s.x-w)/2,message.position.y,w,message.size.y),Color("130920df"))
