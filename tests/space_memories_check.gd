extends "res://tests/space_regions_check.gd"

const STARTS := ["space_entry","space_archive_entry","space_bastion_entry","space_throne_entry"]
const OPENERS := ["Thư gửi mẹ", "Hai nửa bản đồ", "Nếu ngai trống", "Có gì rơi ra"]
const LINES := [7, 8, 6, 7]
var lines: Array[String] = []


func interact() -> void:
	for down in [true, false]:
		var action := InputEventAction.new()
		action.action = "interact"
		action.pressed = down
		get_viewport().push_input(action)


func finish_reading() -> void:
	for step in 180:
		if Dialogic.current_timeline == null:
			break
		if Dialogic.current_state == 1:
			Dialogic.Text.skip_text_reveal()
		elif Dialogic.current_state == 0:
			Dialogic.handle_next_event()
		await frames(2)
	await frames(22)


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://space-memories-check.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.flags["story_space_arrival_seen"] = true
	GameManager.flags["castle_summit_chronos_defeated"] = true
	get_tree().current_scene = null
	Dialogic.Text.text_started.connect(func(info: Dictionary): lines.append(info.text))
	for region in 4:
		if region == 3:
			GameManager.flags["space_regent_defeated"] = true
			GameManager.flags["chest_loot:space_regent"] = {"items": [], "gold_coins": 0, "claimed": ["0"]}
		GameManager.change_stage(BASE + PATHS[region] + ".tscn", STARTS[region])
		await travel(PATHS[region])
		var memory = stage.get_node("SpaceMemory")
		var prefix := str(region) + " "
		# Let the player's arrival column dissipate before inspecting prompts.
		await frames(65)
		if region == 2:
			for side: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.RIGHT]:
				await place(memory.global_position + side * 1.25)
				check(memory._area.get_node("Prompt").visible, "seal approach " + str(side))
				var camera := get_viewport().get_camera_3d()
				var label_y := camera.unproject_position(memory._prompt.global_position).y
				var hat_y := camera.unproject_position(stage.player.global_position + Vector3.UP * 2.4).y
				check(label_y < hat_y - 5.0, "clear of hat " + str(side))
				await shot("order_" + str(side))
		await place(memory.global_position + Vector3.LEFT * 1.25)
		if region == 3:
			check(not stage.has_node("space_regent") and not stage.has_node("Astral Regent"), "page survives claimed chest without respawn")
		check(memory._area._someone_can_interact() and memory._area.get_node("Prompt").visible, prefix+"prompt in range")
		await shot("record_" + str(region))
		if region == 0:
			stage._chart._toggle_map()
			interact()
			check(not memory._reading, "map blocks reading")
			stage._chart._toggle_map()
		lines.clear()
		interact()
		await frames(10)
		check(stage.player.is_talking and get_tree().paused and Dialogic.current_timeline != null, prefix+"native interaction pauses via Dialogic")
		if not stage.player.is_talking:
			continue
		check(memory._book.visible and memory._book.scale.x < 0.16, prefix+"book flies out")
		await frames(32)
		check(lines.size() == 1 and lines[0].contains(OPENERS[region]), prefix+"correct label")
		var initial: Texture2D = memory._book.texture
		await frames(14)
		check(initial != memory._book.texture and memory._frames.find(initial) in memory.FLAP, prefix+"covers flap while paused")
		if Dialogic.current_state == 1:
			Dialogic.Text.skip_text_reveal()
			await frames(3)
		Dialogic.handle_next_event()
		await frames(9)
		check(memory._frames.find(memory._book.texture) in [8,9,10,11], prefix+"page turns on book line")
		await shot("reading_" + str(region))
		await frames(20)
		check(memory._frames.find(memory._book.texture) in memory.SPEAK, prefix+"speaking glow")
		await frames(65)
		await shot("speaking_" + str(region))
		var container := get_tree().get_first_node_in_group("dialogic_portrait_con_speaker")
		var portrait := container.find_child("Portrait", true, false) as Sprite2D
		check(portrait != null and portrait.texture.atlas == memory.Book.SHEET, prefix+"Dialogic uses new atlas")
		if portrait:
			var pose := portrait.texture
			await frames(10)
			check(portrait.texture != pose, prefix+"animated Dialogic portrait")
		await finish_reading()
		check(lines.size() == LINES[region], prefix+"timeline ends at label boundary")
		check(not get_tree().paused and stage.player.can_interact() and not memory._book.visible and not memory._reading, prefix+"resume and dismiss")
		if region == 0:
			lines.clear()
			interact()
			await frames(18)
			check(memory._reading and lines.size() == 1, "replay")
			await finish_reading()
	print("MEMORIES RESULT ", passed, "/", passed + failed)
	get_tree().quit(1 if failed else 0)
