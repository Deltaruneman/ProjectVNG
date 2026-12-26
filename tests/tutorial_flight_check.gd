extends "res://tests/tutorial_comfort_check.gd"
## Run with --script in a disposable TutorialComfort project.

func run() -> void:
	if not "TutorialComfort" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.size = Vector2i(1152,648)
	root.get_node("SaveSystem").save_path = "user://flight-test.json"
	manager.reset()
	manager.flags["story_possession"] = true
	manager.flags["story_basement_practice"] = true
	await boot()
	await ticks(60)
	var sprite := guide.get_node("FlyingBook") as AnimatedSprite3D
	check(sprite.is_visible_in_tree() and sprite.animation == "flap", "guide opens and hovers")
	var near := 100.0
	var far := -100.0
	var poses := {}
	for i in 52:
		var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
		if not poses.has(texture.region.position) and texture.region.position == Vector2(640, 0):
			await capture("folded")
		if not poses.has(texture.region.position) and texture.region.position == Vector2(960, 232):
			await capture("spread")
		poses[texture.region.position] = true
		near = minf(near, sprite.position.y)
		far = maxf(far, sprite.position.y)
		await ticks(1)
	check(poses.size() == 6 and far - near > 0.23, "six hinge angles lift the spine")
	lesson.step = lesson.Lesson.MELEE
	await place(Vector3(11,1,13))
	await idle()
	await ticks(15)
	check(lesson._hud._hint.text.contains("Tiến"), "out of range hint")
	Input.action_press("attack")
	await ticks(12)
	Input.action_release("attack")
	await ticks(65)
	check(lesson._hits == 0, "out of range casts do not count")
	await place(Vector3(16.5,1,13))
	await idle()
	await ticks(20)
	await capture("book-flight")
	var dummy = lesson._dummy
	dummy.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 1.0, actor)
	await ticks(10)
	check(lesson._hits == 0, "non-basic dummy damage ignored")
	Input.action_press("attack")
	await ticks(5)
	Input.action_release("attack")
	await ticks(55)
	check(lesson._hits == 1 and lesson.step == 2, "one ranged hit")
	await capture("book-hit")
	await boot()
	check(lesson._hits == 1 and lesson.step == 2, "partial progress restored")
	await place(Vector3(16.5,1,13))
	await idle()
	Input.action_press("attack")
	await ticks(6)
	Input.action_release("attack")
	await ticks(85)
	check(lesson.step == 3 and lesson._hits == 2, "second shot unlocks dash")
	await click(lesson._hud._collapse)
	check(lesson._hud._reopen.is_visible_in_tree() and lesson._hud._skip.is_visible_in_tree(), "skip available collapsed")
	await click(lesson._hud._skip)
	await ticks(12)
	await check_done("in-play skip")
	manager.flags.erase("bsm1_room1")
	manager.flags["b1_practice_v2"] = {"step":0}
	await boot()
	lesson.step = lesson.Lesson.MELEE
	await place(Vector3(16.5,1,13))
	await idle()
	Input.action_press("attack")
	await ticks(6)
	check(actor.fsm.current_state == actor.fsm.states.attack and lesson._hud._skip.is_visible_in_tree(), "skip during attack")
	await click(lesson._hud._skip)
	Input.action_release("attack")
	await ticks(60)
	await check_done("mid-attack skip")
	manager.flags.erase("bsm1_room1")
	manager.flags["b1_practice_v2"] = {"step":0}
	await boot()
	var inventory := root.get_node("InventoryMenu")
	inventory.open_menu("equipment")
	await ticks(26)
	check(inventory.is_open and paused and lesson._hud._skip.is_visible_in_tree(), "inventory skip visible")
	await capture("inventory-skip")
	await click(lesson._hud._skip)
	await ticks(45)
	check(not paused and not inventory.is_open, "inventory skip closes native menu")
	await check_done("inventory skip")
	manager.flags.erase("bsm1_room1")
	manager.flags["b1_practice_v2"] = {"step":0}
	await boot()
	lesson.step = lesson.Lesson.SECRET
	await place(Vector3(35,1,13))
	await idle()
	actor.face_movement(Vector3.RIGHT)
	var wall = stage.get_node("B1/HiddenGate_B1_5")
	Input.action_press("attack")
	for i in 220:
		await ticks(1)
		if manager.flags.get("b1_secret_wall_broken",false): break
	Input.action_release("attack")
	await ticks(45)
	check(wall.hits >= wall.hits_required and manager.flags.get("b1_secret_wall_broken",false), "native basic attacks open secret wall")
	await click(lesson._hud._skip)
	await ticks(10)
	await check_done("active objective skip")
	print("FLIGHT RESULT ", checks - failures, "/", checks)
	quit(1 if failures else 0)
