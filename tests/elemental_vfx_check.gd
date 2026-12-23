extends "res://tests/weapon_combo_check.gd"

const HITS := {"wind": "nature_leaf-storm", "fire": "fire_fire-ring", "ice": "ice_snowflake-burst", "lightning": "lightning_zap-hit"}

func _ready() -> void:
	if not ProjectSettings.get_setting("application/config/use_custom_user_dir", false) \
			or not OS.get_user_data_dir().get_file().begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	run_effects.call_deferred()


func effect(tag: String) -> Node2D:
	return get_node_or_null("PixelFXOverlay/" + tag) as Node2D


func run_effects() -> void:
	SaveSystem.save_path = "user://elemental-fx.json"
	GameManager.reset()
	GameManager._booted = true
	GameManager.set_process(false)
	_obstacle(Vector3.DOWN * 0.1, Vector3(80, 0.2, 80))
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 7, 8)
	camera.look_at(Vector3.ZERO)
	camera.make_current()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("242b3d")
	add_child(env)
	for form: String in HITS:
		GameManager.reset_skill_tree()
		GameManager.skill_points = 4
		for id in ["form_" + form, "active_%s_1" % form, "active_%s_2" % form, "ultimate_%s_2" % form]:
			check(GameManager.spend_skill_point(id), "unlock " + id)
		await fresh("starter_blade")
		var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
		add_child(dummy)
		dummy.position = Vector3.RIGHT * 3.5
		dummy.max_health = 1000
		dummy.health = 1000
		await frames(115)
		player._begin_skill_aim("skill")
		player._finish_skill_aim("skill")
		for i in 45:
			await frames()
			if effect(HITS[form]):
				break
		check(dummy.health < 1000 and effect(HITS[form]) != null, form + " Z hit and distinct impact")
		await frames(6)
		await capture(form + "-z")
		await frames(90)
		var before := dummy.health
		check(player.cast_active_skill("active_%s_2" % form), form + " X cast")
		match form:
			"wind":
				check(player.has_node("WindHaste"), "wind buff attached")
				check(player.get_hud_statuses().any(func(status: Dictionary) -> bool: return status.label == "ATK +10"), "wind HUD uses displayed attack units")
			"fire":
				player.position.x += 0.8
				await frames(45)
				check(player.has_node("FireFuse") and dummy.health == before, "charge follows without early blast")
				await capture("fire-fuse")
				await frames(31)
				var ring := effect("fire_fire-ring")
				check(not player.has_node("FireFuse") and dummy.health < before and ring and ring.get("world_position").distance_to(player.position) < 0.1, "blast at moved caster after fuse")
			"ice", "lightning":
				var ray := effect("ice_frost-breath" if form == "ice" else "lightning_zap-hit")
				check(dummy.health < before and ray != null, form + " X contact and directional effect")
				if ray:
					camera.position.x += 1
					await frames(2)
					var end := camera.unproject_position(ray.get("segment_endpoint"))
					check(absf(ray.position.distance_to(end) - ray.scale.x * ray.get("segment_pixels")) < 0.1, form + " projected length after camera move")
					camera.position.x -= 1
		await frames(9)
		await capture(form + "-x")
		await frames(310 if form == "wind" else 100)
		check(not player.has_node("WindHaste") and effect("ice_frost-breath") == null, form + " X cleanup")
		player.rage = player.MAX_RAGE
		before = dummy.health
		check(player.cast_ultimate("ultimate_%s_2" % form), form + " C cast")
		await frames(15)
		match form:
			"wind": check(player.has_node("WindVortex"), "vortex follows orbit")
			"fire": check(effect("fire_fire-ring") != null, "fire eruption")
			"ice": check(effect("ice_frost-nova") and effect("ice_snowflake-burst"), "nova and target crystals")
			"lightning": check(effect("lightning_lightning-strike") and effect("lightning_thunderclap"), "thunder and bolt on target")
		await capture(form + "-c")
		await frames(290 if form == "wind" else 130)
		check(dummy.health < before and player.rage < player.MAX_RAGE, form + " ultimate deals damage and spends rage")
		check(not player.has_node("WindVortex") and get_node("PixelFXOverlay").get_child_count() == 0, form + " effects released")
		dummy.queue_free()
		await frames(3)
	print("ELEMENTAL_VFX_RESULT %d/%d FAILURES=%d" % [checks - failures, checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
