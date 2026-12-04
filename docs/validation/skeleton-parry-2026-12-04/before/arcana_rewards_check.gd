extends Node
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	if ProjectSettings.get_setting("application/config/custom_user_dir_name", "") != "ArcanaN116-review":
		push_error("Disposable ArcanaN116-review project required.")
		get_tree().quit(2)
		return
	GameManager.reset()
	SaveSystem.save_path = "user://n116-fixture.json"
	for flag in ["story_possession", "story_dark_fairy_intro", "story_b1_executioner_intro", "story_basement_practice"]:
		GameManager.flags[flag] = true
	var stage := load("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	await get_tree().process_frame
	var player := stage.player
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	player.health = player.max_health
	var rewards: Node = stage.get_node("ArcanaRewards")
	rewards.set_process(false)
	rewards.scan_rooms()
	check(rewards.pending.is_empty(), "uncleared rooms and spawn room award nothing")
	var room: BasementRoom = stage.get_node("B1/Room2")
	room._complete(false)
	await get_tree().process_frame
	rewards.scan_rooms()
	rewards.scan_rooms()
	check(rewards.pending.size() == 1, "repeated room scans queue one reward")
	var offered: Array = rewards.offers_for(room.clear_flag)
	check(offered.size() == 3 and offered[0] != offered[1] and offered[1] != offered[2] and offered[0] != offered[2], "three unique choices")
	check(offered == rewards.offers_for(room.clear_flag), "offers stable before selection")
	var next: BasementRoom = stage.get_node("B1/Room3")
	next._locked_in = true
	rewards.open_choice()
	check(not rewards.is_open, "cannot select rewards during active encounter")
	rewards.scan_rooms()
	check(rewards._encounter.visible, "wave and remaining-enemy display visible in combat")
	next._locked_in = false
	rewards.scan_rooms()
	player.is_talking = true
	rewards.open_choice()
	check(not rewards.is_open, "dialogue blocks reward opening")
	player.is_talking = false
	var tree: Node = stage.find_child("SkillTree", true, false)
	rewards.open_choice()
	await get_tree().create_timer(3.2).timeout
	check(rewards.is_open and get_tree().paused, "reward book owns pause")
	var selected: String = rewards.offers[0]
	check(rewards.inscribe(selected, 0), "book inscription accepted")
	check(rewards.choices.size() == 1 and rewards.pending.is_empty(), "one room reward consumed")
	check(selected not in rewards.offers_for("another_room"), "slotted blessing excluded from future offers")
	check(SaveSystem.load_data().flags.get(rewards._key, {}).get(room.clear_flag, "") == selected, "choice persisted through save serializer")
	check(not rewards.inscribe(selected, 0), "duplicate selection rejected")
	tree.set_open(false)
	await get_tree().create_timer(1.2).timeout
	check(not get_tree().paused, "book closing releases pause")
	var saved_key: String = rewards._key
	rewards.free()
	rewards = load("res://ui/arcana_rewards.gd").new()
	rewards.name = "ArcanaRewards"
	stage.add_child(rewards)
	rewards.set_process(false)
	rewards.scan_rooms()
	check(rewards.owns(selected) and rewards.pending.is_empty(), "reload restores choice without regrant")
	# Test actual player melee hook on an existing stationary training target.
	var dummy: EnemyCharacter = stage.find_child("TrainingDummy", true, false)
	if dummy == null:
		dummy = load("res://scenes/enemies/training_dummy.tscn").instantiate()
		stage.add_child(dummy)
	var area: Area3D = dummy.get_node("Direction/HurtArea3D")
	rewards.choices = {"a":"ember", "b":"frost", "c":"tempo", "d":"fury", "e":"resolve", "f":"reprise"}
	rewards.slots.assign(["ember", "frost", "tempo"])
	player._active_skill_cooldowns = {"active_fire_1": 5.0}
	player.rage = 0.0
	player._on_attack_hit(area)
	check(dummy._skill_burn_running and dummy.is_skill_slowed(), "melee hook applies burn and slow")
	check(is_equal_approx(player._active_skill_cooldowns["active_fire_1"], 4.5), "melee tempo reduces cooldown")
	check(is_equal_approx(player.rage, 12.5), "unslotted fury does not augment hit rage")
	player._on_attack_hit(area)
	check(is_equal_approx(player._active_skill_cooldowns["active_fire_1"], 4.5) and is_equal_approx(player.rage, 25.0), "multi-hit cannot bypass blessing cooldown")
	rewards.slots.assign(["resolve", "reprise", "fury"])
	player.stamina = 40.0
	var parry: Node = player.fsm.states.parry
	parry._enter()
	check(parry.try_parry(), "actual parry state succeeds")
	check(is_equal_approx(player.stamina, 60.0) and is_equal_approx(player.rage, 35.0), "successful parry restores stamina and rage")
	check(is_equal_approx(player._active_skill_cooldowns["active_fire_1"], 3.5), "parry reduces active cooldown")
	check(not parry.try_parry() and is_equal_approx(player.stamina, 60.0), "same parry cannot grant twice")
	parry._exit()
	rewards.cooldowns.clear()
	player.stamina = 99.0
	player.rage = 99.0
	player._active_skill_cooldowns["active_fire_1"] = 0.1
	rewards.on_parry(player)
	check(player.stamina == 100.0 and player.rage == 100.0 and player._active_skill_cooldowns["active_fire_1"] == 0.0, "resource and cooldown limits enforced")
	var other_stage := Node3D.new()
	add_child(other_stage)
	var other: Node = load("res://ui/arcana_rewards.gd").new()
	other_stage.add_child(other)
	other.set_process(false)
	check(other.choices.is_empty(), "different stage has no inherited blessings")
	other_stage.queue_free()
	# Pause belongs to the book.
	rewards.choices.clear()
	rewards.pending.assign([room.clear_flag])
	rewards.open_choice()
	await get_tree().create_timer(3.2).timeout
	tree.set_open(false)
	await get_tree().create_timer(1.2).timeout
	check(rewards.pending.size() == 1 and not get_tree().paused, "defer retains reward and unpauses")
	check(GameManager.flags.has(saved_key), "book closure retains saved progression")
	print("N116 RESULT: ", checks, " checks / ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
