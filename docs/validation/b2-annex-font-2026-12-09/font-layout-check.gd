extends "res://tests/door-foot-check.gd"
const FONTS := preload("res://ui/ui_fonts.gd")

func audit_visible(label: String) -> void:
    var missing: Dictionary = {}
    var families: Dictionary = {}
    for node: Node in get_tree().root.find_children("*", "Control", true, false):
        if not node.is_visible_in_tree() or not (node is Label or node is Button): continue
        var font: Font = node.get_theme_font("font")
        if font.resource_path.contains("VT323"): families[node.text] = true
        for glyph in node.text:
            var code: int = glyph.unicode_at(0)
            if code <= 32: continue
            var supported := false
            for face: Font in [FONTS.BODY, FONTS.SYMBOLS, FONTS.SYMBOLS_TEXT]: supported = supported or face.has_char(code)
            if not supported: missing[glyph] = true
    print("FONT_LAYOUT ", label, " viewport=", get_tree().root.size, " missing=", missing)
    check(missing.is_empty() and families.is_empty(), label + " bundled glyphs present, no pixel font")

func run() -> void:
    if not OS.get_user_data_dir().contains("ArcanaVisualTrial-c2553624d11541e2820f69effb0ca5eb"):
        get_tree().quit(3)
        return
    SaveSystem.save_path = "user://font-layout-fixture.json"
    GameManager.reset()
    for flag in ["story_possession", "story_basement_practice", "story_b1_clear", "bsm1_room2", "bsm1_room3"]: GameManager.flags[flag] = true
    GameManager.flags["b1_practice_v2"] = {"step": 9}
    get_tree().current_scene = null
    stage = load("res://levels/level_1/basement_1.tscn").instantiate()
    stage.get_node("BasementStory").set_process(false)
    get_tree().root.add_child(stage)
    get_tree().current_scene = stage
    actor = stage.player
    actor.invincible = true
    var rewards := stage.get_node("ArcanaRewards")
    rewards.set_process(false)
    for id: String in rewards.completed_floor_rewards(): rewards.choices[id] = "ember"
    rewards.pending.clear()
    await ticks(10)
    if Dialogic.current_timeline: Dialogic.end_timeline(true)
    get_tree().paused = false
    for view in [Vector2i(1280,720), Vector2i(1920,1080)]:
        get_tree().root.mode = Window.MODE_WINDOWED
        get_tree().root.size = view
        await ticks(10)
        var book := actor.get_node("Hud/SkillTreeLayer/SkillTree")
        book.set_open(true)
        await ticks(120)
        audit_visible("skill-book-%d" % view.x)
        check(book._book_title.get_minimum_size().x <= book._book_title.size.x + 0.5, "skill title fits page %d" % view.x)
        capture("font-book-final-%d" % view.x)
        book.set_open(false)
        await ticks(120)
        check(InventoryMenu.open_menu(), "inventory opens %d" % view.x)
        await ticks(5)
        audit_visible("inventory-%d" % view.x)
        capture("font-inventory-final-%d" % view.x)
        await InventoryMenu.close_menu()
        await ticks(5)
    stage.queue_free()
    await ticks(5)
    get_tree().current_scene = null
    var menu: Control = load("res://ui/main_menu.tscn").instantiate()
    get_tree().root.add_child(menu)
    await ticks(30)
    audit_visible("main-menu")
    check(menu._logo_title.get_theme_font("font") == FONTS.BODY, "main menu title shares Noto Sans")
    capture("font-main-menu-final")
    print("FONT_LAYOUT_RESULT ", checks-failures, "/", checks)
    get_tree().quit(1 if failures else 0)
