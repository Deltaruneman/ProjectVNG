extends RefCounted
## Each row has standing, two steps, ready, backswing, arc, impact and hurt.
## Atlas clips are per silhouette to keep neighbouring weapons out of frame.
const BODY := preload("clockwork.png")
const STRIKE := preload("strikes.png")
const ROWS := {
	"warrior": [Rect2(20,0,280,281), Rect2(317,0,300,279), Rect2(637,0,299,279), Rect2(945,0,300,282),
		Rect2(25,41,267,257), Rect2(339,0,291,297), Rect2(634,28,321,268), Rect2(963,94,283,200)],
	"mage": [Rect2(22,320,277,286), Rect2(323,314,293,292), Rect2(640,321,299,286), Rect2(949,300,294,311),
		Rect2(18,320,238,287), Rect2(310,312,296,295), Rect2(607,346,342,261), Rect2(968,381,286,226)],
	"solar": [Rect2(23,616,281,295), Rect2(313,620,297,286), Rect2(637,622,290,285), Rect2(937,623,287,286),
		Rect2(12,644,252,251), Rect2(313,633,296,262), Rect2(607,655,353,240), Rect2(965,686,272,209)],
	"lunar": [Rect2(14,945,289,281), Rect2(310,944,299,282), Rect2(631,944,308,282), Rect2(940,922,305,305),
		Rect2(19,937,259,276), Rect2(319,919,271,295), Rect2(588,993,365,224), Rect2(956,1001,298,216)]
}
const PIXELS := {"warrior":0.0079, "mage":0.0076, "solar":0.0078, "lunar":0.00765}


static func install(sprite: Sprite3D, animator: AnimationPlayer, role: String) -> void:
	var art: Array[AtlasTexture] = []
	for rect: Rect2 in ROWS[role]:
		var frame := AtlasTexture.new()
		frame.atlas = BODY if art.size() < 4 else STRIKE
		frame.region = rect
		frame.filter_clip = true
		art.append(frame)
	sprite.region_enabled = false
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.position = Vector3.ZERO
	sprite.texture = art[0]
	sprite.pixel_size = PIXELS[role]
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(0, art[0].get_height() * 0.5)
	var library := AnimationLibrary.new()
	# Preserve each original clip's method tracks (parry cue, damage), speed,
	# loop settings and duration. Never mutate a shared Basement animation.
	for clip in animator.get_animation_list():
		var anim := animator.get_animation(clip).duplicate() as Animation
		var contact := anim.length * 0.62
		for i in range(anim.get_track_count()-1, -1, -1):
			if anim.track_get_type(i) == Animation.TYPE_METHOD:
				for k in anim.track_get_key_count(i):
					if anim.method_track_get_name(i,k) in [&"attack", &"heavy_attack_impact"]:
						contact = anim.track_get_key_time(i,k)
			elif str(anim.track_get_path(i)).begins_with("Sprite3D:"):
				anim.remove_track(i)
		var frames := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(frames, "Sprite3D:texture")
		anim.value_track_set_update_mode(frames, Animation.UPDATE_DISCRETE)
		var anchor := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(anchor, "Sprite3D:offset")
		anim.value_track_set_update_mode(anchor, Animation.UPDATE_DISCRETE)
		var lift := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(lift, "Sprite3D:position:y")
		var keys: Array
		match clip:
			&"walk": keys = [[0,1,0],[0.25,0,0.08],[0.5,2,0],[0.75,0,0.08],[1,1,0]]
			&"hurt": keys = [[0,7,0],[0.58,7,0.11],[0.86,0,0],[1,0,0]]
			&"death": keys = [[0,0,0],[0.12,7,0.08],[0.55,7,0],[1,7,-0.19]]
			&"attack", &"attack2", &"heavy_attack":
				var hit := contact/anim.length
				keys = [[0,3,0],[hit*0.5,4,0.08],[hit*0.85,5,0.14],[hit,6,0],[lerpf(hit,1.0,0.62),3,0],[1,0,0]]
			_: keys = [[0,0,0],[0.5,0,0.11 if role in ["mage","solar"] else 0.048],[1,0,0]]
		for key in keys:
			var time: float = key[0]*anim.length
			var image := art[int(key[1])]
			anim.track_insert_key(frames,time,image)
			anim.track_insert_key(anchor,time,Vector2(0,image.get_height()*0.5))
			anim.track_insert_key(lift,time,key[2])
		library.add_animation(clip,anim)
	animator.stop()
	animator.remove_animation_library("")
	animator.add_animation_library("",library)
