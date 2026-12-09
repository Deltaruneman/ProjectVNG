extends "res://tests/door-foot-check.gd"

func watchdog() -> void:
    await get_tree().create_timer(240, true, false, true).timeout
    get_tree().quit(2)

func cross_opening(door: Node3D, label: String) -> void:
    var normal := door.global_basis.z.normalized()
    for side: float in [1.0, -1.0]:
        await place(door.global_position + normal * side * 3.0 + Vector3.UP * 0.1)
        var before := actor.global_position
        check(actor.can_process() and actor.movement_enabled and not GameManager.is_changing(), label + " unpaused fixture side=" + str(side))
        check(not overlaps_foot(actor.global_position), label + " approach has no added foot box side=" + str(side))
        await drive(-normal * side, 30)
        print("ANNEX_WALK ", label, " side=", side, " from=", before, " to=", actor.global_position)
        check((actor.global_position-door.global_position).dot(normal)*side < -0.5 and actor.is_on_floor(), label + " crosses open doorway side=" + str(side))
    capture(label.replace("/", "-"))

func run() -> void:
    if not OS.get_user_data_dir().contains("ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb"):
        get_tree().quit(3)
        return
    SaveSystem.save_path = "user://expansion-foot-fixture.json"
    get_tree().current_scene = null
    for floor_id in [1, 2]:
        GameManager.reset()
        for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "story_b2_arrival", "story_b2_clear", "story_b3_arrival", "story_basement_annex_opened", "bsm1_room2", "bsm1_room3", "bsm3_boss"]:
            GameManager.flags[flag] = true
        stage = load("res://levels/level_1/basement_%d.tscn" % floor_id).instantiate()
        for node: Node in stage.find_children("*", "Node", true, false):
            for key in ["clear_flag", "required_clear_flag", "flag"]:
                if key in node and str(node.get(key)).begins_with("b"):
                    GameManager.flags[str(node.get(key))] = true
            if node is Area3D and node.get_script() != null and node.get_script().resource_path.ends_with("floor_exit.gd"):
                node.monitoring = false
        stage.get_node("BasementStory").set_process(false)
        get_tree().root.add_child(stage)
        get_tree().current_scene = stage
        stage.get_node("ArcanaRewards").set_process(false)
        actor = stage.get_node("Player")
        actor.invincible = true
        await ticks(30)
        if Dialogic.current_timeline: Dialogic.end_timeline(true)
        get_tree().paused = false
        for guide: Node in get_tree().get_nodes_in_group("control_guide"):
            if "_close" in guide: guide._close.pressed.emit()
        var expansion := stage.get_node("B%d/Expansion" % floor_id)
        for node: Node in stage.find_children("*", "Node3D", true, false):
            if node is RoomGate: node.open(false)
        await ticks(3)
        var room := expansion.get_node("Ossuary" if floor_id == 1 else "SealedArchive")
        for name in ["EastGate", "WestGate", "SouthGate", "NorthGate"]:
            await cross_opening(room.get_node(name), "annex-b%d-%s" % [floor_id, name])
        for name in ["RelicVaultDoor", "ForgottenCacheDoor", "SlimeArenaDoor" if floor_id == 1 else "SealedArenaDoor"]:
            var secret := expansion.get_node(name)
            check(secret.opened, "B%d %s restored open" % [floor_id, name])
            await cross_opening(secret, "annex-b%d-%s" % [floor_id, name])
        for name in (["ReturnToAnnexB2"] if floor_id == 1 else ["ToAnnexB1", "ReturnToB3"]):
            var passage := expansion.get_node(name)
            await place(passage.global_position + Vector3(3, 0.1, 0))
            await drive(Vector3.LEFT, 10)
            check(passage.get_overlapping_bodies().has(actor) and passage._someone_can_interact(), "B%d %s interaction reachable by movement" % [floor_id, name])
            capture("annex-b%d-%s" % [floor_id, name])
        stage.queue_free()
        await ticks(5)
    print("EXPANSION_FOOT_RESULT ", checks-failures, "/", checks)
    get_tree().quit(1 if failures else 0)
