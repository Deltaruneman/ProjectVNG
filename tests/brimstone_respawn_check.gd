extends SceneTree
var checks := 0
var failures := 0
var manager: Node
func _initialize() -> void:
	run.call_deferred()
	watchdog.call_deferred()
func watchdog() -> void:
	await create_timer(100).timeout
	push_error("Brimstone fixture timed out")
	quit(2)
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",label)
func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame
func settled() -> void:
	while manager.is_changing(): await process_frame
	await ticks(6)
func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://brimstone-"+label+".png")
func check_spawn_fx(label: String, picture: bool = false) -> void:
	var stage: Node = manager.current_stage
	var actor = stage.player
	for frame in 40:
		if stage.has_node("PixelFXOverlay/PlayerSpawnBeam"): break
		await ticks(1)
	var effect: Node2D = stage.get_node_or_null("PixelFXOverlay/PlayerSpawnBeam")
	check(effect != null, label+": one arrival beam at spawn")
	if effect != null:
		check(effect.position.y - 436.0 * effect.scale.y < -20.0, label+": beam top extends beyond viewport")
		check(effect.get("world_position").distance_to(actor.global_position) < 0.02, label+": beam anchors final spawn position")
	if picture:
		await ticks(24)
		await capture("spawn-beam")
	await ticks(155)
	check(not stage.has_node("PixelFXOverlay/PlayerSpawnBeam"), label+": beam completes and cleans up")


func die_and_reload() -> void:
	var old: Node = manager.current_stage.player
	old.invincible = false
	old.is_invulnerable = false
	old._brimstone_grace_remaining = 0.0
	old.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,99)
	check(old.health == 0, "actual lethal hit reaches zero HP without rune")
	var menu: Node = null
	for i in 360:
		menu = manager.current_stage.get_node_or_null("ReviveMenu")
		if menu != null: break
		await process_frame
	check(menu != null, "ordinary death shows manual revival menu")
	if menu == null: quit(2); return
	(menu.get("_revive") as Button).pressed.emit()
	await scene_changed
	await settled()
	check(manager.current_stage.player != old and manager.current_stage.scene_file_path.ends_with("garden.tscn"), "ordinary death still reloads checkpoint Stage")
	await check_spawn_fx("ordinary respawn")
func die_in_place(label: String, pictures: bool = false) -> void:
	var actor = manager.current_stage.player
	var stage: Node = manager.current_stage
	var at: Transform3D = actor.global_transform
	var loot: String = manager.grant_item("sky_rune")
	var gold: int = manager.gold + 7
	manager.gold = gold
	actor.invincible = false
	actor.is_invulnerable = false
	actor._brimstone_grace_remaining = 0.0
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,99)
	check(actor.health == 0, label+": actual lethal hit reaches zero HP")
	await ticks(2)
	check(actor.fsm.current_state == actor.fsm.states.dead and not actor.movement_enabled, label+": authored death state locks movement")
	if pictures: await capture("fallen")
	for i in 360:
		if not is_instance_valid(actor) or actor.health > 0: break
		await ticks(1)
	check(is_instance_valid(actor) and manager.current_stage == stage and manager.current_stage.player == actor, label+": same live Stage and Player, no checkpoint reload")
	if not is_instance_valid(actor): return
	await ticks(2)
	check(actor.health == 2 and actor.global_transform.is_equal_approx(at), label+": revived at exact death transform with2HP")
	check(actor.movement_enabled and actor.fsm.current_state == actor.fsm.states.idle, label+": idle and movement restored")
	check(manager.inventory.items.has(loot) and manager.gold == gold, label+": post-checkpoint loot and progress are retained")
	check(stage.has_node("PixelFXOverlay/BrimstoneResurrection"), label+": one-shot resurrection FX exists in actual scene")
	var resurrection: Node2D = stage.get_node_or_null("PixelFXOverlay/BrimstoneResurrection")
	if resurrection != null:
		check(resurrection.position.y - 436.0 * resurrection.scale.y < -20.0, label+": resurrection beam top extends beyond viewport")
	check(not stage.has_node("PixelFXOverlay/PlayerSpawnBeam"), label+": in-place resurrection does not replay arrival beam")
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,99)
	check(actor.health == 2, label+": grace prevents immediate repeated lethal damage")
	if pictures:
		await ticks(40)
		await capture("revival-light")
	await ticks(150)
	check(not stage.has_node("PixelFXOverlay/BrimstoneResurrection"), label+": resurrection FX finishes and cleans itself up")
	check(actor._brimstone_grace_remaining == 0.0, label+": temporary protection expires")
func run() -> void:
	if not "ArcanaMobileN173" in OS.get_user_data_dir():
		quit(2)
		return
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://n177-brimstone-fixture.json"
	manager.reset()
	manager.flags["story_garden_first_arrival_seen"] = true
	manager.change_stage("res://levels/level_1/garden.tscn","",false)
	await scene_changed
	await settled()
	await check_spawn_fx("initial arrival",true)
	manager.set_checkpoint("res://levels/level_1/garden.tscn","garden_start")
	var actor = manager.current_stage.player
	actor.position += Vector3(2.0,0,1.5)
	await ticks(5)
	var late_uid: String = manager.grant_item("brimstone_rune")
	manager.equip_item(late_uid)
	await die_in_place("late rune",true)
	check(not manager.inventory.items.has(late_uid), "rune acquired/equipped AFTER checkpoint consumed once")
	var at: Vector3 = actor.position
	Input.action_press("right")
	await ticks(12)
	Input.action_release("right")
	await ticks(3)
	check(actor.position.distance_to(at) > 0.1, "revived actual Player can move again")
	actor.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT,1)
	check(actor.health == 1, "damage works normally after protection expires")
	await ticks(40)
	await die_and_reload()
	check(manager.current_stage.player.health == manager.current_stage.player.max_health, "next death without rune uses normal full-health respawn")
	var saved_uid: String = manager.grant_item("brimstone_rune")
	manager.equip_item(saved_uid)
	manager.set_checkpoint("res://levels/level_1/garden.tscn","garden_start")
	var sky_uid: String = manager.grant_item("sky_rune")
	manager.equip_item(sky_uid)
	await die_and_reload()
	check(manager.current_stage.player.health == manager.current_stage.player.max_health and manager.inventory.items.has(saved_uid), "unequipped rune cannot trigger from checkpoint equipment")
	check(manager.inventory.id_for_slot("charm") == "brimstone_rune", "ordinary checkpoint equipment rollback is retained")
	await die_in_place("checkpoint rune")
	check(not manager.inventory.items.has(saved_uid), "checkpoint rune consumed after in-place resurrection")
	check(not manager._checkpoint_progress.get("inventory",{}).get("items",{}).has(saved_uid), "spent exact rune removed from checkpoint snapshot")
	manager.save_game()
	manager.load_game()
	manager._restore_checkpoint_progress()
	check(not manager.inventory.items.has(saved_uid), "save/load and checkpoint rollback cannot recreate spent rune")
	var survivor: String = manager.grant_item("brimstone_rune")
	var spent: String = manager.grant_item("brimstone_rune")
	manager.equip_item(survivor)
	manager.set_checkpoint("res://levels/level_1/garden.tscn","garden_start")
	manager.equip_item(spent)
	await die_in_place("exact instance")
	check(manager.inventory.items.has(survivor) and not manager.inventory.items.has(spent), "consume exact death-equipped rune and preserve second rune")
	check(not manager.try_revive_brimstone(manager.current_stage.player,survivor) and manager.inventory.items.has(survivor), "duplicate callback on living Player cannot consume another rune")
	print("BRIMSTONE_IN_PLACE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	quit(0 if failures==0 else 1)
