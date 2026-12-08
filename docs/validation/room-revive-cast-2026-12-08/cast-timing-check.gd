extends Node3D

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("CAST ", "PASS " if ok else "FAIL ", label)

func actor(path: String, target: Player) -> EnemyCharacter:
	var enemy := load(path).instantiate() as EnemyCharacter
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.found_player = target
	return enemy

func _ready() -> void:
	if not str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")).begins_with("ArcanaVisualTrial-"):
		get_tree().quit(2)
		return
	var target := preload("res://scenes/player/player.tscn").instantiate() as Player
	add_child(target)
	target.set_physics_process(false)
	target.position = Vector3(0, 0, 2)
	var skeleton: Variant = actor("res://scenes/enemies/skeleton/skeleton_warrior.tscn", target)
	skeleton.tactics.begin(Vector3.FORWARD)
	check(is_equal_approx(skeleton.tactics.windup, 0.36) and is_instance_valid(skeleton.tactics.warning), "ordinary warned strike cast 0.36s")
	var starfish: Variant = actor("res://scenes/enemies/starfish/starfish.tscn", target)
	check(is_equal_approx(float(starfish.get_node("States/Attack").get("wind_up")), 0.24), "Starfish charge preparation 0.24s")
	starfish.fsm.change_state(starfish.fsm.states.attack)
	starfish.fsm._update(0.0)
	check(is_equal_approx(starfish.fsm.current_state.timer, 0.24), "Starfish actual attack state starts 0.24s preparation")
	var wizard: Variant = actor("res://scenes/enemies/arcane/evil_wizard_1.tscn", target)
	wizard._play(&"attack")
	check(is_equal_approx(wizard.anim_player.get_playing_speed(), 1.2), "wizard cast animation 20 percent faster")
	var fairy: Variant = actor("res://scenes/enemies/darkfairy/darkfairy.tscn", target)
	fairy._play(&"castspell")
	check(is_equal_approx(fairy.anim_player.get_playing_speed(), 1.2), "Dark Fairy cast animation 20 percent faster")
	var elite: Variant = actor("res://scenes/enemies/evolved/castle_grandmage.tscn", target)
	elite.begin_action("sun_lance")
	check(is_equal_approx(elite.windup_remaining, 0.60) and is_instance_valid(elite._warning), "Castle caster warning 0.60s")
	var hazard := preload("res://scenes/enemies/evolved/elite_hazard.gd").new()
	hazard.source = elite
	add_child(hazard)
	check(is_equal_approx(hazard.warning_time, 0.60) and is_instance_valid(hazard.warning), "Castle spell hazard warning 0.60s")
	var boss: Variant = actor("res://scenes/enemies/castle/bringer_of_death.tscn", target)
	boss.begin_attack("pillar")
	check(is_equal_approx(boss._windup, 0.56) and is_instance_valid(boss._warning), "Castle boss skill warning 0.56s")
	var pillar := preload("res://scenes/enemies/castle/shadow_pillar.gd").new()
	pillar.source = boss
	add_child(pillar)
	check(is_equal_approx(pillar.warning_seconds, 0.64) and is_instance_valid(pillar._warning), "Castle pillar spell warning 0.64s")
	var slime: Variant = actor("res://scenes/enemies/demon_slime/demon_slime.tscn", target)
	slime._start_cleave(0)
	check(is_equal_approx(slime._windup, 0.44) and is_instance_valid(slime._warning), "Slime boss warning 0.44s")
	print("CAST_RESULT ", checks, "/", checks, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)
