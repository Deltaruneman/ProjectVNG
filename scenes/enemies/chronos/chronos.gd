extends EnemyCharacter

signal defeated
signal death_finished

const FX := preload("res://scenes/enemies/chronos/chronos_effects.gd")
const DAY_ATTACKS := [&"solar", &"meteor"]
const NIGHT_ATTACKS := [&"poison", &"sand"]
const DAY_LATE := [&"sweep", &"solar", &"meteor"]
const NIGHT_LATE := [&"freeze", &"poison", &"sand"]
const MARK_RADIUS := 8.9
const MARK_CONTACT := 1.1
const HEAVY_TRIGGER_RADIUS := 2.8
const HEAVY_PRESSURE_SECONDS := 1.6
const HEAVY_COOLDOWN := 8.0

var active := false
var phase := 1
var night := false
var hour := 0
var _hero: Player
var _effects: FX
var _clock := 0.0
var _minute := 0.0
var _hand_pause := 0.0
var _transition := 0.0
var _transition_type := &""
var _pending_form := false
var _attack_wait := 0.0
var _attack_index := 0
var _close_pressure := 0.0
var _heavy_cooldown := 0.0
var _encounter_elapsed := 0.0
var _special := &""
var _action := &""
var _hint := ""
var _touching := -1
var _mark_cooldowns := PackedFloat32Array()
var _poison_stacks := 0
var _poison_left := 0.0
var _poison_tick := 0.0
var _frozen := 0.0
var _midnight := 0.0
var _synchronized := 0.0
var _final_started := false
var _final_mark := -1
var _final_elapsed := 0.0
var _final_start := 0


func _ready() -> void:
	damage_stagger_enabled = false
	status_effects_immune = true
	invincible = true
	_mark_cooldowns.resize(12)
	super._ready()
	anim_player.animation_finished.connect(_on_pose_finished)
	_pose(&"idle")


func _setup_boss_presentation() -> void:
	var hud := preload("res://ui/boss_health_hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)
	set_meta("boss_intro_pending", true)


func _refresh_world_phase() -> void:
	pass


func begin_encounter(hero: Player) -> void:
	if active or health <= 0:
		return
	_hero = hero
	found_player = hero
	active = true
	invincible = false
	set_meta("boss_intro_pending", false)
	$Direction/HurtArea3D.set_deferred("collision_layer", 16)
	_effects = FX.new()
	_effects.name = "ClockHazards"
	add_child(_effects)
	_effects.configure(self, hero)
	_attack_wait = 2.0
	_special = &"noon"
	_hint = "Các mốc giờ giải hiệu ứng và đẩy kim tiến một nấc."
	_pose(&"cast")


func _physics_process(delta: float) -> void:
	if not active or health <= 0 or not is_instance_valid(_hero):
		return
	if _hero.health <= 0:
		_effects.clear()
		_reset_statuses()
		active = false
		return
	_encounter_elapsed += delta
	for i in 12:
		_mark_cooldowns[i] = maxf(0.0, _mark_cooldowns[i] - delta)
	_update_statuses(delta)
	if _transition > 0.0:
		_effects.advance(delta)
		_transition = maxf(0.0, _transition - delta)
		if is_zero_approx(_transition):
			_finish_transition()
		return
	_handle_switch()
	if _transition > 0.0:
		return
	if _final_mark != -1:
		_effects.advance(delta)
		_update_final_hour(delta)
		return
	if phase == 3 and health <= max_health * 0.18 and not _final_started \
			and not _effects.is_casting():
		_start_final_hour()
		return
	_minute += delta * (TAU / 14.4) * (-1.0 if phase == 3 else 1.0)
	if _hand_pause > 0.0:
		_hand_pause = maxf(0.0, _hand_pause - delta)
	else:
		_clock += delta
		if _clock >= _hour_duration():
			_advance_hour()
			if _transition > 0.0:
				return
	_effects.advance(delta)
	_attack_wait -= delta
	_update_heavy_pressure(delta)
	if _attack_wait <= 0.0 and not _effects.is_casting():
		_start_next_attack()


func _update_heavy_pressure(delta: float) -> void:
	_heavy_cooldown = maxf(0.0, _heavy_cooldown - delta)
	var close: bool = _hero.is_on_floor() and FX.flat_distance(_hero.global_position, global_position) <= HEAVY_TRIGGER_RADIUS
	_close_pressure = minf(HEAVY_PRESSURE_SECONDS, _close_pressure + delta) if close else 0.0
	if _heavy_cooldown > 0.0 or _close_pressure < HEAVY_PRESSURE_SECONDS or _effects.is_casting():
		return
	_close_pressure = 0.0
	_heavy_cooldown = HEAVY_COOLDOWN
	_hint = _effects.start_attack(&"heavy", hour_angle(), _minute)


func take_damage(damage: float) -> void:
	if not active or invincible or health <= 0 or damage <= 0:
		return
	if _transition_type == &"form":
		damage *= 1.5
	if _synchronized > 0.0:
		damage *= 1.15
	var floor_ratio := 0.0
	match phase:
		1: floor_ratio = 0.7
		2: floor_ratio = 0.3
		3:
			if not _final_started or _final_mark >= 0:
				floor_ratio = 0.18
	damage = minf(damage, maxf(0.0, health - max_health * floor_ratio))
	if damage <= 0.0:
		return
	super.take_damage(damage)
	if health <= 0:
		_defeat()
	elif phase == 1 and health <= max_health * 0.7:
		phase = 2
		_start_install()
	elif phase == 2 and health <= max_health * 0.3:
		phase = 3
		_effects.spawn_fx(&"time_chaos", global_position, 0.153, 1.0)
		_special = &"chaos"
	elif _transition <= 0.0 and not _effects.is_casting() and anim_player.current_animation == _name_for(&"idle"):
		_pose(&"hit")


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func play_attack_pose(cast: bool) -> void:
	if active and _transition <= 0.0:
		_pose(&"cast" if cast else &"attack")


func play_heavy_pose() -> void:
	_pose(&"heavy_attack")


func heavy_attack_cue() -> void:
	if active and _transition <= 0.0 and _effects.cast_name == &"heavy":
		show_attack_parry_cue(Vector2(72, 45) if night else Vector2(72, 40), FX.HEAVY_WINDUP)


func heavy_attack_impact() -> void:
	if not active or _transition > 0.0 or _effects.cast_name != &"heavy":
		return
	_attack_wait = maxf(_attack_wait, 1.3)
	_effects.resolve_heavy_impact()


func _enter_parry_hurt(_direction: Vector3) -> void:
	if not active or not _effects.resolving_heavy:
		return
	_attack_wait = maxf(_attack_wait, 1.8)
	_hint = "Đỡ đòn thành công · Tấn công khi Chronos khựng lại"
	_pose(&"hit")


func _pose(clip: StringName) -> void:
	anim_player.play(_name_for(clip))
	anim_player.advance(0.0)


func _name_for(clip: StringName) -> StringName:
	return StringName(("night_" if night else "day_") + String(clip))


func _on_pose_finished(_animation: StringName) -> void:
	# The death effect owns the body once health is gone, and hides it when it ends.
	if health > 0 and _transition <= 0.0:
		_pose(&"idle")


func _start_next_attack() -> void:
	var list := (NIGHT_LATE if night else DAY_LATE) if phase >= 2 else (NIGHT_ATTACKS if night else DAY_ATTACKS)
	_action = _special if _special != &"" else list[_attack_index % list.size()]
	_special = &""
	_attack_index += 1
	if phase == 3 and _attack_index % 3 == 0:
		_action = &"chaos"
	_attack_wait = 5.4 if phase >= 2 else 7.0
	_hint = _effects.start_attack(_action, hour_angle(), _minute)
	if phase >= 2 and _attack_index % 4 == 3:
		_effects.spawn_obstacle(_minute)


func _advance_hour() -> void:
	_clock = 0.0
	hour = (hour + 1) % 12
	_sound("enemy_attack" if not night else "parry_success")
	if hour != 0 and hour != 6:
		return
	_pending_form = hour == 6
	_attack_index = 0
	_special = &"midnight" if _pending_form else &"noon"
	_transition_type = &"form"
	_transition = 3.0 if phase == 3 else 4.0
	_close_pressure = 0.0
	_effects.clear()
	_hint = "Chuyển giờ · Lõi lộ ra, sát thương +50%"
	var clip := "day_to_night" if _pending_form else "night_to_day"
	anim_player.play(clip + ("_chaos" if phase == 3 else ""))
	anim_player.advance(0.0)


func _start_install() -> void:
	if _transition_type == &"form":
		night = _pending_form
	_transition_type = &"install"
	_transition = 5.0
	invincible = true
	_close_pressure = 0.0
	_effects.clear()
	_effects.spawn_fx(&"install_minute_hand", global_position + Vector3.UP * 1.7, 0.065, 4.85, true)
	_hint = "Pha 2 · Chronos đang lắp kim phút"
	_pose(&"cast")


func _finish_transition() -> void:
	if _transition_type == &"form":
		night = _pending_form
		_hint = "Pha Đêm · Dùng mốc giờ để giải hiệu ứng" if night else "Pha Ngày · Quan sát vùng báo đòn"
	else:
		_hint = "Kim phút đã vào vị trí"
	invincible = false
	_transition_type = &""
	_attack_wait = 0.35 if _encounter_elapsed >= 600.0 and _special == &"noon" else 0.65
	_pose(&"idle")


func _hour_duration() -> float:
	return 3.0 if phase >= 2 else 4.0


func hour_angle() -> float:
	return (float(hour) + clampf(_clock / _hour_duration(), 0, 1)) * TAU / 12.0


func minute_angle() -> float:
	return _effects.sweep_angle if is_instance_valid(_effects) and _effects.sweeping else _minute


func can_break_hand() -> bool:
	return active and _transition <= 0.0 and _final_mark < 0 and _hand_pause <= 0.0


func break_hand() -> void:
	if can_break_hand():
		_hand_pause = 2.0
		_hint = "Phá Kim · Đồng hồ khựng lại 2 giây"
		_sound("parry_success")


func shadow_visible() -> bool:
	return active and is_instance_valid(_effects) and _effects.cast_name == &"noon"


func mark_state(index: int) -> StringName:
	if _final_mark >= 0:
		return &"switch_active" if index == _final_mark else &"switch_cooldown"
	if _is_broken(index):
		return &"switch_broken"
	if _mark_cooldowns[index] > 0.0:
		return &"switch_cooldown"
	return &"switch_active" if index == hour else &"switch_ready"


func _is_broken(index: int) -> bool:
	return phase == 3 and (index == (hour + 3) % 12 or index == (hour + 8) % 12)


func _handle_switch() -> void:
	if _final_mark >= 0:
		return
	var touching := _occupied_mark()
	if touching == _touching:
		return
	_touching = touching
	if touching < 0 or _mark_cooldowns[touching] > 0.0:
		return
	_mark_cooldowns[touching] = 10.0
	if _is_broken(touching):
		strike(0.06, &"poison")
		_hint = "Mốc hỏng · Hãy tìm mốc còn hoạt động"
		return
	var removed := _poison_stacks > 0 or _frozen > 0.0 or _midnight > 0.0 or _effects.in_quicksand
	_reset_statuses()
	_effects.in_quicksand = false
	if removed and hour in [5, 11]:
		_synchronized = 8.0
		_effects.spawn_fx(&"synchronize", _hero.global_position + Vector3.UP * 1.0, 0.033, 0.5, true)
	_hint = "Tua Kim · Đã giải hiệu ứng" if _synchronized <= 0.0 else "Đồng Bộ · Tăng sát thương và tốc độ hồi chiêu"
	_sound("parry_success")
	_advance_hour()


func _occupied_mark() -> int:
	if _hero.is_on_floor():
		for i in 12:
			if FX.flat_distance(_hero.global_position, mark_position(i)) <= MARK_CONTACT:
				return i
	return -1


func mark_position(index: int) -> Vector3:
	return global_position + FX.axis(float(index) * TAU / 12.0) * MARK_RADIUS


func _start_final_hour() -> void:
	_effects.clear()
	_close_pressure = 0.0
	_final_started = true
	_final_elapsed = 0
	_final_start = hour
	_final_mark = hour
	_pose(&"cast")
	_sound("enemy_attack")


func _update_final_hour(delta: float) -> void:
	_final_elapsed += delta
	var next_mark := (_final_start + mini(floori(_final_elapsed), 11)) % 12
	if _final_mark != next_mark:
		_final_mark = next_mark
		_sound("enemy_attack")
	if _final_elapsed >= 12.0:
		var safe: bool = _hero.is_on_floor() and _effects.flat_distance(_hero.global_position, mark_position(_final_mark)) <= 1.6
		_effects.spawn_fx(&"last_hour_burst", global_position, 0.29, 1.1)
		if not safe:
			_strike_max_health(0.86, &"", false)
		_touching = _occupied_mark()
		_final_mark = -1
		_attack_wait = 2.0
		_hint = "Giờ Tận · Đã vượt qua" if safe else "Giờ Tận · Chỉ mốc sáng là an toàn"


func strike(percent: float, status: StringName = &"", grounded := true) -> bool:
	return _strike_max_health(percent * CASTLE_MOB_BALANCE.multiplier(self), status, grounded)


# Final Hour already specifies its final fraction of max HP.
func _strike_max_health(percent: float, status: StringName, grounded: bool) -> bool:
	if not active or _hero.health <= 0.0 or (grounded and not _hero.is_on_floor()):
		return false
	var previous := _hero.health
	var hurt := _hero.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.take_damage((_hero.global_position - global_position).normalized(), _hero.max_health * percent, self)
	if _hero.health >= previous:
		return false
	match status:
		&"freeze": _frozen = 1.0
		&"poison":
			_poison_stacks = mini(5, _poison_stacks + 1)
			_poison_left = 8.0
			if _poison_tick <= 0.0:
				_poison_tick = 1.0
		&"midnight": _midnight = 5.0
	return true


func _update_statuses(delta: float) -> void:
	_frozen = maxf(0.0, _frozen - delta)
	_midnight = maxf(0.0, _midnight - delta)
	_synchronized = maxf(0.0, _synchronized - delta)
	_poison_left = maxf(0.0, _poison_left - delta)
	if _poison_left <= 0.0:
		_poison_stacks = 0
		_poison_tick = 0.0
	else:
		_poison_tick -= delta
		if _poison_tick <= 0.0:
			_poison_tick = 1.0
			strike(0.007 * _poison_stacks)
	_hero.encounter_move_multiplier = 0.0 if _frozen > 0.0 else (0.5 if _effects.in_quicksand else 1.0)
	_hero.encounter_cooldown_rate = (0.5 if _midnight > 0.0 else 1.0) * (1.1 if _synchronized > 0.0 else 1.0)


func _reset_statuses() -> void:
	_frozen = 0.0
	_midnight = 0.0
	_poison_stacks = 0
	_poison_left = 0.0
	_poison_tick = 0.0
	if is_instance_valid(_hero):
		_hero.encounter_move_multiplier = 1.0
		_hero.encounter_cooldown_rate = 1.0


func encounter_hint() -> String:
	if _final_mark >= 0:
		return "GIỜ TẬN · Mốc %d · Nổ sau %d giây" % [12 if _final_mark == 0 else _final_mark, ceili(12.0 - _final_elapsed)]
	var tag := "ĐÊM" if night else "NGÀY"
	var effects := ""
	if _poison_stacks > 0:
		effects += " · Độc ×%d" % _poison_stacks
	if _frozen > 0.0:
		effects += " · Đóng băng"
	if _midnight > 0.0:
		effects += " · Hồi chiêu chậm"
	if _effects.in_quicksand:
		effects += " · Cát Chảy"
	if _synchronized > 0.0:
		effects += " · Đồng Bộ"
	return "%s · %02d giờ%s\n%s" % [tag, 12 if hour == 0 else hour, effects, _hint]


func _sound(sound: String) -> void:
	BattleFX.play_skill_sound(self, sound)


func _defeat() -> void:
	active = false
	$Direction/HurtArea3D.set_deferred("collision_layer", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	_effects.clear()
	_reset_statuses()
	_pose(&"defeat")
	_play_death_effect()
	defeated.emit()


## The clock breaks apart: shake and red flicker, a chain of bursts, then the body shatters.
func _play_death_effect() -> void:
	var body := $Sprite3D as Sprite3D
	var rest := body.position
	var shake := create_tween()
	shake.tween_method(func(t: float) -> void:
		var strength := 0.04 + 0.2 * t
		body.position = rest + Vector3(randf_range(-strength, strength), randf_range(-strength, strength) * 0.5, 0.0)
		body.modulate = Color(1.0, 0.4, 0.35) if int(t * 24.0) % 2 == 0 else Color.WHITE
	, 0.0, 1.0, 2.2)
	var bursts := create_tween()
	for step in [[&"synchronize", Vector3(-0.9, 2.3, 0.3), 0.035], [&"time_chaos", Vector3(0.8, 1.1, 0.3), 0.04],
			[&"synchronize", Vector3(0.7, 2.6, 0.3), 0.045], [&"last_hour_burst", Vector3(-0.6, 0.9, 0.3), 0.05],
			[&"synchronize", Vector3(0.0, 1.7, 0.4), 0.06]]:
		bursts.tween_callback(_death_burst.bind(step[0], step[1], step[2]))
		bursts.tween_interval(0.44)
	bursts.tween_callback(func() -> void:
		shake.kill()
		body.position = rest
		body.modulate = Color(3.0, 2.6, 1.8)
		# Alpha cut would drop the whole sprite halfway through the fade.
		body.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_death_burst(&"last_hour_burst", Vector3(0.0, 1.5, 0.5), 0.12)
		_spawn_shards())
	bursts.tween_property(body, "modulate", Color(3.0, 2.6, 1.8, 0.0), 0.35)
	bursts.tween_interval(0.65)
	bursts.tween_callback(func() -> void:
		hide()
		death_finished.emit())


func _death_burst(animation: StringName, offset: Vector3, pixel: float) -> void:
	if not is_instance_valid(_effects):
		return
	var burst := _effects._new_fx(animation, pixel, true)
	burst.position = offset
	_sound("enemy_attack")
	get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free())


## Gold clock fragments thrown outwards. Parented to the stage so hiding the boss keeps them falling.
func _spawn_shards() -> void:
	var shards := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.28, 0.28, 0.06)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("f2c768")
	mesh.material = material
	shards.mesh = mesh
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.amount = 60
	shards.lifetime = 1.3
	shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	shards.emission_sphere_radius = 0.7
	shards.direction = Vector3.UP
	shards.spread = 180.0
	shards.initial_velocity_min = 3.0
	shards.initial_velocity_max = 8.0
	shards.gravity = Vector3(0.0, -7.0, 0.0)
	shards.angle_min = -180.0
	shards.angle_max = 180.0
	get_parent().add_child(shards)
	shards.global_position = global_position + Vector3.UP * 1.55
	shards.emitting = true
	shards.finished.connect(shards.queue_free)


func _exit_tree() -> void:
	_reset_statuses()
