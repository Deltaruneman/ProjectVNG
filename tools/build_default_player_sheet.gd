extends SceneTree
## Deterministic tier1 adaptation: Quan's approved reference palette + weapon-free motion template.
const REF := "res://art_work/player_fire_preview/ref_tier1_v5_magenta.png"
const TEMPLATE := "res://scenes/dev_preview/sheets/fire_t2_ref_v4_sheet.png"
var palette: Array[Color] = []
var recolor: Dictionary = {}
func nearest(target: Color) -> Color:
	var best := palette[0]
	var distance := INF
	for color in palette:
		var d := Vector3(color.r-target.r,color.g-target.g,color.b-target.b).length_squared()
		if d < distance:
			distance=d
			best=color
	return best
func pixels(source: Image, row: int, view: int) -> Dictionary:
	var remaining: Dictionary = {}
	for y in 64:
		for x in 64:
			var c := source.get_pixel(view*64+x,row*64+y)
			if c.a > 0.5 and c.to_html(false) not in ["ff3d2e","ff8a2a","ffd23a"]:
				remaining[Vector2i(x,y)] = c
	var largest: Dictionary = {}
	while not remaining.is_empty():
		var stack: Array = [remaining.keys()[0]]
		var part: Dictionary = {}
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			if not remaining.has(p): continue
			part[p]=remaining[p]
			remaining.erase(p)
			for dx in [-1,0,1]:
				for dy in [-1,0,1]:
					var q := p+Vector2i(dx,dy)
					if remaining.has(q): stack.append(q)
		if part.size()>largest.size(): largest=part
	var output: Dictionary = {}
	for p: Vector2i in largest:
		var c: Color = largest[p]
		var key := c.to_html(false)
		var skin_zone := (view == 0 and p.x >= 27 and p.x <= 37 and p.y >= 34 and p.y <= 44) or (view == 1 and p.x >= 32 and p.y >= 33 and p.y <= 44) or (p.y >= 45 and p.distance_to(Vector2i(25 if view == 0 else 39, 45)) <= 3.0)
		output[p] = nearest(Color("ffd6a7")) if key == "fff1de" and skin_zone else recolor.get(key,nearest(c))
	return output
func fallen(body: Dictionary, angle: float, bottom: int) -> Dictionary:
	var raw: Dictionary = {}
	var min_x := 999
	var max_x := -999
	var max_y := -999
	for p: Vector2i in body:
		var q := Vector2(p-Vector2i(32,53)).rotated(angle).round()
		var at := Vector2i(q)
		raw[at]=body[p]
		min_x=mini(min_x,at.x)
		max_x=maxi(max_x,at.x)
		max_y=maxi(max_y,at.y)
	var output: Dictionary={}
	for p: Vector2i in raw:
		output[p+Vector2i(32-(min_x+max_x)/2,bottom-max_y)]=raw[p]
	return output
func _init() -> void:
	if not "ArcanaElemental" in OS.get_user_data_dir():
		push_error("Run in an isolated ArcanaElemental test project/private user directory.")
		quit(3)
		return
	var ref:=Image.load_from_file(ProjectSettings.globalize_path(REF))
	ref.resize(192,64,Image.INTERPOLATE_NEAREST)
	for y in 64:
		for x in 192:
			var c:=ref.get_pixel(x,y)
			if c.to_html(false)!="ff00ff" and c not in palette: palette.append(c)
	# Semantic colors keep teal clothing/gray hair rather than choosing red belt colors by RGB distance.
	for pair in [["d4452c","1b5963"],["9c2a28","16434e"],["8c2030","102e3a"],["5c1426","101f2b"],["ff9a6a","26727a"],["fff1de","a8acb3"],["e8d4c4","888c99"],["b08878","626b80"],["8a4a4a","485266"],["ffd24a","bd864d"],["e09a30","9d683c"]]:
		recolor[pair[0]]=nearest(Color(pair[1]))
	var source:=Image.load_from_file(ProjectSettings.globalize_path(TEMPLATE))
	var sheet:=Image.create(256,2432,false,Image.FORMAT_RGBA8)
	var contact:=Image.create(64*18,64*8,false,Image.FORMAT_RGBA8)
	contact.fill(Color("303345"))
	var cells: Dictionary={}
	var margin_ok:=true
	var soles_ok:=true
	for row in 38:
		for view in 3:
			var body: Dictionary
			if row in [24,25,26,35,36,37]:
				var index: int = [24,25,26,35,36,37].find(row)
				body=fallen(pixels(source,6,view),[0.08,0.4,1.0,PI/2,PI/2,PI/2][index],[53,53,53,51,53,53][index])
			else:
				body=pixels(source,6 if row==7 else row,view)
			var bottom:=-1
			for p: Vector2i in body:
				if p.x<2 or p.x>61 or p.y<2 or p.y>61:
					margin_ok=false
					continue
				sheet.set_pixel(view*64+p.x,row*64+p.y,body[p])
				bottom=maxi(bottom,p.y)
			if row in [0,1,2,3,4,5,31,32,33,34] and bottom!=53: soles_ok=false
			cells[Vector2i(row,view)]=body
	var groups: Array=[[4,31,32,5,33,34],[0,1,2,3],[6,7,8],[9,10,27,28,29,30],[11,12,13,14],[15,16,17,18,19],[20,21,22,23],[24,25,26,35,36,37]]
	for group in groups.size():
		for index in groups[group].size():
			for view in 3:
				contact.blit_rect(sheet,Rect2i(view*64,groups[group][index]*64,64,64),Vector2i(index*192+view*64,group*64))
	var metrics:Dictionary={"palette_colors":palette.size(),"all_pixels_within_2px_margin":margin_ok,"walk_idle_soles_y53":soles_ok,"frames":114,"cell_size":64,"rows":38,"columns":4,"background":"transparent","reference":REF,"motion_template":TEMPLATE}
	var comparisons:Array=[]
	for rows in [[0,1,2,3],[4,31,32,5,33,34],[11,12,13,14]]:
		for view in 3:
			var differences:Array=[]
			for index in rows.size():
				var a:Dictionary=cells[Vector2i(rows[index],view)]
				var b:Dictionary=cells[Vector2i(rows[(index+1)%rows.size()],view)]
				var keys:Dictionary=a.duplicate()
				keys.merge(b)
				var changed:=0
				for p:Vector2i in keys:
					if a.get(p)!=b.get(p):changed+=1
				differences.append(changed)
			comparisons.append({"rows":rows,"view":view,"changed_pixels_including_wrap":differences})
	metrics["adjacent_frames"]=comparisons
	sheet.save_png("user://default_tier1_v2.png")
	contact.resize(contact.get_width()*2,contact.get_height()*2,Image.INTERPOLATE_NEAREST)
	contact.save_png("user://default-tier1-contact-v2.png")
	var out:=FileAccess.open("user://default-tier1-metrics-v2.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(metrics,"  "))
	print(JSON.stringify(metrics))
	quit(0 if margin_ok and soles_ok else 1)