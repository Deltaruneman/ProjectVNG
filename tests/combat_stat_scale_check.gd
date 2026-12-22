extends Node3D
const STATS := preload("res://scripts/combat_stats.gd")
const NUMBERS := preload("res://ui/combat_damage_number.gd")
const DESCRIPTIONS := preload("res://ui/skill_descriptions.gd")
var player: Player
var checks := 0
var failures := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", title)

func frames(count := 1) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame

func numbers() -> Array[Node]:
	return get_tree().get_nodes_in_group(NUMBERS.GROUP)

func clear_numbers() -> void:
	for number in numbers(): number.free()

func capture(title: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://scale-" + title + ".png")

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-SkillTree-"):
		get_tree().quit(3)
		return
	get_tree().create_timer(60.0, true).timeout.connect(func() -> void: get_tree().quit(4))
	run.call_deferred()

func run() -> void:
	SaveSystem.save_path = "user://combat-stat-scale-fixture.json"
	GameManager.reset()
	GameManager.set_process(false)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("292538")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40,0.2,40)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.1
	add_child(floor_body)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(4,6,8)
	camera.look_at(Vector3(0,0.7,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 9
	camera.make_current()
	player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.invincible = true
	await frames(140)
	var hud := player.get_node("Hud") as PlayerHUD
	check(player.health == 10 and hud._label.text == "100 / 100", "fresh actual Player/HUD100HP")
	check(hud._input_key_labels[hud.DASH_SLOT].text == "Shift", "default dash key is legible")
	check(hud._skill_slot_panels[0].modulate.a < hud._skill_slot_panels[hud.DASH_SLOT].modulate.a, "unlearned slot is dimmer than dash")
	check(numbers().is_empty(), "initialization emits no damage")
	check(STATS.text(1) == "10" and STATS.text(0.5) == "5" and STATS.text(0.125) == "1.25", "whole/fractional damage use same scale without truncation")
	player.invincible = false
	player.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 0.5)
	check(player.health == 9.5 and hud._label.text == "95 / 100", "actual received half-unit hit removes five displayed HP")
	check(numbers().size() == 1 and numbers()[0].text == "5", "received actual damage appears exactly once")
	check(numbers()[0].get_theme_color("font_color") == Color("ff625a"), "Player damage red")
	await capture("received")
	clear_numbers()
	player.invincible = true
	player.take_damage(1)
	check(player.health == 9.5 and numbers().is_empty(), "invincibility produces no false damage number")
	player.health += 0.5
	check(numbers().is_empty() and hud._label.text == "100 / 100", "healing updates scaled HUD without damage number")
	player.invincible = false
	player.potion_shield_health = 2
	player.potion_shield_capacity = 2
	player.potion_shield_remaining = 8
	player.fsm.states.idle.take_damage(1)
	check(player.health == 10 and numbers().is_empty(), "full potion absorption emits no HP damage")
	player.potion_shield_health = 0.5
	player.fsm.states.idle.take_damage(1)
	check(player.health == 9.5 and numbers().size() == 1 and numbers()[0].text == "5", "partial absorption displays only HP actually lost")
	clear_numbers()
	player.fsm.change_state(player.fsm.states.parry)
	await frames(2)
	player.invincible = false
	player.fsm.current_state.take_damage(1)
	check(player.health == 9.5 and numbers().is_empty(), "successful native parry emits no damage number")
	player.fsm.change_state(player.fsm.states.idle)
	await frames(2)
	player.invincible = true
	var dummy := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	add_child(dummy)
	dummy.position = Vector3.BACK * 1.8
	await frames(5)
	var before := dummy.health
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	for i in 35:
		if dummy.health < before: break
		await frames()
	check(dummy.health < before and numbers().size() == 1, "actual melee Input routes through enemy damage with one number")
	check(numbers().size() == 1 and numbers()[0].text == STATS.text(before - dummy.health), "dealt popup matches actual confirmed melee HP loss")
	check(numbers().size() == 1 and numbers()[0].get_theme_color("font_color") == Color("ffe08a"), "enemy damage gold")
	await capture("dealt")
	clear_numbers()
	dummy.take_damage(0.5)
	var number := numbers()[0] as Label
	var y := number.position.y
	await frames(8)
	check(number.position.y < y, "world projected number rises")
	var saved_age: float = number.age
	get_tree().paused = true
	await get_tree().create_timer(0.15, true).timeout
	check(is_equal_approx(number.age,saved_age), "number lifetime pauses with gameplay")
	get_tree().paused = false
	dummy.queue_free()
	await frames(2)
	check(is_instance_valid(number) and number.is_inside_tree(), "number survives actor deletion")
	await get_tree().create_timer(1.0).timeout
	check(numbers().is_empty(), "number expires and frees itself")
	var victim := preload("res://scenes/enemies/training_dummy.tscn").instantiate() as EnemyCharacter
	add_child(victim)
	victim.position = Vector3.LEFT * 2
	victim.health = 0.25
	victim.take_damage(999)
	check(numbers().size() == 1 and numbers()[0].text == "2.5", "lethal overkill displays only remaining HP lost")
	clear_numbers()
	for i in 100: player.show_damage_number(0.1)
	check(numbers().size() == 64, "same-frame100hit burst capped at64labels")
	clear_numbers()
	player.hide()
	player.show_damage_number(1)
	check(numbers().is_empty(), "hidden actors emit no visible feedback")
	player.show()
	var old_position := player.position
	player.position = Vector3(500,0,0)
	player.show_damage_number(1)
	check(numbers().is_empty(), "offscreen damage emits no label")
	player.position = old_position
	player.potion_shield_health = 1.5
	player.potion_shield_capacity = 2
	hud._refresh_potion_buffs()
	check(hud._potion_seconds["protection_potion"].text.contains("15/20"), "shield current/capacity use same scale")
	player.potion_shield_health = 0
	GameManager.player_level = 3
	player._apply_skill_bonuses()
	check(player.health == 9.5 and hud._label.text == "95 / 110", "maxHP upgrade adds10 without healing")
	check(DESCRIPTIONS.describe("active_fire_1",player).contains("Cháy: 5 HP"), "burn description uses five damage and keeps one second")
	check(DESCRIPTIONS.describe("ultimate_fire_2",player).contains("100 HP") and DESCRIPTIONS.describe("ultimate_fire_2",player).contains("100 Nộ"), "HP cost scaled; rage unchanged")
	var catalog := preload("res://scripts/item_catalog.gd")
	check(catalog.item("armor").health == 2 and str(catalog.item("armor").description).contains("20 HP"), "equipment normalized value preserved and prose scaled")
	check(str(catalog.item("axe",2).description).contains("+20 sát thương so"), "evolution dynamic damage prose scales")
	var poison := preload("res://scenes/objects/poison_potion.gd").new()
	add_child(poison)
	poison.infection_until = 1.0
	poison.next_infection_hit = 0.0
	poison._tick_player_infection()
	check(player.health == 8.5 and numbers().size() == 1 and numbers()[0].text == "10", "direct actual poison tick emits10damage without changing its rules")
	poison.free()
	clear_numbers()
	player.health = 2.5
	player._apply_skill_bonuses()
	check(hud._label.text == "25 / 110" and numbers().is_empty(), "legacy normalized2.5HP displays25 without healing or false hit")
	await capture("hud")
	var armor_uid := GameManager.grant_item("armor")
	check(InventoryMenu.open_menu(), "open native inventory")
	await get_tree().process_frame
	var summary_text := ""
	for label in InventoryMenu._loadout.find_children("*", "Label", true, false): summary_text += label.text + "\n"
	check(summary_text.contains("HP tối đa  110") and summary_text.contains("Sát thương  13"), "native equipment summary displays HP/ATK in same units")
	InventoryMenu._select(armor_uid)
	var detail_text := ""
	for label in InventoryMenu._detail.find_children("*", "Label", true, false): detail_text += label.text + "\n"
	check(detail_text.contains("HP tối đa · +20"), "native selected armor displays20HP bonus")
	await capture("inventory")
	await InventoryMenu.close_menu()
	var checkpoint_stage := Stage.new()
	checkpoint_stage.player = player
	GameManager.current_stage = checkpoint_stage
	GameManager._checkpoint_progress = GameManager._capture_checkpoint_progress()
	GameManager.save_game()
	check(float(SaveSystem.load_data().checkpoint_progress.health) == 2.5, "actual saved checkpoint retains normalized HP2.5")
	GameManager.load_game()
	check(float(GameManager._checkpoint_progress.health) == 2.5 and player.health == 2.5 and hud._label.text == "25 / 110", "actual save/load does not multiply saved health or heal")
	GameManager.current_stage = null
	checkpoint_stage.free()
	var light_uid := GameManager.grant_item("armor_light")
	check(GameManager.equip_item(light_uid), "wear light armor for comparison")
	check(InventoryMenu.open_menu(), "reopen inventory to compare armor")
	InventoryMenu._select(armor_uid)
	var comparison: Array[String] = []
	for label in InventoryMenu._detail.find_children("*", "Label", true, false):
		comparison.append(label.text)
	check(comparison.has("HP tối đa · +10 → +20"), "armor swap previews scaled HP")
	check(comparison.has("Tốc độ · +0,5 → +0 m/s") and comparison.has("Giảm hồi chiêu · +0 → +0,25 giây"), "show lost speed and gained cooldown reduction without HP scaling")
	check(GameManager.inventory.equipped.armor == light_uid, "preview does not equip item")
	await InventoryMenu.close_menu()
	print("COMBAT_STAT_SCALE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)
