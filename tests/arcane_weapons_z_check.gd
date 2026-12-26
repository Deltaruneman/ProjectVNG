extends Node3D

const CATALOG := preload("res://scripts/item_catalog.gd")
const ARCANE := preload("res://scenes/player/arcane_attacks.gd")
const ARCANE_Z := preload("res://scenes/player/arcane_z_skills.gd")
const MOBILE_CONTROLS := preload("res://ui/mobile_controls.gd")

var _passed := 0
var _failed := 0
var _player: Player
var _dummy: EnemyCharacter


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		push_error("FAIL: " + label)
		print("FAIL: ", label)


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	await get_tree().process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			await _capture_visuals(arg.substr("--capture-dir=".length()))
			get_tree().quit(0)
			return
	_test_catalog_and_sprites()
	_test_pixelfx_exports_and_faster_stamina()
	_test_weapon_throw_removed_and_settings()
	await _setup_arena()
	await _test_auto_aim_toggle()
	await _test_cast_anchor()
	await _test_all_nine_implements_and_stamina()
	await _test_four_redesigned_z_skills()
	await _test_beam_and_fire_z_geometry_and_mana_hud()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_catalog_and_sprites() -> void:
	var all_ids := [
		"starter_blade",
		"lightning_scepter", "lightning_lantern",
		"fire_staff", "fire_grimoire",
		"ice_prism", "ice_orb",
		"wind_wand", "wind_harp",
	]
	for id: String in all_ids:
		var info := CATALOG.item(id, 0)
		_assert(not info.is_empty(), "Catalog defines %s" % id)
		_assert(str(info.get("slot", "")) == "main", "%s is main slot" % id)
		_assert(float(info.get("stamina_cost", 0.0)) > 0.0, "%s has positive stamina_cost" % id)
		var tex0 := CATALOG.texture(id, false, 0)
		_assert(tex0 != null and tex0.get_width() >= 32, "%s t0 texture loads" % id)
		if id != "starter_blade":
			_assert(GameManager.TRADE_PRICES.has(id), "Merchant sells %s" % id)
			for tier in [1, 2]:
				var evolved := CATALOG.item(id, tier)
				var tex := CATALOG.texture(id, false, tier)
				_assert(int(evolved.get("evolution_tier", 0)) == tier, "%s evolves to tier %d" % [id, tier])
				_assert(tex != null and tex.get_width() >= 32, "%s t%d texture loads" % [id, tier])

	_assert(CATALOG.canonical_id("sword") == "lightning_scepter", "Legacy alias sword -> lightning_scepter")
	_assert(CATALOG.canonical_id("axe") == "ice_prism", "Legacy alias axe -> ice_prism")
	_assert(CATALOG.canonical_id("spear") == "fire_staff", "Legacy alias spear -> fire_staff")
	_assert(CATALOG.canonical_id("dagger") == "wind_wand", "Legacy alias dagger -> wind_wand")


func _test_pixelfx_exports_and_faster_stamina() -> void:
	_assert(Player.STAMINA_REGEN_RATE >= 25.0, "Faster stamina regen rate >= 25/s (is %.1f)" % Player.STAMINA_REGEN_RATE)
	_assert(Player.STAMINA_REGEN_DELAY <= 0.5, "Faster stamina regen delay <= 0.5s (is %.2f)" % Player.STAMINA_REGEN_DELAY)
	var fx_ids := [
		"projectiles/lightning-sword", "lightning/spark-arc", "fire/fire-charge",
		"fire/fireball", "explosions/small-explosion", "fire/meteor",
		"ice/cryo-beam", "ice/ice-lance", "ice/ice-crystal",
		"wind/wind-chakram", "wind/sound-wave",
		"wind/wind-vortex", "fire/magma-sigil", "fire/flame-pillar", "lightning/tesla-coil",
	]
	for id: String in fx_ids:
		var frames := ARCANE.CORE.load_pixelfx_frames(id)
		_assert(frames != null and frames.get_frame_count("default") >= 10, "PixelFX sheet %s loads >= 10 frames" % id)


func _test_weapon_throw_removed_and_settings() -> void:
	_assert(not GameSettings.ACTIONS.has("weapon_throw"), "GameSettings.ACTIONS removed weapon_throw")
	_assert(GameSettings.defaults.get("auto_aim_basic", false) == true, "GameSettings defaults auto_aim_basic=true")
	var has_throw_btn := false
	for btn: Dictionary in MOBILE_CONTROLS.ACTION_BUTTONS:
		if str(btn.get("action", "")) == "weapon_throw":
			has_throw_btn = true
	_assert(not has_throw_btn, "MobileControls removed weapon_throw button")


func _setup_arena() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	col.shape = box
	col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(col)
	add_child(floor_body)

	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 11.0, 12.0), Vector3(2.0, 0.0, 0.0), Vector3.UP)
	cam.current = true

	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	_player = player_scene.instantiate() as Player
	add_child(_player)
	_player.global_position = Vector3(0.0, 0.2, 0.0)

	var dummy_scene := load("res://scenes/enemies/training_dummy.tscn") as PackedScene
	_dummy = dummy_scene.instantiate() as EnemyCharacter
	add_child(_dummy)
	_dummy.global_position = Vector3(4.5, 0.2, 0.0)
	_dummy.max_health = 999.0
	_dummy.health = 999.0

	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert(not _player._can_start_weapon_throw(), "Player cannot start weapon throw")


func _test_auto_aim_toggle() -> void:
	_player.face_movement(Vector3.BACK) # Facing +Z, while dummy is at +X (4.5, 0, 0)
	GameSettings.values["auto_aim_basic"] = true
	var auto_dir := _player.get_melee_attack_direction()
	_assert(auto_dir.x > 0.85, "Auto-aim ON locks onto dummy at +X (got %s)" % str(auto_dir))

	GameSettings.values["auto_aim_basic"] = false
	var manual_pt := _player.get_basic_attack_target_point(8.5)
	_assert(manual_pt.distance_to(_player.global_position) <= 8.6, "Auto-aim OFF clamps manual target within range")
	GameSettings.values["auto_aim_basic"] = true


func _test_cast_anchor() -> void:
	var camera := get_viewport().get_camera_3d()
	var blade := _player.blade
	var sprite := blade.get_node("Sprite3D") as Sprite3D
	var body := _player.sprite as Sprite3D
	await get_tree().physics_frame
	for direction in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		_player.face_movement(direction)
		_player.anim_player.play("idle_" + _player._view_direction())
		_player.anim_player.seek(0.05, true)
		var high := _player.weapon_cast_origin()
		var tip := camera.unproject_position(high)
		var hand := camera.unproject_position(sprite.global_position)
		_assert(tip.y < hand.y - 1.0 and signf(tip.x - hand.x) == (1.0 if sprite.flip_h else -1.0), "Crystal aligned " + str(direction))
		_player.anim_player.seek(0.35, true)
		var low := _player.weapon_cast_origin()
		_assert(absf((high - low).dot(camera.global_basis.y) - body.pixel_size) < 0.002, "Idle follows frame " + str(direction))
	_player.face_movement(Vector3.RIGHT)
	var origin := _player.weapon_cast_origin()
	var obstruction := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.08, 3, 3)
	var shape := CollisionShape3D.new()
	shape.shape = box
	obstruction.add_child(shape)
	add_child(obstruction)
	obstruction.global_position = _player.global_position.lerp(origin, 0.5)
	await get_tree().physics_frame
	_assert(_player.weapon_cast_origin().x < obstruction.global_position.x, "Tip cannot shoot through adjacent wall")
	obstruction.queue_free()
	await get_tree().physics_frame


func _check_emitter(id: String) -> void:
	var source := _player.weapon_cast_origin()
	var sprite := _player.blade.get_node("Sprite3D") as Sprite3D
	if CATALOG.item(id).floating_implement:
		_assert(source.distance_to(sprite.global_position) < 0.01, id + " fires from core")
	else:
		_assert(source.distance_to(sprite.global_position) > 0.4, id + " fires from crystal")
	var start := get_child_count()
	match id:
		"starter_blade": ARCANE.fire_arcane_bolt(_player, Vector3.RIGHT, 1, "", 0, 8)
		"lightning_scepter": ARCANE.fire_summon_swords(_player, Vector3.RIGHT, 1, "lightning", 0, 0, 8)
		"lightning_lantern": ARCANE.fire_chain_arc(_player, Vector3.RIGHT, 1, "lightning", 0, 0, 8)
		"fire_staff": ARCANE.fire_charged_orb(_player, Vector3.RIGHT, 1, "fire", 1, 0, 8)
		"fire_grimoire": ARCANE.fire_meteor_rune(_player, _dummy.global_position, 1, "fire", 0, 0)
		"ice_prism":
			var state = _player.fsm.states.attack
			state._laser_beam = ARCANE.create_laser_beam(_player, "ice")
			state._update_laser_visual(Vector3.RIGHT, 1)
			state._laser_beam = null
		"ice_orb": ARCANE.fire_frost_fan(_player, Vector3.RIGHT, 1, "ice", 0, 0, 8)
		"wind_wand": ARCANE.fire_boomerang_chakram(_player, Vector3.RIGHT, 1, "wind", 0, 0, 8)
		"wind_harp": ARCANE.fire_homing_wave(_player, Vector3.RIGHT, 1, "wind", 0, 0, 8)
	var anchored := false
	for i in range(start, get_child_count()):
		var node := get_child(i) as Node3D
		if node == null: continue
		var point: Vector3 = node._from if "_from" in node else node.global_position
		if source.distance_to(point) < 0.01:
			anchored = true
		node.queue_free()
	_assert(anchored, id + " emits at weapon")


func _test_all_nine_implements_and_stamina() -> void:
	var all_ids := [
		"starter_blade",
		"lightning_scepter", "lightning_lantern",
		"fire_staff", "fire_grimoire",
		"ice_prism", "ice_orb",
		"wind_wand", "wind_harp",
	]
	for id: String in all_ids:
		var uid := GameManager.inventory.grant(id, 1)
		GameManager.inventory.equip(uid)
		_player._refresh_equipment_art()
		_player.stamina = Player.MAX_STAMINA
		_player.stamina_exhausted = false
		_player.attack_input_cooldown = 0.0
		_check_emitter(id)
		await get_tree().physics_frame
		_dummy.health = _dummy.max_health

		var before_st := _player.stamina
		var before_hp := _dummy.health
		var min_st := before_st
		_player.fsm.change_state(_player.fsm.states.attack)

		# Track minimum stamina right after cast, then let fast regen recover and projectiles hit!
		for f in 45:
			await get_tree().physics_frame
			min_st = minf(min_st, _player.stamina)

		_assert(min_st < before_st, "%s basic attack consumes stamina (before=%.1f min=%.1f after=%.1f)" % [id, before_st, min_st, _player.stamina])
		_assert(_dummy.health < before_hp, "%s ranged attack damages dummy at 4.5m (hp %.1f -> %.1f)" % [id, before_hp, _dummy.health])

		if _player.fsm.current_state != _player.fsm.states.idle:
			_player.fsm.change_state(_player.fsm.states.idle)
		await get_tree().physics_frame

	# Verify Stamina Exhaustion blocks new basic attacks!
	_player.stamina = 4.0
	_player.stamina_exhausted = false
	_player.attack_input_cooldown = 0.0
	_player.consume_basic_attack_stamina(6.0)
	_assert(_player.stamina <= 0.001, "Draining past 0 floors stamina at 0")
	_player._begin_stamina_exhaustion()
	_assert(_player.stamina_exhausted, "Player enters stamina_exhausted at 0 stamina")
	_assert(not _player.consume_basic_attack_stamina(5.0), "Exhausted player cannot spend basic attack stamina")
	_player.stamina_exhausted = false
	_player.stamina = Player.MAX_STAMINA
	_player.fsm.change_state(_player.fsm.states.idle)


func _test_four_redesigned_z_skills() -> void:
	var aim := Vector3.RIGHT
	for form: String in ["wind", "fire", "ice", "lightning"]:
		GameManager.weapon_form = form
		var z_id := "active_%s_1" % form
		if not GameManager.unlocked_skills.has(z_id):
			GameManager.unlocked_skills.append(z_id)
		_player.stamina = Player.MAX_STAMINA
		_player.stamina_exhausted = false
		_dummy.global_position = Vector3(4.5, 0.2, 0.0)
		_dummy.health = _dummy.max_health

		var ok := ARCANE_Z.cast_z_skill(_player, z_id, aim)
		_assert(ok, "Redesigned Z %s casts successfully" % z_id)

		for f in 35:
			await get_tree().physics_frame

		var mark := _dummy.get_node_or_null("ArcanaComboMark") as Timer
		_assert(mark != null and not mark.is_stopped(), "Redesigned Z %s primes Elemental Mark on dummy" % z_id)

		if form == "ice":
			var pillars := get_tree().get_nodes_in_group("arcane_ice_pillars")
			_assert(pillars.size() == 1, "Ice Z spawns Ice Crystal Pillar")
			if pillars.size() == 1:
				var p := pillars[0] as Node3D
				var hit := ARCANE.check_ice_pillar_hit(_player, p.global_position, 0.5, Vector3.RIGHT, 2.0)
				_assert(hit, "Basic attack interacts with & shatters Ice Crystal Pillar")
		elif form == "lightning":
			var rods := get_tree().get_nodes_in_group("arcane_lightning_rods")
			_assert(rods.size() >= 1, "Lightning Z spawns Voltaic Rod")
		elif form == "fire":
			var sigils := get_tree().get_nodes_in_group("arcane_fire_sigils")
			_assert(sigils.size() >= 1, "Fire Z spawns Magma Sigil")

		# Detonate mark with basic hit and verify Stamina restoration!
		_player.stamina = 40.0
		ARCANE.deliver_basic_hit(_player, _dummy, 2.0, Vector3.RIGHT, form)
		var expected_gain := 16.0 if form == "wind" else 8.0
		_assert(_player.stamina >= 40.0 + expected_gain - 0.1, "Detonating %s Z mark restores +%.0f stamina (now %.1f)" % [form, expected_gain, _player.stamina])


func _test_beam_and_fire_z_geometry_and_mana_hud() -> void:
	# 1. Verify diagonal laser beam stays horizontal (axis_x.y == 0) and above floor!
	var beam := ARCANE.create_laser_beam(_player, "ice")
	_assert(beam != null, "Laser beam node spawns")
	if beam != null:
		var origin := _player.global_position + Vector3(0.0, 0.92, 0.0)
		var diag_end := origin + Vector3(1.0, 0.0, 1.0).normalized() * 10.5
		beam.call("update_beam", origin, diag_end, 2, 1)
		var sp := beam.get_child(0) as AnimatedSprite3D
		_assert(sp != null and absf(sp.global_basis.x.y) < 0.001, "Diagonal beam axis_x stays horizontal (y=%.4f)" % (sp.global_basis.x.y if sp != null else 99.0))
		_assert(sp != null and sp.global_position.y >= 0.85, "Diagonal beam origin stays elevated above floor")
		if sp:
			var frame := sp.sprite_frames.get_frame_texture("default", sp.frame)
			var core := Vector2(37, 60)
			var pivot := frame.get_size() * 0.5 + Vector2(-sp.offset.x, sp.offset.y)
			_assert(pivot.is_equal_approx(core) and frame.get_image().get_pixel(37, 60).a > 0.5, "Visible ice core begins at weapon")
		beam.queue_free()

	# 2. Verify Fire Z magma sigil lies flat on the floor (no downward tilt clipping)!
	GameManager.weapon_form = "fire"
	ARCANE_Z.cast_z_skill(_player, "active_fire_1", Vector3(1.0, 0.0, 1.0).normalized())
	await get_tree().physics_frame
	var sigils := get_tree().get_nodes_in_group("arcane_fire_sigils")
	_assert(sigils.size() >= 1, "Fire Z sigil active for geometry check")
	if not sigils.is_empty():
		var sigil_sp := sigils[sigils.size() - 1].get_child(0) as AnimatedSprite3D
		_assert(sigil_sp != null and sigil_sp.billboard == BaseMaterial3D.BILLBOARD_DISABLED and is_equal_approx(sigil_sp.rotation_degrees.x, -90.0), "Fire Z magma-sigil lies flat on floor (rot_x=%.1f)" % (sigil_sp.rotation_degrees.x if sigil_sp != null else 0.0))

	# 3. Verify HUD replaced RageMeter with animated ManaMeter!
	var hud := _player.get_node_or_null("Hud") as PlayerHUD
	_assert(hud != null, "Player HUD exists")
	if hud != null:
		_assert(hud.get_node_or_null("RageMeter") == null, "HUD removed RageMeter")
		_assert(hud.get_node_or_null("ManaMeter") != null, "HUD mounted ManaMeter")
		_assert(hud._mana_label != null and hud._mana_label.text == "MANA", "ManaMeter label is MANA")
		_assert(hud._mana_art != null and hud._mana_art.mana, "ManaMeter uses animated ArcanaMeter in mana mode")
		_player.stamina = 100.0
		_player.stamina_changed.emit(100.0, Player.MAX_STAMINA)
		await get_tree().process_frame
		_player.stamina = 60.0
		_player.stamina_changed.emit(60.0, Player.MAX_STAMINA)
		await get_tree().process_frame
		_assert(hud._mana_art._trail_ratio > hud._stamina_bar.ratio or hud._mana_tween != null, "ManaMeter animates spend with tween/lag trail")

	# 4. Verify Ultimates no longer require Rage (only Mana + Cooldown + Unlocked)!
	GameManager.weapon_form = "fire"
	if not GameManager.unlocked_skills.has("ultimate_fire_2"):
		GameManager.unlocked_skills.append("ultimate_fire_2")
	_player.rage = 0.0
	_player.stamina = Player.MAX_STAMINA
	_player._ultimate_cooldown_remaining = 0.0
	_player.health = _player.max_health
	_assert(_player._is_ultimate_ready("ultimate_fire_2"), "Ultimate is ready at 0 rage when mana and cooldown are ready")

	# 5. Verify slower basic attack cast duration!
	var attack_state: PlayerState = _player.fsm.states.attack
	_player.stamina = Player.MAX_STAMINA
	_player.stamina_exhausted = false
	var wand_uid := GameManager.inventory.grant("starter_blade", 1)
	GameManager.inventory.equip(wand_uid)
	GameManager.weapon_form = ""
	_player.fsm.change_state(attack_state)
	await get_tree().physics_frame
	_assert(float(attack_state.get("_cast_duration")) >= 0.32, "Basic attack cast duration slowed (>= 0.32s, got %.3fs)" % float(attack_state.get("_cast_duration")))
	_player.fsm.change_state(_player.fsm.states.idle)


func _capture_visuals(out_dir: String) -> void:
	var scene := load("res://levels/level_1/basement_1.tscn") as PackedScene
	var stage := scene.instantiate()
	get_tree().root.add_child(stage)
	get_tree().current_scene = stage
	for i in 12:
		await get_tree().physics_frame
		await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	if Dialogic.current_timeline != null:
		Dialogic.end_timeline()
	if player.is_talking:
		player.finish_talk()
	await get_tree().process_frame
	await get_tree().process_frame
	var dummy: EnemyCharacter = null
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		if n is EnemyCharacter and ("Dummy" in n.name or "training" in n.scene_file_path):
			dummy = n as EnemyCharacter
			break
	if dummy != null:
		player.global_position = dummy.global_position + Vector3(-5.0, 0.0, -2.0)
	var dir := (dummy.global_position - player.global_position) if dummy != null else Vector3(1.0, 0.0, 0.45)
	dir.y = 0.0
	dir = dir.normalized()
	player.face_movement(dir)
	var rig := stage.get_node_or_null("CameraRig") as CameraRig
	if rig != null:
		rig.snap_to_target()

	# 1. Diagonal Ice Prism beam + Mana HUD
	var prism_uid := GameManager.inventory.grant("ice_prism", 1)
	GameManager.inventory.equip(prism_uid)
	GameManager.weapon_form = "ice"
	player._refresh_equipment_art()
	player.stamina = 74.0
	player.stamina_changed.emit(74.0, Player.MAX_STAMINA)
	var beam := ARCANE.create_laser_beam(player, "ice")
	var origin := player.weapon_cast_origin()
	var end_pt := origin + dir * 10.0
	for i in 8:
		beam.call("update_beam", origin, end_pt, 2, 1)
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_01_beam_diag_and_mana_hud.png")
	beam.queue_free()

	# 2. Fire Z magma sigil + Mana drain lag trail
	GameManager.weapon_form = "fire"
	if not GameManager.unlocked_skills.has("active_fire_1"):
		GameManager.unlocked_skills.append("active_fire_1")
	player.stamina = 100.0
	player.stamina_changed.emit(100.0, Player.MAX_STAMINA)
	for i in 3:
		await get_tree().process_frame
	player.stamina = 48.0
	player.stamina_changed.emit(48.0, Player.MAX_STAMINA)
	ARCANE_Z.cast_z_skill(player, "active_fire_1", dir)
	for i in 5:
		await get_tree().physics_frame
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_02_fire_z_sigil_and_mana_drain.png")

	# 3. Fire Z eruption (flame pillar + fire ring)
	for i in 22:
		await get_tree().physics_frame
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_03_fire_z_eruption.png")

	# 4. Mana exhausted animation state
	player.stamina = 0.0
	player.stamina_changed.emit(0.0, Player.MAX_STAMINA)
	player._begin_stamina_exhaustion()
	for i in 4:
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_04_mana_exhausted.png")


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SAVED: ", path)
