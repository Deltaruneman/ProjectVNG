extends Control
## Shared entrance typography and lavender/dark palette from the original Dark Fairy intro.
var title: Label
var subtitle: Label
var band: Polygon2D
var shadow: Polygon2D
var accent: Polygon2D
func setup(boss_name: String, tint: Color) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow = Polygon2D.new()
	shadow.color = Color(0.012,0.01,0.026,0.90)
	add_child(shadow)
	band = Polygon2D.new()
	band.color = Color(tint.r,tint.g,tint.b,0.96)
	add_child(band)
	accent = Polygon2D.new()
	accent.color = tint.lightened(0.7)
	add_child(accent)
	subtitle = Label.new()
	subtitle.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	subtitle.text = "BOSS ENCOUNTER"
	subtitle.add_theme_color_override("font_color",tint)
	subtitle.add_theme_color_override("font_shadow_color",Color("321d28"))
	subtitle.add_theme_constant_override("shadow_offset_y",1)
	subtitle.add_theme_font_size_override("font_size",11)
	add_child(subtitle)
	title = Label.new()
	title.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	title.text = boss_name
	title.add_theme_color_override("font_color",Color("321d28"))
	title.add_theme_font_size_override("font_size",26)
	add_child(title)
	for label in [title,subtitle]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_layout)
	_layout()
func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	size = viewport
	var y := viewport.y*0.82
	var x := viewport.x
	band.polygon = PackedVector2Array([Vector2(0,y-15),Vector2(x,y-23),Vector2(x,y+20),Vector2(0,y+28)])
	shadow.polygon = PackedVector2Array([Vector2(0,y-20),Vector2(x,y-28),Vector2(x,y+25),Vector2(0,y+33)])
	accent.polygon = PackedVector2Array([Vector2(0,y-15),Vector2(x,y-23),Vector2(x,y-21),Vector2(0,y-13)])
	title.position = Vector2(12,y-20)
	title.size = Vector2(x-24,44)
	var width := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	title.add_theme_font_size_override("font_size",mini(26,int(26*minf(1.0,(x-32)/maxf(1,width)))))
	subtitle.position = Vector2(12,y-45)
	subtitle.size = Vector2(x-24,20)
func set_reveal(weight: float) -> void:
	modulate.a = clampf(weight,0,1)
