extends "res://tests/basement_fixture_helpers.gd"
func wait_intro(actor: Node,label: String,flag: String) -> void:
	var saw_story := false
	var saw_showcase := false
	for frame in 1800:
		if root.get_node("Dialogic").current_timeline != null:
			saw_story = true
			check(not actor.get_node("BossPresentation").active,label+" authored dialogue precedes showcase")
			await finish_dialogue()
		var intro = actor.get_node_or_null("BossPresentation")
		if intro != null:
			saw_showcase = saw_showcase or intro.active
			if intro.completed: break
		if frame == 180:
			print("N199_WAIT_DIAGNOSTIC ",label," actor=",actor.global_position," player=",stage.player.global_position," floor=",actor.is_on_floor()," visible=",actor.is_visible_in_tree()," mode=",actor.process_mode," talking=",stage.player.is_talking," paused=",paused," eligible=",intro._eligible())
		await ticks(1)
	check(saw_story and manager.flags.get(flag,false),label+" native story completed and persisted")
	check(saw_showcase and actor.get_node("BossPresentation").completed,label+" attack showcase follows dialogue")
	check(not paused and not stage.player.is_talking and actor.is_physics_processing(),label+" native combat/control resumes after showcase")
func run() -> void:
	if not "BossN199" in OS.get_user_data_dir(): quit(3); return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n199-story.json"
	manager.reset()
	manager.flags["story_castle_first_arrival_seen"] = true
	Engine.time_scale = 2
	manager.change_stage("res://levels/level_1/castle.tscn","",false)
	stage = await loaded("res://levels/level_1/castle.tscn")
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	for room in stage.get_node("F2/Rooms").get_children(): room.wave_spawner.mark_completed()
	for item in [["UndeadExecutioner","story_castle_executioner_intro_seen"],["Necromancer","story_castle_necromancer_intro_seen"]]:
		var actor = stage.get_node(item[0]+"Encounter/"+item[0])
		await place(actor.global_position+Vector3(-3,0.1,0))
		check(actor.is_player_in_combat_room(stage.player),item[0]+" approach is inside authored combat room")
		await wait_intro(actor,item[0],item[1])
		actor.set_physics_process(false)
		lethal(actor)
		await ticks(8)
		var reward = stage.get_node(item[0]+"RewardSpawn")
		check(reward.get_child_count() == 1,item[0]+" native static ClearPortal retains exactly one boss chest")
	manager.flags["story_b3_arrival"] = true
	manager.change_stage("res://levels/level_1/basement_3.tscn","f3_start",false)
	stage = await loaded("res://levels/level_1/basement_3.tscn")
	stage.player.set_physics_process(false)
	stage.player.invincible = true
	var room = stage.get_node("B3/BossRoom")
	await place(room.get_node("Trigger").global_position-Vector3.UP*0.8)
	await wait_wave(room)
	var fairy = room.enemies.get_child(0)
	await wait_intro(fairy,"Dark Fairy","story_dark_fairy_intro")
	check(fairy.intro_seen and fairy.state != &"boss_intro","Fairy common intro prevents duplicate legacy intro")
	fairy.phase = 2 # Controlled terminal-phase probe; native damage and defeat/story remain real.
	fairy.shield_hits = 0
	fairy.state = &"idle"
	fairy.invincible = false
	lethal(fairy)
	var saw_defeat := false
	for frame in 1500:
		if root.get_node("Dialogic").current_timeline != null: saw_defeat = true; await finish_dialogue()
		if room.is_cleared: break
		await ticks(1)
	check(saw_defeat and manager.flags.get("story_dark_fairy_defeat",false),"Fairy native defeat dialogue preserved")
	check(room.is_cleared and room.clear_reward.get_child_count() == 1,"Fairy original defeat cinematic unlocks one boss chest")
	check(not paused and not stage.player.is_talking,"Fairy defeat leaves camera/world/control released")
	print("N199_STORY_PRESENTATION_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
