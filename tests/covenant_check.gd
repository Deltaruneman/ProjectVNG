extends "res://tests/basement_fixture_helpers.gd"
const GARDEN := "res://levels/level_1/garden.tscn"
const FINAL := "res://levels/level_1/finale/covenant.tscn"
const GATE := "Transitions/Covenant"
var fast := false

func run() -> void:
	if not OS.get_user_data_dir().contains("ArcanaVisualTrial"):
		quit(3)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://covenant.json"
	manager.reset()
	manager._booted = true
	fast = OS.get_cmdline_user_args().has("fast")
	Engine.time_scale = 2.0
	for key in ["story_garden_first_arrival_seen","orbit_boss_defeated","story_orbit_ending","story_void_call","story_void_release","space_regent_defeated","castle_summit_chronos_defeated"]:
		manager.flags[key] = true
	if not fast:
		manager.change_stage(GARDEN,"garden_start")
		stage = await loaded(GARDEN)
		check(not stage.has_node(GATE),"no gate before betrayal")
	manager.flags["story_book_betrayal"] = true
	manager.flags["void_defeated"] = true
	manager.change_stage(GARDEN,"garden_from_basement")
	stage = await loaded(GARDEN)
	var guide := get_first_node_in_group("control_guide")
	if guide != null: guide._close.pressed.emit()
	check(stage.has_node(GATE),"gate after betrayal")
	var door = stage.get_node(GATE)
	await place(door.global_position+Vector3(0,0.13,1.6))
	await ticks(15)
	check(door.get_node("InteractiveArea3D/Prompt").visible,"F for final boss")
	await capture("gate")
	await press_f()
	stage = await loaded(FINAL)
	check(manager.checkpoint_id == "garden_start","retry checkpoint")
	await wait_duel(1)
	if OS.get_cmdline_user_args().has("death"):
		await mechanics()
		lethal(stage.player)
		for i in 320:
			await ticks(1)
			if stage.has_node("ReviveMenu"): break
		check(stage.has_node("ReviveMenu"),"death menu")
		stage.get_node("ReviveMenu")._revive.pressed.emit()
		stage = await loaded(GARDEN)
		check(stage.has_node(GATE) and not manager.flags.get("scribe_defeated",false),"death preserves entry")
		done()
		return
	var boss = stage.boss
	stage.player.invincible = true
	if not fast: await inspect(["ink","clock","portal","orbit"])
	lethal(boss)
	await wait_duel(2)
	check(not manager.flags.get("scribe_defeated",false),"no early victory")
	if not fast: await inspect(["cut","portal","cross"])
	lethal(boss)
	for i in range(1,5):
		for wave in (2 if i == 4 else 1):
			for frame in 450:
				if stage.mode == stage.Mode.WAVE and stage.room_index == i and stage.wave == wave: break
				await ticks(1)
			check(stage.room_index == i and stage.wave == wave and not stage.mobs.is_empty(),"arrived %d wave %d" % [i,wave+1])
			check(stage.player.is_physics_processing() and not stage.player.is_talking and stage.player.position.distance_to(stage.dais.center(i)) < 8,"player released on island")
			await ticks(29)
			await capture("island%d-%d"%[i,wave])
			for mob in stage.mobs:
				check(mob.health > 0 and mob.can_process(),mob.scene_file_path)
				lethal(mob)
	await wait_duel(3)
	if not fast: await inspect(["eclipse","clock","judgment","orbit","cross","portal","ink"])
	lethal(boss)
	stage = await loaded(GARDEN)
	check(manager.flags.get("scribe_defeated",false) and not stage.has_node(GATE),"clear and gate retired")
	manager.flags.erase("scribe_defeated")
	manager.load_game()
	check(manager.flags.get("scribe_defeated",false) and manager.flags.get("void_defeated",false),"disk retains both bosses")
	done()


func mechanics() -> void:
	var player = stage.player
	var boss = stage.boss
	var strikes = boss.strikes
	boss.set_physics_process(false)
	var hp: float = player.health
	strikes.prepare("cut",false,0)
	strikes.fire(false)
	check(player.health == hp,"outside slash")
	await place(Vector3(4,1.1,0))
	strikes.prepare("cut",false,0)
	strikes.fire(false)
	check(player.health < hp,"inside slash damage")
	await ticks(65)
	player.health = player.max_health
	hp = player.health
	strikes.prepare("clock",false,0)
	strikes.fire(false)
	check(stage._held > 0 and player.is_talking,"time capture")
	await ticks(25)
	check(player.is_physics_processing() and not player.is_talking,"time releases")
	strikes.reset()
	strikes.prepare("orbit",false,0)
	strikes.fire(false)
	await ticks(10)
	check(player.position.y > 3.5,"lift")
	await ticks(25)
	check(player.health < hp and player.position.y < 1.3 and player.is_physics_processing(),"slam damage and release")
	await ticks(65)


func wait_duel(phase: int) -> void:
	for i in 550:
		if stage.boss.phase == phase and stage.boss.active: break
		if phase > 1 and stage.boss.phase == phase and stage.boss.breathing > 0.2 and stage.boss.breathing < 0.24:
			await capture("ascend%d" % phase)
		await ticks(1)
	check(stage.boss.active and stage.boss.phase == phase and stage.boss.health == stage.boss.max_health, "phase %d HP" % phase)
	check(not stage.player.is_talking and stage.player.is_physics_processing(),"playable")
	await capture("phase%d" % phase)


func inspect(spells: Array) -> void:
	var boss = stage.boss
	for id in spells:
		for frame in 230:
			if boss.spell == id and boss.elapsed >= boss.duration*0.66: break
			await ticks(1)
		check(boss.spell == id,"cast "+id)
		await capture("p%d-%s" % [boss.phase,id])
		for frame in 150:
			if boss._fired: break
			await ticks(1)
		check(boss._fired,"impact "+id)
		await ticks(3)
		await capture("hit%d-%s" % [boss.phase,id])
		if id in ["cut","cross","eclipse"]:
			check(stage.dais.seal.get_shader_parameter("split") > 0.2,"animated rupture")
			await ticks(6)
			await capture("rift%d-%s" % [boss.phase,id])


func done() -> void:
	print("COVENANT ",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)
