extends Node3D
const ICONS := preload("res://scripts/status_icons.gd")
const POISON := preload("res://scenes/objects/poison_potion.gd")
var checks := 0
var failures := 0
var stage: Stage
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)
func frames(count: int = 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
func rect(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
func capture(name: String) -> void:
	await frames(3)
	get_viewport().get_texture().get_image().save_png("user://n162-" + name + ".png")
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	_run.call_deferred()
func _run() -> void:
	SaveSystem.save_path = "user://n162-status-icons-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	GameManager._booted = true
	for flag in ["story_possession", "story_basement_practice", "story_b2_executioner_intro", "story_b2_necromancer_intro_seen", "story_b1_clear", "story_b2_arrival"]:
		GameManager.flags[flag] = true
	stage = preload("res://levels/level_1/basement_2.tscn").instantiate() as Stage
	for node in stage.find_children("*", "Node3D", true, false):
		if node is BasementRoom: GameManager.flags[node.clear_flag] = true
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	stage.get_node("BasementStory").set_process(false)
	var player := stage.player
	player.invincible = true
	player.position = Vector3(46, 1, 51)
	player.set_physics_process(false)
	player.fsm.set_physics_process(false)
	await frames(12)
	var hud := stage.player.get_node("Hud") as PlayerHUD
	for guide in get_tree().get_nodes_in_group("control_guide"):
		guide._close.pressed.emit()
	var arcana := stage.get_node("ArcanaRewards")
	arcana._toast.hide()
	arcana._toast_time = 0.0
	for id: String in ICONS.TEXTURES:
		var texture: Texture2D = ICONS.TEXTURES[id]
		print("IMPORTED_TEXTURE ", id, " ", texture.get_size(), " stored=", texture.get_image().get_size(), " alpha=", texture.get_image().get_pixel(0, 0).a)
		check(texture != null and texture.get_image().get_width() <= 128 and texture.get_image().get_height() <= 128 and texture.get_image().get_pixel(0, 0).a < 0.01, id + " imports at <=128px with genuine alpha")
	check(stage.get_node("B2/Decor").find_children("Shelf*", "Node3D", true, false).is_empty(), "B2 all three authored rooms remove the bench-like islands")
	for room_name in ["Room1", "Room2", "Room3"]:
		var decor := stage.get_node("B2/Decor/" + room_name)
		check(decor.has_node("ResearchDesk") and decor.has_node("ResearchChair") and decor.has_node("ArchiveBoxes") and decor.has_node("CentralRunner"), room_name + " preserves other authored archive props")
	var targets: Array[EnemyCharacter] = []
	var forms := ["wind", "fire", "ice", "lightning"]
	for index in 4:
		var target := preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate() as EnemyCharacter
		stage.add_child(target)
		target.position = Vector3(40.5 + index * 3.5, 1, 45)
		target.set_physics_process(false)
		targets.append(target)
	await frames(3)
	for index in 4:
		var form: String = forms[index]
		GameManager.weapon_form = form
		GameManager.unlocked_skills.assign(["active_" + form + "_1"])
		player._prime_combo(targets[index], form)
		var anchor := targets[index].get_node("ComboMarkLabel") as Label3D
		var icon := anchor.get_node("Icon") as Sprite3D
		var timer := targets[index].get_node("ArcanaComboMark") as Timer
		check(icon.texture == ICONS.mark(form) and icon.is_visible_in_tree() and anchor.text.is_empty() and icon.billboard == BaseMaterial3D.BILLBOARD_ENABLED, form + " uses the new world billboard without old text")
		player._prime_combo(targets[index], form)
		check(anchor.get_child_count() == 1 and timer.get_meta("owner_id") == player.get_instance_id() and timer.time_left > 3.5, form + " refresh retains single icon and native ownership/timing")
	stage.camera_rig.snap_to_target()
	await capture("b2-all-marks")
	GameManager.weapon_form = "wind"
	GameManager.unlocked_skills.assign(["active_wind_1"])
	player.stamina = 30
	check(player._consume_combo(targets[0], 3) == 2 and player.stamina == 46 and not targets[0].get_node("ComboMarkLabel").visible, "wind consumption keeps native damage/stamina reward and hides its icon")
	check(player._consume_combo(targets[0], 3) == 0, "consumed icon cannot grant a second combo reward")
	var mark_timer := targets[1].get_node("ArcanaComboMark") as Timer
	mark_timer.start(0.05)
	await frames(9)
	check(not targets[1].get_node("ComboMarkLabel").visible, "native timer expiry hides mark icon")
	GameManager.weapon_form = "ice"
	GameManager.unlocked_skills.assign(["active_ice_1"])
	player._prime_combo(targets[2], "ice")
	var before := (targets[2].get_node("ArcanaComboMark") as Timer).time_left
	get_tree().paused = true
	await frames(8)
	check(is_equal_approx(before, (targets[2].get_node("ArcanaComboMark") as Timer).time_left), "paused scene freezes native mark duration")
	get_tree().paused = false
	check(player.cast_active_skill("active_wind_2") and player.cast_active_skill("active_ice_3"), "actual native skills activate attack/speed/ice shield buffs")
	for id in ["protection_potion", "strength_potion"]:
		var uid := GameManager.grant_item(id)
		check(GameManager.use_inventory_item(uid), "actual inventory potion activates " + id)
		var icon := hud._potion_badges[id].find_child("*", true, false)
		var textures := hud._potion_badges[id].find_children("*", "TextureRect", true, false)
		check(textures.size() == 1 and textures[0].texture == ICONS.potion(id) and hud._potion_badges[id].visible, id + " badge binds new icon and native active state")
	var effects := POISON.new()
	effects.name = POISON.NODE_NAME
	stage.add_child(effects)
	effects.infection_until = effects.gameplay_time + 8.0
	effects.next_infection_hit = effects.gameplay_time + 2.0
	hud._refresh_potion_buffs()
	var poison_icons := hud._potion_badges["venom_potion"].find_children("*", "TextureRect", true, false)
	check(hud._potion_badges["venom_potion"].visible and poison_icons[0].texture == ICONS.potion("venom_potion"), "existing infection state displays the poison debuff icon")
	hud._refresh_status_strip()
	var statuses := player.get_hud_statuses()
	check(statuses.size() == 3, "actual skills populate all three native HUD statuses")
	for i in statuses.size():
		check(hud._status_chip_icons[i].texture == ICONS.skill(str(statuses[i].kind)) and hud._status_chips[i].visible and not hud._status_chip_labels[i].text.is_empty(), str(statuses[i].kind) + " status shows icon plus existing label/countdown")
	player.health = 2
	var healing := GameManager.grant_item("healing_potion")
	GameManager.use_inventory_item(healing)
	var feedback := hud.find_child("HealingPotionFeedback", true, false).get_node("Icon") as TextureRect
	check(feedback.is_visible_in_tree() and feedback.texture == ICONS.potion("healing_potion") and feedback.size == Vector2(32, 32), "actual healing uses the new32px feedback icon")
	await capture("hud-active")
	for size in [Vector2i(844, 390), Vector2i(540, 960)]:
		get_viewport().size = size
		await frames(5)
		var bounds := get_viewport().get_visible_rect()
		var inside := bounds.encloses(rect(hud._potion_hud))
		for chip: PanelContainer in hud._status_chips:
			if chip.is_visible_in_tree(): inside = inside and bounds.encloses(rect(chip))
		check(inside, "active new icon HUD fits viewport " + str(size))
		await capture("hud-" + str(size.x) + "x" + str(size.y))
	get_viewport().size = Vector2i(1280, 720)
	await get_tree().create_timer(8.3).timeout
	hud._refresh_potion_buffs()
	hud._refresh_status_strip()
	check(not feedback.is_visible_in_tree(), "healing feedback still hides after native duration")
	check(not hud._status_strip.visible, "skill icons disappear when their native buffs expire")
	check(not hud._potion_badges["protection_potion"].visible and not hud._potion_badges["strength_potion"].visible and not hud._potion_badges["venom_potion"].visible, "potion and poison icons disappear at native expiry")
	for target in targets: target.queue_free()
	await frames(2)
	check(stage.find_children("ComboMarkLabel", "Label3D", true, false).is_empty(), "removing targets cleans up all their mark icons")
	print("N162_STATUS_ICONS_RESULT ", checks - failures, "/", checks, " FAILURES=", failures)
	get_tree().quit(0 if failures == 0 else 1)
