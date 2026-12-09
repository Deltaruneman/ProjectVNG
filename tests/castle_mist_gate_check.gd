extends "res://tests/castle_sky_stairs_check.gd"
const SUMMIT := "res://levels/level_1/castle_summit.tscn"
func choice_ready() -> bool:
	var dialogue = root.get_node("Dialogic")
	for i in 600:
		var no_button = dialogue.Choices.get_choice_button(2)
		if no_button != null and no_button.is_visible_in_tree() and not no_button.disabled:
			await ticks(20)
			return true
		if dialogue.current_state == 1: dialogue.Text.skip_text_reveal()
		elif dialogue.current_state == 0 and dialogue.current_timeline != null: dialogue.handle_next_event()
		await ticks(1)
	return false
func loaded(path: String) -> Node:
	for i in 2400:
		if is_instance_valid(manager.current_stage) and manager.current_stage.scene_file_path == path and not manager.is_changing():
			await ticks(4)
			return manager.current_stage
		await process_frame
	check(false,"load "+path)
	quit(2)
	return null
func run() -> void:
	if not "N185" in OS.get_user_data_dir():
		quit(3)
		return
	manager = root.get_node("GameManager")
	var dialogue = root.get_node("Dialogic")
	root.get_node("SaveSystem").save_path = "user://n186-mist.json"
	manager.reset()
	for id in ["hall","armory","archives","observatory","sanctum"]:
		manager.flags["castle_b2_"+id] = true
		manager.flags["chest_loot:castle_b2_"+id] = {"items":[],"claimed":["0","1","2","3","4","5","6","7","8","9"]}
	manager.change_stage(B2,"",false)
	stage = await loaded(B2)
	if stage == null: return
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	stage.player.health = 2.5
	manager.gold = 77
	var gate = stage.get_node("SkyAscent/SummitSunArch/MistGate")
	await pose(Vector3(36,49.2,-68),"gate-outside")
	check(dialogue.current_timeline == null and not gate._active,"top arrival stays outside mist dialogue")
	check(stage.get_node("SkyAscent/SummitSunArch").get_child_count() >= 14,"cloud rim and mist veil are saved editable nodes")
	stage.player.global_position = Vector3(36,49.2,-70.1)
	stage.player.velocity = Vector3.ZERO
	check(await choice_ready(),"actual Area entry displays two native choices")
	check(stage.player.is_talking and not stage.player.movement_enabled,"question locks Player through native Conversation")
	var yes_button = dialogue.Choices.get_choice_button(1)
	var no_button = dialogue.Choices.get_choice_button(2)
	check(yes_button.text == "Có" and no_button.text == "Không","native choice labels Có / Không")
	var question := ""
	for box in dialogue.Text.get_textboxes():
		if box.has_method("get_parsed_text"): question += box.get_parsed_text()
	check("Bạn có muốn vượt qua màn sương ko" in question,"exact question shown in native text UI")
	await capture("gate-question")
	dialogue.Choices.select_choice(2)
	for i in 300:
		if dialogue.current_timeline == null and not gate._active: break
		await ticks(1)
	check(manager.current_stage == stage and stage.player.health == 2.5 and manager.gold == 77,"Không retains stage and carried progress")
	check(not stage.player.is_talking and stage.player.movement_enabled,"Không releases talk/movement lock")
	await ticks(80)
	check(dialogue.current_timeline == null and not gate._armed,"Không does not re-prompt while still inside")
	stage.player.global_position = Vector3(36,49.2,-68)
	await ticks(10)
	check(gate._armed,"leaving mist rearms entry prompt")
	stage.player.global_position = Vector3(36,49.2,-70.1)
	await ticks(3)
	check(await choice_ready(),"re-entering mist prompts again")
	dialogue.Choices.select_choice(1)
	stage = await loaded(SUMMIT)
	if stage == null: return
	check(stage.player.health == 2.5 and manager.gold == 77,"Có transfers to separate summit preserving HP/progress")
	check(dialogue.current_timeline == null and not stage.player.is_talking,"timeline/talk state clean after transfer")
	check(stage.player.global_position.distance_to(stage.get_node("Door_to_b2/Spawn").global_position) < 0.9,"Có uses authored summit arrival")
	await capture("gate-arrival")
	stage.get_node("Door_to_b2")._on_interacted()
	stage = await loaded(B2)
	if stage == null: return
	await ticks(30)
	check(dialogue.current_timeline == null and not stage.get_node("SkyAscent/SummitSunArch/MistGate")._active,"summit return does not loop into dialogue")
	check(stage.player.global_position.distance_to(stage.get_node("TowerAscent").route[-1]) < 0.9,"summit return remains on top landing")
	print("N186_GATE_CHECKS=",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
