extends Node

const CASTLE := preload("res://levels/level_1/castle.tscn")
const CHEST := preload("res://levels/objects/experience_point/floor_clear_chest.gd")
const ROOM := "F2/Rooms/RoomC"
const BOSS := "NecromancerEncounter/Necromancer"
const MARKER := "NecromancerRewardSpawn"
const REWARD := "chest_loot:castle_necromancer"
const OLD_REWARD := "chest_loot:castle_f2_room_c"
const SAVED_POSITION := "encounter_reward_position:castle_necromancer_defeated"
var stage: Stage
var checks := 0
var failures := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("BasementEconomyTrial"):
		push_error("Run only in an isolated BasementEconomyTrial project.")
		get_tree().quit(2)
		return
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	failures += 0 if ok else 1
	print("PASS " if ok else "FAIL ", label)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func load_castle(from_disk: bool) -> void:
	get_tree().current_scene = null
	if is_instance_valid(stage):
		stage.queue_free()
		await frames(2)
	if from_disk:
		GameManager.reset()
		GameManager.load_game()
	else:
		GameManager.reset()
		for flag in ["story_castle_first_arrival_seen", "story_castle_executioner_intro_seen",
			"story_castle_necromancer_intro_seen", "story_castle_shovel", "story_castle_map"]:
			GameManager.flags[flag] = true
	GameManager._booted = true
	GameManager.pending_spawn = "castle_f2_start"
	stage = CASTLE.instantiate() as Stage
	stage.child_entered_tree.connect(_hold_reward_pickup)
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.player.invincible = true
	stage.player.movement_enabled = false
	var rewards := stage.get_node_or_null("ArcanaRewards")
	if rewards != null:
		rewards.set_process(false)
	var guide := get_tree().get_first_node_in_group("control_guide")
	if guide != null:
		guide._close.pressed.emit()
	await frames(6)


func _hold_reward_pickup(node: Node) -> void:
	# Keep restored pickups in view until the fixture collects them explicitly.
	if "reward_key" in node and node.reward_key in [REWARD, OLD_REWARD]:
		node.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)


func reward_chests() -> Array[Node]:
	return stage.find_children("*", "Node3D", true, false).filter(func(node):
		return "chest_id" in node and node.chest_id in ["castle_necromancer", "castle_f2_room_c"])


func reward_drops(key: String) -> Array[Node]:
	return get_tree().get_nodes_in_group("chest_drops").filter(func(drop):
		return stage.is_ancestor_of(drop) and drop.reward_key == key)


func kill(actor: EnemyCharacter) -> void:
	actor.invincible = false
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 99999, stage.player)


func move_to_room(room: BasementRoom) -> void:
	stage.player.global_position = room.get_node("Trigger").global_position - Vector3.UP * 0.8
	stage.player.velocity = Vector3.ZERO
	await frames(4)


func finish_waves(room: BasementRoom, early_death: bool = false, at := Vector3.ZERO) -> void:
	var spawner := room.wave_spawner
	spawner.inter_wave_delay = 0.15
	var waves_seen := {}
	await move_to_room(room)
	var boss := stage.get_node_or_null(BOSS) as EnemyCharacter
	for i in 760:
		if spawner._completed:
			break
		if not spawner._spawning_wave and spawner._pending_spawns == 0 and not spawner._remaining.is_empty():
			waves_seen[spawner._active_wave] = true
			if early_death and is_instance_valid(boss) and boss.health > 0 and spawner._active_wave + 1 == spawner.config.waves.size():
				check(reward_chests().is_empty(), "final wave starts without a boss chest")
				boss.set_physics_process(false)
				boss.global_position = at
				kill(boss)
				await frames(2)
				check(reward_chests().size() == 1 and not room.is_cleared, "boss-first kill spawns one chest while wave gate stays locked")
			for actor in room.enemies.get_children():
				if actor is EnemyCharacter and actor.health > 0:
					kill(actor)
		await frames(1)
	check(spawner._completed and waves_seen.size() == spawner.config.waves.size(), str(room.name) + " clears all authored waves")


func validate_chest(at: Vector3, label: String) -> void:
	var chests := reward_chests()
	check(chests.size() == 1 and chests[0].global_position.is_equal_approx(at), label + " one chest at " + str(at))
	check(stage.get_node(MARKER).get_child_count() == 1, label + " canonical reward owns the only chest")


func run() -> void:
	SaveSystem.save_path = "user://castle-nightborne-reward-test.json"
	Engine.time_scale = 3.0
	await load_castle(false)
	for letter in ["A", "B"]:
		var ordinary := stage.get_node("F2/Rooms/Room" + letter) as BasementRoom
		await finish_waves(ordinary)
		check(ordinary.is_cleared and ordinary.clear_reward.get_child_count() == 0, "ordinary Room " + letter + " clears without chest")
	var room := stage.get_node(ROOM) as BasementRoom
	var at := Vector3(89, 9.1, 31)
	await finish_waves(room)
	check(not room.is_cleared and reward_chests().is_empty(), "wave-first clear waits for living NightBorne without a chest")
	var boss := stage.get_node(BOSS) as EnemyCharacter
	boss.set_physics_process(false)
	boss.global_position = at
	kill(boss)
	await frames(5)
	check(room.is_cleared and GameManager.is_door_unlocked("castle_necromancer_defeated"), "both conditions reopen Room C")
	validate_chest(at, "wave-first defeat")
	var saved: Variant = SaveSystem.load_data().flags.get(SAVED_POSITION)
	check(saved is Array and saved.size() == 3 and Vector3(saved[0], saved[1], saved[2]).is_equal_approx(at), "JSON contains the death position")

	await load_castle(true)
	validate_chest(at, "disk reload before opening")
	await load_castle(true)
	validate_chest(at, "second disk reload before opening")
	var chests := reward_chests()
	if chests.size() == 1:
		await chests[0]._open()
	var state: Dictionary = GameManager.flags.get(REWARD, {})
	check(state.get("gold_amount") == 20 and state.get("exp_drops") == 12 and state.get("items", []).size() == 1, "NightBorne uses one boss roll with 20 gold and 120 EXP")
	check(not GameManager.flags.has(OLD_REWARD), "former Room C ID has no new roll")
	var drops := reward_drops(REWARD)
	var gold_drop := drops.filter(func(drop): return drop.gold_amount > 0)
	check(gold_drop.size() == 1, "one pending gold pickup")
	var gold_before := GameManager.gold
	if gold_drop.size() == 1:
		gold_drop[0]._collect(stage.player)
	await load_castle(true)
	check(reward_chests().is_empty() and GameManager.gold == gold_before + 20, "reload after opening restores gold once and no chest")
	CHEST.restore_pending(stage)
	var remaining := reward_drops(REWARD)
	var indices := {}
	for drop in remaining:
		indices[drop.reward_index] = true
	check(remaining.size() == 13 and indices.size() == 13 and remaining.all(func(drop): return drop.gold_amount == 0),
		"only 13 unique unclaimed pickups remain after repeated restore · found %d" % remaining.size())
	for drop in reward_drops(REWARD):
		drop._collect(stage.player)
	await load_castle(true)
	check(reward_chests().is_empty() and reward_drops(REWARD).is_empty(), "fully claimed roll stays empty on reload")
	GameManager.flags.erase(REWARD)
	GameManager.flags.erase(SAVED_POSITION)
	GameManager.flags[OLD_REWARD] = {"items": ["armor"], "claimed": [], "gold_coins": 0, "exp_drops": 0}
	GameManager.save_game()
	await load_castle(true)
	check(reward_chests().is_empty() and reward_drops(OLD_REWARD).size() == 1,
		"old Room C roll stays claimable and suppresses a new boss chest · found %d" % reward_drops(OLD_REWARD).size())

	await load_castle(false)
	at = Vector3(93, 9.1, 32)
	room = stage.get_node(ROOM) as BasementRoom
	await finish_waves(room, true, at)
	await frames(4)
	validate_chest(at, "boss-first defeat after final wave ends")
	check(room.is_cleared, "boss-first room clears after its final wave")
	print("CASTLE_NIGHTBORNE_REWARD_RESULT ", checks - failures, "/", checks)
	get_tree().quit(0 if failures == 0 else 1)
