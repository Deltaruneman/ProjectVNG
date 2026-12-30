extends "res://tests/basement_fixture_helpers.gd"

## Rendered checks on a disposable copy named ArcanaCombat15.
const PATH := "res://levels/level_1/basement_1.tscn"
const KEY := "chest_loot:basement_b1_practice"
var lesson: Node
var actor: Node

func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaCombat15"):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://tf15-combat.json"
	manager.reset()
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro"]:
		manager.flags[flag] = true
	manager.change_stage(PATH, "f1_start", false)
	stage = await loaded(PATH)
	if not is_instance_valid(stage): return
	actor = stage.player
	lesson = stage.get_node("B1/Onboarding")
	stage.get_node("BasementStory").set_process(false)
	var mentor := stage.get_node_or_null("MentorGuide")
	if mentor: mentor._automatic_dialogue = false
	await ticks(25)
	check(lesson.step == 0 and lesson._goal.visible and lesson._trail.visible, "movement marker")
	await place(lesson.get_node("WalkTarget").global_position + Vector3.LEFT * 2)
	Input.action_press("right")
	await until(func(): return lesson.step == 2, 90)
	Input.action_release("right")
	check(lesson.step == 2, "native movement reaches marker")
	await place(lesson._dummy.global_position + Vector3.LEFT * 3)
	actor.face_movement(Vector3.RIGHT)
	Input.action_press("attack")
	await until(func(): return lesson._hits == 2, 160)
	Input.action_release("attack")
	await until(func(): return lesson.step == 5, 130)
	check(lesson.step == 5 and lesson._hits == 2, "two real basic hits")
	check(lesson._hud._spotlight.visible and not lesson._hud._action_arrow.visible, "Book tutorial isolates T without the arrow")
	await capture("tutorial-book-spotlight")
	var tree: Node = actor.get_node("Hud/SkillTreeLayer/SkillTree")
	await key(KEY_T, 2)
	await until(func(): return tree._guided_tutorial_active, 180)
	check(tree._guided_tutorial_active and not lesson._hud._skip.visible
		and not tree._tutorial_overlay.has_node("SkipTutorial"), "guided steps offer no skip button")
	lesson.skip_tutorial()
	await key(KEY_ESCAPE, 2)
	check(lesson.step == 5 and tree._is_open and tree._guided_tutorial_active, "skip and Esc cannot bypass the open guided lesson")
	await capture("tutorial-book-steps")
	var wind_form: Control
	for node in tree._active_graph._nodes:
		if node.title_text == "Phong" and node.action_label == "CHỌN NGUYÊN TỐ":
			wind_form = node
			break
	if wind_form == null:
		check(false, "Wind form is present")
		quit(1)
		return
	tree._on_skill_node_activated(wind_form)
	await ticks(2)
	tree._confirm_button.pressed.emit()
	await until(func(): return tree._guided_tutorial_step == "choose_skill", 120)
	var first_spell: Control = tree._guided_target()
	if first_spell == null:
		check(false, "Wind Z skill is present")
		quit(1)
		return
	tree._on_skill_node_activated(first_spell)
	await ticks(2)
	tree._confirm_button.pressed.emit()
	await until(func(): return tree.is_guided_upgrade_tutorial_complete(), 120)
	check(tree.is_guided_upgrade_tutorial_complete(), "real Book controls complete the guided upgrade")
	tree.set_open(false)
	await until(func(): return is_instance_valid(lesson._sample) and not lesson._intro_active, 550)
	check(is_instance_valid(lesson._sample) and lesson.step == 6, "one live swordsman and Z cue")
	if not is_instance_valid(lesson._sample):
		quit(1)
		return
	var sample: Node = lesson._sample
	var old_hp: float = sample.health
	check(old_hp >= 60.0, "training buffer survives normal phase initialization")
	await place(sample.global_position + Vector3.LEFT * 2.25)
	var cursor: Vector2 = stage.camera_rig.camera.unproject_position(sample.global_position + Vector3.UP * 0.65)
	Input.warp_mouse(cursor)
	stage.camera_rig.set_touch_aim_screen_point(cursor)
	actor.face_movement(Vector3.RIGHT)
	await capture("15B-skill")
	await key(KEY_Z, 16)
	await until(func(): return lesson.step == 4, 130)
	check(lesson.step == 4 and sample.health < old_hp, "Z damages the live swordsman")
	if lesson.step != 4:
		quit(1)
		return
	await until(func(): return lesson._guard_slowed, 540)
	check(lesson._guard_slowed and sample.anim_player.is_playing(), "swordsman keeps playing the attack at reduced speed")
	if not lesson._guard_slowed:
		quit(1)
		return
	await capture("15B-guard")
	check(lesson._hud._cue != null and lesson._binding("defend", false).contains("L")
		and lesson._binding("defend", false).contains("Chuột phải"), "guard cue names L and right mouse")
	var position_before: Vector3 = actor.global_position
	var animation_before: float = sample.anim_player.current_animation_position
	Input.action_press("left")
	await ticks(7)
	Input.action_release("left")
	check(actor.global_position.distance_to(position_before) < 0.05, "walking input cannot escape the committed swing")
	check(sample.anim_player.current_animation_position > animation_before, "animation advances while movement is suspended")
	var hp: float = actor.health
	if "--held-guard" in OS.get_cmdline_user_args():
		var mana: float = actor.stamina
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_RIGHT
		press.pressed = true
		Input.parse_input_event(press)
		await until(func(): return lesson.step == 8, 160)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_RIGHT
		Input.parse_input_event(release)
		check(lesson.step == 8 and actor.stamina < mana and actor.health < hp and actor.health > 0.0,
			"holding right mouse blocks with normal mana cost and reduced damage")
	else:
		await until(func(): return (lesson._guard_contact - sample.anim_player.current_animation_position) / sample.anim_player.speed_scale <= 0.14, 140)
		await key(KEY_L, 18)
		await until(func(): return lesson.step == 8, 60)
		check(lesson.step == 8 and actor.health == hp, "L perfect guard consumes no HP")
	check(actor.movement_enabled, "movement returns after the impact")
	if lesson.step != 8:
		quit(1)
		return
	var defeated_at: Vector3 = sample.global_position
	sample.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0, actor)
	await until(func(): return is_instance_valid(lesson._chest), 240)
	check(is_instance_valid(lesson._chest) and lesson.step == 14 and not lesson._gate.is_open, "defeat produces one reward chest")
	if not is_instance_valid(lesson._chest):
		quit(1)
		return
	var chest_at: Vector3 = lesson._chest.global_position
	check(Vector2(chest_at.x, chest_at.z).distance_to(Vector2(defeated_at.x, defeated_at.z)) < 0.05,
		"tutorial chest spawns where the swordsman died")
	await place(lesson._chest.global_position + Vector3.BACK * 0.8)
	await press_f()
	await until(func(): return not get_nodes_in_group("chest_drops").is_empty(), 100)
	var drops := get_nodes_in_group("chest_drops")
	check(not drops.is_empty() and is_equal_approx(drops[0].attraction_delay, 0.65), "practice potion uses the normal chest homing delay")
	await until(func(): return lesson.step == 13, 250)
	var state: Dictionary = manager.flags.get(KEY, {})
	check(lesson.step == 13 and state.get("items", []).size() == 1 and state.get("claimed", []).size() == 1 and state.get("gold_coins", -1) == 0, "F opens chest and one potion is collected")
	check(lesson._hud._spotlight.visible and not lesson._hud._action_arrow.visible, "inventory tutorial isolates B without the arrow")
	var receipts := actor.get_node("Hud/ChestReceipts")
	var chest_receipt := receipts.get_child(0) as Control
	await ticks(56)
	check(is_instance_valid(chest_receipt) and chest_receipt.modulate.a > 0.95, "chest receipt is still fully readable after about one second")
	var shown: Vector4 = lesson._hud._spotlight.material.get_shader_parameter("readable_rect")
	check(shown.z > shown.x and shown.w > shown.y and shown.x > 0.0, "Bag spotlight leaves the right-side receipt lit")
	await capture("15B-inventory")
	await key(KEY_B, 2)
	var needs_heal: bool = actor.health < actor.max_health
	if needs_heal:
		check(lesson.step == 15 and not lesson._gate.is_open, "injured player gets a final recovery step")
	else:
		check(lesson.step == 9 and lesson._gate.is_open and manager.flags.get("bsm1_room1"), "full health skips recovery")
	if root.get_node("InventoryMenu").is_open:
		root.get_node("InventoryMenu").close_menu()
	await until(func(): return not paused, 160)
	if needs_heal:
		await ticks(6)
		var stone := stage.get_node("B1/Checkpoint_start")
		check(lesson._trail.visible and lesson._hud._target_arrow.visible and lesson._goal.global_position.distance_to(stone.global_position) < 0.1, "route to checkpoint")
		await capture("17-recovery")
		await place(stone.global_position + Vector3.BACK * 0.9)
		await ticks(12)
		if actor.health < actor.max_health:
			await press_f()
		await ticks(8)
		check(actor.health == actor.max_health and lesson.step == 9 and lesson._gate.is_open, "checkpoint heals and opens exit")
	for frame in 120:
		if not is_instance_valid(chest_receipt): break
		await ticks(1)
	check(not is_instance_valid(chest_receipt), "extended receipt still dismisses")
	await exercise_shared_receipts()
	check(stage.get_node("RouteGuide").current_target.name == "Main1", "route points to first wave room")
	var room = stage.get_node("B1/Room2")
	actor.invincible = true
	await place(Vector3(17, 1.1, 22))
	Input.action_press("down")
	await until(func(): return actor.global_position.z >= 40.9, 330)
	Input.action_release("down")
	check(actor.global_position.z > 26.0, "native walk crosses the open practice gate")
	# Exercise the approach to the actual encounter separately from the corridor
	# traversal above. Avoid brittle timing around the corridor's breakable props.
	await place(Vector3(54.8, 1.05, 41.0))
	Input.action_press("right")
	await until(func(): return room._locked_in, 520)
	Input.action_release("right")
	await wait_wave(room)
	check(room._locked_in and room.enemies.get_child_count() == 2, "real Room 1 first wave spawns at %s" % actor.global_position)
	check_seal_center(room.entry_gates[0])
	await capture("15F-wave-entry")
	actor.stamina = 0.0
	actor._begin_stamina_exhaustion()
	await ticks(2)
	check(lesson._mana_hint > 0.0, "exhaustion shows the in-room notice")
	check(manager.player_level == 1, "room starts at level one")
	for enemy in room.enemies.get_children():
		enemy.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 999.0, actor)
	await until(func(): return lesson._point_prompt, 420)
	check(lesson._point_prompt and paused and manager.player_level == 2 and manager.skill_points > 0, "earned point after first wave pauses for Book cue")
	check(room.wave_spawner._active_wave == 0, "Book prompt pauses in the gap before the second wave")
	await ticks(3)
	await capture("15C-points")
	if lesson._mobile.visible:
		var book_button = lesson._mobile._button_nodes.skill_tree
		check(book_button.is_visible_in_tree(), "book remains tappable in paused lesson")
		for pressed in [true, false]:
			var tap := InputEventScreenTouch.new()
			tap.pressed = pressed
			tap.position = lesson._mobile._button_centers.skill_tree
			root.push_input(tap, true)
			await ticks(3)
	else:
		await key(KEY_T, 2)
	check(not lesson._point_prompt and manager.flags.get("b1_wave_point_hint", false) and tree._is_open, "Book dismisses point hint")
	tree.set_open(false)
	await ticks(50)
	manager.continue_game()
	stage = await loaded(PATH)
	lesson = stage.get_node("B1/Onboarding")
	check(lesson.step == 9 and lesson._gate.is_open and not is_instance_valid(lesson._chest), "Continue retains completed practice")
	manager.flags["b1_practice_v2"] = {"step": 11, "hits": 2, "flow": 4}
	manager.flags.erase(KEY)
	manager.change_stage(PATH, "f1_start", false)
	stage = await loaded(PATH)
	lesson = stage.get_node("B1/Onboarding")
	check(lesson.step == 6, "legacy hazard step resumes at combat")
	lesson.skip_tutorial()
	await ticks(120)
	check(lesson.step == 9 and lesson._gate.is_open and lesson._enemies.get_child_count() == 0, "skip cancels pending practice spawn")
	print("COMBAT_CHECK ", checks - failures, "/", checks)
	quit(0 if failures == 0 else 1)


func exercise_shared_receipts() -> void:
	var receipts := actor.get_node("Hud/ChestReceipts")
	var origin: Vector3 = actor.global_position
	check(manager.buy_trade_item("healing_potion", {"healing_potion": 1}, origin), "purchase commits the item")
	var npc_reward: String = manager.grant_item("strength_potion")
	if not npc_reward.is_empty():
		manager.present_item_receipt("strength_potion", 1, origin)
	manager.item_reward_received.emit("Vật liệu trao đổi", null, 2, origin)
	await until(func(): return receipts.get_child_count() == 3, 60)
	check(receipts.get_child_count() == 3, "purchase, NPC grant and material receipt use the same HUD stack")
	var cards := receipts.get_children()
	await ticks(56)
	check(cards.size() == 3 and cards.all(func(card): return is_instance_valid(card) and card.modulate.a > 0.95),
		"all shared item receipts stay fully visible after about one second")
	await until(func(): return receipts.get_child_count() == 0, 120)
	check(receipts.get_child_count() == 0, "shared receipts expire normally")


func check_seal_center(gate: Node) -> void:
	var mesh: ArrayMesh = gate._gate_visual._bars.mesh
	var surface := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
	var center := Vector3.ZERO
	var count := 0
	for index in points.size():
		if colors[index].a < 0.5:
			center += points[index]
			count += 1
	check(count > 0 and absf((center / maxi(1, count)).y - 1.77) < 0.4,
		"side-facing seal is mounted near the vertical middle of the gate")


func until(test: Callable, frames: int) -> void:
	for _i in frames:
		if test.call(): return
		await ticks(1)

func key(code: Key, hold: int) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await ticks(hold if pressed else 6)
