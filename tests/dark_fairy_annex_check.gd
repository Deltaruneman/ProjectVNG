extends "res://tests/basement_fixture_helpers.gd"
const BASE := "res://levels/level_1/basement_%d.tscn"

func load_floor(f: int, spawn := "") -> void:
	manager.change_stage(BASE % f, spawn, false)
	stage = await loaded(BASE % f)
	stage.get_node("ArcanaRewards").set_process(false) # Automatic reward UI is outside this route fixture.
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.invincible = true
	stage.player.set_physics_process(false)

func travel(node: Node, target: int, at: Vector3) -> void:
	await place(node.global_position + Vector3.UP * 0.2)
	check(node._someone_can_interact() and node._prompt.visible, str(node.name) + " actual overlap offers F")
	await ticks(80)
	await capture("n203-use-" + str(node.name))
	var hp: float = stage.player.health
	await press_f()
	stage = await loaded(BASE % target)
	stage.get_node("ArcanaRewards").set_process(false)
	stage.player.set_physics_process(false)
	check(stage.player.global_position.distance_to(at) < 0.5, "F correct named arrival in B%d annex" % target)
	check(stage.player.health == hp, "stair transition preserves health")
	var expected_checkpoint := "b%d_annex_entry" % target if target in [1,2] else "f%d_start" % target
	check(manager.checkpoint_id == expected_checkpoint, "native arrival checkpoint preserved")
	await ticks(12)
	check(stage.scene_file_path == BASE % target and not manager.is_changing(), "no automatic return bounce")

func run() -> void:
	if not "FairyN203" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n203-annex.json"
	manager.reset()
	Engine.time_scale = 3
	for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_b1_executioner_intro", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "bsm1_room2", "bsm1_room3", "bsm2_room1", "bsm2_room2", "bsm2_room3"]: manager.flags[flag] = true
	# Early defeat story is deliberately insufficient; actual cinematic/combat must finish.
	manager.flags["story_dark_fairy_defeat"] = true
	for f in [1, 2]:
		await load_floor(f, "f%d_start" % f)
		var seal = stage.get_node("B%d/FairySeal" % f)
		check(not seal.is_open and not seal._shape.disabled, "B%d stays sealed after main-room clear/early story flag" % f)
		await probe(seal, true, "B%d locked seal" % f)
		var previous: Vector3 = stage.player.global_position
		stage.player.global_position = seal.to_global(Vector3(0, 5, -2))
		check(stage.player.test_move(stage.player.global_transform, seal.global_basis * Vector3(0, 0, 4)), "B%d double-jump height cannot bypass seal" % f)
		stage.player.global_position = previous
		if f == 1:
			check(not stage.has_node("B1/Expansion/ReturnToAnnexB2") and not stage.get_node("B1/Expansion/AnnexArrival").has_method("_travel"), "B1 arrival is one-way with no return stair")
		else:
			var locked_link = stage.get_node("B2/Expansion/ToAnnexB1")
			check(not locked_link.get_node("Door").visible and not locked_link._prompt.visible and not locked_link._someone_can_interact(), "B2 hidden stairs have no early prompt/interaction")
		await press_f()
		check(not manager.is_changing(), "F cannot use locked passage")
		await capture("n203-b%d-locked" % f)
	manager.flags.erase("story_dark_fairy_defeat")
	await load_floor(3, "f3_start")
	var link = stage.get_node("B3/ToAnnexB2")
	check(not link.get_node("Door").visible, "B3 new descent hidden before Fairy")
	var room = stage.get_node("B3/BossRoom")
	await place(Vector3(24, 1.2, 20))
	await wait_wave(room)
	var fairy = room.enemies.get_child(0)
	for frame in 1800:
		if root.get_node("Dialogic").current_timeline != null: await finish_dialogue()
		if fairy.get_node("BossPresentation").completed: break
		await ticks(1)
	check(fairy.get_node("BossPresentation").completed, "native Fairy intro and full attack showcase finish")
	fairy.phase = 2 # Terminal-phase damage probe, preserving native defeat/cinematic/room completion.
	fairy.shield_hits = 0
	fairy.state = &"idle"
	fairy.invincible = false
	lethal(fairy)
	var saw_announcement := false
	var interrupted := false
	for frame in 1800:
		var story = stage.get_node("BasementStory")
		if root.get_node("Dialogic").current_timeline != null:
			if story._active == "basement_annex_opened":
				saw_announcement = true
				check(manager.is_door_unlocked("bsm3_boss") and room.is_cleared, "announcement follows full native victory")
				root.get_node("Dialogic").Text.skip_text_reveal()
				await ticks(1)
				await capture("n203-announcement")
				if not interrupted:
					root.get_node("Dialogic").end_timeline(true)
					await ticks(2)
					check(not manager.flags.get("story_basement_annex_opened", false), "interrupted announcement remains unseen")
					interrupted = true
					continue
			await finish_dialogue()
		if manager.flags.get("story_basement_annex_opened", false): break
		await ticks(1)
	check(saw_announcement and manager.flags.get("story_basement_annex_opened", false), "dungeon change announcement persists after completion")
	check(room.clear_reward.get_child_count() == 1, "Fairy still grants exactly one original boss chest")
	check(link.get_node("Door").visible and not paused and not stage.player.is_talking, "B3 new stairs revealed and control restored")
	await place(Vector3(34, 1.2, 32))
	await walk(PackedVector3Array([stage.player.global_position, Vector3(39, 1.2, 32)]), "walk to newly revealed B3 stairs")
	await ticks(150) # Let native victory toast clear for visual inspection.
	await capture("n203-b3-stairs")
	manager.flags["b2_secret_warden_open"] = true
	manager.flags["b2_secret_warden_clear"] = true # Restored terminal room state, not a Warden fight.
	await travel(link, 2, Vector3(22, 1.2, 45))
	check(not stage.has_node("B2/Expansion/ReturnToB3") and not stage.get_node("B2/Expansion/AnnexArrival").has_method("_travel"), "B2 arrival checkpoint has no return B3 portal")
	manager.flags.erase("b2_secret_warden_clear")
	var seal = stage.get_node("B2/FairySeal")
	check(seal.is_open and seal._shape.disabled, "B2 old completed save unlocks seal")
	check(stage.get_node("RouteGuide")._objective._message.text.contains("Khám phá khu mở rộng B2"), "post-boss B2 guide describes new route")
	await probe(seal, false, "B2 post-victory seal")
	await capture("n203-b2-stairs")
	check(not stage.get_node("B2/Expansion/ToAnnexB1").is_unlocked(), "Fairy victory alone does not unlock B1 descent")
	manager.flags["b2_secret_warden_clear"] = true # Controlled local terminal-clear state; no Warden fight claim.
	await ticks(5)
	manager.flags["b1_secret_slime_open"] = true
	manager.flags["b1_secret_slime_clear"] = true # Restore completed room for conditional exit/route testing.
	await travel(stage.get_node("B2/Expansion/ToAnnexB1"), 1, Vector3(10, 1.2, 43))
	seal = stage.get_node("B1/FairySeal")
	check(seal.is_open and seal._shape.disabled, "B1 post-victory seal opens")
	check(stage.get_node("RouteGuide")._objective._message.text.contains("Khám phá khu mở rộng B1"), "post-boss B1 guide describes exploration")
	await probe(seal, false, "B1 post-victory seal")
	await capture("n203-b1-stairs")
	check(not stage.has_node("B1/Expansion/ReturnToAnnexB2"), "no reverse portal after actual one-way arrival")
	var finish = stage.get_node("B1/Expansion/SlimeArena/ExitToB3")
	manager.flags.erase("b1_secret_slime_clear")
	await ticks(3)
	check(not finish.is_unlocked() and not finish.get_node("Door").visible, "B1 exit hidden without Slime victory")
	manager.flags["b1_secret_slime_clear"] = true
	await ticks(3)
	check(finish.is_unlocked(), "B1 Slime victory unlocks final B3 exit")
	await travel(finish, 3, Vector3(42, 1.2, 32))
	check(stage.get_node("BasementStory")._next_route_event().is_empty(), "announcement never repeats on return")
	manager.save_game()
	var saved_flags: Dictionary = manager.flags.duplicate(true)
	manager.flags.clear()
	manager.load_game()
	check(manager.flags.get("bsm3_boss", false) and manager.flags.get("story_basement_annex_opened", false), "disk reload preserves unlock and seen announcement")
	check(manager.flags.get("bsm1_room2", false) == saved_flags.get("bsm1_room2", false), "original main-route progress retained")
	await load_floor(2, "b2_annex_from_b3")
	check(stage.get_node("B2/FairySeal").is_open and stage.get_node("B2/Expansion/ToAnnexB1/Door").visible, "disk-reloaded completed save restores route")
	check(stage.get_node("BasementStory")._next_route_event().is_empty(), "disk reload does not repeat announcement")
	print("N203_DARK_FAIRY_ANNEX_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
