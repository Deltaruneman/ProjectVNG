extends RefCounted
## Supplied Aseprite tags: five rows, 288x160 cells, 100ms per frame.
static func build() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	var definitions := {"idle": [0, 6, true], "walk": [1, 12, true], "attack": [2, 15, false], "hurt": [3, 5, false], "death": [4, 22, false]}
	for name: String in definitions:
		var data: Array = definitions[name]
		var animation := Animation.new()
		animation.length = int(data[1]) * 0.1
		animation.loop_mode = Animation.LOOP_LINEAR if data[2] else Animation.LOOP_NONE
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, "Sprite3D:region_rect")
		animation.value_track_set_update_mode(track, Animation.UPDATE_DISCRETE)
		for index in int(data[1]):
			animation.track_insert_key(track, index * 0.1, Rect2(index * 288, int(data[0]) * 160, 288, 160))
		if name == "attack":
			var method := animation.add_track(Animation.TYPE_METHOD)
			animation.track_set_path(method, ".")
			animation.track_insert_key(method, 0.76, {"method": &"show_attack_parry_cue", "args": [Vector2(180, 58), 1.0]})
			animation.track_insert_key(method, 1.0, {"method": &"cleave_impact", "args": []})
		library.add_animation(name, animation)
	return library
