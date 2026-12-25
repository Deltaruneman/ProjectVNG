extends Node
## Focused runtime verification for:
## 1) Skill Codex UI overhaul (tabs, no giant native tooltip, metadata pill, DivineSigil badge, balanced footer)
## 2) Unified old checkpoint monolith asset + persistent saved glow across stages
## 3) Ori and the Will of the Wisps checkpoint save VFX + harmonic chime
## 4) Otherworld Legends secret room shimmer/star cues across B1 & Castle B2

const PROPS_SHEET := preload("res://assets/map/arcana_25d/props.png")
const CHECKPOINT_REGION := Rect2(32, 344, 249, 264)
const POWERS := preload("res://scripts/divine_powers.gd")
const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")
const MAP := "res://levels/level_1/"

var passed := 0
var failed := 0
var shot_dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shot_dir = arg.trim_prefix("--shots=")
	get_tree().create_timer(180.0, true).timeout.connect(func() -> void:
		print("TIMEOUT")
		get_tree().quit(2))
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print(("PASS " if ok else "FAIL ") + label)


func tick(n: int = 4) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func wait_stage(suffix: String) -> Stage:
	for i in 700:
		await get_tree().process_frame
		if not GameManager.is_changing() and is_instance_valid(GameManager.current_stage) \
				and GameManager.current_stage.scene_file_path.ends_with(suffix):
			await tick(8)
			return GameManager.current_stage
	return null


func quiet_stage(s: Stage) -> void:
	if not is_instance_valid(s):
		return
	s.player.invincible = true
	for guide in get_tree().get_nodes_in_group("control_guide"):
		guide._close.pressed.emit()
	var story := s.get_node_or_null("BasementStory")
	if story != null:
		story.set_process(false)
	var mentor := s.get_node_or_null("MentorGuide")
	if mentor != null:
		mentor.set("_automatic_dialogue", false)
	for i in 60:
		if Dialogic.current_timeline == null:
			break
		Dialogic.end_timeline(true)
		await tick(2)


func save_shot(name: String) -> void:
	if DisplayServer.get_name() == "headless" or shot_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(name + ".png"))


func verify_monolith(cp: Node3D, label: String) -> void:
	var pillar := cp.get_node("PillarVisual") as MeshInstance3D
	var monolith := cp.get_node_or_null("MonolithVisual") as Sprite3D
	check(not pillar.visible, label + ": 3D pillar hidden")
	check(monolith != null and monolith.visible, label + ": unified old monolith sprite visible")
	if monolith != null and monolith.texture is AtlasTexture:
		var atlas := monolith.texture as AtlasTexture
		check(atlas.atlas == PROPS_SHEET and atlas.region == CHECKPOINT_REGION, label + ": uses old props.png checkpoint region")
	else:
		check(false, label + ": uses old props.png checkpoint region")
	check(cp.get_node_or_null("CheckpointSaveVFX") != null, label + ": mounts CheckpointSaveVFX")
	check(monolith != null and monolith.get_node_or_null("RuneCoreGlow") != null and monolith.get_node_or_null("ActiveHalo") != null, label + ": mounts RuneCoreGlow and ActiveHalo")


func run() -> void:
	get_window().size = Vector2i(1280, 720)
	SaveSystem.save_path = "user://codex-checkpoint-secret-check.json"
	get_tree().current_scene = null
	GameManager.reset()
	GameManager._booted = true
	for key in ["possession", "basement_practice", "b1_clear", "b2_arrival", "b2_clear", "b3_arrival", "garden_first_arrival_seen", "garden_before_castle", "castle_first_arrival_seen"]:
		GameManager.flags["story_" + key] = true
	GameManager.flags["b1_practice_v2"] = {"step": 9}
	GameManager.flags["bsm1_room1"] = true
	GameManager.flags["castle_summit_chronos_defeated"] = true
	GameManager.flags["space_regent_defeated"] = true

	# Audio check for Ori-style checkpoint save chime
	var save_stream := UI_FEEDBACK._sound_stream("checkpoint_save")
	check(save_stream != null and save_stream.data.size() > 1000, "Ori checkpoint_save chime synthesizes cleanly")

	# 1. Garden: checkpoint unlit -> Ori save burst -> Skill Codex UI check
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement", false)
	var stage := await wait_stage("garden.tscn")
	check(stage != null, "loaded garden.tscn")
	if stage == null:
		get_tree().quit(2)
		return
	await quiet_stage(stage)

	var garden_cp := stage.get_node("Transitions/Checkpoint_garden") as Area3D
	verify_monolith(garden_cp, "Garden")
	check(not garden_cp._is_saved(), "Garden checkpoint starts unsaved/unlit")

	# Walk near Garden checkpoint -> auto-save & trigger Ori burst!
	stage.player.health = 2.0
	stage.player.global_position = garden_cp.global_position + Vector3(0.0, 0.05, 1.55)
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await tick(8)
	check(GameManager.checkpoint_id == "garden_start", "Garden checkpoint auto-saved")
	check(garden_cp._is_saved(), "Garden checkpoint marked saved")
	check(is_equal_approx(stage.player.health, stage.player.max_health), "Garden checkpoint healed player")
	var vfx: Node3D = garden_cp.get_node("CheckpointSaveVFX")
	var burst_children := vfx.get_node("SaveBurstEffects").get_child_count()
	check(burst_children >= 10, "Ori save VFX spawned rings, pillar, wisps, tether & pixelfx (%d nodes)" % burst_children)
	await save_shot("01_checkpoint_ori_burst")
	await get_tree().create_timer(0.55, true).timeout
	await save_shot("02_checkpoint_saved_glow")

	# Check legacy basement_checkpoint.tscn also unifies to the old monolith asset
	var legacy_cp: Node3D = load("res://levels/objects/checkpoint/basement_checkpoint.tscn").instantiate()
	legacy_cp.position = Vector3(28, 1, 12)
	stage.add_child(legacy_cp)
	await tick(3)
	verify_monolith(legacy_cp, "Legacy BasementCheckpoint")
	check(not legacy_cp.get_node("AnimatedSprite3D").visible, "Legacy ship_helm sprite hidden")
	legacy_cp.queue_free()

	# Skill Codex UI check (Weapon, Character, Divine tabs)
	var book = stage.find_child("SkillTree", true, false)
	check(book != null, "SkillTree codex exists")
	POWERS.equip("astral")
	book.set_open(true)
	await tick(70)
	await save_shot("03_codex_weapon")
	book._tabs.character.pressed.emit()
	await tick(70)
	await save_shot("04_codex_character")
	book._tabs.divine.pressed.emit()
	await tick(70)
	check(book._tab == "divine", "Skill Codex switches to Divine tab")
	var sigil: Node = book._content.get_node_or_null("DivineSigil")
	var badge: Node = book._content.get_node_or_null("DivineStatusBadge")
	check(sigil != null and badge != null, "Divine page mounts DivineSigil and in-page DivineStatusBadge")
	var astral_btn := sigil.get_node_or_null("Power_astral") as TextureButton
	var cronos_btn := sigil.get_node_or_null("Power_cronos") as TextureButton
	check(astral_btn != null and astral_btn.tooltip_text.is_empty(), "Power_astral has no giant native tooltip_text")
	check(cronos_btn != null and cronos_btn.tooltip_text.is_empty(), "Power_cronos has no giant native tooltip_text")
	check(book._description_meta_box.visible and not book._description_meta.text.is_empty(), "DescriptionMetaBadge displays cost/cooldown/status")
	# Simulate hovering cronos socket -> verify in-page status badge updates!
	cronos_btn.mouse_entered.emit()
	await tick(3)
	var badge_label := badge.get_child(0) as Label
	check(badge_label.text.contains("Core of Cronos"), "Hovering sigil updates in-page DivineStatusBadge")
	cronos_btn.mouse_exited.emit()
	await tick(3)
	check(badge_label.text.contains("Portal of Astral"), "Unhovering restores selected power in DivineStatusBadge")
	await save_shot("05_codex_divine")
	book.set_open(false)
	await tick(70)

	# 2. Basement 1: save at f1_start + verify secret room cues + verify Garden stays saved!
	GameManager.change_stage(MAP + "basement_1.tscn", "", true)
	stage = await wait_stage("basement_1.tscn")
	check(stage != null, "loaded basement_1.tscn")
	await quiet_stage(stage)
	var b1_cp := stage.get_node("B1/Checkpoint_start") as Area3D
	verify_monolith(b1_cp, "Basement 1")
	stage.player.global_position = b1_cp.global_position + Vector3(0.0, 0.05, 1.55)
	stage.player.velocity = Vector3.ZERO
	stage.camera_rig.snap_to_target()
	await tick(10)
	check(GameManager.checkpoint_id == "f1_start", "B1 checkpoint became current active checkpoint")
	check(GameManager.is_checkpoint_saved(MAP + "garden.tscn", "garden_start"), "Garden checkpoint stays recorded as saved after saving at B1")

	# Check Otherworld Legends secret room cues in Basement 1
	var secret_wall := stage.get_node("B1/HiddenGate_B1_5")
	var secret_cue := secret_wall.get_node_or_null("SecretRoomCue") as Node3D
	check(secret_cue != null and secret_cue.get_node("CueVisuals").visible, "B1 secret wall mounts visible Otherworld Legends SecretRoomCue")
	check(secret_cue.get_node("CueVisuals").get_node_or_null("FloorShimmerSeam") != null, "SecretRoomCue builds FloorShimmerSeam")
	check(secret_cue.get_node("CueVisuals").get_node_or_null("SecretSparkleStar_0") != null, "SecretRoomCue builds twinkling 4-point pixel stars")
	var annex_door := stage.get_node("B1/Expansion/SlimeArenaDoor")
	check(annex_door.get_node_or_null("SecretRoomCue") != null, "B1 annex hidden passage mounts SecretRoomCue")

	# Position camera to capture secret wall cue clearly
	stage.player.global_position = Vector3(36.8, 1.05, 13.0)
	stage.camera_rig.snap_to_target()
	await get_tree().create_timer(0.45, true).timeout
	await save_shot("06_secret_wall_cue")

	# Break secret wall -> verify cue hides and spawns discovery burst
	secret_wall._break_wall(true)
	await tick(3)
	check(not secret_cue.get_node("CueVisuals").visible, "Breaking secret wall hides idle SecretRoomCue")
	check(secret_cue.get_node_or_null("SecretDiscoveryBurst") != null, "Breaking secret wall spawns SecretDiscoveryBurst")

	# 3. Return to Garden -> verify Garden checkpoint STILL GLOWS permanently even though B1 is active!
	GameManager.change_stage(MAP + "garden.tscn", "garden_from_basement", true)
	stage = await wait_stage("garden.tscn")
	check(stage != null, "reloaded garden.tscn")
	await quiet_stage(stage)
	garden_cp = stage.get_node("Transitions/Checkpoint_garden") as Area3D
	await tick(6)
	check(not garden_cp._is_current(), "Garden is no longer the current active respawn checkpoint")
	check(garden_cp._is_saved(), "Garden checkpoint remembers it was saved")
	var rune_mix := float(garden_cp._rune_material.get_shader_parameter("active_mix"))
	check(rune_mix > 0.9, "Saved Garden checkpoint keeps active_mix glowing (%.2f)" % rune_mix)
	check(garden_cp._rune_core_material.albedo_color.a > 0.45, "Saved Garden checkpoint keeps RuneCoreGlow lit (%.2f)" % garden_cp._rune_core_material.albedo_color.a)
	check(garden_cp._light.light_energy > 1.0, "Saved Garden checkpoint keeps CheckpointGlowLight lit (%.2f)" % garden_cp._light.light_energy)
	check(garden_cp._save_vfx.saved_lit, "Saved Garden checkpoint keeps ambient Ori spirit motes active")

	# 4. Space Castle I -> verify unified old monolith asset applies in Space Castle too!
	GameManager.change_stage(MAP + "space_castle.tscn", "space_entry", true)
	stage = await wait_stage("space_castle.tscn")
	check(stage != null, "loaded space_castle.tscn")
	await quiet_stage(stage)
	var space_cp := stage.get_node("WestCheckpoint") as Area3D
	verify_monolith(space_cp, "Space Castle I")
	stage.player.global_position = space_cp.global_position + Vector3(0.0, 0.05, 1.55)
	stage.camera_rig.snap_to_target()
	await tick(10)
	await save_shot("07_space_castle_monolith")

	# 5. Castle B2 -> verify all 4 secret passages mount Otherworld Legends SecretRoomCue!
	GameManager.change_stage(MAP + "castle_b2.tscn", "castle_b2_entry", true)
	stage = await wait_stage("castle_b2.tscn")
	check(stage != null, "loaded castle_b2.tscn")
	await quiet_stage(stage)
	verify_monolith(stage.get_node("Transitions/Checkpoint_entry"), "Castle B2")
	for secret_name in ["Reliquary", "Scribe", "Alchemy", "Treasury"]:
		var passage := stage.get_node("SecretPassages/" + secret_name)
		var cue := passage.get_node_or_null("SecretRoomCue")
		check(cue != null and cue.get_node("CueVisuals").visible, "Castle B2 %s mounts visible SecretRoomCue" % secret_name)

	print("CODEX_CHECKPOINT_SECRET_RESULT %d/%d FAILURES=%d" % [passed, passed + failed, failed])
	get_tree().quit(0 if failed == 0 else 1)
