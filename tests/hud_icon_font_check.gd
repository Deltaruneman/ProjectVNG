extends Node3D
var checks := 0
var failures := 0
var hud: PlayerHUD
var player: Player

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", label)

func frames() -> void:
	for i in 4:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

func capture(label: String) -> void:
	await frames()
	var image := get_viewport().get_texture().get_image()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("console.log('HUD_CAPTURE " + label + "')")
		await get_tree().create_timer(1.0).timeout
	else:
		image.save_png("user://hud-icons-" + label + ".png")

func _ready() -> void:
	if not "ArcanaWebPerf-20261205" in OS.get_user_data_dir():
		get_tree().quit(2)
		return
	run.call_deferred()

func run() -> void:
	SaveSystem.save_path = "user://hud-icons-fixture.json"
	GameManager.reset()
	var camera := Camera3D.new()
	camera.position = Vector3(0, 4, 6)
	add_child(camera)
	player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	hud = player.get_node("Hud")
	GameManager.weapon_form = ""
	GameManager.selected_ultimate_skill = ""
	hud._refresh_skill_bar()
	await frames()
	check(hud._health_icon is TextureRect and hud._health_icon.texture == hud.HEALTH_ICON, "health uses image texture instead of Unicode glyph")
	check(hud._health_icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "health decoration does not intercept input")
	for asset: Texture2D in [hud.HEALTH_ICON, hud.EMPTY_ACTIVE_ICON, hud.EMPTY_ULTIMATE_ICON]:
		var pixels := asset.get_image()
		check(asset.get_width() <= 64 and asset.get_height() <= 64, "imported HUD icon fits 64px budget")
		check(pixels.get_pixel(0, 0).a == 0.0 and pixels.get_pixel(32, 28).a > 0.0 if asset == hud.HEALTH_ICON else pixels.get_pixel(0, 0).a == 0.0, "icon preserves transparent background")
	for index in 3:
		check(hud._skill_slot_icons[index].texture == (hud.EMPTY_ULTIMATE_ICON if index == hud.ULTIMATE_SLOT else hud.EMPTY_ACTIVE_ICON), "empty slot uses generated artwork: " + str(index))
		check(not hud._skill_slot_placeholders[index].visible and hud._skill_slot_placeholders[index].text == "", "empty slot has no symbol text: " + str(index))
	check(hud.get_mobile_action_presentation("active_skill_2").icon == null and hud.get_mobile_action_presentation("ultimate").icon == null, "empty artwork preserves touch availability null contract")
	check(hud._input_key_labels[0].text == "Z" and hud._input_key_labels[1].text == "X" and hud._input_key_labels[2].text == "C", "Z X C hints retained")
	await capture("empty-landscape")
	GameManager.weapon_form = "fire"
	GameManager.unlocked_skills = ["active_fire_1", "active_fire_2", "ultimate_fire_2"]
	GameManager.flags["combat_loadout:fire"] = ["active_fire_1", "active_fire_2"]
	GameManager.selected_ultimate_skill = "ultimate_fire_2"
	hud._refresh_skill_bar()
	check(hud._skill_slot_icons[0].texture == preload("res://assets/ui/skill_icons_v1/active_fire_1.png"), "equipped active retains existing skill art")
	check(hud._skill_slot_icons[2].texture == preload("res://assets/ui/skill_icons_v1/ultimate_fire_2.png"), "equipped ultimate retains existing skill art")
	player._active_skill_cooldowns["active_fire_1"] = 2.4
	hud._refresh_skill_bar()
	check(hud._skill_slot_cooldown_labels[0].text == "3" and hud._skill_slot_cooldown_overlays[0].visible, "cooldown digits and overlay retained")
	check(hud.get_mobile_action_presentation("ultimate").icon != null, "equipped ultimate retains mobile icon")
	await capture("equipped-landscape")
	get_viewport().size = Vector2i(720, 1280)
	hud._apply_viewport_layout()
	await capture("equipped-portrait")
	print("HUD_ICON_RESULT ", checks - failures, "/", checks)
	get_tree().quit(1 if failures else 0)
