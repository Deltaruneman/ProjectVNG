extends Node

const BASE := "res://levels/level_1/"
var failures := 0
var checks := 0


func _ready() -> void:
	if not OS.get_user_data_dir().contains("BasementEconomyTrial"):
		push_error("Run only in an isolated BasementEconomyTrial project.")
		get_tree().quit(2)
		return
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func arrived(floor_number: int) -> Stage:
	return await arrived_at(BASE + "basement_%d.tscn" % floor_number)


func arrived_at(path: String) -> Stage:
	for i in 900:
		await frames(1)
		var stage := GameManager.current_stage as Stage
		if is_instance_valid(stage) and stage.scene_file_path == path and not GameManager.is_changing():
			var story := stage.get_node_or_null("BasementStory")
			if story != null:
				story.set_process(false)
			var rewards := stage.get_node_or_null("ArcanaRewards")
			if rewards != null:
				rewards.set_process(false)
			stage.player.invincible = true
			stage.player.movement_enabled = false
			return stage
	check(false, "arrived at " + path)
	get_tree().quit(2)
	return null


func on_stage_changed(stage: Node) -> void:
	var mentor := stage.get_node_or_null("MentorGuide")
	if mentor != null:
		mentor._automatic_dialogue = false


func fight(stage: Stage, room_path: String, expected_gold: int, expected_level: int, expected_exp: int) -> BasementRoom:
	var room := stage.get_node(room_path) as BasementRoom
	var waves := room.wave_spawner
	waves.inter_wave_delay = 0.15
	stage.player.global_position = room.get_node("Trigger").global_position
	var wave_counts: Dictionary = {}
	var exercise_fall := room_path == "B1/Room2" and OS.get_cmdline_user_args().has("exercise-fall")
	var onboarding := stage.get_node_or_null("B1/Onboarding")
	for i in 650:
		await frames(1)
		if onboarding != null and onboarding._point_prompt:
			onboarding._close_point_prompt()
		if room.is_cleared:
			break
		for actor in waves.enemies_container.get_children():
			if actor is EnemyCharacter and actor.visible and actor.health > 0 and not waves._spawning_wave:
				if exercise_fall:
					exercise_fall = false
					waves._on_enemy_fell(actor)
					wave_counts[waves._active_wave] = int(wave_counts.get(waves._active_wave, 0)) + 1
					continue
				actor.invincible = false
				actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 99999, stage.player)
				if actor.health <= 0:
					wave_counts[waves._active_wave] = int(wave_counts.get(waves._active_wave, 0)) + 1
	check(room.is_cleared and wave_counts.size() == 2, "%s clears both native waves %s" % [room_path, wave_counts])
	if not room.is_cleared:
		print("WAVE_BLOCK ", waves._active_wave, " paused=", get_tree().paused,
			" pending=", waves._pending_spawns, " remaining=", waves._remaining.size())
	check(GameManager.gold == expected_gold, "%s gold %d expected %d" % [room_path, GameManager.gold, expected_gold])
	check(GameManager.player_level == expected_level and GameManager.experience == expected_exp,
		"%s level %d and remaining EXP %d" % [room_path, GameManager.player_level, GameManager.experience])
	return room


func open_boss_chest(room: BasementRoom) -> void:
	await frames(4)
	check(room.clear_reward.get_child_count() == 1, "boss chest exists")
	if room.clear_reward.get_child_count() != 1:
		return
	var chest := room.clear_reward.get_child(0)
	chest._open()
	var key := "chest_loot:" + room.clear_reward_chest_id
	var state: Dictionary = GameManager.flags.get(key, {})
	check(state.get("gold_coins", -1) == 0 and state.get("exp_drops", -1) == 0
		and not state.get("items", []).is_empty(), "new boss chest rolls items only")
	await frames(45)


func run() -> void:
	get_tree().current_scene = null
	SaveSystem.save_path = "user://basement-economy-test.json"
	Engine.time_scale = 3.0
	GameManager.stage_changed.connect(on_stage_changed)
	GameManager.new_game()
	for flag in ["story_possession", "story_basement_practice", "story_aside_art",
		"story_b1_executioner_intro", "story_b1_clear", "b1_wave_point_hint", "story_b2_arrival",
		"story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b2_clear", "story_b3_arrival"]:
		GameManager.flags[flag] = true
	var b1 := await arrived(1)
	if b1 == null:
		return
	check(GameManager.gold == 50 and GameManager.skill_points == 1, "native New Game wallet and skill point")
	check(GameManager.spend_skill_point("form_wind") and GameManager.spend_skill_point("active_wind_1"), "select Wind and unlock Z")
	await fight(b1, "B1/Room2", 73, 2, 160)
	check(GameManager.spend_skill_point("active_wind_2"), "unlock X")
	var boss := await fight(b1, "B1/Room3", 107, 4, 170)
	if OS.get_cmdline_user_args().has("open-chests"):
		await open_boss_chest(boss)
	check(GameManager.spend_skill_point("upgrade_wind_z"), "upgrade Z")
	b1.player.global_position = b1.get_node("B1/ExitToB2").global_position
	var b2 := await arrived(2)
	if b2 == null:
		return
	check(GameManager.gold == 107 and b2.has_node("FloorMerchant"), "carry 107 to Seller B2")
	await fight(b2, "B2/Room1", 141, 5, 260)
	await fight(b2, "B2/Room2", 171, 6, 280)
	check(GameManager.spend_skill_point("upgrade_wind_x"), "upgrade X")
	boss = await fight(b2, "B2/Room3", 223, 8, 0)
	if OS.get_cmdline_user_args().has("open-chests"):
		await open_boss_chest(boss)
	b2.player.global_position = b2.get_node("B2/ExitToB3").global_position
	var b3 := await arrived(3)
	if b3 == null:
		return
	check(GameManager.gold == 223 and GameManager.skill_points == 2, "Seller B3 wallet 223 and exactly 2 SP")
	check(GameManager.is_skill_upgraded("active_wind_1") and GameManager.is_skill_upgraded("active_wind_2"), "both skill upgrades persist through transition")
	GameManager.change_stage(BASE + "basement_3.tscn", "f3_start", false)
	b3 = await arrived(3)
	if b3 == null:
		return
	check(GameManager.gold == 223 and GameManager.skill_points == 2, "reload does not duplicate wave rewards")
	check(GameManager.spend_skill_point("ultimate_wind_2") and GameManager.skill_points == 0, "buy Ultimate with those 2 SP")
	var merchant := b3.get_node("FloorMerchant")
	b3.player.global_position = merchant.get_node("SeedMerchant").global_position + Vector3.LEFT
	await frames(5)
	merchant._talk()
	check(merchant.opened, "nearby B3 Seller opens")
	var second_potion := "healing_potion" if OS.get_cmdline_user_args().has("same-potions") else "venom_potion"
	for item in ["healing_potion", second_potion, "armor"]:
		merchant._trade_item("buy", item)
		merchant._accept_trade()
	var bought: Array = GameManager.inventory.items.values()
	for item in ["healing_potion", second_potion, "armor"]:
		check(bought.any(func(entry): return entry.get("definition") == item), "merchant granted " + item)
	check(GameManager.gold == 3, "two potions and mid-tier armor leave 3 gold")
	for potion in ["healing_potion", "venom_potion", "strength_potion", "protection_potion"]:
		check(merchant.trade_offers().get(potion) == 45 and GameManager.trade_sell_price(potion) == 9,
			potion + " uses 45/9")
	check(GameManager.trade_sell_price("armor") == 26 and GameManager.trade_sell_price("time_rune") == 36
		and GameManager.trade_sell_price("moon_herb") == 10 and GameManager.trade_sell_price("blood_rune") == 12,
		"shared sell prices cover armor, charms, herb and quest reward")
	if OS.get_cmdline_user_args().has("check-garden"):
		await check_garden_seed_trade()
	print("BASEMENT_ECONOMY_RESULT ", checks - failures, "/", checks, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)


func check_garden_seed_trade() -> void:
	GameManager.flags["story_garden_first_arrival_seen"] = true
	GameManager.change_stage(BASE + "garden.tscn", "garden_start", false)
	var garden := await arrived_at(BASE + "garden.tscn")
	if garden == null:
		return
	var farm := garden.get_node("Farm")
	garden.player.global_position = farm.get_node("SeedMerchant").global_position + Vector3.LEFT
	GameManager.award_gold(27, "fixture:garden_wallet")
	var before := int(farm.data.seeds.get("broccoli", 0))
	farm._show_panel(null, "shop")
	farm.choices.get_node("Seed_broccoli").pressed.emit()
	farm._accept_trade()
	check(GameManager.gold == 15 and int(farm.data.seeds.get("broccoli", 0)) == before + 1, "Garden buys one seed for 15")
	var sell_card := farm.choices.get_node_or_null("SellSeed_broccoli") as Button
	check(sell_card != null, "Garden shows sell action for owned seed")
	if sell_card == null:
		return
	sell_card.pressed.emit()
	farm._accept_trade()
	check(GameManager.gold == 18 and int(farm.data.seeds.get("broccoli", 0)) == before, "Garden sells an unplanted seed for 3")
	check(int(SaveSystem.load_data().flags.garden_farm_v1.seeds.get("broccoli", 0)) == before, "seed sale persists")
