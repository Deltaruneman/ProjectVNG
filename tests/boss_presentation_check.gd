extends "res://tests/basement_fixture_helpers.gd"
const CATALOG := preload("res://scripts/boss_catalog.gd")
var observations: Array = []
func run() -> void:
	if not "BossN199" in OS.get_user_data_dir() and not "ArcanaMentorN210" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	root.get_node("SaveSystem").save_path = "user://n199-presentation.json"
	manager.reset()
	await castle_landing()
	manager.flags["castle_b2_sanctum"] = true
	manager.change_stage("res://levels/level_1/castle_b2.tscn","castle_b2_entry",false)
	stage = await loaded("res://levels/level_1/castle_b2.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	var room = stage.get_node("Rooms/Sanctum")
	room._locked_in = true
	stage.player.set_physics_process(false)
	stage.player.invincible = false
	await place(Vector3(54,1.2,15))
	for path in CATALOG.PROFILES:
		await exercise(path,room)
	# Abort while world is paused; no camera/control/pause lease may survive removal.
	var actor = load("res://scenes/enemies/castle/nightborne.tscn").instantiate()
	room.enemies.add_child(actor)
	actor.global_position = Vector3(52,1,12)
	var presenter: Node
	for i in 180:
		presenter = actor.get_node_or_null("BossPresentation")
		if presenter != null and presenter.active: break
		await process_frame
	check(presenter != null and presenter.active and paused,"abort fixture enters real cinematic")
	if presenter == null:
		quit(1)
		return
	var saved = presenter._camera_transform
	actor.queue_free()
	await ticks(4)
	check(not paused and not stage.player.is_talking,"actor removal releases world/control pause")
	check(stage.camera_rig.camera.global_transform.is_equal_approx(saved),"abort restores exact camera transform")
	var file := FileAccess.open("user://n199-presentation-metrics.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(observations,"  "))
	print("N199_PRESENTATION_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func castle_landing() -> void:
	manager.flags["story_castle_first_arrival_seen"] = true
	var path := "res://levels/level_1/castle.tscn"
	manager.change_stage(path, "", false)
	stage = await loaded(path)
	var room := stage.get_node("F2/Rooms/RoomC")
	var boss: CharacterBody3D = room.boss
	var start := boss.global_position
	var velocity := boss.velocity
	await ticks(12)
	check(not paused and not boss.can_process() and boss.has_node("BossPresentation"), "RoomC holds boss before final wave")
	check(boss.global_position == start and boss.velocity == velocity, "disabled Castle boss accumulates no movement")
	var total: int = room.wave_spawner.config.waves.size()
	room.wave_spawner.wave_changed.emit(total, total)
	await ticks(90)
	check(boss.can_process() and boss.is_on_floor() and not boss.is_physics_processing(), "enabled Castle boss lands while intro holds AI")

func exercise(path: String,room: Node) -> void:
	var actor = load(path).instantiate()
	room.enemies.add_child(actor)
	actor.global_position = Vector3(52,1,12)
	if path.ends_with("/chronos.tscn"):
		# The summit owns this encounter instead of the shared BossPresentation.
		await ticks(2)
		check(actor.has_node("BossHUD") and not actor.has_node("BossPresentation") and actor.get_meta("boss_intro_pending", false) and not actor.active, "Chronos waits for the summit encounter")
		actor.queue_free()
		await ticks()
		return
	var label: String = CATALOG.PROFILES[path][0]
	var hp: float = stage.player.health
	var presenter: Node
	for i in 180:
		presenter = actor.get_node_or_null("BossPresentation")
		if presenter != null and presenter.active: break
		await process_frame
	check(presenter != null and presenter.active,label+" real Stage intro starts before AI")
	if presenter == null: actor.queue_free(); await ticks(); return
	var saved = presenter._camera_transform
	var restored_camera := [false]
	presenter.finished.connect(func():restored_camera[0] = stage.camera_rig.camera.global_transform.is_equal_approx(saved),CONNECT_ONE_SHOT)
	var original = actor.anim_player.get_animation(CATALOG.PROFILES[path][1])
	var enabled := []
	for index in original.get_track_count(): enabled.append(original.track_is_enabled(index))
	var count: int = actor.get("attack_count") if "attack_count" in actor else actor.action_index
	var poses := {}
	var focus_checked := false
	var min_distance := 1000.0
	var locked := true
	for i in 1200:
		if presenter.completed: break
		locked = locked and not actor.is_physics_processing() and actor.invincible and paused and stage.player.is_talking and not stage.player.visible
		if presenter._phase == 1:
			poses[str(actor.sprite.frame)+str(actor.sprite.region_rect)+str(actor.sprite.texture)] = true
			min_distance = minf(min_distance,stage.camera_rig.camera.global_position.distance_to(actor.global_position))
			if not focus_checked and presenter.showcase_elapsed > presenter.showcase_length*0.4:
				var camera = stage.camera_rig.camera
				var center = camera.unproject_position(actor.global_position+camera.global_basis.x*presenter._visual_bounds.get_center().x+camera.global_basis.y*presenter._visual_bounds.get_center().y)
				check(center.distance_to(root.get_visible_rect().size*Vector2(0.5,0.43)) < 2.0,label+" camera focuses exact boss center")
				check(camera.fov < presenter._camera_fov and camera.global_position.distance_to(actor.global_position) < saved.origin.distance_to(actor.global_position),label+" visible camera zoom")
				var pose = actor.anim_player.get_animation("boss_showcase/pose")
				var safe := true
				for track in pose.get_track_count():
					if pose.track_get_type(track) != Animation.TYPE_VALUE and pose.track_is_enabled(track): safe = false
				check(safe,label+" visual clone disables methods/audio/gameplay tracks")
				check(presenter._caption.title.text == label and presenter._caption.subtitle.text == "BOSS ENCOUNTER",label+" original Fairy entrance typography")
				check(presenter._caption.band.color.to_html(false) == CATALOG.accent(actor).to_html(false),label+" entrance band uses native boss palette")
				await capture("n199-"+path.get_file().get_basename()+"-intro")
				focus_checked = true
		await process_frame
	actor.set_physics_process(false)
	check(locked and presenter.completed,label+" combat held through entire intro")
	check(presenter.showcase_elapsed >= original.length and poses.size() >= 3,label+" complete native attack frames/time played")
	check(stage.player.health == hp and count == (actor.get("attack_count") if "attack_count" in actor else actor.action_index),label+" showcase causes zero damage/gameplay attacks")
	check(not paused and not stage.player.is_talking and stage.player.visible and not actor.invincible,label+" world/control/vulnerability released")
	check(restored_camera[0],label+" exact camera restored before normal follow resumes")
	check(not actor.anim_player.has_animation_library("boss_showcase"),label+" temporary library removed")
	var unchanged := true
	for index in original.get_track_count(): unchanged = unchanged and original.track_is_enabled(index) == enabled[index]
	check(unchanged,label+" original live impact tracks untouched")
	var hud = actor.get_node("BossHUD")
	hud.refresh()
	check(hud.panel.visible and hud.bar.visible and hud.title.text.begins_with(label),label+" common boss frame/name visible")
	check(hud.bar.value == actor.health and hud.bar.max_value == actor.max_health,label+" common actual HP")
	check(hud.panel.get_theme_stylebox("panel") is StyleBoxEmpty and not hud.amount.visible,label+" original Fairy HP treatment without menu frame/numeric clutter")
	check(hud.bar.material.get_shader_parameter("boss_tint") == CATALOG.accent(actor),label+" HP fill and entrance palette match")
	await RenderingServer.frame_post_draw
	check(rendered_fill_matches(hud.bar,CATALOG.accent(actor)),label+" GPU pixels show boss color while native gold frame remains")
	for size in [Vector2i(1280,720),Vector2i(720,720),Vector2i(720,1280)]:
		root.mode = Window.MODE_WINDOWED
		root.size = size
		await ticks(3)
		var bounds: Rect2 = hud.panel.get_global_rect()
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(bounds) and bounds.position.y >= 40,label+" padded HUD in "+str(size))
		if path.ends_with("demon_slime.tscn"): await capture("n199-hud-"+str(size.x)+"x"+str(size.y))
	await capture("n199-"+path.get_file().get_basename()+"-hud")
	observations.append({"boss":path,"duration":presenter.showcase_elapsed,"native_length":original.length,"poses":poses.size(),"camera_distance":min_distance,"hp_before":hp,"hp_after":stage.player.health})
	actor.queue_free()
	await ticks(4)
	root.size = Vector2i(1280,720)
	stage.camera_rig.snap_to_target()
	await ticks(3)

func rendered_fill_matches(bar: Control,tint: Color) -> bool:
	var picture := root.get_texture().get_image()
	var scale := Vector2(picture.get_size())/root.get_visible_rect().size
	var rect := bar.get_global_rect()
	var matches := 0
	for row in range(3,8):
		for column in range(1,10):
			var point := (rect.position+rect.size*Vector2(float(column)/10,float(row)/10))*scale
			var pixel := picture.get_pixelv(Vector2i(point))
			var hue_gap := absf(pixel.h-tint.h)
			hue_gap = minf(hue_gap,1-hue_gap)
			if hue_gap < 0.06 and pixel.s > 0.2 and pixel.v > 0.2: matches += 1
	return matches > 5


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
