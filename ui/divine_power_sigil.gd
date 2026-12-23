extends Control
## Generated decoration preserves the supplied sketch. Sockets remain real buttons.
signal power_selected(id: String)
const POWERS := preload("res://scripts/divine_powers.gd")
const SOCKETS := [Vector2(90,272),Vector2(304,272),Vector2(197,342)]
var selected := ""
var equipped := ""
var owned: Array[String]=[]
var _art: Texture2D
func _ready() -> void:
	_art=load("res://assets/ui/divine_powers/divine_sigil.png")
	custom_minimum_size=Vector2(404,430)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for i in SOCKETS.size():
		if i>=owned.size(): continue
		var id: String=owned[i]
		var button := TextureButton.new()
		button.name="Power_"+id
		button.texture_normal=POWERS.DATA[id].icon
		button.ignore_texture_size=true
		button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		button.position=SOCKETS[i]-Vector2.ONE*27
		button.size=Vector2.ONE*54
		button.tooltip_text=POWERS.DATA[id].name+(" · Đang mang theo" if id==equipped else " · Chọn để xem")
		button.pressed.connect(func():power_selected.emit(id))
		add_child(button)
	queue_redraw()

func _draw() -> void:
	if _art: draw_texture_rect(_art,Rect2(0,0,404,430),false)
	for i in owned.size():
		if i>=SOCKETS.size(): break
		if owned[i]==selected:
			draw_circle(SOCKETS[i],32,Color("bf8845"),false,2.0,false)
		if owned[i]==equipped:
			draw_circle(SOCKETS[i],29,Color("8f344b"),false,1.5,false)
