extends RefCounted
## Supplied Aseprite tags: five rows, 288x160 cells, 100ms per frame.
## Extended with dedicated skill clips (flame_leap, magma_breath, inferno_slam).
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

	# Skill 1: Blazing Leap Slam — crouch, spring into the air, and slam down!
	var leap := Animation.new()
	leap.length = 1.25
	var leap_frames: Array = [
		[1, 0], [1, 1], [2, 1], [2, 2], [2, 3], [2, 4],
		[2, 7], [2, 8], [2, 9], [2, 10], [2, 11], [2, 12], [2, 13], [2, 14]
	]
	var lt := leap.add_track(Animation.TYPE_VALUE)
	leap.track_set_path(lt, "Sprite3D:region_rect")
	leap.value_track_set_update_mode(lt, Animation.UPDATE_DISCRETE)
	for i in leap_frames.size():
		leap.track_insert_key(lt, float(i) * 0.088, Rect2(int(leap_frames[i][1]) * 288, int(leap_frames[i][0]) * 160, 288, 160))
	var lm := leap.add_track(Animation.TYPE_METHOD)
	leap.track_set_path(lm, ".")
	leap.track_insert_key(lm, 0.52, {"method": &"show_attack_parry_cue", "args": [Vector2(172, 62), 0.72]})
	leap.track_insert_key(lm, 0.72, {"method": &"leap_impact", "args": []})
	library.add_animation("flame_leap", leap)

	# Skill 2: Magma Fireball Fan — rear back and unleash molten fireballs!
	var breath := Animation.new()
	breath.length = 1.10
	var breath_frames: Array = [
		[2, 0], [2, 1], [2, 2], [2, 3], [2, 4], [2, 5],
		[2, 9], [2, 10], [2, 11], [2, 12], [2, 13], [2, 14]
	]
	var bt := breath.add_track(Animation.TYPE_VALUE)
	breath.track_set_path(bt, "Sprite3D:region_rect")
	breath.value_track_set_update_mode(bt, Animation.UPDATE_DISCRETE)
	for i in breath_frames.size():
		breath.track_insert_key(bt, float(i) * 0.09, Rect2(int(breath_frames[i][1]) * 288, int(breath_frames[i][0]) * 160, 288, 160))
	var bm := breath.add_track(Animation.TYPE_METHOD)
	breath.track_set_path(bm, ".")
	breath.track_insert_key(bm, 0.56, {"method": &"breath_impact", "args": []})
	library.add_animation("magma_breath", breath)

	# Skill 3: Inferno Ring Eruption — overhead slam triggering volcanic pillars!
	var inferno := Animation.new()
	inferno.length = 1.35
	var inf_frames: Array = [
		[2, 0], [2, 1], [2, 2], [2, 3], [2, 4], [2, 5], [2, 6],
		[2, 7], [2, 8], [2, 9], [2, 10], [2, 11], [2, 12], [2, 13], [2, 14]
	]
	var it := inferno.add_track(Animation.TYPE_VALUE)
	inferno.track_set_path(it, "Sprite3D:region_rect")
	inferno.value_track_set_update_mode(it, Animation.UPDATE_DISCRETE)
	for i in inf_frames.size():
		inferno.track_insert_key(it, float(i) * 0.09, Rect2(int(inf_frames[i][1]) * 288, int(inf_frames[i][0]) * 160, 288, 160))
	var im := inferno.add_track(Animation.TYPE_METHOD)
	inferno.track_set_path(im, ".")
	inferno.track_insert_key(im, 0.62, {"method": &"show_attack_parry_cue", "args": [Vector2(180, 58), 0.82]})
	inferno.track_insert_key(im, 0.82, {"method": &"eruption_impact", "args": []})
	library.add_animation("inferno_slam", inferno)

	return library
