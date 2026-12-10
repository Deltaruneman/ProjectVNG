extends RefCounted
## Native sheet layout: Bringer140x93/8columns, NightBorne80x80/23columns.
static func build(bringer: bool) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	var definitions := {"idle":[0,8,0.12,true],"walk":[8,8,0.10,true],"attack":[16,10,0.10,false],"hurt":[26,3,0.13,false],"death":[29,10,0.12,false],"cast":[39,9,0.12,false]} if bringer else {"idle":[0,9,0.12,true],"walk":[23,6,0.10,true],"attack":[46,12,0.09,false],"hurt":[69,5,0.09,false],"death":[92,23,0.09,false],"cast":[46,12,0.09,false]}
	var columns := 8 if bringer else 23
	var tile := Vector2(140,93) if bringer else Vector2(80,80)
	for name: String in definitions:
		var data: Array = definitions[name]
		var animation := Animation.new()
		animation.length = float(data[1]) * float(data[2])
		animation.loop_mode = Animation.LOOP_LINEAR if bool(data[3]) else Animation.LOOP_NONE
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, "Sprite3D:region_rect")
		animation.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		for index in int(data[1]):
			var frame := int(data[0]) + index
			animation.track_insert_key(track, float(index)*float(data[2]), Rect2(Vector2(frame % columns, frame / columns)*tile,tile))
		if name in ["attack","cast"]:
			var impact := animation.add_track(Animation.TYPE_METHOD)
			animation.track_set_path(impact,".")
			var times: Array = [0.50] if bringer else [0.72]
			if name == "cast": times = [0.72] if bringer else [0.72,0.81,0.90]
			if name == "attack" or not bringer:
				var first_hit := float(times[0])
				var weapon_pixel := Vector2(122, 27) if bringer else Vector2(31, 25)
				animation.track_insert_key(impact, first_hit - 0.24, {"method": &"show_attack_parry_cue", "args": [weapon_pixel, first_hit]})
			for i in times.size():
				animation.track_insert_key(impact, float(times[i]), {"method":&"impact", "args":[i]})
		library.add_animation(name,animation)
	return library
