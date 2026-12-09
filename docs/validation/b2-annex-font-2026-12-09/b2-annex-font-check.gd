extends "res://tests/door-foot-check.gd"
const FONTS := preload("res://ui/ui_fonts.gd")
const MAP := preload("res://ui/mini_map/model.gd")
var fog: Node

func watchdog() -> void:
    await get_tree().create_timer(240, true, false, true).timeout
    get_tree().quit(2)

func quiet(scene: Node) -> void:
    var story := scene.get_node_or_null("BasementStory")
    if story: story.set_process(false)
    var rewards := scene.get_node_or_null("ArcanaRewards")
    if rewards: rewards.set_process(false)

func fog_tick() -> void:
    fog._update_discovery()
    fog._visibility_due = true
    fog._scan_visuals()
    fog._update_visuals(1.0)
    await ticks(3)

func marker_has(model: RefCounted, target: Node) -> bool:
    for marker: Dictionary in model.current_markers:
        if marker.node == target: return true
    return false

func route_state(door: Node, unlocked: bool, label: String) -> void:
    door._refresh()
    var model := MAP.new()
    model.setup(stage)
    model.refresh(0.1)
    var preview := MAP.new()
    preview.setup(stage, 0)
    preview.refresh(0.1)
    check(door.is_unlocked() == unlocked and door.get_node("Door").visible == unlocked, label + " world art and availability agree")
    check(marker_has(model, door) == unlocked, label + " live minimap agrees")
    check(marker_has(preview, door) == unlocked, label + " browsed minimap agrees")

func press_f() -> void:
    for pressed in [true, false]:
        var event := InputEventKey.new()
        event.physical_keycode = KEY_F
        event.keycode = KEY_F
        event.pressed = pressed
        Input.parse_input_event(event)
        await ticks(2)

func run() -> void:
    if not OS.get_user_data_dir().contains("ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb"):
        get_tree().quit(3)
        return
    SaveSystem.save_path = "user://b2-annex-font-fixture.json"
    GameManager.stage_changed.connect(quiet)
    GameManager.reset()
    for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_basement_annex_opened", "bsm1_room2", "bsm1_room3", "bsm2_room1", "bsm2_room2", "bsm2_room3"]:
        GameManager.flags[flag] = true
    GameManager.flags["b1_practice_v2"] = {"step": 9}
    get_tree().current_scene = null
    check(FONTS.TITLE == FONTS.BODY and ThemeDB.fallback_font == FONTS.BODY, "headings and body share Noto Sans")
    check(FONTS.BODY.antialiasing == TextServer.FONT_ANTIALIASING_GRAY, "text antialiasing enabled")
    var vietnamese := true
    for glyph in "Một sức mạnh kì lạ khiến bạn không thể bước qua Tuyệt kỹ Túi đồ Cổ thư kỹ năng":
        vietnamese = vietnamese and FONTS.BODY.has_char(glyph.unicode_at(0))
    check(vietnamese, "bundled face covers Vietnamese request and headings")
    for f in [1, 2]:
        GameManager.flags.erase("bsm3_boss")
        GameManager.flags.erase("b2_secret_warden_clear")
        if f == 2:
            # Restored terminal room state avoids testing Warden AI in this route fixture.
            GameManager.flags["b2_secret_warden_clear"] = true
            GameManager.flags["b2_secret_warden_open"] = true
        stage = load("res://levels/level_1/basement_%d.tscn" % f).instantiate()
        get_tree().root.add_child(stage)
        get_tree().current_scene = stage
        actor = stage.get_node("Player")
        actor.invincible = true
        await ticks(30)
        if f == 2: GameManager.flags.erase("b2_secret_warden_clear")
        if Dialogic.current_timeline: Dialogic.end_timeline(true)
        get_tree().paused = false
        for guide: Node in get_tree().get_nodes_in_group("control_guide"):
            if "_close" in guide: guide._close.pressed.emit()
        fog = stage.get_node("ExplorationFog")
        check(GameManager.checkpoint_id == "f%d_start" % f, "B%d default arrival still selects original entry checkpoint" % f)
        var seal: RoomGate = stage.get_node("B%d/FairySeal" % f)
        var normal := Vector3.LEFT # Both authored annexes lie west of their seal.
        await place(seal.global_position - normal * 3.0 + Vector3.UP * 0.1)
        await fog_tick()
        check(not seal.is_open and not seal._shape.disabled, "B%d native seal remains physically closed" % f)
        check(seal.get_node("SealLabel").text == "Một sức mạnh kì lạ khiến bạn không thể bước qua" and seal.get_node("SealLabel").visible and seal.get_node("SealLabel").layers != 0, "B%d exact notice visible at black boundary" % f)
        # Old exploration data cannot bypass the actual Dark Fairy completion flag.
        var seeds: Dictionary = fog._visited_seeds.duplicate()
        for region: int in fog._annex_regions:
            fog._visited_seeds[fog._regions.seed_key(region)] = true
        GameManager.flags[fog._visited_key] = fog._visited_seeds
        await fog_tick()
        var hidden := 0
        var leaked := 0
        for visual: VisualInstance3D in fog._stage_visuals():
            if not fog._visuals.has(visual) or visual == seal.get_node("SealLabel"): continue
            if fog._annex_locked(fog._visibility_point(visual)):
                hidden += 1
                if visual.layers != 0: leaked += 1
                if visual is Light3D and visual.light_cull_mask != 0: leaked += 1
        var masks := 0
        var mask_leaks := 0
        for floor: Dictionary in fog._floors:
            if not floor.grid.is_visible_in_tree(): continue
            for i in floor.points.size():
                if fog._annex_locked(floor.points[i]):
                    masks += 1
                    if floor.alpha[i] != 1.0: mask_leaks += 1
        check(hidden > 10 and leaked == 0, "B%d locked annex walls/props/lights concealed despite stale visited seeds" % f)
        check(masks > 20 and mask_leaks == 0, "B%d locked annex floor fully masked" % f)
        print("CONCEAL B", f, " hidden=", hidden, " leaks=", leaked, " masks=", masks, " mask_leaks=", mask_leaks)
        await drive(normal, 30)
        check((actor.global_position-seal.global_position).dot(normal) < -0.25, "B%d actual movement cannot cross locked seal" % f)
        await fog_tick()
        var notice: Label3D = seal.get_node("SealLabel")
        print("NOTICE B", f, " basis_normal=", seal.global_basis.z, " pos=", actor.global_position, " label=", notice.visible, " layers=", notice.layers, " screen=", stage.camera_rig.camera.unproject_position(notice.global_position), " main_visible=", fog.is_visible_at(actor.global_position))
        check(notice.visible and notice.layers != 0, "B%d locked notice persists after movement" % f)
        check(fog.is_visible_at(actor.global_position), "B%d main-side approach stays revealed" % f)
        capture("b%d-locked-annex" % f)
        if f == 2:
            await route_state(stage.get_node("B2/Expansion/ToAnnexB1"), false, "before Dark Fairy")
        fog._visited_seeds = seeds
        GameManager.flags[fog._visited_key] = seeds
        GameManager.flags["bsm3_boss"] = true
        await ticks(5)
        await place(seal.global_position - normal * 3.0 + Vector3.UP * 0.1)
        await drive(normal, 30)
        await fog_tick()
        check(seal.is_open and seal._shape.disabled and not seal.get_node("SealLabel").visible, "B%d Fairy victory removes barrier and notice" % f)
        check((actor.global_position-seal.global_position).dot(normal) > 0.5 and actor.is_on_floor(), "B%d actual movement crosses opened seal" % f)
        check(fog.is_visible_at(actor.global_position), "B%d entered annex floor revealed after unlocking" % f)
        var checkpoint: Node3D = stage.get_node("B%d/Expansion/Checkpoint_entry" % f)
        check(checkpoint.global_position.distance_to(seal.global_position) <= 3.2, "B%d checkpoint immediately inside entry gate" % f)
        check(GameManager.checkpoint_id == checkpoint.id, "B%d native contact activates gate checkpoint" % f)
        var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.save_path))
        check(saved.get("checkpoint", "") == checkpoint.id, "B%d contact checkpoint saved to disk" % f)
        check(stage.place_player_at(checkpoint.id), "B%d checkpoint Spawn can restore player" % f)
        await ticks(12)
        check(actor.is_on_floor() and not overlaps_foot(actor.global_position), "B%d checkpoint Spawn grounded and clear of added wall boxes" % f)
        capture("b%d-open-annex" % f)
        if f == 1:
            stage.queue_free()
            await ticks(5)
    GameManager.flags["b2_secret_warden_clear"] = true
    var previous_stage := stage.get_instance_id()
    GameManager.respawn()
    for i in 600:
        if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.get_instance_id() != previous_stage and not GameManager.is_changing(): break
        await ticks(1)
    stage = GameManager.current_stage
    actor = stage.player
    actor.invincible = true
    fog = stage.get_node("ExplorationFog")
    await ticks(12)
    GameManager.flags.erase("b2_secret_warden_clear")
    var restored_cp := stage.get_node("B2/Expansion/Checkpoint_entry")
    check(actor.global_position.distance_to(restored_cp.get_node("Spawn").global_position) < 0.7 and actor.is_on_floor(), "native respawn restores safe B2 annex gate checkpoint")
    check(GameManager.checkpoint_id == "b2_annex_entry", "native respawn retains B2 annex checkpoint ID")
    var respawn_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.save_path))
    check(respawn_save.get("checkpoint", "") == "b2_annex_entry", "B2 respawn retains annex checkpoint on disk")
    var b2_arrival := stage.get_node("B2/Expansion/AnnexArrival")
    check(not stage.has_node("B2/Expansion/ReturnToB3") and not b2_arrival.has_method("_travel"), "B3->B2 arrival has checkpoint only, no reverse B3 portal")
    check(b2_arrival.id == "b2_annex_from_b3" and b2_arrival.get_node("Spawn").global_position.distance_to(Vector3(22,1.2,45)) < 0.01, "B2 stable arrival preserved")
    var entry_map := MAP.new()
    entry_map.setup(stage)
    entry_map.refresh(0.1)
    check(not marker_has(entry_map, b2_arrival), "B2 entry has no reverse stair minimap marker")
    var door := stage.get_node("B2/Expansion/ToAnnexB1")
    check(door.global_position.distance_to(Vector3(-60,1,45)) < 0.01, "Warden exit portal placed in boss room")
    await route_state(door, false, "Fairy won but Warden alive")
    await place(door.global_position + Vector3(3, 0.1, 0))
    await drive(Vector3.LEFT, 10)
    check(not door._someone_can_interact() and not door._prompt.visible, "hidden B1 stair has no prompt before Warden")
    await press_f()
    check(not GameManager.is_changing(), "F cannot use B1 stair before Warden")
    capture("b2-before-warden")
    GameManager.flags["b2_secret_warden_clear"] = true
    await ticks(5)
    await route_state(door, true, "Warden defeated")
    check(door._someone_can_interact() and door._prompt.visible, "native B1 stair becomes usable after Warden flag")
    capture("b2-after-warden")
    GameManager.save_game()
    GameManager.flags.erase("b2_secret_warden_clear")
    GameManager.load_game()
    check(GameManager.is_door_unlocked("b2_secret_warden_clear") and door.is_unlocked(), "real disk reload restores Warden-gated stair")
    GameManager.flags["b1_secret_slime_open"] = true
    GameManager.flags["b1_secret_slime_clear"] = true # Restored completed room; no Slime fight claim.
    await press_f()
    for i in 600:
        if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path.ends_with("basement_1.tscn") and not GameManager.is_changing(): break
        await ticks(1)
    stage = GameManager.current_stage
    actor = stage.player
    check(stage.scene_file_path.ends_with("basement_1.tscn") and actor.global_position.distance_to(Vector3(10, 1.2, 43)) < 1.0, "actual F follows existing named B1 annex arrival")
    actor.invincible = true
    await ticks(10)
    var arrival: Node3D = stage.get_node("B1/Expansion/AnnexArrival")
    check(arrival.id == "b1_annex_from_b2" and not arrival.has_method("_travel") and arrival.get_node("Spawn").global_position.distance_to(Vector3(10, 1.2, 43)) < 0.01, "one-way arrival keeps stable ID/position with no return interaction")
    var arrival_map := MAP.new()
    arrival_map.setup(stage)
    arrival_map.refresh(0.1)
    check(not marker_has(arrival_map, arrival) and not stage.has_node("B1/Expansion/ReturnToAnnexB2"), "one-way B1 arrival has no reverse door or minimap stair")
    await press_f()
    check(not GameManager.is_changing(), "F at B1 arrival cannot return to B2")
    check(GameManager.checkpoint_id == "b1_annex_entry", "actual B2 descent saves B1 entry checkpoint")
    get_tree().paused = false
    previous_stage = stage.get_instance_id()
    GameManager.respawn()
    for i in 600:
        if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.get_instance_id() != previous_stage and not GameManager.is_changing(): break
        await ticks(1)
    stage = GameManager.current_stage
    actor = stage.player
    actor.invincible = true
    await ticks(12)
    check(GameManager.checkpoint_id == "b1_annex_entry" and actor.global_position.distance_to(stage.get_node("B1/Expansion/Checkpoint_entry/Spawn").global_position) < 0.7 and actor.is_on_floor(), "native B1 respawn retains annex checkpoint and safe Spawn")
    check(InventoryMenu.open_menu(), "actual inventory opens with unified font")
    await ticks(10)
    check(InventoryMenu._title.get_theme_font("font") == FONTS.BODY, "inventory heading uses Noto Sans")
    capture("font-inventory")
    await InventoryMenu.close_menu()
    await ticks(5)
    check(PauseMenu.open_menu(), "actual pause menu opens")
    await ticks(20)
    capture("font-pause")
    await PauseMenu.close_menu()
    await ticks(10)
    var book := actor.get_node("Hud/SkillTreeLayer/SkillTree")
    var rewards := stage.get_node("ArcanaRewards")
    for id: String in rewards.completed_floor_rewards(): rewards.choices[id] = "ember"
    rewards.pending.clear()
    book._tab = "weapon"
    book.set_open(true)
    await ticks(130)
    check(book.is_open() and book._book_title.get_theme_font("font") == FONTS.BODY, "actual skill book uses same readable title face")
    capture("font-skill-book")
    book.set_open(false)
    await ticks(130)
    var pixel_labels := 0
    for label: Node in get_tree().root.find_children("*", "Label", true, false):
        if label.get_theme_font("font").resource_path.contains("VT323"): pixel_labels += 1
    check(pixel_labels == 0, "no active Label has VT323 font")
    capture("font-hud")
    var final_exit := stage.get_node("B1/Expansion/SlimeArena/ExitToB3")
    GameManager.flags.erase("b1_secret_slime_clear")
    await ticks(3)
    await route_state(final_exit, false, "B1 Slime still alive")
    await place(final_exit.global_position + Vector3(3,0.1,0))
    await drive(Vector3.LEFT, 10)
    await press_f()
    check(not GameManager.is_changing() and not final_exit._someone_can_interact(), "B1 exit cannot be used before Slime clear")
    capture("b1-before-slime")
    GameManager.flags["b1_secret_slime_clear"] = true
    await ticks(5)
    await route_state(final_exit, true, "B1 Slime defeated")
    check(final_exit.get_node("Door").is_visible_in_tree() and final_exit._someone_can_interact(), "Slime victory exposes usable B3 portal in boss room")
    capture("b1-after-slime")
    await press_f()
    for i in 600:
        if is_instance_valid(GameManager.current_stage) and GameManager.current_stage.scene_file_path.ends_with("basement_3.tscn") and not GameManager.is_changing(): break
        await ticks(1)
    stage = GameManager.current_stage
    actor = stage.player
    check(stage.scene_file_path.ends_with("basement_3.tscn") and actor.global_position.distance_to(Vector3(42,1.2,32)) < 1.0, "actual final F completes one-way B3->B2->B1->B3 chain")
    capture("b3-chain-return")
    print("B2_ANNEX_FONT_RESULT ", checks-failures, "/", checks)
    get_tree().quit(1 if failures else 0)
