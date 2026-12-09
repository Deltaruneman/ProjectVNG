extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var player: Node
var rewards: Node
var book: Node

func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_quiet_mentor)
	root.get_node("SaveSystem").save_path = "user://n216-boss-book.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","story_b1_executioner_intro","bsm1_room2"]:
		manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	var reward_key := "arcana_rewards:" + PATH
	manager.flags[reward_key] = {"legacy_ordinary_room":"ember"}
	manager.flags[reward_key + ":slots"] = ["ember"]
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	player = stage.player
	player.invincible = true
	player.set_physics_process(true)
	rewards = stage.get_node("ArcanaRewards")
	book = player.get_node("Hud/SkillTreeLayer/SkillTree")
	await ticks(15)
	check(not book._tabs.has("arcana") and book._tabs.size() == 2, "manual inscription tab removed; skill and character pages retained")
	rewards.scan_rooms()
	check(rewards.pending.is_empty() and not book._is_open, "ordinary cleared room does not grant or automatically open inscriptions")
	check(rewards.owns("ember") and rewards.choices.has("legacy_ordinary_room"), "legacy earned inscription and claim preserved")
	for node in stage.find_children("*","Node3D",true,false):
		if "clear_flag" in node and str(node.clear_flag).contains("slime"):
			manager.flags[node.clear_flag] = true
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "optional boss flags cannot trigger main floor reward")
	var room: Node = stage.get_node("B1/Room3")
	await place(room.get_node("Trigger").global_position - Vector3.UP)
	player.set_physics_process(false)
	await ticks(8)
	check(room._locked_in and room.wave_spawner._started, "actual final boss room starts native waves")
	var blocked := false
	var native_kills := 0
	var saw_boss := false
	for i in 2200:
		if room.is_cleared: break
		var provider: Node = room.wave_spawner
		if not provider._spawning_wave and provider._pending_spawns == 0:
			for actor in room.enemies.get_children():
				if not actor is CharacterBody3D or actor.health <= 0: continue
				var presentation: Node = actor.get_node_or_null("BossPresentation")
				if presentation != null and not presentation.completed: continue
				if actor.scene_file_path.contains("executioner"):
					saw_boss = true
					if not blocked:
						player.start_talk()
						blocked = true
				actor.invincible = false
				actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, actor.max_health + 999, player)
				native_kills += 1
		await ticks(1)
	check(room.is_cleared and manager.is_door_unlocked("bsm1_room3") and saw_boss and native_kills >= 11, "native final boss damage/death completes real three-wave floor encounter")
	rewards.scan_rooms()
	await ticks(12)
	check(rewards.pending == ["bsm1_room3"] and not book._is_open, "exactly one final-floor reward queues while conversation blocks auto opening")
	check(rewards._effect_room == "", "dialogue guard defers reward effect as well as the book")
	player.finish_talk()
	for i in 90:
		if rewards._effect_room != "": break
		await ticks(1)
	check(rewards._effect_room == "bsm1_room3" and not book._is_open, "reward awakening begins before automatic book open")
	check(root.find_children("FloorInscriptionAwakening","Node2D",true,false).size() == 1, "one existing native Arcana effect plays for floor reward")
	await capture("n216-awakening")
	var saw_open := false
	var saw_turn := false
	for i in 300:
		if book._transition_atlas.atlas != null:
			var path: String = book._transition_atlas.atlas.resource_path
			saw_open = saw_open or path == book.BOOK_OPEN_SHEET
			saw_turn = saw_turn or path == book.BOOK_TURN_LEFT_SHEET
		if book._is_open and book._tab == "arcana" and not book._transitioning: break
		await ticks(1)
	check(saw_open and saw_turn, "automatic reward runs original open and page-turn sprite sheets")
	check(book._is_open and book._tab == "arcana" and rewards.is_open and paused, "automatic book reaches inscription page with correct pause ownership")
	check(not book._tabs.weapon.visible and not book._tabs.character.visible, "reward page focuses on inscription choices without manual navigation tabs")
	check(rewards.offers.size() == 3 and rewards.offers == rewards.offers_for("bsm1_room3"), "three unique deterministic unowned offers")
	check(rewards.offers.all(func(id): return id != "ember"), "already active legacy blessing excluded")
	await capture("n216-offers")
	for size in [Vector2i(720,1280),Vector2i(720,720),Vector2i(1280,720)]:
		root.size = size
		await ticks(8)
		book._layout_book()
		var bounds: Rect2 = book._reward_panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,book._reward_panel.size)
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(bounds), "reward card panel fits viewport " + str(size))
		check(book._reward_panel.is_visible_in_tree() and book._reward_grid.columns == (1 if size.y > size.x else 3), "reward cards adapt to viewport " + str(size))
		for offer in book._reward_grid.get_children():
			if offer is Button:
				check(offer.get_node("Icon").texture != null and offer.size.y >= (164 if size.y > size.x else 320), "local pixel icon and readable card height")
		await capture("n216-menu-%dx%d" % [size.x,size.y])
	var offered: String = rewards.offers[0]
	var card: Button = book._content.find_child("ArcanaOffer_" + offered,true,false)
	await click(card)
	check(book._arcana_selection == offered and int(book._confirm_button.get_meta("arcana_index")) == 1 and book._confirm_button.visible, "native offer click automatically picks next free slot")
	check(rewards.slots.size() == 1 and not rewards.owns(offered), "selection previews without committing")
	await click(book._confirm_button)
	check(rewards.slots.size() == 2 and rewards.owns(offered) and rewards.choices.get("bsm1_room3","") == offered, "native confirm commits exactly one floor claim")
	check(rewards.choices.has("legacy_ordinary_room") and rewards.pending.is_empty(), "legacy claim retained; final floor consumed")
	var data: Dictionary = root.get_node("SaveSystem").load_data()
	check(data.flags[reward_key]["bsm1_room3"] == offered and data.flags[reward_key + ":slots"] == rewards.slots, "native serializer persists reward and active slots")
	check(not rewards.inscribe(offered,1), "duplicate stale confirmation rejected")
	await close_book()
	check(not paused and not rewards.is_open and book._tab == "weapon", "closing restores gameplay and normal manual opening page")
	check(book._content.get_parent() == book._content_home and book._confirm_button.get_parent() == book._confirm_home, "closing reward restores normal skill-book controls")
	await create_timer(1.2).timeout
	rewards.scan_rooms()
	check(not book._is_open and rewards.pending.is_empty(), "claimed boss cannot regrant or reopen")
	# Controlled additional pending reward exercises capacity/defer without adding gameplay rewards.
	rewards.pending.assign(["fixture_deferred_floor"])
	rewards.slots.assign(["ember","frost","tempo"])
	rewards._effect_room = ""
	paused = true
	await create_timer(0.3,true).timeout
	check(not book._is_open and rewards._effect_room == "", "foreign pause blocks new auto effect/open")
	paused = false
	for i in 240:
		if book._is_open and not book._transitioning: break
		await ticks(1)
	check(book._is_open, "pending safe reward automatically opens once")
	await close_book()
	await create_timer(1.0).timeout
	check(not book._is_open and rewards.pending == ["fixture_deferred_floor"], "Escape defers without an immediate automatic reopen loop")
	await key(KEY_T,true)
	await key(KEY_T,false)
	for i in 180:
		if book._is_open and not book._transitioning: break
		await ticks(1)
	check(book._tab == "arcana" and book._is_open, "next ordinary book input resumes deferred inscription automatically without a tab")
	var replacement: String = rewards.offers[0]
	await click(book._content.find_child("ArcanaOffer_" + replacement,true,false))
	check(book._arcana_destination == -1 and not book._confirm_button.visible, "full slots require explicit replacement selection")
	await click(book._arcana_lines.get_child(1))
	check(book._confirm_button.text.contains("THAY") and rewards.owns("frost"), "occupied slot previews replacement without losing old effect")
	await capture("n216-replacement")
	await click(book._confirm_button)
	check(rewards.slots.size() == 3 and rewards.slots[1] == replacement and not rewards.owns("frost"), "confirmed replacement keeps exactly three active effects")
	await close_book()
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	player = stage.player
	rewards = stage.get_node("ArcanaRewards")
	book = player.get_node("Hud/SkillTreeLayer/SkillTree")
	await create_timer(1.5).timeout
	check(rewards.choices.has("bsm1_room3") and rewards.slots.size() == 3 and rewards.pending.is_empty() and not book._is_open, "native stage reload restores claims/slots without another reward")
	print("N216_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	await ticks(2)

func close_book() -> void:
	await key(KEY_ESCAPE,true)
	await key(KEY_ESCAPE,false)
	for i in 150:
		if not book._transitioning and not book._is_open: break
		await ticks(1)

func click(button: Button) -> void:
	check(button != null and button.is_visible_in_tree() and not button.disabled, "target reward button available for native pointer")
	if button == null: return
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)
		await ticks(2)
	await ticks(3)


func _quiet_mentor(scene: Node) -> void:
	var guide := scene.get_node_or_null("MentorGuide")
	if guide != null: _configure_fixture_mentor(guide)
	else: scene.child_entered_tree.connect(_configure_fixture_mentor)

func _configure_fixture_mentor(child: Node) -> void:
	if child.name == "MentorGuide": child._automatic_dialogue = false
