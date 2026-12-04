extends Node
## Stage-local, unskippable attack showcase. Only visual animation tracks run.
signal finished
const CATALOG := preload("res://scripts/boss_catalog.gd")
const ART := preload("res://ui/arcana_theme.gd")
var actor: EnemyCharacter
var stage: Stage
var player: Player
var camera: Camera3D
var active := false
var completed := false
var showcase_elapsed := 0.0
var showcase_length := 0.0
var _phase := 0
var _elapsed := 0.0
var _physics := true
var _invincible := false
var _tree: SceneTree
var _camera_transform: Transform3D
var _camera_fov := 35.0
var _camera_size := 5.0
var _focus: Transform3D
var _rig_mode: Node.ProcessMode
var _saved_animation := ""
var _saved_position := 0.0
var _saved_playing := false
var _library: AnimationLibrary
var _overlay: CanvasLayer
var _caption: Label
var _story_wait := false
var _talk_owned := false
var _player_visible := true
var _hidden_huds: Dictionary = {}
var _visual_bounds := Rect2()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	actor = get_parent() as EnemyCharacter
	stage = actor.get_parent() as Stage
	var ancestor := actor.get_parent()
	while ancestor != null and not ancestor is Stage: ancestor = ancestor.get_parent()
	stage = ancestor as Stage
	_tree = get_tree()
	_physics = actor.is_physics_processing()
	_invincible = actor.invincible
	actor.set_physics_process(false)
	actor.invincible = true
	actor.set_meta("boss_intro_pending",true)
func _physics_process(delta: float) -> void:
	# Authored Castle bosses can start above the floor. Hold AI, not their native landing.
	if completed or active or _tree.paused or not is_instance_valid(actor) or actor.health <= 0: return
	if is_instance_valid(stage.player) and stage.player.is_talking: return
	if actor._skill_stun_running or actor.is_skill_frozen(): return
	actor.stop_horizontal()
	actor._update_movement(delta)
func _eligible() -> bool:
	if not is_instance_valid(stage) or not is_instance_valid(stage.player): return false
	player = stage.player
	if player.health <= 0 or player.is_talking or _tree.paused or GameManager.is_changing() or Dialogic.current_timeline != null: return false
	if actor.movement_enabled and not actor.is_on_floor(): return false
	if not actor.is_visible_in_tree() or absf(player.global_position.y-actor.global_position.y) > 2.5: return false
	if is_instance_valid(actor._combat_room):
		if not actor._combat_room._locked_in or not actor.is_player_in_combat_room(player): return false
	elif player.global_position.distance_to(actor.global_position) > 6.5: return false
	# Keep authored Castle dialogue first, including its own temporary processing owner.
	var story_flag: String = {"bringer_of_death.tscn":"story_castle_executioner_intro_seen", "nightborne.tscn":"story_castle_necromancer_intro_seen"}.get(actor.scene_file_path.get_file(), "")
	if stage.has_node("CastleStory") and not story_flag.is_empty() and not GameManager.flags.get(story_flag,false): return false
	return true
func _process(delta: float) -> void:
	if completed or not is_instance_valid(actor): return
	if actor.health <= 0:
		_restore(false)
		return
	if not active:
		if _story_wait or not _eligible(): return
		var story := stage.get_node_or_null("BasementStory")
		if actor.scene_file_path.ends_with("darkfairy.tscn") and story != null and story.wants_boss_story(&"intro"):
			_story_wait = true
			await story.play_boss_story(&"intro")
			_story_wait = false
			return
		_begin()
		return
	if not is_instance_valid(camera) or not is_instance_valid(player) or player.health <= 0 or not actor.is_inside_tree():
		_restore(false)
		return
	_elapsed += delta
	if _phase == 0:
		var weight := smoothstep(0.0,1.0,minf(_elapsed/0.45,1.0))
		camera.global_transform = _camera_transform.interpolate_with(_focus,weight)
		camera.fov = lerpf(_camera_fov,_camera_fov*0.78,weight)
		camera.size = lerpf(_camera_size,_camera_size*0.6,weight)
		if _elapsed >= 0.65:
			_phase = 1
			_elapsed = 0
			actor.anim_player.play("boss_showcase/pose")
			actor.anim_player.advance(0)
	elif _phase == 1:
		showcase_elapsed = minf(_elapsed,showcase_length)
		actor.anim_player.seek(minf(showcase_elapsed,showcase_length-0.00001),true)
		if _elapsed >= showcase_length:
			_phase = 2
			_elapsed = 0
	else:
		var weight := smoothstep(0.0,1.0,minf(_elapsed/0.45,1.0))
		camera.global_transform = _focus.interpolate_with(_camera_transform,weight)
		camera.fov = lerpf(_camera_fov*0.78,_camera_fov,weight)
		camera.size = lerpf(_camera_size*0.6,_camera_size,weight)
		if _elapsed >= 0.45: _restore(true)
func _begin() -> void:
	camera = get_viewport().get_camera_3d()
	if camera == null: return
	var profile := CATALOG.profile(actor)
	var animation := actor.anim_player.get_animation(str(profile[1]))
	if animation == null:
		push_error("Boss showcase missing native attack: " + actor.scene_file_path)
		_restore(false)
		return
	var pose := animation.duplicate(true) as Animation
	pose.loop_mode = Animation.LOOP_NONE
	for track in pose.get_track_count():
		if pose.track_get_type(track) != Animation.TYPE_VALUE:
			pose.track_set_enabled(track,false)
	_library = AnimationLibrary.new()
	_library.add_animation("pose",pose)
	actor.anim_player.add_animation_library("boss_showcase",_library)
	_saved_animation = actor.anim_player.current_animation
	_saved_position = actor.anim_player.current_animation_position if not _saved_animation.is_empty() else 0.0
	_saved_playing = actor.anim_player.is_playing()
	actor.anim_player.pause()
	showcase_length = animation.length
	_camera_transform = camera.global_transform
	_camera_fov = camera.fov
	_camera_size = camera.size
	_rig_mode = stage.camera_rig.process_mode
	stage.camera_rig.process_mode = Node.PROCESS_MODE_DISABLED
	_visual_bounds = _measure_attack()
	var center := actor.global_position + camera.global_basis.x * _visual_bounds.get_center().x + camera.global_basis.y * _visual_bounds.get_center().y
	var viewport := get_viewport().get_visible_rect().size
	var half_fov := deg_to_rad(_camera_fov*0.78)*0.5
	var aspect := viewport.x/viewport.y
	var distance := maxf(_visual_bounds.size.y/(2*tan(half_fov)*0.60),_visual_bounds.size.x/(2*tan(half_fov)*aspect*0.82))
	distance = maxf(distance,6.5)
	center -= camera.global_basis.y*distance*tan(half_fov)*0.14
	_focus = Transform3D(camera.global_basis,center+camera.global_basis.z.normalized()*distance)
	# Keep the actual stage HUDs out of the boss showcase, restoring their own visibility after it.
	for hud in stage.find_children("*","CanvasLayer",true,false):
		_hidden_huds[hud] = hud.visible
		hud.visible = false
	_overlay = CanvasLayer.new()
	_overlay.layer = 90
	add_child(_overlay)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size",14)
	_caption.add_theme_color_override("font_color",ART.GOLD)
	_caption.add_theme_color_override("font_shadow_color",Color.BLACK)
	_caption.add_theme_constant_override("shadow_offset_x",1)
	_caption.add_theme_constant_override("shadow_offset_y",1)
	_caption.text = str(profile[0]) + "\nChuẩn bị giao chiến"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ribbon := Panel.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_theme_stylebox_override("panel",ART.skin("panel-body",6))
	_overlay.add_child(ribbon)
	ribbon.position = Vector2(viewport.x*0.16,viewport.y*0.82-4)
	ribbon.size = Vector2(viewport.x*0.68,48)
	_overlay.add_child(_caption)
	_caption.position = Vector2(8,viewport.y*0.82)
	_caption.size = Vector2(viewport.x-16,42)
	_player_visible = player.visible
	player.hide()
	player.start_talk()
	_talk_owned = true
	active = true
	_tree.paused = true
func _restore(success: bool) -> void:
	if completed: return
	completed = true
	if active:
		if is_instance_valid(camera):
			camera.global_transform = _camera_transform
			camera.fov = _camera_fov
			camera.size = _camera_size
		if is_instance_valid(stage) and is_instance_valid(stage.camera_rig): stage.camera_rig.process_mode = _rig_mode
		for hud in _hidden_huds:
			if is_instance_valid(hud): hud.visible = _hidden_huds[hud]
		_hidden_huds.clear()
		if is_instance_valid(player): player.visible = _player_visible
		if _talk_owned and is_instance_valid(player): player.finish_talk()
		_tree.paused = false
	if is_instance_valid(actor):
		if _library != null:
			actor.anim_player.stop()
			actor.anim_player.remove_animation_library("boss_showcase")
			if not _saved_animation.is_empty():
				actor.anim_player.play(_saved_animation)
				actor.anim_player.seek(_saved_position,true)
				if not _saved_playing: actor.anim_player.pause()
		if success and "intro_seen" in actor: actor.set("intro_seen",true)
		actor.invincible = _invincible
		actor.set_physics_process(_physics)
		actor.set_meta("boss_intro_pending",false)
	if is_instance_valid(_overlay): _overlay.queue_free()
	active = false
	finished.emit()
func _exit_tree() -> void: _restore(false)

func _measure_attack() -> Rect2:
	# Measure opaque pixels across the full native attack, including changed sheets/frames.
	# The sprite's atlas padding is not the body, and offset/pivot must follow the billboard plane.
	var bounds := Rect2()
	var images := {}
	var sprite := actor.sprite
	actor.anim_player.play("boss_showcase/pose")
	actor.anim_player.pause()
	for step in int(ceil(showcase_length*30))+1:
		actor.anim_player.seek(minf(float(step)/30.0,showcase_length-0.00001),true)
		var texture := sprite.texture
		if texture == null: continue
		if not images.has(texture): images[texture] = texture.get_image()
		var cell := Rect2i(sprite.region_rect) if sprite.region_enabled else Rect2i(Vector2i(sprite.frame_coords)*Vector2i(texture.get_size()/Vector2(sprite.hframes,sprite.vframes)),Vector2i(texture.get_size()/Vector2(sprite.hframes,sprite.vframes)))
		var used: Rect2i = images[texture].get_region(cell).get_used_rect()
		if not used.has_area(): continue
		var pixel_scale := sprite.pixel_size*Vector2(sprite.global_basis.get_scale().x,sprite.global_basis.get_scale().y)
		var left := float(used.position.x)-float(cell.size.x)*0.5+sprite.offset.x
		if sprite.flip_h: left = -left-used.size.x
		var bottom := float(cell.size.y)*0.5-float(used.end.y)+sprite.offset.y
		var offset := sprite.global_position-actor.global_position
		var rectangle := Rect2(Vector2(left,bottom)*pixel_scale+Vector2(offset.dot(camera.global_basis.x),offset.dot(camera.global_basis.y)),Vector2(used.size)*pixel_scale)
		bounds = rectangle if not bounds.has_area() else bounds.merge(rectangle)
	actor.anim_player.stop()
	if not _saved_animation.is_empty():
		actor.anim_player.play(_saved_animation)
		actor.anim_player.seek(_saved_position,true)
		actor.anim_player.pause()
	return bounds.grow(0.15) if bounds.has_area() else Rect2(-2,0,4,4)
