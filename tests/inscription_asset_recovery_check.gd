extends "res://tests/basement_fixture_helpers.gd"
const PATH := "res://levels/level_1/basement_1.tscn"
var book: Node
var rewards: Node
func run() -> void:
	if not "N215FogHint" in OS.get_user_data_dir(): quit(3); return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	manager.stage_changed.connect(_hold_auto)
	root.get_node("SaveSystem").save_path = "user://n221-asset-recovery.json"
	manager.reset()
	for flag in ["story_possession","story_basement_practice","story_b1_clear","bsm1_room2","bsm1_room3"]: manager.flags[flag] = true
	manager.flags["b1_practice_v2"] = {"step":9}
	manager.change_stage(PATH,"f1_start",false)
	stage = await loaded(PATH)
	book = stage.player.get_node("Hud/SkillTreeLayer/SkillTree")
	rewards = stage.get_node("ArcanaRewards")
	stage.player.invincible = true
	# Reproduce a live UI whose newly introduced resource fields have no texture.
	book._inscription_atlas = null
	book._inscription_frame = null
	rewards.set_process(true)
	for i in 300:
		if book._is_open and not book._transitioning: break
		await ticks(1)
	check(book._is_open and book._tab == "arcana", "real completed-floor auto opening reaches inscription page after resource fields cleared")
	check(book._inscription_atlas != null and book._inscription_frame != null, "generated textures reacquired at first card use")
	var intact := true
	for id in rewards.offers:
		var card: Node = book._content.find_child("ArcanaOffer_" + id,true,false)
		intact = intact and card != null and card.has_node("Icon") and card.has_node("Selected")
	check(intact, "all3 automatic reward cards complete after null-resource reproduction")
	if not intact:
		print("N221_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
		quit(1)
		return
	for id in rewards.offers:
		var card: Node = book._content.find_child("ArcanaOffer_" + id,true,false)
		check(card.get_node("Icon").texture is AtlasTexture and card.get_node("Icon").texture.region.size == Vector2(627,418), "recovered generated emblem uses correct atlas cell " + id)
	book._inscription_atlas = null
	book._inscription_frame = null
	book._refresh()
	await ticks(5)
	check(book._inscription_atlas != null and book._inscription_frame != null, "refresh recovers missing resource fields again")
	await capture("n221-recovered-art")
	book.set_open(false)
	for i in 150:
		if not book._transitioning: break
		await ticks(1)
	check(not paused and book._content.get_parent() == book._content_home, "closing recovered reward restores pause and ordinary book")
	rewards.set_process(false)
	# The same native UI with generated-art loading unavailable; no actual asset/cache file touched.
	var without_art := GDScript.new()
	without_art.source_code = 'extends "res://ui/skill_tree.gd"\nfunc _ensure_inscription_art() -> void:\n\tpass\n'
	check(without_art.reload() == OK, "unavailable-art test double compiles")
	var fallback: Node = without_art.new()
	fallback.name = "MissingGeneratedArtBook"
	book.get_parent().add_child(fallback)
	await ticks(8) # Let the newly inserted UI complete its deferred initial layout, as the real HUD does before rewards.
	fallback.open_arcana()
	for i in 150:
		if not fallback._transitioning: break
		await ticks(1)
	check(fallback._inscription_atlas == null and fallback._inscription_frame == null, "generated art intentionally unavailable throughout fallback test")
	for id in rewards.offers:
		var card: Node = fallback._content.find_child("ArcanaOffer_" + id,true,false)
		check(card != null and card.get_node("Icon").texture != null and card.has_node("Selected"), "fallback icon and complete selectable card " + id)
	await capture("n221-fallback-art")
	var bounds: Rect2 = fallback._reward_panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,fallback._reward_panel.size)
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(bounds), "fallback reward controls remain inside viewport")
	var chosen: String = rewards.offers[0]
	await click(fallback._content.find_child("ArcanaOffer_" + chosen,true,false))
	check(fallback._arcana_selection == chosen and fallback._confirm_button.visible, "native pointer selection previews fallback card")
	await click(fallback._confirm_button)
	check(rewards.owns(chosen) and rewards.pending.is_empty(), "native fallback confirmation saves original pending floor reward")
	fallback.set_open(false)
	for i in 150:
		if not fallback._transitioning: break
		await ticks(1)
	check(not paused and not rewards.is_open, "fallback close restores gameplay")
	fallback.queue_free()
	print("N221_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures == 0 else 1)

func click(button: Button) -> void:
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size*0.5)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)
		await ticks(3)
	await ticks(4)

func _hold_auto(scene: Node) -> void:
	scene.get_node("ArcanaRewards").set_process(false)
