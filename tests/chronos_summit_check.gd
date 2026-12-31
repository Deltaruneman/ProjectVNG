extends "res://tests/basement_fixture_helpers.gd"

const B2 := "res://levels/level_1/castle_b2.tscn"
const SUMMIT := "res://levels/level_1/castle_summit.tscn"
const CLEAR := "castle_summit_chronos_defeated"

var boss
var hero


func finish_story(flag: String) -> void:
	var dialogue := root.get_node("Dialogic")
	for i in 600:
		if manager.flags.get(flag, false):
			break
		if stage.has_node("ChapterFilm"):
			stage.get_node("ChapterFilm")._skip.pressed.emit()
		elif dialogue.current_timeline != null:
			if dialogue.current_state == 1:
				dialogue.Text.skip_text_reveal()
			elif dialogue.current_state == 0:
				dialogue.handle_next_event()
		await ticks(2)
	check(manager.flags.get(flag, false) and not stage.has_node("ChapterFilm"), flag + " completes and releases artwork")


func run() -> void:
	if not OS.has_environment("CHRONOS_TRIAL"):
		quit(3)
		return
	root.unfocusable = true
	manager = root.get_node("GameManager")
	root.get_node("SaveSystem").save_path = "user://chronos-summit-check.json"
	manager.reset()
	# The mist now arms on the near side of an unlocked tower and requires
	# walking through it.
	for flag in ["story_aside_night", "story_castle_b2", "story_aside_castle_b2", "story_garden_first_arrival_seen", "castle_b2_hall", "castle_b2_armory", "castle_b2_archives", "castle_b2_observatory", "castle_b2_sanctum"]:
		manager.flags[flag] = true
	var b2_scene := load(B2) as PackedScene
	var summit_scene := load(SUMMIT) as PackedScene
	if b2_scene == null or summit_scene == null:
		quit(2)
		return
	manager.change_stage(B2, "castle_b2_from_summit", false)
	stage = await loaded(B2)
	if not is_instance_valid(stage):
		return
	var guide := get_first_node_in_group("control_guide")
	if guide != null:
		guide._close.pressed.emit()
	var mist := stage.get_node("SkyAscent/SummitSunArch/MistGate")
	check(mist.target_stage == SUMMIT and mist.target_door == "summit_from_b2", "existing mist gate retains summit IDs")
	await place(mist.global_position + Vector3(0, 0.2, 1.4))
	var dialogue := root.get_node("Dialogic")
	for i in 360:
		if mist._crossing_armed:
			break
		if dialogue.current_state == 1:
			dialogue.Text.skip_text_reveal()
		elif dialogue.current_state == 0 and dialogue.current_timeline != null:
			dialogue.handle_next_event()
		await ticks(1)
	check(mist._crossing_armed, "mist arms after tower clearance and story")
	Input.action_press("up")
	for i in 60:
		if manager.is_changing():
			break
		await ticks(1)
	Input.action_release("up")
	check(manager.is_changing(), "walking through the mist transfers to Summit")
	stage = await loaded(SUMMIT)
	if not is_instance_valid(stage):
		return
	hero = stage.player
	boss = stage.boss
	hero.invincible = true
	await ticks(26)
	check(hero.global_position.z < -2.5 and not boss.active and hero.is_on_floor(), "safe grounded arrival on existing landing")
	var checkpoint := stage.get_node("ArrivalCheckpoint")
	var landing: Vector3 = hero.global_position
	await place(checkpoint.global_position + Vector3(0,0.1,1.2))
	await ticks(5)
	checkpoint.interacted.emit()
	check(manager.checkpoint_stage == SUMMIT and manager.checkpoint_id == "castle_summit_start", "native Summit checkpoint activation")
	await place(landing)
	check(stage.marks.size() == 12 and not stage.minute_hand.visible, "12 hour switches and only hour hand before phase 2")
	await capture("chronos-landing")
	await walk(PackedVector3Array([hero.global_position, Vector3(0, 1.1, 4.4)]), "physical terrace-to-arena route")
	hero.set_physics_process(true)
	await finish_story("story_chronos_arrival")
	await ticks(3)
	check(boss.active and not stage.gate.get_node("Barrier").disabled, "arena activates boss and seals entry")
	check(boss.sprite.texture != null and boss.has_node("BossHUD"), "approved sprite and native health HUD")
	var position_before: Vector3 = hero.global_position
	var collision: KinematicCollision3D = hero.move_and_collide(Vector3(0, 0, -7))
	check(collision != null and hero.global_position.z > -1.1, "entry barrier physically blocks retreat")
	await place(position_before)
	await capture("chronos-day")
	var area: Node = boss.get_node("Direction/HurtArea3D")
	var before: float = boss.health
	area.take_damage(Vector3.RIGHT, 0.1, hero)
	check(is_equal_approx(boss.health, before - 0.1), "native hurt-area contact damages Chronos")
	await _check_heavy()

	var frozen_hour: float = boss.hour_angle()
	stage.hand_target.take_damage(Vector3.RIGHT, 1.0, hero)
	await ticks(8)
	check(boss._hand_pause > 1.6 and is_equal_approx(boss.hour_angle(), frozen_hour), "breakable hour tip pauses clock")
	boss._hand_pause = 0.0
	boss._poison_stacks = 2
	boss._poison_left = 4.0
	var expected: int = (boss.hour + 1) % 12
	await place(boss.mark_position(3) + Vector3.UP * 0.2)
	check(boss.hour == expected and boss._poison_stacks == 0 and boss._mark_cooldowns[3] > 9.0, "physical switch cleanses and advances")
	var switch_hour: int = boss.hour
	await place(Vector3(4, 1.2, 6))
	await place(boss.mark_position(3) + Vector3.UP * 0.15)
	check(boss.hour == switch_hour, "reentering a cooling switch does not advance again")
	await place(Vector3(2.8, 1.2, 5.3))
	boss._effects.start_attack(&"heavy", 0.0, 0.0)
	boss.hour = 5
	boss._clock = 3.98
	await ticks(4)
	check(boss._transition_type == &"form" and boss.anim_player.current_animation == &"day_to_night", "natural tick starts Day to Night")
	check(not boss._effects.is_casting() and boss._effects._warnings.is_empty(), "form transition cancels a pending heavy and its warning")
	check(root.find_child("BossFX_dial", true, false) == null, "cancelled heavy has no impact dial")
	before = boss.health
	area.take_damage(Vector3.LEFT, 0.2, hero)
	check(is_equal_approx(boss.health, before - 0.3), "exposed-core window takes 50 percent extra")
	await ticks(175)
	await capture("chronos-transform")
	await ticks(76)
	check(boss.night and boss.anim_player.current_animation.begins_with("night_") and boss._transition <= 0.0, "night form finishes into correct sprite")
	check(not boss.encounter_hint().contains("+50%"), "closed dome retires vulnerability hint")
	await capture("chronos-night")

	area.take_damage(Vector3.LEFT, boss.health - boss.max_health * 0.64, hero)
	check(boss.phase == 2 and boss.invincible and boss._transition_type == &"install", "HP phase 2 installs minute hand")
	before = boss.health
	area.take_damage(Vector3.RIGHT, 15, hero)
	check(is_equal_approx(boss.health, before), "installation is invulnerable")
	await ticks(305)
	check(not boss.invincible and stage.minute_hand.visible, "stage displays minute hand after installation")
	boss.hour = 11
	boss._clock = 2.98
	await ticks(4)
	check(boss.anim_player.current_animation == &"night_to_day", "reverse transformation plays")
	await ticks(245)

	for action: StringName in [&"sweep", &"solar", &"meteor", &"noon", &"freeze", &"poison", &"sand", &"midnight", &"chaos"]:
		boss._effects.clear()
		boss._attack_wait = 100.0
		boss._effects.start_attack(action, boss.hour_angle(), boss.minute_angle())
		check(boss._effects._warnings.size() > 0, "visible warning " + action)
		if action == &"meteor":
			await capture("chronos-meteor")
		var hazard_clock: float = boss._effects._windup
		boss._effects.advance(hazard_clock + 0.01)
		check(not boss._effects.is_casting() or action == &"sweep", "damage/effect release " + action)
		if action in [&"solar", &"freeze", &"poison", &"sand"]:
			check(not boss._effects._hazards.is_empty(), "spawned native hazard " + action)
		boss._effects.clear()

	boss._effects.spawn_obstacle(PI)
	var gear = boss._effects.get_node("RollingGear")
	check(gear is AnimatableBody3D and gear.collision_layer == 1, "rolling gear has a solid collider")
	var gear_before: Vector3 = gear.position
	await ticks(12)
	check(not gear.position.is_equal_approx(gear_before), "obstacle moves in orbit")
	boss._effects.clear()
	await ticks(5)

	hero.invincible = false
	check(boss.strike(0.04, &"midnight"), "night attack uses native player damage pipeline")
	await ticks(2)
	check(is_equal_approx(hero.encounter_cooldown_rate, 0.5), "midnight halves cooldown recovery")
	hero.invincible = true
	boss._reset_statuses()
	area.take_damage(Vector3.LEFT, boss.health - boss.max_health * 0.27, hero)
	# Stage scaling can put 30% between display HP ticks (1.08 vs 1.1).
	# Resolve the fractional remainder via a second normal hit.
	if boss.phase == 2 and boss.health <= boss.max_health * 0.30 + 0.05:
		area.take_damage(Vector3.LEFT, 0.1, hero)
	check(boss.phase == 3 and boss._is_broken((boss.hour + 3) % 12), "HP phase 3 enables broken markers")
	var minute_before: float = boss._minute
	await ticks(5)
	check(boss._minute < minute_before, "minute hand reverses in phase 3")
	boss._effects.clear()
	boss.hour = 11 # Include the 11 -> 12 -> 1 wrap during Giờ Tận.
	area.take_damage(Vector3.LEFT, boss.health - boss.max_health * 0.16, hero)
	# As at 30%, the rounded hit can leave a fraction above the 18% gate.
	var threshold: float = boss.max_health * 0.18
	if boss.health > threshold and boss.health <= threshold + 0.05:
		area.take_damage(Vector3.LEFT, 0.1, hero)
	await ticks(4)
	check(boss._final_mark >= 0 and boss._final_started, "Giờ Tận starts once below threshold")
	var final_first: int = boss._final_mark
	for step in 12:
		if step > 0:
			await ticks(60)
		var index := (final_first + step) % 12
		var direction: Vector3 = boss.mark_position(index) - boss.global_position
		var pointer: Vector3 = stage.minute_hand.global_basis.x
		check(boss._final_mark == index and stage.marks[index].texture == stage.EFFECTS.get_frame_texture(&"switch_active", 0)
				and stage.minute_hand.visible and not stage.hour_hand.visible and stage.hand_target.collision_layer == 0
				and pointer.dot(direction.normalized()) > 0.9999, "Giờ Tận points at lit gear %d" % index)
		if step == 3:
			await capture("chronos-gear-pointer")
	var last_mark: int = (final_first + 11) % 12
	await place(boss.mark_position(last_mark) + Vector3.UP * 0.1)
	await ticks(12)
	check(hero.is_on_floor() and hero.global_position.distance_to(boss.mark_position(last_mark)) < 1.0, "standing on final lit mark")
	await capture("chronos-last-hour")
	var unchanged_hour: int = boss.hour
	await ticks(45)
	check(boss._final_mark == -1 and boss._hint.contains("Đã vượt qua"), "final lit mark survives last-hour burst")
	check(stage.hour_hand.visible and stage.minute_hand.visible and stage.hand_target.collision_layer == 16
			and absf(angle_difference(stage.minute_hand.rotation.y, PI / 2.0 - boss.minute_angle())) < 0.02,
			"normal hands and breakable tip return after Giờ Tận")
	check(boss.hour == unchanged_hour, "final safe mark does not immediately trigger normal Tua Kim")
	await place(Vector3(2.8, 1.2, 5.0))
	area.take_damage(Vector3.RIGHT, 999.0, hero)
	await ticks(90)
	check(boss.health == 0 and boss.visible and not stage.get_node("FinalEnding/FinaleOverlay").find_child("VictoryFx", true, false).get_child_count(), "death effect plays before any victory effect")
	await capture("chronos-death")
	await ticks(150)
	check(boss.health == 0 and not boss.visible and stage.gate.get_node("Barrier").disabled, "defeat clip plays and gate opens")
	var save: Dictionary = root.get_node("SaveSystem").load_data()
	check(save.flags.get(CLEAR, false) and manager.collected_exp_points.has("floor_clear:castle_summit"), "victory and unique floor reward persist")
	check(save.checkpoint_progress.collected_exp_points.has("floor_clear:castle_summit"), "checkpoint rewind retains the earned reward")
	await capture("chronos-victory")
	await finish_story("story_chronos_ending")
	stage = await loaded("res://levels/level_1/garden.tscn")
	if not is_instance_valid(stage):
		return
	check(manager.checkpoint_id == "garden_start" and manager.checkpoint_stage == stage.scene_file_path, "Garden is the post-Chronos checkpoint")
	check(stage.player.time_core.unlocked(), "Chronos grants the core on Garden arrival")
	check(not stage.get_node("Transitions/SpaceGate").is_locked(), "Space Castle opens after Chronos")
	check(not stage.get_node("Transitions/SealedGate").transition_enabled, "fourth gate stays sealed")
	check(not stage.has_node("FarmZone/Fence") and not stage.has_node("FarmZone/FenceCollision"), "farm fence and body removed")
	await capture("garden-after-chronos")
	manager.change_stage(SUMMIT, "summit_from_b2", true)
	stage = await loaded(SUMMIT)
	if not is_instance_valid(stage):
		return
	check(not is_instance_valid(stage.boss) and stage.get_node("Victory").visible, "victory reload does not respawn boss")
	await place(stage.get_node("Door_to_b2").global_position + Vector3(0, 0.1, 1.25))
	await ticks(10)
	await press_f()
	stage = await loaded(B2)
	if not is_instance_valid(stage):
		return
	check(stage.scene_file_path == B2, "native F return reaches Castle B2")
	print("CHRONOS SUMMIT ", checks - failures, "/", checks)
	quit(1 if failures else 0)


func _check_heavy() -> void:
	var animator: AnimationPlayer = boss.get_node("AnimationPlayer")
	check(not boss.has_node("Frames") and animator.get_animation_list().size() == 17, "all body clips are authored on AnimationPlayer")
	var heavy := animator.get_animation(&"day_heavy_attack")
	check(heavy.track_get_path(0) == NodePath("Sprite3D:texture") and heavy.track_get_type(1) == Animation.TYPE_METHOD, "heavy has discrete texture keys and a native method track")
	check(is_equal_approx(heavy.track_get_key_time(1, 1) - heavy.track_get_key_time(1, 0), 0.24), "parry flash leads the impact by 0.24 seconds")
	var near: Vector3 = boss.global_position + Vector3(0, 0.1, 2.3)
	var outside: Vector3 = boss.global_position + Vector3(0, 0.1, 4.25)
	var previous_wait: float = boss._attack_wait
	var health_before: float = hero.health
	boss._effects.clear()
	boss._hand_pause = 90.0
	boss._attack_wait = 90.0
	boss._close_pressure = 0.0
	await place(outside)
	await ticks(104)
	check(boss._effects.cast_name != &"heavy", "no heavy from outside the close pressure radius")
	await place(near)
	await ticks(75)
	check(boss._effects.cast_name != &"heavy", "brief melee entry does not immediately trigger the heavy")
	for i in 40:
		if boss._effects.cast_name == &"heavy":
			break
		await ticks(1)
	check(boss._effects.cast_name == &"heavy" and animator.current_animation == &"day_heavy_attack", "sustained melee pressure triggers the Day heavy")
	await ticks(33)
	check(boss.sprite.texture == heavy.track_get_key_value(0, 3) and boss._effects._warnings.size() == 1, "heavy holds a raised pose and visible warning before impact")
	boss.on_parried(Vector3.RIGHT)
	check(animator.current_animation == &"day_heavy_attack", "parry callback from a different hazard leaves the heavy winding up")
	await capture("chronos-heavy-charge")
	check(root.find_child("BossFX_dial", true, false) == null, "impact dial stays hidden during windup")
	await place(outside)
	await ticks(33)
	var dial := root.find_child("BossFX_dial", true, false) as AnimatedSprite3D
	check(is_instance_valid(dial) and dial.global_position.distance_to(boss.global_position) < 0.1
		and dial.top_level and dial.billboard == BaseMaterial3D.BILLBOARD_DISABLED, "dodged heavy still lands at the clock centre")
	await capture("chronos-heavy-impact")
	await ticks(14)
	check(boss._effects.cast_name != &"heavy" and is_equal_approx(hero.health, health_before), "leaving the warning radius avoids impact")
	await place(near)
	await ticks(105)
	check(not is_instance_valid(dial), "dial is gone before the next heavy")
	check(boss._effects.cast_name != &"heavy" and boss._heavy_cooldown > 0.0, "cooldown prevents another heavy from camping immediately")

	hero.invincible = false
	boss._effects.start_attack(&"heavy", 0.0, 0.0)
	await ticks(54)
	check(is_equal_approx(hero.health, health_before) and is_instance_valid(boss._parry_cue), "flash appears before native damage")
	await ticks(15)
	check(is_equal_approx(hero.health, health_before - preload("res://scripts/combat_stats.gd").damage(hero.max_health * 0.30 * preload("res://scripts/castle_mob_balance.gd").multiplier(boss))), "standing inside takes one stage-scaled 30 percent Day impact")
	for i in 90:
		if hero.fsm.current_state == hero.fsm.states.idle:
			break
		await ticks(1)
	hero.health = health_before
	boss.night = true
	await place(near)
	boss._effects.start_attack(&"heavy", 0.0, 0.0)
	check(animator.current_animation == &"night_heavy_attack", "Night uses its own authored AnimationPlayer clip")
	for i in 72:
		if animator.current_animation_position >= 0.95:
			break
		await ticks(1)
	hero.fsm.change_state(hero.fsm.states.parry)
	await ticks(9)
	check(is_equal_approx(hero.health, health_before) and boss._hint.contains("Đỡ đòn thành công"), "native parry blocks Night heavy and opens punish window")
	await ticks(36)
	boss._effects.clear()
	boss.night = false
	boss._pose(&"idle")
	boss._hand_pause = 0.0
	boss._attack_wait = previous_wait
	boss._close_pressure = 0.0
	hero.invincible = true
