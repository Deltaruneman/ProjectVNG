extends Node3D

const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")
const DAMAGE_NUMBERS := preload("res://ui/combat_damage_number.gd")

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)


func wait_frames(count: int = 2) -> void:
	for i in count:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(60.0, true).timeout.connect(func() -> void: get_tree().quit(2))
	run.call_deferred()


func run() -> void:
	get_window().size = Vector2i(1152, 648)
	SaveSystem.save_path = "user://juice-feedback-fixture.json"
	get_tree().current_scene = null
	GameManager.reset()
	GameManager._booted = true

	# 1. Package A: UIFeedback sounds, MainMenu parallax/motes, button sheen/scale
	for kind: String in ["hover", "confirm", "cancel", "tab", "equip", "upgrade", "error", "pickup", "cooldown_ready", "heal", "level_up", "footstep_stone", "footstep_dirt"]:
		var stream := UI_FEEDBACK._sound_stream(kind)
		check(stream != null and stream.data.size() > 64, "UIFeedback stream synthesized: " + kind)

	var menu := preload("res://ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	await wait_frames(5)
	check(menu._content_root.get_node_or_null("ArcaneMotes") != null, "MainMenu mounts ArcaneMotes")
	check(menu.new_button.has_meta(&"ui_feedback_attached"), "MainMenu buttons attach UIFeedback")
	check(menu.new_button.get_node_or_null("UISheen") != null, "MainMenu buttons mount UISheen")
	var base_showcase_x: float = menu._showcase.position.x
	menu._pointer_parallax = Vector2(1.0, 0.5)
	await wait_frames(6)
	check(absf(menu._showcase.position.x - base_showcase_x) > 0.25, "MainMenu pointer parallax moves showcase")
	menu.new_button.mouse_entered.emit()
	await wait_frames(5)
	check(menu.new_button.scale.x > 1.005, "Hover scales MainMenu button up")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://juice_main_menu.png")
	menu.new_button.mouse_exited.emit()
	menu.queue_free()
	await wait_frames(3)

	# SkillTreeNode hover scale & available pulse
	var skill_node := SkillTreeNode.new()
	skill_node.available = true
	skill_node.title_text = "Test"
	get_tree().root.add_child(skill_node)
	await wait_frames(3)
	skill_node.mouse_entered.emit()
	await wait_frames(5)
	check(skill_node.scale.x > 1.01, "SkillTreeNode scales up on hover")
	skill_node.queue_free()
	await wait_frames(2)

	# 2. Package B + C inside live Garden stage (no blocking intro dialog)
	GameManager.flags["story_garden_first_arrival_seen"] = true
	GameManager.change_stage("res://levels/level_1/garden.tscn", "garden_start", false)
	var stage: Stage = null
	for i in 480:
		await get_tree().process_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage):
			stage = GameManager.current_stage
			break
	await wait_frames(8)
	check(stage != null, "Garden stage loads cleanly")
	if stage == null:
		print("JUICE_CHECK_SUMMARY checks=%d failures=%d" % [checks, failures])
		get_tree().quit(1)
		return

	var player := stage.player
	check(player != null, "Garden stage spawns Player")
	var hud := player.get_node_or_null("Hud") as PlayerHUD if player != null else null
	check(hud != null, "Player mounts PlayerHUD")
	check(hud != null and hud.get_node_or_null("DamageFlashVignetteLayer") != null, "PlayerHUD mounts DamageFlashVignetteLayer")

	# Pause & Inventory open/close with smooth tweens
	check(PauseMenu.open_menu(), "PauseMenu opens cleanly")
	await wait_frames(5)
	PauseMenu.open_settings()
	await wait_frames(4)
	await PauseMenu.close_menu()
	await wait_frames(4)
	check(not PauseMenu.is_open and not get_tree().paused, "PauseMenu closes cleanly and unpauses")

	check(InventoryMenu.open_menu("equipment"), "InventoryMenu opens with tween cleanly")
	await wait_frames(8)
	check(InventoryMenu._panel.scale.x > 0.96, "InventoryMenu open scale animates toward 1.0")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://juice_inventory.png")
	await InventoryMenu.close_menu()
	await wait_frames(4)
	check(not InventoryMenu.is_open and not InventoryMenu._closing and not get_tree().paused, "InventoryMenu closes cleanly and unpauses")

	# Camera directional kick keeps aim ray stable
	var rig := stage.camera_rig
	check(rig != null, "Stage has CameraRig")
	if rig != null:
		var screen_pt := Vector2(300.0, 200.0)
		var baseline_ray := rig.project_aim_ray_origin(screen_pt)
		rig.add_directional_kick(Vector3.RIGHT, 0.14, 0.18)
		await wait_frames(3)
		check(rig._kick_offset.length() > 0.005, "CameraRig applies directional kick offset")
		var kicked_ray := rig.project_aim_ray_origin(screen_pt)
		check(baseline_ray.distance_to(kicked_ray) < 0.05, "CameraRig aim ray remains stable during directional kick")
		rig.clear_screen_shake()

	# Light player damage (1.2 HP, basement/garden tier) triggers HUD damage flash vignette AND global Space Castle CombatImpactScreen + shake
	if player != null and hud != null:
		player.invincible = false
		player.is_invulnerable = false
		rig.clear_screen_shake()
		if stage.has_node("CombatImpactScreen"):
			stage.get_node("CombatImpactScreen").queue_free()
			await wait_frames(2)
		var start_hp := player.health
		player.fsm.change_state(player.fsm.states.idle)
		await wait_frames(2)
		player.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 1.2, player)
		await wait_frames(2)
		check(player.health < start_hp, "Light damage reduces player HP")
		check(hud._hit_flash_alpha > 0.05, "Light health loss triggers HUD damage vignette flash")
		check(stage.get_node_or_null("CombatImpactScreen") != null, "Light hit in Garden spawns global Space Castle CombatImpactScreen")
		check(rig._shake_remaining > 0.0, "Light hit in Garden triggers camera screen shake")
		await get_tree().create_timer(0.4, false).timeout
		player.fsm.change_state(player.fsm.states.idle)
		player.invincible = true
		rig.clear_screen_shake()

		# Unified enemy HP bar & boss HP bar gradual depletion + damage lag trail
		var dummy_target := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
		stage.add_child(dummy_target)
		dummy_target.global_position = player.global_position + Vector3(0.0, 0.0, 1.5)
		await wait_frames(4)
		var enemy_bar := dummy_target.get_node_or_null("EnemyHealthBar") as TextureProgressBar
		check(enemy_bar != null and enemy_bar.get_node_or_null("HealthBarDrain") != null, "EnemyHealthBar mounts HealthBarDrain")
		var dummy_start_hp := dummy_target.health
		dummy_target.take_damage(dummy_start_hp * 0.4)
		await wait_frames(3)
		var enemy_drain := enemy_bar.get_node("HealthBarDrain")
		check(enemy_bar.value > dummy_target.health + 0.01 and enemy_bar.value < dummy_start_hp - 0.01, "EnemyHealthBar value tweens gradually instead of snapping")
		check(enemy_drain._trail_ratio > enemy_bar.ratio + 0.01, "EnemyHealthBar keeps golden lag trail during drain")
		await get_tree().create_timer(1.25, false).timeout
		check(is_equal_approx(enemy_bar.value, dummy_target.health), "EnemyHealthBar converges to target HP")
		check(absf(enemy_drain._trail_ratio - enemy_bar.ratio) < 0.02, "EnemyHealthBar lag trail catches up cleanly")

		# BossHealthHUD gradual depletion + lag trail
		var boss_hud := preload("res://ui/boss_health_hud.gd").new()
		dummy_target.add_child(boss_hud)
		await wait_frames(2)
		var boss_before := dummy_target.health
		dummy_target.take_damage(boss_before * 0.4)
		await wait_frames(3)
		check(boss_hud.bar.value > dummy_target.health + 0.01 and boss_hud.bar.value < boss_before - 0.01, "BossHUD bar tweens gradually instead of snapping")
		check(boss_hud._drain._trail_ratio > boss_hud.bar.ratio + 0.01, "BossHUD keeps golden lag trail during drain")
		boss_hud.queue_free()

		# Normal attack combo finisher does NOT shake screen or spawn CombatImpactScreen
		dummy_target.health = dummy_target.max_health
		await wait_frames(2)
		player.face_movement(Vector3.BACK)
		if stage.has_node("CombatImpactScreen"):
			stage.get_node("CombatImpactScreen").queue_free()
			await wait_frames(2)
		var attack_state: PlayerState = player.fsm.states.attack
		player.fsm.change_state(attack_state)
		await wait_frames(2)
		attack_state.set("_combo_count", 3)
		attack_state.set("_strike_index", 2)
		attack_state.set("_phase", 1)
		attack_state.set("_hit_active", true)
		attack_state.set("_impact_played", false)
		var dummy_hurt := dummy_target.get_node("Direction/HurtArea3D") as HurtArea3D
		attack_state.get("_contact_health")[dummy_hurt.get_instance_id()] = dummy_target.health + 10.0
		rig.clear_screen_shake()
		attack_state.on_melee_contact(dummy_hurt)
		await wait_frames(2)
		check(rig._shake_remaining == 0.0 and rig._kick_remaining == 0.0, "Normal attack combo finisher does not shake or kick camera")
		check(stage.get_node_or_null("CombatImpactScreen") == null, "Normal attack combo finisher does not spawn CombatImpactScreen")
		player.fsm.change_state(player.fsm.states.idle)
		dummy_target.queue_free()
		await wait_frames(3)

		# Healing potion triggers potion burst + heal number + health restore
		var pot_err := player.apply_potion("healing_potion")
		check(pot_err == "", "Healing potion applies when damaged")
		await wait_frames(3)
		var dmg_layer := stage.get_node_or_null("CombatDamageNumbers")
		check(dmg_layer != null and dmg_layer.find_child("HealNumber", false, false) != null, "Healing potion spawns HealNumber")

		# Level-up celebration burst
		hud._on_level_gained(2, 1)
		await wait_frames(4)
		var fx_layer := stage.get_node_or_null("PixelFXOverlay")
		check(fx_layer != null and fx_layer.find_child("LevelUpBurst", false, false) != null, "Level up spawns LevelUpBurst VFX")

		# Elemental damage numbers
		DAMAGE_NUMBERS.show_hit(player, 2.0, false, "fire")
		await wait_frames(2)
		var last_num: Label = dmg_layer.get_child(dmg_layer.get_child_count() - 1) as Label if dmg_layer != null else null
		check(last_num != null and last_num.get_theme_color("font_color").is_equal_approx(Color("ff625a")), "Player damage number stays red")

		# Enemy hit-flash and squash restores base modulate & scale
		var dummy_enemy := Node3D.new()
		var dummy_sprite := Sprite3D.new()
		dummy_sprite.name = "Sprite3D"
		dummy_sprite.modulate = Color(0.9, 0.95, 1.0, 1.0)
		dummy_sprite.scale = Vector3(1.2, 1.2, 1.2)
		dummy_enemy.add_child(dummy_sprite)
		stage.add_child(dummy_enemy)
		dummy_enemy.global_position = player.global_position + Vector3(1.5, 0.0, 0.0)
		DAMAGE_NUMBERS.show_hit(dummy_enemy, 4.0, false, "ice")
		await wait_frames(1)
		var ice_num: Label = dmg_layer.get_child(dmg_layer.get_child_count() - 1) as Label
		check(ice_num != null and ice_num.get_theme_color("font_color").is_equal_approx(Color("86e0ff")), "Elemental damage number uses ice tint")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://juice_gameplay.png")
		BattleVFX.hit_flash_and_squash(dummy_enemy, Vector3.RIGHT, true)
		check(dummy_sprite.modulate.r > 1.5, "hit_flash_and_squash flashes sprite bright")
		check(dummy_sprite.scale.x > 1.25 and dummy_sprite.scale.y < 1.15, "hit_flash_and_squash squashes sprite")
		await get_tree().create_timer(0.28, false).timeout
		check(dummy_sprite.modulate.is_equal_approx(Color(0.9, 0.95, 1.0, 1.0)), "hit_flash_and_squash restores exact base modulate")
		check(dummy_sprite.scale.is_equal_approx(Vector3(1.2, 1.2, 1.2)), "hit_flash_and_squash restores exact base scale")
		dummy_enemy.queue_free()

		# Multi-variant SFX paths resolve cleanly
		for sfx_id: String in ["weapon_attack_sword", "weapon_attack_axe", "enemy_hit", "parry_success"]:
			BattleVFX.play_skill_sound(player, sfx_id)
		BattleVFX.footstep(player, true, Vector3.RIGHT)
		check(BattleVFX.prepare_sound("Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.ogg") != null, "Sword attack variant OGG loads")
		check(BattleVFX.prepare_sound("Attacks/Sword Attacks Hits and Blocks/Sword Impact Hit 3.ogg") != null, "Sword impact variant OGG loads")
		check(BattleVFX.prepare_sound("Attacks/Sword Attacks Hits and Blocks/Sword Parry 3.ogg") != null, "Parry variant OGG loads")

		# EXP pickup pitch climb streak
		UI_FEEDBACK.play_exp_pickup(player)
		var first_streak := UI_FEEDBACK._exp_streak
		UI_FEEDBACK.play_exp_pickup(player)
		check(UI_FEEDBACK._exp_streak == first_streak + 1, "EXP pickup streak increments pitch climb")

		# Parry success triggers hit-stop, camera kick, screen flash, and preserves sprite scale
		var parry_state := player.get_node_or_null("States/Parry")
		check(parry_state != null, "Player has Parry state")
		if parry_state != null:
			var base_player_scale := player.sprite.scale
			player.fsm.change_state(parry_state)
			await wait_frames(2)
			var parried: bool = parry_state.try_parry()
			check(parried, "Parry try_parry succeeds in guard window")
			check(float(parry_state.get("_parry_hitstop")) > 0.01, "Parry success activates localized hit-stop")
			check(stage.get_node_or_null("CombatImpactScreen") != null, "Parry success spawns CombatImpactScreen")
			await get_tree().create_timer(0.55, false).timeout
			check(player.sprite.scale.is_equal_approx(base_player_scale), "Player sprite scale restored after parry exit")

		# Player glow stays active in Garden, disabled in Time Castle and Space Castle
		check(player.get_node_or_null("PlayerAuraLight") != null and player.get_node_or_null("PlayerLightPool") != null, "Garden keeps PlayerAuraLight and PlayerLightPool")
		for check_stage in [
			{"path": "res://levels/level_1/castle.tscn", "spawn": "castle_start", "shot": "res://no_glow_castle.png", "label": "Time Castle"},
			{"path": "res://levels/level_1/space_castle.tscn", "spawn": "space_entry", "shot": "res://no_glow_space.png", "label": "Space Castle"},
		]:
			GameManager.change_stage(str(check_stage.path), str(check_stage.spawn), false)
			var next_stage: Stage = null
			for i in 480:
				await get_tree().process_frame
				if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path == str(check_stage.path):
					next_stage = GameManager.current_stage
					break
			await wait_frames(8)
			check(next_stage != null and is_instance_valid(next_stage.player), str(check_stage.label) + " loads cleanly")
			if next_stage != null and is_instance_valid(next_stage.player):
				check(next_stage.player.get_node_or_null("PlayerAuraLight") == null, str(check_stage.label) + " omits PlayerAuraLight")
				check(next_stage.player.get_node_or_null("PlayerLightPool") == null, str(check_stage.label) + " omits PlayerLightPool")
				if DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(str(check_stage.shot))

	print("JUICE_CHECK_SUMMARY checks=%d failures=%d" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
