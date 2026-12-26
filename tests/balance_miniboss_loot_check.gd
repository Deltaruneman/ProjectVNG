extends Node3D

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const EXP_SCENE := preload("res://levels/objects/experience_point/exp_point.tscn")
const GOLD_SCENE := preload("res://levels/objects/experience_point/gold_coin.tscn")
const CHEST_SCENE := preload("res://levels/objects/experience_point/floor_clear_chest.tscn")

var _passed := 0
var _failed := 0
var _capture_dir := ""


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		printerr("FAIL: ", label)


func _frames(count := 2) -> void:
	for _i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _capture(label: String) -> void:
	if _capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var path := _capture_dir.path_join(label + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURED: ", path)


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			_capture_dir = arg.trim_prefix("--capture-dir=")
	get_tree().create_timer(90.0, true).timeout.connect(func() -> void:
		printerr("TIMEOUT in balance_miniboss_loot_check")
		get_tree().quit(4)
	)
	call_deferred("_run")


func _run() -> void:
	SaveSystem.save_path = "user://balance-miniboss-loot-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)

	# 1. Verify all 9 generated PixelFX sheets + 2 HUD icons + preserved slash/shield
	for spec in [
		["pickups/gold-coin", 16, true],
		["pickups/gold-burst", 14, false],
		["pickups/exp-orb", 16, true],
		["melee/enemy-cleave", 12, false],
		["bosses/reaper-scythe-wave", 12, true],
		["bosses/reaper-void-spikes", 16, false],
		["bosses/necro-skull-bolt", 12, true],
		["bosses/necro-soul-nova", 18, false],
		["bosses/slime-magma-wave", 16, false],
	]:
		var fx_id: String = spec[0]
		var min_frames: int = spec[1]
		var expect_loop: bool = spec[2]
		var frames := BattleFX._load_pixelfx_frames(fx_id)
		_check(frames != null and frames.get_frame_count("default") >= min_frames, "PixelFX loaded: %s (%d+ frames)" % [fx_id, min_frames])
		if frames != null:
			_check(frames.get_animation_loop("default") == expect_loop, "PixelFX loop mode: %s" % fx_id)

	var gold_icon := _load_tex("res://assets/ui/arcana/icon-gold-coin.png")
	var exp_icon := _load_tex("res://assets/ui/arcana/icon-exp-orb.png")
	_check(gold_icon != null and gold_icon.get_width() == 64, "HUD gold coin icon 64x64 loaded")
	_check(exp_icon != null and exp_icon.get_width() == 64, "HUD EXP crystal icon 64x64 loaded")
	_check(BattleFX.SLASH != null and BattleFX.SHIELD != null and BattleFX.EMBER_RING != null, "Existing slash & ice-shield preserved")

	# 2. Build clean 3D test arena
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("1f1b2e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 1.0
	add_child(env)

	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	floor_shape.shape = box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 8.5, 11.5)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.8, 0.0))
	camera.make_current()

	var player := preload("res://scenes/player/player.tscn").instantiate() as Player
	player.name = "Player"
	add_child(player)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.invincible = true
	await _frames(15)

	var hud := player.get_node_or_null("Hud") as PlayerHUD
	_check(hud != null and not hud._gold_panel.visible and hud._gold_label.text == str(GameManager.gold), "GoldCounter starts hidden at the saved balance")

	# 3. Verify EXP orb & Gold coin pickups (visual sprites + collection + HUD update)
	var exp_orb := EXP_SCENE.instantiate() as ExpPointPickup
	exp_orb.attraction_delay = 5.0
	add_child(exp_orb)
	exp_orb.global_position = Vector3(-1.4, 0.0, 1.2)
	var gold_coin = GOLD_SCENE.instantiate()
	gold_coin.amount = 15
	gold_coin.attraction_delay = 5.0
	add_child(gold_coin)
	gold_coin.global_position = Vector3(1.4, 0.0, 1.2)
	await _frames(4)
	_check(exp_orb.get_node_or_null("Orb/ExpOrbSprite") is AnimatedSprite3D, "ExpPointPickup renders animated ExpOrbSprite")
	_check(gold_coin.get_node_or_null("CoinVisual/GoldCoinSprite") is AnimatedSprite3D, "GoldCoinPickup renders animated GoldCoinSprite")
	await _capture("01_pickups_orb_and_coin")

	var exp_before := GameManager.experience
	var gold_before := GameManager.gold
	exp_orb.attraction_delay = 0.0
	gold_coin.attraction_delay = 0.0
	for _i in 60:
		await _frames(1)
		if not is_instance_valid(exp_orb) and not is_instance_valid(gold_coin):
			break
	_check(GameManager.experience > exp_before, "EXP orb homing awards experience")
	_check(GameManager.gold == gold_before + 15, "Gold coin homing awards +15 gold")
	_check(hud._gold_panel.visible and hud._gold_displayed >= gold_before and hud._gold_displayed < GameManager.gold, "Coin pickup starts the count at the old balance")
	await _frames(8)
	var counting := hud._gold_displayed
	_check(counting > gold_before and counting < GameManager.gold, "HUD shows an intermediate balance")
	GameManager.award_gold(10)
	_check(hud._gold_displayed == counting, "A second pickup continues from the displayed amount")
	await _frames(35)
	_check(hud._gold_panel.visible and hud._gold_label.text == str(GameManager.gold), "GoldCounter reaches the combined total")
	await _capture("01_gold_total")
	await _frames(100)
	_check(not hud._gold_panel.visible, "GoldCounter fades out after the last pickup")

	# 4. Verify Chest drops money + EXP + items
	var chest := CHEST_SCENE.instantiate()
	chest.chest_id = "test_money_chest_boss"
	chest.offscreen_indicator_enabled = false
	add_child(chest)
	chest.global_position = Vector3(0.0, 0.0, -2.0)
	await _frames(3)
	var gold_pre_chest := GameManager.gold
	chest._open()
	await _frames(45)
	var chest_state: Dictionary = GameManager.flags.get("chest_loot:test_money_chest_boss", {})
	var rolled_coins := int(chest_state.get("gold_coins", 0))
	_check(rolled_coins >= 10, "Boss chest rolls gold coins (%d)" % rolled_coins)
	var coin_drops := 0
	for drop in get_tree().get_nodes_in_group("chest_drops"):
		if int(drop.get("gold_amount")) > 0:
			coin_drops += 1
	_check(coin_drops >= 1, "Chest spawns spinning ChestGoldCoin pickups (%d visible)" % coin_drops)
	await _capture("02_chest_money_burst")
	for _i in 120:
		await _frames(1)
		if get_tree().get_nodes_in_group("chest_drops").is_empty():
			break
	_check(GameManager.gold >= gold_pre_chest + rolled_coins * 5, "Collecting chest coins grants expected gold (+%d)" % (GameManager.gold - gold_pre_chest))

	# 5. Verify Melee Enemy Rebalance (Skeleton Warrior, Evil Wizard 2, Castle Elites)
	var skel := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	add_child(skel)
	skel.global_position = Vector3(-4.0, 0.05, 0.0)
	skel.found_player = player
	await _frames(3)
	_check(skel.movement_speed >= 5.0, "SkeletonWarrior faster movement_speed (%.2f)" % skel.movement_speed)
	_check(float(skel.get("attack_range")) >= 2.5, "SkeletonWarrior larger attack_range (%.2f)" % float(skel.get("attack_range")))
	_check(EnemyCharacter.MAX_ENGAGED_MOBS >= 4 and EnemyCharacter.HEAVY_ATTACK_INTERVAL <= 4.0, "EnemyCharacter aggression constants boosted")
	skel.tactics.begin(Vector3.RIGHT, false)
	_check(skel.tactics.dash_speed >= 10.0 and skel.tactics.dash_duration >= 0.25, "Melee tactics lunge faster and farther (speed=%.1f dur=%.2f)" % [skel.tactics.dash_speed, skel.tactics.dash_duration])
	skel.tactics.cancel()
	skel.state = &"attack"
	skel.attack_direction = Vector3.RIGHT
	skel.attack()
	await _frames(2)
	_check(find_child("EnemyCleaveFX", true, false) != null, "Melee enemy attack spawns wide EnemyCleaveFX")
	await _capture("03_melee_big_cleave")
	# Verify enemy death drops spinning gold coins
	var coins_before := get_tree().get_nodes_in_group("gold_coin_pickups").size()
	skel.take_damage(999.0)
	await _frames(4)
	_check(get_tree().get_nodes_in_group("gold_coin_pickups").size() > coins_before, "Defeated enemy drops spinning GoldCoinPickup(s)")
	skel.queue_free()
	for c in get_tree().get_nodes_in_group("gold_coin_pickups"):
		c.queue_free()
	for e in get_tree().get_nodes_in_group("exp_point_pickups"):
		e.queue_free()

	var duelist := preload("res://scenes/enemies/arcane/evil_wizard_2.tscn").instantiate() as EnemyCharacter
	add_child(duelist)
	duelist.global_position = Vector3(-3.0, 0.05, 0.0)
	await _frames(2)
	_check(duelist.movement_speed >= 4.2 and float(duelist.get("attack_range")) >= 2.6, "EvilWizard2 rebalanced speed & reach")
	duelist.queue_free()

	var gw := preload("res://scenes/enemies/evolved/castle_grandwarrior.tscn").instantiate() as EnemyCharacter
	add_child(gw)
	gw.global_position = Vector3(-3.0, 0.05, 0.0)
	await _frames(2)
	_check(gw.movement_speed >= 6.0 and float(gw.get("attack_range")) >= 3.5, "CastleGrandWarrior rebalanced speed & reach")
	gw.queue_free()

	# 6. Verify Basement Mini-Boss 1: Undead Executioner (new animations + 5 skills + enrage)
	var exec := preload("res://scenes/enemies/arcane/undead_executioner.tscn").instantiate() as EnemyCharacter
	add_child(exec)
	exec.global_position = Vector3(-3.5, 0.05, -1.0)
	exec.found_player = player
	await _frames(3)
	for clip in [&"attack", &"skill", &"summon", &"phantom_dash", &"scythe_wave", &"void_eruption"]:
		_check(exec.anim_player.has_animation(clip), "UndeadExecutioner has animation: " + str(clip))
	exec.attack_direction = Vector3.RIGHT
	exec.state = &"scythe_wave"
	exec.attack()
	var scythe_normal: int = exec.zones.size()
	_check(scythe_normal == 3, "Executioner scythe_wave spawns 3 spectral crescents (%d)" % scythe_normal)
	exec.enraged = true
	exec.state = &"scythe_wave"
	exec.attack()
	_check(exec.zones.size() == scythe_normal + 5, "Enraged Executioner scythe_wave spawns 5 crescents")
	exec.state = &"void_eruption"
	exec.attack()
	_check(get_tree().get_nodes_in_group("boss_hazards").size() >= 4, "Executioner void_eruption spawns staggered spike hazards")
	exec._play(&"phantom_dash")
	_check(exec._dash_remaining > 0.3, "Executioner phantom_dash triggers high-speed shadow lunge")
	await _frames(3)
	await _capture("04_executioner_skills")
	exec._die()
	await _frames(2)
	exec.queue_free()
	await _frames(2)

	# 7. Verify Basement Mini-Boss 2: Necromancer (unused row 4 + 5 skills + enrage)
	var necro := preload("res://scenes/enemies/arcane/necromancer.tscn").instantiate() as EnemyCharacter
	add_child(necro)
	necro.global_position = Vector3(-4.0, 0.05, -1.0)
	necro.found_player = player
	await _frames(3)
	for clip in [&"attack", &"summon", &"skull_barrage", &"dark_rift", &"soul_nova"]:
		_check(necro.anim_player.has_animation(clip), "Necromancer has animation: " + str(clip))
	necro.attack_direction = Vector3.RIGHT
	necro.attack_target = player.global_position + Vector3.UP * 0.7
	necro.state = &"skull_barrage"
	necro.attack()
	var skulls_normal: int = necro.zones.size()
	_check(skulls_normal == 3, "Necromancer skull_barrage spawns 3 skull bolts (%d)" % skulls_normal)
	necro.enraged = true
	necro.state = &"dark_rift"
	necro.attack()
	_check(get_tree().get_nodes_in_group("boss_hazards").size() >= 3, "Necromancer dark_rift spawns cursed rune cascade hazards")
	necro.state = &"soul_nova"
	necro.attack()
	await _frames(3)
	await _capture("05_necromancer_skills")
	necro._die()
	await _frames(2)
	necro.queue_free()
	await _frames(2)

	# 8. Verify Basement Mini-Boss 3: Demon Slime (4 skills + animations + gold drop)
	var slime := preload("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate() as EnemyCharacter
	add_child(slime)
	slime.global_position = Vector3(-4.5, 0.05, -1.0)
	slime.found_player = player
	await _frames(3)
	for clip in [&"attack", &"flame_leap", &"magma_breath", &"inferno_slam"]:
		_check(slime.anim_player.has_animation(clip), "DemonSlime has animation: " + str(clip))
	slime.attack_direction = Vector3.RIGHT
	slime.state = &"magma_breath"
	slime._impacted = false
	slime.breath_impact()
	_check(slime._owned.size() == 3, "DemonSlime magma_breath fires 3 magma fireballs (%d)" % slime._owned.size())
	slime.phase = 2
	slime.state = &"inferno_slam"
	slime._impacted = false
	slime.eruption_impact()
	_check(get_tree().get_nodes_in_group("boss_hazards").size() >= 4, "DemonSlime inferno_slam spawns volcanic magma hazards")
	await _frames(3)
	await _capture("06_demon_slime_skills")
	slime._die()
	await _frames(2)
	slime.queue_free()
	await _frames(2)

	# 9. Verify new-attack hitbox telegraphs (compound dash+slash, exact footprints, lifetime until impact)
	# 9a. Executioner phantom_dash: shows BOTH dash lane AND post-dash slash ring before dashing/slashing
	var exec_t := preload("res://scenes/enemies/arcane/undead_executioner.tscn").instantiate() as EnemyCharacter
	add_child(exec_t)
	exec_t.global_position = Vector3(-4.0, 0.05, 0.0)
	exec_t.found_player = player
	exec_t.set_physics_process(false)
	await _frames(2)
	exec_t.attack_direction = Vector3.RIGHT
	exec_t._cast_origin = exec_t.global_position
	exec_t._prepare_attack(&"phantom_dash")
	await _frames(2)
	_check(is_instance_valid(exec_t.attack_warning) and exec_t.attack_warning.top_level, "Executioner phantom_dash lane is world-anchored (top_level)")
	_check(is_instance_valid(exec_t._slash_warning) and exec_t._slash_warning.top_level, "Executioner phantom_dash shows post-dash slash ring BEFORE dashing/slashing")
	if is_instance_valid(exec_t._slash_warning):
		var slash_radius: float = exec_t._slash_warning.mesh.get_aabb().size.x * 0.5
		_check(absf(slash_radius - exec_t.attack_range * 1.22) < 0.12, "Executioner phantom_dash slash ring matches exact slash reach (%.2f vs %.2f)" % [slash_radius, exec_t.attack_range * 1.22])
		var ring_dist: float = Vector2(exec_t._slash_warning.global_position.x - exec_t.global_position.x, exec_t._slash_warning.global_position.z - exec_t.global_position.z).length()
		_check(ring_dist > 3.5, "Executioner phantom_dash slash ring sits at predicted dash landing spot (dist=%.2f)" % ring_dist)
	await _capture("07_executioner_dash_and_slash_hitbox")
	# Advance into dash -> finish dash -> verify dash lane clears while slash ring stays at landing spot until final slash
	exec_t._play(&"phantom_dash")
	exec_t.global_position = exec_t._dash_end_pos
	exec_t._dash_remaining = 0.0
	exec_t._on_phantom_dash_landed()
	await _frames(2)
	_check(is_instance_valid(exec_t._slash_warning) and exec_t.attack_warning == exec_t._slash_warning, "Executioner phantom_dash keeps slash ring visible after dash until slashing")
	exec_t.attack() # 1st slash
	_check(is_instance_valid(exec_t._slash_warning), "Executioner phantom_dash keeps slash ring through 1st slash for 2nd slash")
	exec_t.attack() # 2nd slash
	await _frames(1)
	_check(not is_instance_valid(exec_t.attack_warning) and not is_instance_valid(exec_t._slash_warning), "Executioner phantom_dash clears slash ring after final slash")

	# 9b. Executioner void_eruption (enraged): 4 line + 2 flank exact rings
	exec_t.enraged = true
	exec_t.global_position = Vector3(-4.5, 0.05, 0.0)
	exec_t.attack_direction = Vector3.RIGHT
	exec_t._prepare_attack(&"void_eruption")
	await _frames(2)
	_check(is_instance_valid(exec_t.attack_warning) and exec_t._extra_warnings.size() == 5, "Enraged Executioner void_eruption previews all 6 exact spike circles (1 + %d)" % exec_t._extra_warnings.size())
	await _capture("08_executioner_void_eruption_hitbox")
	exec_t._play(&"void_eruption")
	exec_t.attack()
	await _frames(1)
	_check(not is_instance_valid(exec_t.attack_warning) and exec_t._extra_warnings.is_empty(), "Executioner void_eruption clears preview rings when hazards spawn")
	exec_t._die()
	exec_t.queue_free()
	await _frames(2)

	# 9c. Necromancer dark_rift (enraged) & soul_nova top_level
	var necro_t := preload("res://scenes/enemies/arcane/necromancer.tscn").instantiate() as EnemyCharacter
	add_child(necro_t)
	necro_t.global_position = Vector3(-4.0, 0.05, 0.0)
	necro_t.found_player = player
	necro_t.set_physics_process(false)
	necro_t.enraged = true
	necro_t.attack_direction = Vector3.RIGHT
	necro_t.attack_target = Vector3(1.0, 0.75, 0.0)
	necro_t._prepare_attack(&"dark_rift")
	await _frames(2)
	_check(is_instance_valid(necro_t.attack_warning) and necro_t._extra_warnings.size() == 3, "Enraged Necromancer dark_rift previews all 4 exact 1.65m rune rings (1 + %d)" % necro_t._extra_warnings.size())
	await _capture("09_necromancer_dark_rift_hitbox")
	necro_t._play(&"dark_rift")
	necro_t.attack()
	await _frames(1)
	_check(not is_instance_valid(necro_t.attack_warning) and necro_t._extra_warnings.is_empty(), "Necromancer dark_rift clears preview rings when hazards spawn")
	necro_t._prepare_attack(&"soul_nova")
	await _frames(1)
	_check(is_instance_valid(necro_t.attack_warning) and necro_t.attack_warning.top_level, "Necromancer soul_nova warning is world-anchored")
	necro_t._play(&"soul_nova")
	necro_t.attack()
	await _frames(1)
	_check(not is_instance_valid(necro_t.attack_warning), "Necromancer soul_nova clears warning immediately on blast")
	necro_t._die()
	necro_t.queue_free()
	await _frames(2)

	# 9d. Demon Slime flame_leap (lane + landing ring stays during airborne leap!) & inferno_slam exact radius
	var slime_t := preload("res://scenes/enemies/demon_slime/demon_slime.tscn").instantiate() as EnemyCharacter
	add_child(slime_t)
	slime_t.global_position = Vector3(-4.5, 0.05, 0.0)
	slime_t.found_player = player
	slime_t.set_physics_process(false)
	await _frames(2)
	slime_t.begin_attack(&"flame_leap")
	await _frames(2)
	_check(is_instance_valid(slime_t._warning) and slime_t._extra_warnings.size() == 1, "DemonSlime flame_leap shows both landing ring and leap path lane")
	if is_instance_valid(slime_t._warning):
		var leap_r: float = slime_t._warning.mesh.get_aabb().size.x * 0.5
		_check(absf(leap_r - 3.5) < 0.1, "DemonSlime flame_leap landing ring matches exact 3.5m impact radius (%.2f)" % leap_r)
	await _capture("10_demon_slime_flame_leap_hitbox")
	# Simulate end of windup -> airborne leap -> warning must remain visible!
	slime_t._windup = 0.01
	slime_t._physics_process(0.02)
	await _frames(1)
	_check(slime_t.state == &"flame_leap" and is_instance_valid(slime_t._warning), "DemonSlime flame_leap keeps landing ring visible while airborne before slam")
	slime_t.leap_impact()
	await _frames(1)
	_check(not is_instance_valid(slime_t._warning), "DemonSlime flame_leap clears landing ring on slam impact")
	slime_t.state = &"idle"
	slime_t.begin_attack(&"inferno_slam")
	await _frames(1)
	if is_instance_valid(slime_t._warning):
		var slam_r: float = slime_t._warning.mesh.get_aabb().size.x * 0.5
		_check(absf(slam_r - 4.2) < 0.1, "DemonSlime inferno_slam ring matches exact 4.2m slam radius (%.2f)" % slam_r)
	slime_t._die()
	slime_t.queue_free()
	await _frames(2)

	# 9e. Melee mob (SkeletonWarrior) dash+slash compound telegraph
	var skel_t := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	add_child(skel_t)
	skel_t.global_position = Vector3(-4.0, 0.05, 0.0)
	skel_t.found_player = player
	skel_t.set_physics_process(false)
	await _frames(2)
	skel_t.attack_direction = Vector3.RIGHT
	skel_t.tactics.begin(Vector3.RIGHT, false)
	await _frames(2)
	_check(is_instance_valid(skel_t.tactics.warning) and is_instance_valid(skel_t.tactics.slash_warning), "SkeletonWarrior lunge shows BOTH dash lane AND post-dash slash sector before slashing")
	await _capture("11_melee_mob_dash_and_slash_hitbox")
	skel_t.tactics.windup = 0.01
	skel_t.tactics.update(0.02)
	await _frames(1)
	_check(not is_instance_valid(skel_t.tactics.warning) and is_instance_valid(skel_t.tactics.slash_warning), "SkeletonWarrior keeps post-dash slash sector visible through lunge before cleave")
	skel_t.attack()
	await _frames(1)
	_check(not is_instance_valid(skel_t.tactics.slash_warning), "SkeletonWarrior clears post-dash slash sector on cleave impact")
	skel_t.queue_free()

	# 9f. CastleGrandWarrior charge telegraph stays world-anchored until impact
	var gw_t := preload("res://scenes/enemies/evolved/castle_grandwarrior.tscn").instantiate() as EnemyCharacter
	add_child(gw_t)
	gw_t.global_position = Vector3(-4.0, 0.05, 0.0)
	gw_t.found_player = player
	gw_t.set_physics_process(false)
	await _frames(2)
	gw_t.begin_action("charge")
	await _frames(1)
	_check(is_instance_valid(gw_t._warning) and gw_t._warning.top_level, "CastleGrandWarrior charge warning is world-anchored")
	gw_t._start_strike()
	await _frames(1)
	_check(is_instance_valid(gw_t._warning), "CastleGrandWarrior keeps charge warning visible during lunge until impact")
	gw_t.attack()
	await _frames(1)
	_check(not is_instance_valid(gw_t._warning), "CastleGrandWarrior clears charge warning on impact")
	gw_t.queue_free()

	print("BALANCE_MINIBOSS_LOOT_RESULT %d/%d FAILURES=%d" % [_passed, _passed + _failed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
