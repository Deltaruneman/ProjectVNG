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
	check(player.health == 5 and hud._label.text == "50 / 50", "fresh actual Player/HUD50HP")
	check(hud._input_key_labels[hud.DASH_SLOT].text == "Shift", "default dash key is legible")
	check(hud._skill_slot_panels[0].modulate.a < hud._skill_slot_panels[hud.DASH_SLOT].modulate.a, "unlearned slot is dimmer than dash")
	check(numbers().is_empty(), "initialization emits no damage")
	check(STATS.text(1) == "10" and STATS.text(0.5) == "5" and STATS.text(0.125) == "1" and STATS.text(0.15) == "2", "display rounds to nearest point with ties up")
	player.invincible = false
	player.get_node("Direction/HurtArea3D").take_damage(Vector3.RIGHT, 0.47)
	check(player.health == 4.5 and hud._label.text == "45 / 50", "received 4.7 damage removes five displayed HP")
	check(numbers().size() == 1 and numbers()[0].text == "5", "received actual damage appears exactly once")
	check(numbers()[0].get_theme_color("font_color") == Color("ff625a"), "Player damage red")
	check(numbers()[0].get_theme_font_size("font_size") == 12, "normal hits use compact text")
	await capture("received")
	clear_numbers()
	player.invincible = true
	player.take_damage(1)
	check(player.health == 4.5 and numbers().is_empty(), "invincibility produces no false damage number")
	player.health += 0.5
	check(numbers().is_empty() and hud._label.text == "50 / 50", "healing updates scaled HUD without damage number")
	player.invincible = false
	player.potion_shield_health = 2
	player.potion_shield_capacity = 2
	player.potion_shield_remaining = 8
	player.fsm.states.idle.take_damage(1)
	check(player.health == 5 and numbers().is_empty(), "full potion absorption emits no HP damage")
	player.potion_shield_health = 0.57
	player.fsm.states.idle.take_damage(1.04)
	check(player.health == 4.5 and numbers().size() == 1 and numbers()[0].text == "5", "round after partial absorption, 10.4 minus 5.7 costs 5 HP")
	clear_numbers()
	player.fsm.change_state(player.fsm.states.parry)
	await frames(2)
	player.invincible = false
	player.fsm.current_state.take_damage(1)
	check(player.health == 4.5 and numbers().is_empty(), "successful native parry emits no damage number")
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
	var hit := HitArea3D.new()
	add_child(hit)
	hit.attacker = player
	hit.is_critical = true
	hit.damage = 2.55
	var hurt := dummy.get_node("Direction/HurtArea3D") as HurtArea3D
	dummy.invincible = true
	hit.hit(hurt)
	check(numbers().is_empty() and not hurt.is_critical, "blocked crit produces no feedback or stale flag")
	dummy.invincible = false
	before = dummy.health
	hit.hit(hurt)
	check(is_equal_approx(before - dummy.health, 2.6), "25.5 critical damage removes 26 HP")
	check(numbers().size() == 1 and numbers()[0].text == "26!" and not hurt.is_critical, "crit marks confirmed loss once and restores context")
	var crit := numbers()[0] as Label
	check(crit.scale.x > 1.3 and crit.get_theme_color("font_color") == Color("ffad32"), "crit pops in orange")
	await capture("critical")
	await frames(15)
	check(crit.scale == Vector2.ONE and crit.get_theme_font_size("font_size") == 14, "crit settles after 0.2 s")
	hit.is_critical = false
	hit.damage = 2.64
	before = dummy.health
	hit.hit(hurt)
	check(is_equal_approx(before - dummy.health, 2.6), "26.4 normal damage removes 26 HP")
	check(numbers().size() == 2 and numbers()[1].text == "26", "equal noncritical damage stays plain")
	hit.free()
	clear_numbers()
	before = dummy.health
	dummy.take_damage(0.03)
	check(is_equal_approx(before - dummy.health, 0.1) and numbers().size() == 1 and numbers()[0].text == "1", "sub-point damage remains a single visible HP")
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
	check(numbers().size() == 1 and numbers()[0].text == "3" and victim.health == 0, "overkill rounds only the lost HP on a legacy fractional target")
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
	check(player.health == 4.5 and hud._label.text == "45 / 60", "maxHP upgrade adds10 without healing")
	check(DESCRIPTIONS.describe("active_fire_1",player).contains("Cháy: 5 HP"), "burn description uses five damage and keeps one second")
	check(DESCRIPTIONS.describe("ultimate_fire_2",player).contains("100 HP") and DESCRIPTIONS.describe("ultimate_fire_2",player).contains("100 Nộ"), "HP cost scaled; rage unchanged")
	var catalog := preload("res://scripts/item_catalog.gd")
	check(catalog.item("armor").health == 2 and str(catalog.item("armor").description).contains("20 HP"), "equipment normalized value preserved and prose scaled")
	check(str(catalog.item("axe",2).description).contains("+8 sát thương so"), "evolution dynamic damage prose scales")
	var poison := preload("res://scenes/objects/poison_potion.gd").new()
	add_child(poison)
	poison.infection_until = 1.0
	poison.next_infection_hit = 0.0
	poison._tick_player_infection()
	check(player.health == 3.5 and numbers().size() == 1 and numbers()[0].text == "10", "direct actual poison tick emits10damage without changing its rules")
	poison.free()
	clear_numbers()
	player.health = 2.5
	player._apply_skill_bonuses()
	check(hud._label.text == "25 / 60" and numbers().is_empty(), "legacy normalized2.5HP displays25 without healing or false hit")
	await capture("hud")
	var armor_uid := GameManager.grant_item("armor")
	check(InventoryMenu.open_menu(), "open native inventory")
	await get_tree().process_frame
	var summary_text := ""
	for label in InventoryMenu._loadout.find_children("*", "Label", true, false): summary_text += label.text + "\n"
	check(summary_text.contains("HP tối đa  60") and summary_text.contains("Sát thương  13"), "native equipment summary displays HP/ATK in same units")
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
	check(float(GameManager._checkpoint_progress.health) == 2.5 and player.health == 2.5 and hud._label.text == "25 / 60", "actual save/load does not multiply saved health or heal")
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
	check_stage_hits()
	print("COMBAT_STAT_SCALE_RESULT ",checks-failures,"/",checks," FAILURES=",failures)
	get_tree().quit(0 if failures == 0 else 1)

# Keep the native Stage ancestry and combat nodes without starting the story.
class CombatStage extends Stage:
	func _ready() -> void:
		pass

func check_stage_hits() -> void:
	var stage := CombatStage.new()
	player.reparent(stage, false)
	stage.add_child(preload("res://scenes/camera/camera_rig.tscn").instantiate())
	add_child(stage)
	player.invincible = false
	player.is_invulnerable = false
	player.health = player.max_health
	for file: String in ["basement_1", "garden", "castle"]:
		stage.scene_file_path = "res://levels/level_1/%s.tscn" % file
		var mob = preload("res://scenes/enemies/skeleton/skeleton_warrior.tscn").instantiate()
		stage.add_child(mob)
		mob.global_position = player.global_position + Vector3.BACK
		mob.found_player = player
		mob.attack_direction = Vector3.FORWARD
		mob.state = &"attack"
		var hp := player.health
		mob.attack()
		var expected: int = {"basement_1": 12, "garden": 15, "castle": 18}[file]
		check(is_equal_approx(STATS.amount(hp - player.health), expected), file + " skeleton strike loses " + str(expected) + " HP")
		mob.free()
	var elite = preload("res://scenes/enemies/evolved/castle_grandwarrior.tscn").instantiate()
	stage.add_child(elite)
	elite.global_position = player.global_position + Vector3.BACK
	elite.found_player = player
	elite.locked_direction = Vector3.FORWARD
	elite._cast_origin = elite.global_position
	for action: String in ["cleave", "charge"]:
		player.health = player.max_health
		elite.action = action
		elite.state = &"attack"
		elite._impact_fired = false
		elite.attack()
		check(is_equal_approx(STATS.amount(player.max_health - player.health), 18.0 if action == "cleave" else 24.0), "Castle Grand Warrior " + action)
	elite.free()
	stage.scene_file_path = "res://levels/level_1/basement_2.tscn"
	var wizard = preload("res://scenes/enemies/arcane/evil_wizard_2.tscn").instantiate()
	stage.add_child(wizard)
	wizard.global_position = player.global_position + Vector3.BACK
	wizard.found_player = player
	wizard.attack_direction = Vector3.FORWARD
	for action: StringName in [&"attack", &"attack2"]:
		player.health = player.max_health
		wizard.state = action
		wizard.attack()
		check(is_equal_approx(STATS.amount(player.max_health - player.health), 12.0 if action == &"attack" else 8.0), "B2 wizard " + str(action))
	wizard.free()
	var caster = preload("res://scenes/enemies/arcane/evil_wizard_1.tscn").instantiate()
	stage.add_child(caster)
	caster.global_position = player.global_position + Vector3.BACK * 3
	caster.found_player = player
	caster.attack_target = player.global_position + Vector3.UP * 0.7
	caster.state = &"attack"
	caster.attack_count = 1
	caster.attack()
	var bullet := stage.get_child(-1).get_node_or_null("HitArea3D") as HitArea3D
	check(bullet != null and is_equal_approx(STATS.amount(bullet.damage), 12.0), "B2 wizard projectile carries 12")
