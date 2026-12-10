extends "res://tests/weapon_combo_check.gd"
const APPEARANCE := preload("res://scenes/player/elemental_appearance.gd")
const ORIGINAL := preload("res://scenes/player/player_anims.tres")
var appearance: Node
var results: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not "ArcanaElemental" in OS.get_user_data_dir():
		get_tree().quit(3)
		return
	run_forms.call_deferred()

func buy(id: String) -> void:
	check(GameManager.spend_skill_point(id), "native purchase " + id)

func verify_tracks() -> void:
	var valid := true
	var facing_valid := true
	for name: StringName in player.anim_player.get_animation_list():
		var anim := player.anim_player.get_animation(name)
		var track := anim.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
		if track < 0:
			continue
		for k in anim.track_get_key_count(track):
			var value: int = anim.track_get_key_value(track, k)
			valid = valid and value >= 0 and value < 152
			if str(name) != "RESET":
				var facing := str(name).get_slice("_", str(name).get_slice_count("_") - 1)
				if APPEARANCE.COLUMNS.has(facing):
					facing_valid = facing_valid and value % 4 == int(APPEARANCE.COLUMNS[facing])
	check(valid, "all animation frame keys fit38rows")
	check(facing_valid, "all directional keys keep correct front/side/back columns")
	for facing: String in APPEARANCE.COLUMNS:
		for motion in ["run", "idle", "jump", "fall", "parry", "hurt", "carry", "attack", "dead"]:
			var name: String = motion + "_" + facing
			if not player.anim_player.has_animation(name):
				continue
			player.anim_player.play(name)
			player.anim_player.advance(0.0)
			var anim := player.anim_player.get_animation(name)
			player.anim_player.seek(anim.length * 0.75, true)
			check(player.sprite.frame % 4 == int(APPEARANCE.COLUMNS[facing]), "actual animated facing " + name)
		var death := player.anim_player.get_animation("dead_" + facing)
		var track := death.find_track(NodePath("Sprite3D:frame"), Animation.TYPE_VALUE)
		check(death.track_get_key_count(track) == 6 and death.track_get_key_value(track,5) == 148 + int(APPEARANCE.COLUMNS[facing]) and death.loop_mode == Animation.LOOP_NONE, "six-stage authored death " + facing)
	player.anim_player.play("idle_down")
	player.anim_player.advance(0.0)

func run_forms() -> void:
	SaveSystem.save_path = "user://elemental-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	if OS.get_cmdline_user_args().has("--campaign-smoke"):
		await campaign_smoke()
		return
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("242b3d")
	add_child(env)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40,0.2,40)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.12
	add_child(floor_body)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,5,7)
	camera.look_at(Vector3(0,1.0,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.0
	camera.current = true
	await fresh("sword")
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.get_node("Hud").hide()
	await frames(180) # Let the existing arrival beam finish before inspecting transformation.
	appearance = player.get_node("ElementalAppearance")
	var base_texture := player.sprite.texture
	var original_idle := ORIGINAL.get_animation("idle_down").duplicate(true)
	var base_idle := player.anim_player.get_animation("idle_down")
	check(player.sprite.vframes == 38 and base_texture.resource_path.ends_with("default_tier1_v2.png") and appearance._appearance_key == "base" and not is_instance_valid(appearance._transformation), "new Player starts blue-black tier1 with no transformation")
	verify_tracks()
	await capture("default-tier1-idle")
	await check_weapons("default-tier1")
	for element in ["fire", "ice", "lightning", "wind"]:
		GameManager.reset_skill_tree()
		GameManager.player_level = 10
		GameManager.skill_points = 100
		buy("form_" + element)
		for index in [1,2]: buy("active_%s_%d" % [element,index])
		check(player.sprite.texture == base_texture, element + " ordinary skills retain neutral tier1")
		for tier in [1,2]:
			player.position = Vector3.ZERO
			if tier == 2:
				for index in [3,4]: buy("active_%s_%d" % [element,index])
			buy("ultimate_%s_%d" % [element,tier])
			check(player.sprite.texture == APPEARANCE.SHEETS[element][tier-1] and player.sprite.vframes == 38, element + " native ultimate milestone selects character tier" + str(tier+1))
			var image := player.sprite.texture.get_image()
			check(image.get_size() == Vector2i(256,2432) and image.get_pixel(0,0).a == 0.0, element + " transparent64px frame sheet")
			check(is_instance_valid(appearance._transformation) and appearance._transformation.modulate == APPEARANCE.COLORS[element], element + " matching one-shot transformation")
			var fx := appearance._transformation as AnimatedSprite3D
			await frames(8)
			var frozen_frame := fx.frame
			get_tree().paused = true
			await frames(8)
			check(fx.frame == frozen_frame, "transformation pauses with game")
			get_tree().paused = false
			var before := player.position
			Input.action_press("right")
			await frames(8)
			Input.action_release("right")
			check(player.position.distance_to(before) > 0.1 and fx.global_position.is_equal_approx(player.global_position), "actual movement keeps transformation attached")
			await capture("form-%s-tier%d-fx" % [element,tier+1])
			await frames(90)
			check(not is_instance_valid(appearance._transformation), "one-shot transformation cleans up")
			GameManager._publish_skill_progress()
			check(not is_instance_valid(appearance._transformation), "unchanged progress never replays transformation")
			verify_tracks()
			check(not player.sprite.no_depth_test and player.sprite.render_priority == 120, "elemental body retains wall occlusion and native layering")
			await capture("form-%s-tier%d-idle" % [element,tier+1])
			# Native animation renders both side and back, not only front.
			for facing in ["left", "up"]:
				player.anim_player.play("idle_" + facing)
				player.anim_player.seek(0.2,true)
				player.anim_player.pause()
				await capture("form-%s-tier%d-%s" % [element,tier+1,facing])
			player.anim_player.play("idle_down")
			if tier == 1:
				GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
		GameManager.select_ultimate_skill("ultimate_%s_1" % element)
		check(player.sprite.texture == APPEARANCE.SHEETS[element][1], "selecting lower ultimate never downgrades body")
		var final_texture := player.sprite.texture
		GameManager.save_game()
		var disk := SaveSystem.load_data()
		check(not disk.has("appearance") and not disk.has("character_tier"), "appearance adds no save fields")
		GameManager.reset_skill_tree()
		check(player.sprite.texture == base_texture and player.sprite.vframes == 38 and player.anim_player.get_animation("idle_down") == base_idle, "respec restores neutral tier1 art/library")
		SaveSystem.save_data(disk)
		GameManager.load_game()
		GameManager._publish_skill_progress()
		check(player.sprite.texture == final_texture, "native saved unlocks restore elemental body")
		# A recreated Player derives appearance quietly, as during a stage change.
		var second := preload("res://scenes/player/player.tscn").instantiate() as Player
		add_child(second)
		second.process_mode = Node.PROCESS_MODE_PAUSABLE
		second.position = Vector3(2,0,0)
		second.get_node("Hud").hide()
		var second_appearance := second.get_node("ElementalAppearance")
		check(second.sprite.texture == final_texture and not is_instance_valid(second_appearance._transformation), "recreated Player restores form without false FX")
		check(second.anim_player.get_animation("idle_down") != player.anim_player.get_animation("idle_down"), "elemental animation library is instance-local")
		second.queue_free()
		await frames(3)
		GameManager._restore_checkpoint_progress()
		GameManager._publish_skill_progress()
		check(player.sprite.texture == APPEARANCE.SHEETS[element][0], "checkpoint rollback restores matching tier2 body")
		player._start_ultimate_presentation("ultimate_" + element + "_1", 1.0)
		GameManager.reset_skill_tree()
		check(player._ultimate_neon_material.get_shader_parameter("sprite_texture") == base_texture, "active neon follows restored texture")
		player._finish_ultimate_presentation()
	check(ORIGINAL.get_animation("idle_down").length == original_idle.length and ORIGINAL.get_animation("idle_down").track_get_key_count(0) == original_idle.track_get_key_count(0), "shared original animation resource remains unchanged")
	# Strongest tier, native melee damage and natural six-frame death completion.
	GameManager.player_level=10
	GameManager.skill_points=100
	buy("form_fire")
	for id in ["active_fire_1","active_fire_2","active_fire_3","active_fire_4","ultimate_fire_1","ultimate_fire_2"]: buy(id)
	player.position = Vector3.ZERO
	await frames(90)
	await check_weapons("tier3")
	player.health=0
	player.fsm.change_state(player.fsm.states.dead)
	await frames(58)
	check(player.sprite.frame / 4 >= 35, "natural elemental death reaches fallen-hat final rows")
	await capture("form-fire-tier3-death")
	check(not is_instance_valid(appearance._transformation), "death clears transformation")
	print("ELEMENTAL_FORMS_RESULT ",checks,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)

func campaign_smoke() -> void:
	GameManager.flags["arcana_rewards:res://levels/level_1/basement_1.tscn"] = {"bsm1_room3": "skipped"}
	for flag in ["story_possession", "story_basement_practice", "story_b1_executioner_intro", "story_garden_first_arrival_seen", "story_garden_before_castle"]:
		GameManager.flags[flag] = true
	var stage := preload("res://levels/level_1/basement_1.tscn").instantiate() as Stage
	for node in stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom:
			GameManager.flags[node.clear_flag] = true
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	for name in ["BasementStory", "GardenStory"]:
		var story := stage.get_node_or_null(name)
		if story != null:
			story.set_process(false)
	player=stage.player
	player.invincible=true
	player.position=Vector3(23,1,15)
	stage.camera_rig.snap_to_target()
	await frames(180)
	check(player.sprite.texture.resource_path.ends_with("default_tier1_v2.png") and player.sprite.vframes == 38, "actual B1 starts with new neutral tier1")
	await capture("campaign-default-tier1")
	var base_position := player.position
	Input.action_press("right")
	await frames(12)
	Input.action_release("right")
	check(player.position.distance_to(base_position) > 0.1, "actual B1 default tier1 moves with native input")
	player.position = base_position
	stage.camera_rig.snap_to_target()
	await frames(5)
	GameManager.player_level=10
	GameManager.skill_points=100
	buy("form_ice")
	for id in ["active_ice_1","active_ice_2","ultimate_ice_1","active_ice_3","active_ice_4"]:
		buy(id)
	await frames(100)
	check(player.sprite.texture == APPEARANCE.SHEETS.ice[0], "actual B1 native Player restores tier2 ice")
	await capture("campaign-ice-tier2")
	buy("ultimate_ice_2")
	await frames(12)
	check(player.sprite.texture == APPEARANCE.SHEETS.ice[1] and is_instance_valid(player.get_node("ElementalAppearance")._transformation), "actual B1 ultimate2 transforms Player")
	await capture("campaign-ice-tier3-fx")
	await frames(100)
	await capture("campaign-ice-tier3")
	var before:=player.position
	Input.action_press("right")
	await frames(12)
	Input.action_release("right")
	check(player.position.distance_to(before)>0.1, "actual B1 evolved Player moves with native input")
	print("ELEMENTAL_CAMPAIGN_RESULT ",checks,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures==0 else 1)

func check_weapons(label: String) -> void:
	for kind in ["sword", "axe", "spear", "dagger", "starter_blade"]:
		# Fresh targets prevent lingering Fire burn from masquerading as a new hit.
		var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
		add_child(dummy)
		dummy.position=Vector3(0,0,2)
		dummy.max_health=10000
		dummy.health=10000
		var uid := GameManager.grant_item(kind)
		GameManager.equip_item(uid)
		await frames(45) # Respect the previous weapon's authored combo cooldown.
		await click()
		check(player.anim_player.current_animation.begins_with("attack_") and player.sprite.frame / 4 >= 11 and player.sprite.frame / 4 <= 14, kind + " samples authored elemental attack rows")
		check(not state._legacy_blade and not state._legacy_blade_suppressed, kind + " retains separate weapon on weapon-free body")
		await capture(label + "-attack-" + kind)
		await frames(55)
		check(dummy.health < 10000, "actual " + label + " " + kind + " damages fresh real target")
		Input.action_release("attack")
		player.fsm.change_state(player.fsm.states.idle)
		dummy.queue_free()
		await frames(5)
