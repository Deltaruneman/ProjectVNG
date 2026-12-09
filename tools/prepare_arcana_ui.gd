extends SceneTree
## Deterministic preparation of approved UI sheets; never runs on project startup.
## Invoke with --script and -- <absolute assets/ui/arcana directory>.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path():
		push_error("Pass the absolute Arcana UI asset directory.")
		quit(2)
		return
	var folder := args[0]
	var panel := Image.load_from_file(folder.path_join("source/panel.png"))
	var buttons := Image.load_from_file(folder.path_join("source/buttons.png"))
	var tabs := Image.load_from_file(folder.path_join("source/tabs.png"))
	var icons := Image.load_from_file(folder.path_join("source/icons.png"))
	write_slice(panel, Rect2i(30,50,1390,980), Vector2i(480,338), folder.path_join("panel.png"))
	var names := ["normal","hover","pressed","disabled"]
	var button_rows := [Rect2i(30,76,1160,250),Rect2i(25,375,1170,260),Rect2i(30,688,1160,245),Rect2i(30,990,1160,250)]
	for index in 4:
		write_slice(buttons, button_rows[index], Vector2i(320,68), folder.path_join("button-"+names[index]+".png"))
	var tab_rows := [Rect2i(350,8,1480,225),Rect2i(350,245,1480,240),Rect2i(350,490,1480,234)]
	for index in 3:
		write_slice(tabs,tab_rows[index],Vector2i(320,48),folder.path_join("tab-"+["inactive","active","hover"][index]+".png"))
	var icon_names := ["inventory","book","combat","shield","potion","gold","settings","trophy","map","craft","celestial","exit"]
	for index in 12:
		var source := icons.get_region(Rect2i((index % 4)*362,(index / 4)*362,362,362))
		var used := source.get_used_rect()
		var art := source.get_region(used)
		var factor := 60.0 / maxf(art.get_width(),art.get_height())
		art.resize(maxi(1,roundi(art.get_width()*factor)),maxi(1,roundi(art.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
		var target := Image.create(64,64,false,Image.FORMAT_RGBA8)
		target.blit_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),(Vector2i(64,64)-art.get_size())/2)
		assert(target.save_png(folder.path_join("icon-"+icon_names[index]+".png")) == OK)
	# A quiet body frame reuses the approved panel's lower border and corners.
	var frame := Image.load_from_file(folder.path_join("panel.png"))
	var body := frame.get_region(Rect2i(0,90,480,248))
	var top := frame.get_region(Rect2i(0,320,480,18))
	top.flip_y()
	body.blit_rect(top,Rect2i(0,0,480,18),Vector2i.ZERO)
	assert(body.save_png(folder.path_join("panel-body.png")) == OK)
	print("ARCANA_UI_PREPARED 21 slices")
	quit()
func write_slice(sheet: Image, region: Rect2i, size: Vector2i, path: String) -> void:
	var image := sheet.get_region(region)
	image.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
	assert(image.save_png(path) == OK)
