extends Node3D

const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const DefendScript := preload("res://scenes/player/defend.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		printerr("FAIL: ", label)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1. Verify all 4 generated ancient rune shield PixelFX sheets & HUD icon + preserved slash/ice-shield
	for spec in [
		["arcane/rune-shield", 32, true],
		["arcane/rune-ground", 24, true],
		["arcane/rune-shield-perfect", 20, false],
		["arcane/rune-shield-break", 18, false],
	]:
		var fx_id: String = spec[0]
		var min_frames: int = spec[1]
		var expect_loop: bool = spec[2]
		var frames := BattleFX._load_pixelfx_frames(fx_id)
		_check(frames != null and frames.get_frame_count("default") >= min_frames, "PixelFX sheet loaded: %s (%d+ frames)" % [fx_id, min_frames])
		if frames != null:
			_check(frames.get_animation_loop("default") == expect_loop, "PixelFX loop flag: %s" % fx_id)

	_check(BattleFX.SLASH != null and BattleFX.SHIELD != null and BattleFX.EMBER_RING != null, "Existing slash & ice-shield resources preserved")
	_check(InputMap.has_action("defend"), "InputMap defines defend action")
	_check(GameSettings.ACTIONS.get("defend", "") == "Phòng thủ", "GameSettings maps defend -> Phòng thủ")

	# 2. Verify legacy parry -> defend binding migration in GameSettings
	var saved_snapshot := GameSettings.snapshot()
	var old_path := GameSettings.settings_path
	var tmp_cfg := "user://test_defend_migration.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 1)
	cfg.set_value("bindings", "parry", [{"key": KEY_N}, {}])
	cfg.save(tmp_cfg)
	GameSettings.settings_path = tmp_cfg
	GameSettings.load_settings()
	_check(GameSettings.bindings.has("defend") and GameSettings.bindings["defend"][0].get("key", 0) == KEY_N, "Legacy parry binding migrates cleanly to defend")
	GameSettings.settings_path = old_path
	GameSettings.restore(saved_snapshot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_cfg))

	# 3. Build minimal 3D arena with floor, camera, and Player
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	floor_shape.shape = box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 6.0, 9.0)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.9, 0.0))
	camera.make_current()

	var player := preload("res://scenes/player/player.tscn").instantiate() as Player
	add_child(player)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	for _i in 25:
		await get_tree().physics_frame
		if player.is_on_floor() and player.fsm.current_state == player.fsm.states.idle:
			break

	_check(player.fsm.states.has("defend"), "Player FSM has defend state")
	_check(player.fsm.states.has("parry") and player.fsm.states.parry == player.fsm.states.defend, "Legacy fsm.states.parry aliases defend state")
	_check(is_instance_valid(player.defend_shield_vfx) and not player.defend_shield_vfx.visible, "DefendShieldVFX created and initially hidden")
	_check(player.defend_shield_vfx.get_node_or_null("GroundRuneSeal") != null, "DefendShieldVFX has GroundRuneSeal layer")
	_check(player.defend_shield_vfx.get_node_or_null("ShieldRuneCircle") != null, "DefendShieldVFX has ShieldRuneCircle layer")
	_check(player.defend_shield_vfx.get_node_or_null("ShieldBackHalo") != null, "DefendShieldVFX has ShieldBackHalo layer")
	_check(player.defend_shield_vfx.get_node_or_null("ShieldRuneLight") != null, "DefendShieldVFX has ShieldRuneLight")

	var hud := player.get_node_or_null("Hud") as PlayerHUD
	_check(hud != null, "Player HUD present")
	if hud != null:
		var defend_icon := hud._load_action_icon("defend")
		_check(defend_icon != null and defend_icon.get_width() == 64, "HUD loads custom 64x64 action_defend.png icon")

	# 4. Sustained Defend: continuous mana drain + 75% damage reduction + no Hurt stagger
	player.max_health = 10.0
	player.health = 10.0
	player.stamina = 100.0
	player.parry_cooldown_timer = 0.0
	Input.action_press("defend")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.fsm.current_state == player.fsm.states.defend, "Holding defend enters Defend state")
	_check(player.defending and player.parrying, "Opening defend sets defending & parrying")
	_check(player.defend_shield_vfx.visible, "DefendShieldVFX becomes visible on defend")

	# Advance past perfect window into sustained GUARD
	var wait_frames := ceili((player.parry_window + 0.35) * 60.0)
	for _i in wait_frames:
		await get_tree().physics_frame
	_check(player.fsm.states.defend._phase == DefendScript.Phase.GUARD, "Holding past perfect window enters sustained GUARD phase")
	_check(player.defending and not player.parrying, "Sustained GUARD keeps defending=true and parrying=false")
	var mana_mid := player.stamina
	_check(mana_mid < 95.0 and mana_mid > 70.0, "Continuous mana drain active while holding Defend (mana=%.1f)" % mana_mid)
	for _i in 30:
		await get_tree().physics_frame
	_check(player.stamina < mana_mid - 5.0, "Mana continues draining while holding Defend (%.1f -> %.1f)" % [mana_mid, player.stamina])

	# Verify HUD status chip shows PHÒNG THỦ -75%
	var guard_statuses := player.get_hud_statuses()
	_check(guard_statuses.size() > 0 and str(guard_statuses[0].get("label", "")) == "PHÒNG THỦ -75%", "HUD status chip reports PHÒNG THỦ -75%")

	# Deliver a 2.0 damage hit while in sustained GUARD -> expect 75% reduction (0.5 HP lost)
	var hp_before_block := player.health
	var hurt_area := player.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt_area.take_damage(Vector3.LEFT, 2.0, null)
	await get_tree().physics_frame
	_check(is_equal_approx(player.health, hp_before_block - 0.5), "Sustained Defend reduces 2.0 damage by 75%% to 0.5 (HP %.2f -> %.2f)" % [hp_before_block, player.health])
	_check(player.fsm.current_state == player.fsm.states.defend, "Blocked hit does not stagger player into Hurt state")

	# Release Defend cleanly
	Input.action_release("defend")
	for _i in 15:
		await get_tree().physics_frame
	_check(player.fsm.current_state != player.fsm.states.defend and not player.defending, "Releasing defend exits Defend state")
	_check(not player.defend_shield_vfx.visible, "DefendShieldVFX hides on exit")

	# 5. Perfect Defend: 0 damage, 0 mana lost (full refund), knocks enemy back, spawns golden rune shockwave
	player.parry_cooldown_timer = 0.0
	player.health = 10.0
	player.stamina = 80.0
	var enemy := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
	add_child(enemy)
	enemy.global_position = player.global_position + Vector3(1.8, 0.0, 0.0)
	for _i in 4:
		await get_tree().physics_frame
	var enemy_dist_before := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z).length()
	var mana_before_perfect := player.stamina

	Input.action_press("defend")
	# Hold briefly inside PERFECT_WINDOW so some continuous mana ticks before impact
	for _i in 5:
		await get_tree().physics_frame
	_check(player.fsm.current_state == player.fsm.states.defend and player.parrying, "Player is inside Perfect Defend window")
	_check(player.stamina < mana_before_perfect, "Mana drains slightly while waiting inside window before hit")

	hurt_area.take_damage(Vector3.LEFT, 2.0, enemy)
	_check(player.health == 10.0, "Perfect Defend negates 100% incoming damage")
	_check(is_equal_approx(player.stamina, mana_before_perfect), "Perfect Defend refunds window mana so net mana lost is 0 (%.2f == %.2f)" % [player.stamina, mana_before_perfect])
	_check(player.fsm.states.defend._phase == DefendScript.Phase.PERFECT_COUNTER, "Perfect Defend enters PERFECT_COUNTER phase")
	_check(get_node_or_null("DefendPerfectGroundWave") != null and get_node_or_null("DefendPerfectAuraWave") != null, "Perfect Defend spawns golden ancient-rune shockwave VFX")

	# Let radial repulse physics run
	Input.action_release("defend")
	for _i in 20:
		await get_tree().physics_frame
	var enemy_dist_after := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z).length()
	_check(enemy_dist_after > enemy_dist_before + 0.6, "Perfect Defend physically knocks enemy back (%.2fm -> %.2fm)" % [enemy_dist_before, enemy_dist_after])

	# Also test projectile reflection on Perfect Defend
	for _i in 20:
		await get_tree().physics_frame
	player.parry_cooldown_timer = 0.0
	player.stamina = 70.0
	player._stamina_regen_delay = 1.0
	var bullet := preload("res://scenes/enemies/crab/barrel_bullet.tscn").instantiate() as RigidBody3D
	add_child(bullet)
	bullet.global_position = player.global_position + Vector3(1.5, 0.8, 0.0)
	bullet.linear_velocity = Vector3(-8.0, 0.0, 0.0)
	Input.action_press("defend")
	await get_tree().physics_frame
	await get_tree().physics_frame
	hurt_area.take_damage(Vector3.LEFT, 1.0, bullet)
	_check(bool(bullet.get("_reflected")), "Perfect Defend reflects enemy projectiles")
	_check(is_equal_approx(player.stamina, 70.0), "Perfect Defend projectile reflect costs 0 mana (%.2f)" % player.stamina)
	Input.action_release("defend")
	bullet.queue_free()
	enemy.queue_free()
	for _i in 30:
		await get_tree().physics_frame

	# 6. Guard Break: holding Defend until mana hits 0 shatters shield & triggers StaminaExhausted
	player.parry_cooldown_timer = 0.0
	player.stamina = 7.0
	Input.action_press("defend")
	for _i in 45:
		await get_tree().physics_frame
		if player.stamina_exhausted:
			break
	Input.action_release("defend")
	_check(player.stamina <= 0.001, "Continuous drain reaches 0 mana on Guard Break")
	_check(player.stamina_exhausted, "Guard Break triggers StaminaExhausted")
	_check(not player.defending and not player.defend_shield_vfx.visible, "Guard Break drops shield and hides VFX")
	_check(get_node_or_null("DefendShieldBreakFX") != null, "Guard Break spawns DefendShieldBreakFX shatter")

	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
