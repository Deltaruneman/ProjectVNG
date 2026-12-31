class_name Player
extends BaseCharacter

const STATUS_ICONS := preload("res://scripts/status_icons.gd")

func _prime_combo(enemy: EnemyCharacter, form: String) -> void:
	if enemy.status_effects_immune or enemy.health <= 0 or form != GameManager.weapon_form or not GameManager.unlocked_skills.has("active_%s_1" % form):
		return
	var mark := enemy.get_node_or_null("ArcanaComboMark") as Timer
	if mark == null:
		mark = Timer.new()
		mark.name = "ArcanaComboMark"
		mark.one_shot = true
		enemy.add_child(mark)
	mark.set_meta("form", form)
	mark.set_meta("owner_id", get_instance_id())
	mark.start(5.0 if form == "fire" and GameManager.skill_allocations.has("evo_fire_ember") else 4.0)
	var label := enemy.get_node_or_null("ComboMarkLabel") as Label3D
	if label == null:
		label = Label3D.new()
		label.name = "ComboMarkLabel"
		label.font_size = 24
		label.outline_size = 8
		label.pixel_size = 0.015
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.position = enemy.to_local(enemy.sprite.to_global(Vector3(0.0, enemy.sprite.get_aabb().end.y + 1.1, 0.0)))
		enemy.add_child(label)
		mark.timeout.connect(label.hide)
	# Keep the native anchor and its visibility lifecycle; replace only its drawing.
	label.text = ""
	label.modulate = Color.WHITE
	var icon := label.get_node_or_null("Icon") as Sprite3D
	if icon == null:
		icon = Sprite3D.new()
		icon.name = "Icon"
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon.no_depth_test = true
		icon.shaded = false
		icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.add_child(icon)
	icon.texture = STATUS_ICONS.mark(form)
	if icon.texture != null:
		icon.pixel_size = 1.4 / float(icon.texture.get_width())
	label.show()

func _consume_combo(enemy: EnemyCharacter, base_damage: float) -> int:
	if enemy.health <= 0 or not GameManager.unlocked_skills.has("active_%s_1" % GameManager.weapon_form):
		return 0
	var mark := enemy.get_node_or_null("ArcanaComboMark") as Timer
	if mark == null or mark.is_stopped() or mark.get_meta("form", "") != GameManager.weapon_form or mark.get_meta("owner_id", 0) != get_instance_id():
		return 0
	mark.stop()
	var label := enemy.get_node_or_null("ComboMarkLabel") as Label3D
	if label != null:
		label.hide()
	var form := GameManager.weapon_form
	BattleFX.impact(enemy, enemy.global_position + Vector3.UP, form, Vector3.ZERO, 0.7)
	if form == "ice":
		enemy.apply_skill_freeze(0.6)
	elif form == "fire":
		enemy.apply_skill_burn(self)
		for sigil_node: Node in get_tree().get_nodes_in_group("arcane_fire_sigils"):
			if is_instance_valid(sigil_node) and sigil_node.has_method("trigger_secondary_burst"):
				sigil_node.call("trigger_secondary_burst", enemy.global_position)
	var lock := get_node_or_null("ComboRewardLock") as Timer
	if lock == null:
		lock = Timer.new()
		lock.name = "ComboRewardLock"
		lock.one_shot = true
		add_child(lock)
	if lock.is_stopped():
		lock.start(0.3)
		BattleFX.combo_burst(self, enemy.global_position + Vector3.UP * 0.8, form)
		if form == "wind":
			dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - 0.15 * GameManager.passive_rank("wind", "dash"))
		elif form == "ice" and _ward_lock <= 0.0:
			var ward := GameManager.passive_rank("ice", "ward")
			if ward > 0:
				_ward_hp = 0.4 * ward
				_ward_time = 2.0
				_ward_lock = 5.0
		stamina = minf(max_stamina, stamina + (16.0 if form == "wind" else 8.0))
		stamina_changed.emit(stamina, max_stamina)
		if form == "lightning":
			for id: Variant in _active_skill_cooldowns:
				_active_skill_cooldowns[id] = maxf(0.0, float(_active_skill_cooldowns[id]) - 0.5)

	return maxi(1, ceili(float(base_damage) * 0.5))

func _arm_combo() -> void:
	var charge := get_node_or_null("ComboAttunement") as Timer
	if charge == null:
		charge = Timer.new()
		charge.name = "ComboAttunement"
		charge.one_shot = true
		add_child(charge)
	charge.set_meta("form", GameManager.weapon_form)
	charge.start(5.0)

func _combo_contact_damage(area: Node, damage: float) -> float:
	var enemy := _get_enemy_from_hurt_area(area as Area3D)
	if enemy == null:
		return damage
	if GameManager.weapon_form == "fire":
		var bonus := 0.0
		if enemy._skill_burn_running:
			bonus += 0.04 * GameManager.passive_rank("fire", "scorch")
		if enemy.health <= 0.3 * enemy.max_health:
			bonus += 0.06 * GameManager.passive_rank("fire", "finish")
		damage *= 1.0 + bonus
	return damage + float(_consume_combo(enemy, ceili(damage)))

func _melee_combo(area: Area3D) -> void:
	var enemy := _get_enemy_from_hurt_area(area)
	if enemy == null or enemy.health <= 0:
		return
	var charge := get_node_or_null("ComboAttunement") as Timer
	if charge != null and not charge.is_stopped():
		charge.stop()
		if charge.get_meta("form", "") == GameManager.weapon_form:
			_prime_combo(enemy, GameManager.weapon_form)

const OFFHAND_PROJECTILE := preload("res://scenes/objects/offhand_projectile.gd")
const ARCANE_Z_SKILLS := preload("res://scenes/player/arcane_z_skills.gd")
const COMBAT_STATS := preload("res://scripts/combat_stats.gd")
const ITEM_CATALOG := preload("res://scripts/item_catalog.gd")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const DEFEND_SHIELD_VFX_SCRIPT := preload("res://scenes/player/defend_shield_vfx.gd")
const ULTIMATE_CINEMATIC_SCRIPT := preload("res://scenes/player/ultimate_cinematic.gd")
const ULTIMATE_SCREEN_GLOW_SHADER := preload("res://scenes/player/ultimate_screen_glow.gdshader")
const ULTIMATE_NEON_SHADER := preload("res://scenes/player/ultimate_neon.gdshader")
const LIGHTNING_CLONE_SCRIPT := preload("res://scenes/player/lightning_clone.gd")
const SKILL_AIM_RETICLE_SCRIPT := preload("res://scenes/player/skill_aim_reticle.gd")
const FIRE_GOD_STAND := preload("res://scenes/player/fire_god_stand.gd")
const FIRE_GOD_DURATION := 10.0
var _fire_god_remaining := 0.0
var _fire_god_visual: Node3D
var _fire_god_empowered := false
const SKILL_AIM_HOLD_TIME := 0.3
const SKILL_AIM_RANGE := 45.0
const NORMAL_MELEE_RANGE_SCALE := 2.25
const SKILL_AUTO_AIM_RADIUS := 12.0

const MAX_STAIR_STEP_HEIGHT := 0.75
const STEP_LIFT_INCREMENT := 0.1
const STEP_LIFT_TRIALS := 8
const MIN_STAIR_STEP_HEIGHT := 0.05
const STEP_SUPPORT_MARGIN := 0.05
const WIND_ULTIMATE_DURATION := 3.6
const WIND_ULTIMATE_PULSE_INTERVAL := 0.32
const WIND_ULTIMATE_TRAIL_INTERVAL := 0.085
const WIND_ULTIMATE_ROTATIONS := 2.5
const WIND_ULTIMATE_DASH_SPEED := 14.0
const WIND_ULTIMATE_DAMAGE_RADIUS := 3.2
const WIND_ULTIMATE_SLOW_DURATION := 0.55
const LIGHTNING_BEAM_WIDTH := 1.6
const MAX_STAMINA := 100.0
const STAMINA_SKILL_COST := 15.0
const STAMINA_ULTIMATE_COST := 25.0
var orbit_core := preload("res://scenes/player/core_of_orbit.gd").new()
var time_core := preload("res://scenes/player/core_of_time.gd").new()
var astral_power := preload("res://scenes/player/portal_of_astral.gd").new()
const STAMINA_DASH_COST := 20.0
const ATTACK_BUFFER_SECONDS := 0.13
const BASE_DASH_COOLDOWN_SECONDS := 2.0
const STAMINA_PARRY_COST := 15.0
const DEFEND_DAMAGE_REDUCTION := 0.75
const DEFEND_MANA_DRAIN_PER_SEC := 18.0
const DEFEND_MIN_MANA := 4.0
const DEFEND_COOLDOWN := 0.35
const DEFEND_PERFECT_COOLDOWN := 0.12
const DEFEND_BREAK_COOLDOWN := 1.2
const STAMINA_CHARGE_COST := 25.0
const STAMINA_REGEN_RATE := 28.0
const STAMINA_REGEN_DELAY := 0.45
const STAMINA_EXHAUSTION_DURATION := 1.0

## Turned on throughout the Hurt state so one hit doesn't drain health every single frame in a row.
var is_invulnerable: bool = false
var _brimstone_grace_remaining := 0.0
var hurt_push_direction := Vector3.ZERO
var is_talking: bool = false
var _movement_enabled_before_talk := true
var _orbit_facing := Vector3.MODEL_FRONT
var _last_view_direction := ""

signal died
signal basic_attack_landed(target: EnemyCharacter)
signal rage_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal active_skill_slot_changed(slot: int, skill_id: String)
var rage := 0.0
var max_stamina := MAX_STAMINA
var stamina := MAX_STAMINA
var attack_input_cooldown := 0.0
var _attack_queued := false
var _stamina_regen_delay := 0.0
var _ward_hp := 0.0
var _ward_time := 0.0
var _ward_lock := 0.0
var _surge_lock := 0.0
var stamina_exhausted := false
const MAX_RAGE := 100.0
const NORMAL_HIT_RAGE := 10.0
const NORMAL_ICE_SLOW_DURATION := 1.0
const NORMAL_LIGHTNING_STUN_DURATION := 0.2
const NORMAL_WIND_SPEED_MULTIPLIER := 1.25
var selected_active_slot := 1
const ACTIVE_SKILL_COOLDOWNS := {
	"basic_dagger": 1.2,
	"active_wind_1": 2.8, "active_wind_2": 8.0, "active_wind_3": 6.0, "active_wind_4": 12.0,
	"active_fire_1": 3.0, "active_fire_2": 10.0, "active_fire_3": 8.0, "active_fire_4": 13.0,
	"active_ice_1": 3.2, "active_ice_2": 8.0, "active_ice_3": 12.0, "active_ice_4": 14.0,
	"active_lightning_1": 3.0, "active_lightning_2": 7.0, "active_lightning_3": 9.0, "active_lightning_4": 13.0,
}
const ULTIMATE_SKILL_COOLDOWNS := {
	"ultimate_wind_1": 20.0, "ultimate_wind_2": 18.0,
	"ultimate_fire_1": 18.0, "ultimate_fire_2": 25.0,
	"ultimate_ice_1": 22.0, "ultimate_ice_2": 25.0,
	"ultimate_lightning_1": 20.0, "ultimate_lightning_2": 25.0,
}
var _active_skill_cooldowns: Dictionary = {}
var encounter_move_multiplier := 1.0
var encounter_cooldown_rate := 1.0
const LIGHTNING_STORM_DURATION := 2.0
const LIGHTNING_STORM_INTERVAL := 0.25
const LIGHTNING_STORM_TICKS := 8
const LIGHTNING_STORM_RADIUS := 7.0
var _lightning_storm_active := false
var _lightning_storm_elapsed := 0.0
var _lightning_storm_tick := 0
var _lightning_storm_total_damage := 0.0
var _lightning_storm_contacts: Dictionary = {}
var _ultimate_cooldown_remaining := 0.0
var _ultimate_cinematic_running := false
var _ultimate_visual_layer: CanvasLayer
var _ultimate_screen_material: ShaderMaterial
var _ultimate_neon_material: ShaderMaterial
var _ultimate_previous_material_overlay: Material
var _ultimate_visual_elapsed := 0.0
var _ultimate_visual_remaining := 0.0
var _hud_status_time_remaining: Dictionary = {}
var _offhand_cast_sprite: Sprite3D
var _offhand_cast_suppressed_blade := false
var _original_blade_texture: Texture2D
var _original_blade_pixel_size := 0.0625
var _base_attack_damage := 1.0
var _base_max_health := 3.0
var _equipment_initialized := false
var _base_movement_speed := 100.0
var _base_dash_cooldown := 0.75
var _base_parry_window := 0.25
var defend_shield_vfx: Node3D
var _ground_jump_consumed := false
var _temp_attack_bonus := 0.0
var _temp_speed_bonus := 0.0
var ice_shield := 0
const POTION_EFFECT_SECONDS := 8.0
signal potion_effects_changed
var potion_shield_health := 0.0
var potion_shield_capacity := 0
var potion_shield_remaining := 0.0
var potion_strength_remaining := 0.0

var _ice_shield_generation := 0
var _ice_shield_visual: Node3D
var _wind_ultimate_active := false
var _wind_ultimate_elapsed := 0.0
var _wind_ultimate_pulse_timer := 0.0
var _wind_ultimate_trail_timer := 0.0
var _wind_ultimate_center := Vector3.ZERO
var _wind_ultimate_start_angle := 0.0
var _wind_ultimate_radius := 2.2
var _wind_ultimate_target: EnemyCharacter = null
var _wind_ultimate_blade_suppressed := false
var _wind_dash_cooldown_reset_pending := false
var _skill_button_held := false
var _skill_button_action := ""
var weapon_throw_requested := false
var _skill_aim_active := false
var _skill_aim_is_auto := true
var _skill_hold_elapsed := 0.0
var _skill_aim_point := Vector3.ZERO
var _cast_aim_point_valid := false
var _ultimate_aim_point := Vector3.ZERO
var _ultimate_aim_point_valid := false
var _aim_reticle_layer: CanvasLayer
var _aim_camera_rig: CameraRig


func _enter_tree() -> void:
	# Để HUD tìm được player (group được thêm trước khi bất kỳ node nào chạy _ready)
	add_to_group("player")


func _ready() -> void:
	orbit_core.name = "CoreOfOrbit"
	add_child(orbit_core)
	time_core.name = "CoreOfTime"
	add_child(time_core)
	astral_power.name="PortalOfAstral"
	add_child(astral_power)
	maxjump = 1
	fsm = FSM.new(self, $States, $States/Idle, OS.is_debug_build())
	if fsm.states.has("defend") and not fsm.states.has("parry"):
		fsm.states["parry"] = fsm.states["defend"]
	defend_shield_vfx = DEFEND_SHIELD_VFX_SCRIPT.new()
	add_child(defend_shield_vfx)
	super._ready()
	$Direction/HitArea3D.contact_filter = $States/Attack.accept_melee_contact
	$Direction/HitArea3D.hitted.connect($States/Attack.on_melee_contact)
	$Direction/HitArea3D.hitted.connect(_on_attack_hit)
	$Direction/HitArea3D.contact_damage_modifier = _combo_contact_damage
	died.connect(_finish_ultimate_presentation)
	_base_attack_damage = attack_damage
	_base_max_health = max_health
	_base_movement_speed = movement_speed
	dash_cooldown = BASE_DASH_COOLDOWN_SECONDS
	_base_dash_cooldown = dash_cooldown
	_base_parry_window = parry_window
	if blade != null:
		var blade_sprite := blade.get_node_or_null("Sprite3D") as Sprite3D
		if blade_sprite != null:
			_original_blade_texture = blade_sprite.texture
			_original_blade_pixel_size = blade_sprite.pixel_size
	health_changed.connect(_clear_potion_effects_on_death)
	GameManager.skill_progress_changed.connect(_apply_skill_bonuses)
	_apply_skill_bonuses()
	active_skill_slot_changed.emit(selected_active_slot, get_selected_active_skill_id())
	_aim_reticle_layer = CanvasLayer.new()
	_aim_reticle_layer.name = "SkillAimReticle"
	_aim_reticle_layer.layer = 25
	_aim_reticle_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_aim_reticle_layer)
	var reticle := SKILL_AIM_RETICLE_SCRIPT.new() as Control
	_aim_reticle_layer.add_child(reticle)
	reticle.connect("pause_cancel_requested", _cancel_skill_aim)
	_aim_reticle_layer.visible = false
	_play_spawn_effect.call_deferred()


func _play_spawn_effect() -> void:
	# Stage._ready/register_stage place checkpoint/door arrivals after Player._ready.
	await get_tree().process_frame
	# Arrival transforms may be a little above the floor. Let the body settle so
	# the portal is under its feet, rather than floating above the landing.
	for frame in 30:
		if is_on_floor():
			break
		await get_tree().physics_frame
	if is_inside_tree() and health > 0:
		BattleFX.player_spawn(self)


var _stair_route := PackedVector3Array()
var _stair_speed_override := -1.0
var _stair_stuck_time := 0.0
var _ladder_climb := false


func start_automatic_stairs(route: PackedVector3Array, ladder: bool = false, duration_seconds: float = 0.0) -> bool:
	if route.is_empty() or not can_interact() or not is_on_floor() \
			or fsm.current_state.name.to_lower() not in ["idle", "run"]:
		return false
	_cancel_skill_aim()
	_stair_speed_override = -1.0
	if duration_seconds > 0.0 and not ladder:
		var distance := 0.0
		var previous := global_position
		for point in route:
			distance += previous.distance_to(point)
			previous = point
		_stair_speed_override = distance / duration_seconds
	_stair_route = route
	_ladder_climb = ladder
	_stair_stuck_time = 0.0
	velocity = Vector3.ZERO
	return true


func is_climbing_stairs() -> bool:
	return not _stair_route.is_empty()


func is_climbing_ladder() -> bool:
	return is_climbing_stairs() and _ladder_climb


## Presentation direction for the timed tower ascent; ordinary routes/ladders keep gameplay framing.
func stair_camera_direction() -> Vector3:
	if not is_climbing_stairs() or _ladder_climb or _stair_speed_override <= 0.0 \
			or _stair_route[-1].y < global_position.y + 0.65:
		return Vector3.ZERO
	for point in _stair_route:
		var horizontal := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
		if horizontal.length() > 0.35:
			return horizontal.normalized()
	return Vector3.ZERO


func stop_automatic_stairs() -> void:
	_stair_route.clear()
	_stair_speed_override = -1.0
	_ladder_climb = false
	velocity.y = 0.0
	stop_horizontal()
	if health > 0 and fsm.current_state.name.to_lower() in ["idle", "run"]:
		change_animation("idle")


func _update_automatic_stairs(delta: float) -> void:
	if health <= 0 or is_talking or not movement_enabled \
			or fsm.current_state.name.to_lower() not in ["idle", "run"]:
		stop_automatic_stairs()
		return
	# Movement keys cancel the assist; normal gravity and world collision stay active.
	if _get_movement_vector().length() > 0.1:
		stop_automatic_stairs()
		return
	var offset := _stair_route[0] - global_position
	var horizontal := Vector3(offset.x, 0.0, offset.z)
	if horizontal.length() < 0.12 and absf(offset.y) < (0.06 if _ladder_climb else 0.65):
		_stair_route.remove_at(0)
		if _stair_route.is_empty():
			stop_automatic_stairs()
		return
	var stair_speed := _stair_speed_override if _stair_speed_override > 0.0 else movement_speed
	var motion := horizontal.normalized() * minf(stair_speed, horizontal.length() / maxf(delta, 0.001))
	if _ladder_climb and absf(offset.y) > 0.06 and horizontal.length() < 0.12:
		face_movement(Vector3.FORWARD) # B1 ladder is mounted on the north (-Z) shaft wall.
	else:
		face_movement(motion)
	change_animation("run")
	velocity.x = motion.x
	velocity.z = motion.z
	var before := global_position
	if _ladder_climb:
		# The authored ladder shaft stays collidable; climb without gravity until dismount.
		var climb_motion := offset.normalized() * minf(3.0 * delta, offset.length())
		move_and_collide(climb_motion)
	else:
		_update_movement(delta)
	_stair_stuck_time = _stair_stuck_time + delta if global_position.distance_to(before) < 0.005 else 0.0
	if _stair_stuck_time > 1.0:
		stop_automatic_stairs()
	_check_changed_direction()
	_check_changed_animation()


func _physics_process(delta: float) -> void:
	attack_input_cooldown = maxf(0.0, attack_input_cooldown - delta)
	if _attack_queued and (not can_interact() or fsm._next_state not in [fsm.states.idle, fsm.states.run] \
			or Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("defend")):
		_attack_queued = false
	_brimstone_grace_remaining = maxf(0.0, _brimstone_grace_remaining - delta)
	_update_lightning_storm(delta)
	_update_fire_god(delta)
	_tick_passives(delta)
	_update_stamina(delta)
	if is_climbing_stairs():
		_update_automatic_stairs(delta)
		return
	if _skill_button_held:
		_refresh_skill_aim_point()
	if is_talking:
		_check_changed_animation()
		return
	super._physics_process(delta)


func _tick_passives(delta: float) -> void:
	_surge_lock = maxf(_surge_lock - delta, 0.0)
	_ward_lock = maxf(_ward_lock - delta, 0.0)
	_ward_time = maxf(_ward_time - delta, 0.0)
	if _ward_time == 0.0:
		_ward_hp = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_attack_queued = false


func wants_normal_attack() -> bool:
	if attack_input_cooldown > 0.0:
		if attack_input_cooldown <= ATTACK_BUFFER_SECONDS and Input.is_action_just_pressed("attack") and can_interact():
			_attack_queued = true
		return false
	var requested := _attack_queued or Input.is_action_pressed("attack")
	_attack_queued = false
	return requested


func try_spend_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if stamina + 0.0001 < amount:
		return false
	stamina = maxf(0.0, stamina - amount)
	_stamina_regen_delay = STAMINA_REGEN_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return true


func consume_basic_attack_stamina(amount: float) -> bool:
	if stamina_exhausted:
		return false
	if amount <= 0.0:
		return true
	if stamina <= 0.0001:
		return false
	# Allow completing the current strike even if it finishes the remaining bar,
	# then caller hands off to stamina exhaustion when stamina hits 0.
	stamina = maxf(0.0, stamina - amount)
	_stamina_regen_delay = STAMINA_REGEN_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return true


func restore_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	var previous := stamina
	stamina = minf(max_stamina, stamina + amount)
	if not is_equal_approx(previous, stamina):
		stamina_changed.emit(stamina, max_stamina)


func drain_stamina(amount: float) -> float:
	if amount <= 0.0 or stamina <= 0.0:
		return 0.0
	var spent := minf(stamina, amount)
	stamina = maxf(0.0, stamina - spent)
	_stamina_regen_delay = STAMINA_REGEN_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return spent


func _begin_stamina_exhaustion() -> void:
	if stamina_exhausted:
		return
	stamina_exhausted = true
	_cancel_skill_aim()
	if fsm != null and fsm.states.has("staminaexhausted"):
		fsm.change_state(fsm.states.staminaexhausted)


func _update_stamina(delta: float) -> void:
	if defending:
		return
	if stamina >= max_stamina:
		return
	if _stamina_regen_delay > 0.0:
		_stamina_regen_delay = maxf(0.0, _stamina_regen_delay - delta)
		return
	var previous := stamina
	stamina = minf(max_stamina, stamina + STAMINA_REGEN_RATE * delta)
	if not is_equal_approx(previous, stamina):
		stamina_changed.emit(stamina, max_stamina)


func _update_movement(delta: float) -> void:
	if not is_inside_tree() or not movement_enabled:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y <= 0.0:
		# Only landing replenishes the jump, never the takeoff tick.
		curjump = 0
		_ground_jump_consumed = false

	var was_grounded := is_on_floor()
	var horizontal_motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if was_grounded and velocity.y <= 0.0 and horizontal_motion.length_squared() > 0.000001:
		if test_move(global_transform, horizontal_motion) and _try_step_up(horizontal_motion):
			var saved_velocity := velocity
			velocity = Vector3.ZERO
			move_and_slide()
			velocity = saved_velocity
			return
	move_and_slide()


func _try_step_up(horizontal_motion: Vector3) -> bool:
	var start_transform := global_transform
	for step_index in range(1, STEP_LIFT_TRIALS + 1):
		var lift_height := float(step_index) * STEP_LIFT_INCREMENT
		var lift_motion := Vector3.UP * lift_height
		if test_move(start_transform, lift_motion):
			continue

		var raised_transform := start_transform
		raised_transform.origin += lift_motion
		if test_move(raised_transform, horizontal_motion):
			continue

		var destination_transform := raised_transform
		destination_transform.origin += horizontal_motion
		var landing_collision := KinematicCollision3D.new()
		var down_motion := Vector3.DOWN * (lift_height + floor_snap_length + STEP_SUPPORT_MARGIN)
		if not test_move(destination_transform, down_motion, landing_collision):
			continue
		if landing_collision.get_normal().dot(Vector3.UP) < cos(floor_max_angle):
			continue

		var drop_distance := -landing_collision.get_travel().y
		var actual_step_height := lift_height - drop_distance
		if actual_step_height < MIN_STAIR_STEP_HEIGHT or actual_step_height > MAX_STAIR_STEP_HEIGHT:
			continue

		global_transform = destination_transform
		global_position += landing_collision.get_travel()
		if velocity.y < 0.0:
			velocity.y = 0.0
		return true
	return false


func _process(delta: float) -> void:
	_tick_potion_effects(delta)
	_update_offhand_cast_pose()
	if _skill_button_held:
		if not _can_continue_skill_input():
			_cancel_skill_aim()
		else:
			_skill_hold_elapsed += delta
			if not _skill_aim_active and _skill_hold_elapsed >= SKILL_AIM_HOLD_TIME:
				_skill_aim_active = true
				_aim_reticle_layer.visible = true
				_set_skill_aim_camera(true)
	if _ultimate_visual_remaining > 0.0:
		_place_ultimate_weapon_in_hand()
	if _ultimate_visual_remaining > 0.0:
		_ultimate_visual_elapsed += delta
		_ultimate_visual_remaining = maxf(0.0, _ultimate_visual_remaining - delta)
		var fade_in := clampf(_ultimate_visual_elapsed / 0.12, 0.0, 1.0)
		var fade_out := clampf(_ultimate_visual_remaining / 0.24, 0.0, 1.0)
		var intensity := fade_in * fade_out
		if _ultimate_screen_material != null:
			_ultimate_screen_material.set_shader_parameter("strength", intensity * 0.62)
		if _ultimate_neon_material != null:
			_ultimate_neon_material.set_shader_parameter("intensity", intensity)
			_update_ultimate_neon_frame_region()
		if _ultimate_visual_remaining <= 0.0:
			_finish_ultimate_presentation()
	var cooldown_delta := delta * encounter_cooldown_rate
	for key: Variant in _active_skill_cooldowns.keys():
		var skill_id: String = str(key)
		var remaining: float = maxf(0.0, float(_active_skill_cooldowns[skill_id]) - cooldown_delta)
		if remaining <= 0.0:
			_active_skill_cooldowns.erase(skill_id)
		else:
			_active_skill_cooldowns[skill_id] = remaining
	_ultimate_cooldown_remaining = maxf(0.0, _ultimate_cooldown_remaining - cooldown_delta)
	for status_id: Variant in _hud_status_time_remaining.keys():
		var status_remaining := maxf(0.0, float(_hud_status_time_remaining[status_id]) - delta)
		if status_remaining <= 0.0:
			_hud_status_time_remaining.erase(status_id)
		else:
			_hud_status_time_remaining[status_id] = status_remaining


func apply_potion(definition: String) -> String:
	if health <= 0:
		return "Chỉ dùng thuốc khi còn sống."
	match definition:
		"healing_potion":
			if health >= max_health:
				return "HP đã đầy."
			var healed := max_health - health
			health = max_health
			BattleFX.potion_burst(self, definition)
			preload("res://ui/combat_damage_number.gd").show_heal(self, healed)
		"protection_potion":
			if potion_shield_health > 0:
				return "Khiên hộ mệnh vẫn còn hiệu lực."
			potion_shield_capacity = ceili(health / 2.0)
			potion_shield_health = potion_shield_capacity
			potion_shield_remaining = POTION_EFFECT_SECONDS
			potion_effects_changed.emit()
			BattleFX.potion_burst(self, definition)
			preload("res://ui/ui_feedback.gd").play(self, "equip", 1.05, -5.0, "SFX")
		"strength_potion":
			if potion_strength_remaining > 0.0:
				return "Cường lực vẫn còn hiệu lực."
			potion_strength_remaining = POTION_EFFECT_SECONDS
			potion_effects_changed.emit()
			BattleFX.potion_burst(self, definition)
			preload("res://ui/ui_feedback.gd").play(self, "upgrade", 1.05, -5.5, "SFX")
		_:
			return "Vật phẩm này không dùng được."
	return ""


func absorb_passive_ward(damage: float) -> float:
	var blocked := minf(maxf(damage, 0.0), _ward_hp)
	_ward_hp -= blocked
	return damage - blocked


func absorb_potion_damage(damage: float) -> float:
	if damage <= 0 or potion_shield_health == 0:
		return damage
	var absorbed := minf(damage, potion_shield_health)
	potion_shield_health -= absorbed
	if potion_shield_health == 0:
		_clear_potion_shield()
	potion_effects_changed.emit()
	return damage - absorbed


func potion_normal_attack_damage(damage: float) -> float:
	return damage * 2 if potion_strength_remaining > 0.0 else damage


func _tick_potion_effects(delta: float) -> void:
	var expired := false
	if potion_shield_remaining > 0.0:
		potion_shield_remaining = maxf(0.0, potion_shield_remaining - delta)
		if potion_shield_remaining == 0.0:
			_clear_potion_shield()
			expired = true
	if potion_strength_remaining > 0.0:
		potion_strength_remaining = maxf(0.0, potion_strength_remaining - delta)
		expired = expired or potion_strength_remaining == 0.0
	if expired:
		potion_effects_changed.emit()


func _clear_potion_shield() -> void:
	potion_shield_health = 0
	potion_shield_capacity = 0
	potion_shield_remaining = 0.0


func _clear_potion_effects_on_death(current: float, _maximum: float) -> void:
	if current == 0 and (potion_shield_health > 0 or potion_strength_remaining > 0.0):
		_clear_potion_shield()
		potion_strength_remaining = 0.0
		potion_effects_changed.emit()


func revive_from_brimstone() -> void:
	# Keep the same body/transform and scene after its authored death animation.
	velocity = Vector3.ZERO
	hurt_push_direction = Vector3.ZERO
	is_invulnerable = false
	invincible = false
	parrying = false
	defending = false
	if is_instance_valid(defend_shield_vfx):
		defend_shield_vfx.deactivate()
	input_lock_timer = 0.0
	encounter_move_multiplier = 1.0
	encounter_cooldown_rate = 1.0
	movement_enabled = true
	_brimstone_grace_remaining = 1.5
	health = 2
	fsm.change_state(fsm.states.idle)
	BattleFX.brimstone_resurrection(self)


func die() -> void:
	_finish_fire_god()
	end_offhand_cast()
	_cancel_skill_aim()
	defending = false
	parrying = false
	if is_instance_valid(defend_shield_vfx):
		defend_shield_vfx.deactivate()
	if fsm == null or fsm.current_state == null or not fsm.states.has("dead"):
		return
	if fsm.current_state == fsm.states.dead:
		return
	_finish_ultimate_presentation()
	health = 0
	fsm.change_state(fsm.states.dead)


func _exit_tree() -> void:
	_finish_fire_god()
	end_offhand_cast()
	_cancel_skill_aim()
	_finish_ultimate_presentation()


func _unhandled_input(event: InputEvent) -> void:
	if _is_gameplay_menu_open() or is_talking:
		return
	if is_climbing_stairs():
		if event.is_action_pressed("interact") and not event.is_echo():
			stop_automatic_stairs()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("core_of_time") and not event.is_echo():
		match preload("res://scripts/divine_powers.gd").equipped():
			"orbit": orbit_core.activate()
			"astral": astral_power.activate()
			"cronos": time_core.activate()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("quick_item") and not event.is_echo():
		GameManager.use_quick_item()
		get_viewport().set_input_as_handled()
		return
	for slot in 2:
		var action := "active_skill_%d" % (slot + 1)
		if event.is_action_pressed(action):
			if event.is_echo():
				get_viewport().set_input_as_handled()
				return
			_cancel_skill_aim()
			selected_active_slot = slot + 1
			active_skill_slot_changed.emit(selected_active_slot, get_selected_active_skill_id())
			if _can_start_active_skill_cast():
				_begin_skill_aim(action)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released(action):
			_finish_skill_aim(action)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("skill"):
		if not event.is_echo() and _can_start_active_skill_cast():
			_begin_skill_aim("skill")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("skill"):
		_finish_skill_aim("skill")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ultimate"):
		_cancel_skill_aim()
		if _can_use_skills() and not _ultimate_cinematic_running:
			var skill_id: String = GameManager.selected_ultimate_skill
			if _is_ultimate_ready(skill_id) and not _start_ultimate_cinematic(skill_id):
				cast_ultimate(skill_id)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)


func _is_gameplay_menu_open() -> bool:
	if get_tree().paused:
		return true
	if astral_power != null and astral_power.active:
		return true
	var mobile := get_node_or_null("Hud/MobileLayer/MobileControls")
	if mobile != null and mobile.map_captures_touch():
		return true
	for menu_name in ["PauseMenu", "InventoryMenu"]:
		var menu := get_node_or_null("/root/" + menu_name)
		if menu != null and bool(menu.get("is_open")):
			return true
	return false


func can_interact() -> bool:
	return health > 0 and not is_talking and not _is_gameplay_menu_open() and not stamina_exhausted and not is_climbing_stairs()


func start_talk(_partner: BaseCharacter = null) -> void:
	if is_talking:
		return
	_cancel_skill_aim()
	is_talking = true
	_movement_enabled_before_talk = movement_enabled
	movement_enabled = false
	stop_horizontal()
	change_animation("idle")
	_check_changed_animation()


func finish_talk() -> void:
	if not is_talking:
		return
	is_talking = false
	movement_enabled = _movement_enabled_before_talk


func _can_use_skills() -> bool:
	if fsm == null or fsm.current_state == null:
		return false
	if stamina <= 0.0001 and fsm.current_state in [fsm.states.dash, fsm.states.defend]:
		return false
	return not stamina_exhausted and not _wind_ultimate_active and not ["dead", "hurt", "carry", "throw", "skill", "staminaexhausted"].has(fsm.current_state.name.to_lower())


func _can_start_skill_cast() -> bool:
	if stamina_exhausted or stamina < STAMINA_SKILL_COST:
		return false
	if GameManager.weapon_form == "" and (selected_active_slot != 1 or GameManager.inventory.id_for_slot("main") == ""):
		return false
	if not _can_start_skill_action():
		return false
	return get_active_skill_cooldown_for_id(get_selected_active_skill_id()) <= 0.0


func _can_start_active_skill_cast() -> bool:
	return not get_selected_active_skill_id().is_empty() and _can_start_skill_cast()


func _can_start_weapon_throw() -> bool:
	return false


func _can_start_skill_action() -> bool:
	if stamina_exhausted:
		return false
	if not _can_use_skills() or is_talking or _ultimate_cinematic_running:
		return false
	if not fsm.states.has("skill") or not fsm.states.skill.can_throw():
		return false
	return true


func _can_continue_skill_input() -> bool:
	return _can_start_active_skill_cast()


func _begin_skill_aim(action: String) -> void:
	_skill_button_held = true
	_skill_button_action = action
	_skill_hold_elapsed = 0.0
	_refresh_skill_aim_point()


func _finish_skill_aim(action: String) -> void:
	if not _skill_button_held or _skill_button_action != action:
		return
	if not _can_continue_skill_input():
		_cancel_skill_aim()
		return
	# Tap commits the nearest enemy; held aim commits the pointer target.
	_refresh_skill_aim_point()
	_cancel_skill_aim()
	weapon_throw_requested = action == "weapon_throw"
	_cast_aim_point_valid = true
	fsm.change_state(fsm.states.skill)


func _cancel_skill_aim() -> void:
	_set_skill_aim_camera(false)
	_skill_button_held = false
	_skill_button_action = ""
	weapon_throw_requested = false
	_skill_aim_active = false
	_skill_hold_elapsed = 0.0
	_cast_aim_point_valid = false
	if _aim_reticle_layer != null:
		_aim_reticle_layer.visible = false


func _set_skill_aim_camera(enabled: bool) -> void:
	if not enabled:
		if is_instance_valid(_aim_camera_rig):
			_aim_camera_rig.set_aim_mode(false)
		_aim_camera_rig = null
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.get_parent() is CameraRig:
		var rig := camera.get_parent() as CameraRig
		if rig.target == self:
			_aim_camera_rig = rig
			rig.set_aim_mode(true)


func clear_skill_cast_aim() -> void:
	_cast_aim_point_valid = false


func _refresh_skill_aim_point() -> void:
	_skill_aim_is_auto = not _skill_aim_active
	if _skill_aim_is_auto:
		var target := _find_auto_aim_target(SKILL_AUTO_AIM_RADIUS)
		_skill_aim_point = target.global_position + Vector3.UP * 0.75 if target != null else global_position + forward().normalized() * SKILL_AUTO_AIM_RADIUS
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_skill_aim_point = global_position + forward().normalized() * SKILL_AIM_RANGE
		return
	var center := get_viewport().get_mouse_position()
	if camera.get_parent() is CameraRig:
		var rig := camera.get_parent() as CameraRig
		center = rig.get_aim_screen_point()
		if rig.view_mode == CameraRig.ViewMode.TOP_DOWN:
			_skill_aim_point = rig.top_down_aim_point()
			return
	var ray_origin := camera.project_ray_origin(center)
	var ray_end := ray_origin + camera.project_ray_normal(center) * SKILL_AIM_RANGE
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_skill_aim_point = hit.position if not hit.is_empty() else ray_end


func get_selected_active_skill_id() -> String:
	return get_active_skill_id_for_slot(selected_active_slot)


func get_active_skill_id_for_slot(slot: int) -> String:
	if uses_offhand(slot):
		return "offhand_" + GameManager.inventory.id_for_slot("offhand")
	if GameManager.weapon_form == "" or slot < 1 or slot > 2:
		return ""
	return GameManager.active_skill_loadout()[slot - 1]


func get_active_skill_cooldown_key_for_slot(slot: int) -> String:
	var skill_id := get_active_skill_id_for_slot(slot)
	return skill_id if skill_id != "" else "basic_dagger"


func get_active_skill_cooldown_for_id(skill_id: String) -> float:
	var cooldown_key := skill_id if skill_id != "" else "basic_dagger"
	return float(_active_skill_cooldowns.get(cooldown_key, 0.0))


func get_active_skill_cooldown_for_slot(slot: int) -> float:
	return get_active_skill_cooldown_for_id(get_active_skill_id_for_slot(slot))


func get_active_skill_cooldown_duration_for_slot(slot: int) -> float:
	return get_active_skill_cooldown_duration(get_active_skill_cooldown_key_for_slot(slot))


func get_active_skill_cooldown_duration(skill_id: String) -> float:
	var cooldown_key := skill_id if skill_id != "" else "basic_dagger"
	return maxf(0.1, float(ACTIVE_SKILL_COOLDOWNS.get(cooldown_key, ACTIVE_SKILL_COOLDOWNS["basic_dagger"])) - _flat_skill_cooldown_reduction())


func start_active_skill_cooldown(skill_id: String) -> void:
	var cooldown_key := skill_id if skill_id != "" else "basic_dagger"
	_active_skill_cooldowns[cooldown_key] = get_active_skill_cooldown_duration(cooldown_key)


func consume_active_skill_cooldown_reset(skill_id: String) -> bool:
	if skill_id != "active_wind_3":
		return false
	var should_reset := _wind_dash_cooldown_reset_pending
	_wind_dash_cooldown_reset_pending = false
	return should_reset


func get_ultimate_cooldown_remaining() -> float:
	return _ultimate_cooldown_remaining


func get_ultimate_cooldown_duration(skill_id: String) -> float:
	return maxf(0.1, float(ULTIMATE_SKILL_COOLDOWNS.get(skill_id, 20.0)) - _flat_skill_cooldown_reduction())


func _flat_skill_cooldown_reduction() -> float:
	return float(GameManager.inventory.definition_for_slot("charm").get("cooldown_reduction", 0.0)) + float(GameManager.inventory.definition_for_slot("armor").get("cooldown_reduction", 0.0))


func get_hud_statuses() -> Array[Dictionary]:
	var statuses: Array[Dictionary] = []
	if defending:
		statuses.append({"label": "PHẢN THỦ" if parrying else "PHÒNG THỦ -75%", "remaining": -1.0, "kind": "shield"})
	if _fire_god_remaining > 0.0:
		statuses.append({"label": "HỎA THẦN +%d%%" % (75 if _fire_god_empowered else 50), "remaining": _fire_god_remaining, "kind": "attack"})
	if _ward_hp > 0.0:
		statuses.append({"label": "GIÁP BĂNG %d" % roundi(_ward_hp * 10), "remaining": _ward_time, "kind": "shield"})
	var attack_time := float(_hud_status_time_remaining.get("attack", 0.0))
	if attack_time > 0.0 and _temp_attack_bonus > 0:
		statuses.append({"label": "ATK +%s" % COMBAT_STATS.text(_temp_attack_bonus), "remaining": attack_time, "kind": "attack"})
	var speed_time := float(_hud_status_time_remaining.get("speed", 0.0))
	if speed_time > 0.0:
		statuses.append({"label": "TỐC ĐỘ", "remaining": speed_time, "kind": "speed"})
	var shield_time := float(_hud_status_time_remaining.get("shield", 0.0))
	if shield_time > 0.0 and ice_shield > 0:
		statuses.append({"label": "KHIÊN ×%d" % ice_shield, "remaining": shield_time, "kind": "shield"})
	var spark_time := float(_hud_status_time_remaining.get("lava_sparks", 0.0))
	if spark_time > 0.0:
		statuses.append({"label": "TIA LỬA", "remaining": spark_time, "kind": "lava_sparks"})
	return statuses


func show_lava_sparks() -> void:
	_track_hud_status("lava_sparks", 1.25, true)


func _track_hud_status(status_id: String, duration: float, refresh: bool = false) -> void:
	if duration <= 0.0:
		return
	var existing := float(_hud_status_time_remaining.get(status_id, 0.0))
	_hud_status_time_remaining[status_id] = duration if refresh else maxf(existing, duration)


func can_control_camera() -> bool:
	return health > 0 and not is_talking


func get_camera_movement_input() -> Vector3:
	var input := _get_movement_vector()
	var active_camera := get_viewport().get_camera_3d()
	if active_camera != null and active_camera.get_parent() is CameraRig:
		return (active_camera.get_parent() as CameraRig).movement_vector(input)
	return Vector3(input.x, 0.0, input.y)


func _get_movement_vector() -> Vector2:
	var input := Input.get_vector("left", "right", "up", "down")
	var controls := get_tree().get_first_node_in_group("mobile_controls")
	if controls != null and controls.has_method("get_movement_vector"):
		var joystick_input: Vector2 = controls.call("get_movement_vector")
		input += joystick_input
	return input.limit_length(1.0)


func face_movement(motion: Vector3) -> void:
	if motion.length_squared() < 0.000001:
		return
	change_direction(BaseCharacter.direction_from_input(Vector2(motion.x, motion.z)))
	_orbit_facing = Vector3(motion.x, 0.0, motion.z).normalized()
	_apply_direction()


func change_direction(new_direction: String) -> void:
	super.change_direction(new_direction)
	_orbit_facing = Vector3.MODEL_FRONT.rotated(Vector3.UP, DIRECTION_YAW[new_direction])


func forward() -> Vector3:
	return _orbit_facing


func _apply_direction() -> void:
	$Direction.rotation.y = atan2(_orbit_facing.x, _orbit_facing.z)


# Keep combat direction in world space; choose billboard sprite frames in view space.
func _view_direction() -> String:
	var active_camera := get_viewport().get_camera_3d()
	if active_camera == null or not active_camera.get_parent() is CameraRig:
		return BaseCharacter.direction_from_input(Vector2(_orbit_facing.x, _orbit_facing.z))
	# The cinematic lens can turn while the gameplay/input yaw stays fixed.
	var lens_back := active_camera.global_basis.z
	var lens_yaw := atan2(lens_back.x, lens_back.z)
	var facing_in_view := _orbit_facing.rotated(Vector3.UP, -lens_yaw)
	return BaseCharacter.direction_from_input(Vector2(facing_in_view.x, facing_in_view.z))


func get_animation_name() -> String:
	if current_animation == null:
		return ""
	if current_animation in NON_DIRECTIONAL_ANIMATIONS:
		return current_animation
	return "%s_%s" % [current_animation, _view_direction()]


func _check_changed_animation() -> void:
	var view_direction := _view_direction()
	var changed_view := view_direction != _last_view_direction
	var preserve_phase: bool = changed_view and _next_animation == current_animation and anim_player.is_playing()
	var playback_position: float = anim_player.current_animation_position if preserve_phase else 0.0
	if changed_view:
		_played_direction = ""
		_last_view_direction = view_direction
	super._check_changed_animation()
	# Orbiting across sprite quadrants must not restart an attack/jump animation.
	if preserve_phase and anim_player.is_playing():
		anim_player.seek(minf(playback_position, anim_player.current_animation_length), true)


func get_skill_aim_direction() -> Vector3:
	if not _cast_aim_point_valid:
		_refresh_skill_aim_point()
	var toward_target := _skill_aim_point - global_position
	toward_target.y = 0.0
	var camera := get_viewport().get_camera_3d()
	if not _skill_aim_is_auto and camera != null and not (camera.get_parent() is CameraRig and camera.get_parent().view_mode == CameraRig.ViewMode.TOP_DOWN):
		var view_forward := -camera.global_basis.z
		view_forward.y = 0.0
		# A floor hit between camera and Player must not turn a ground skill backward.
		if toward_target.dot(view_forward) <= 0.0:
			toward_target = view_forward
	if toward_target.length_squared() > 0.01:
		return toward_target.normalized()
	return forward().normalized()


func weapon_cast_origin() -> Vector3:
	var hand := global_position + Vector3.UP * 0.85
	var tip := hand
	if is_instance_valid(_offhand_cast_sprite) and _offhand_cast_sprite.visible:
		tip = _offhand_cast_sprite.global_position
	elif is_instance_valid(blade) and blade.visible and blade.has_method("cast_point"):
		tip = blade.cast_point()
	# The sprite can extend through a nearby wall. Keep shots on the caster's side.
	if tip.is_equal_approx(hand):
		return hand
	var hit := attack_obstruction(hand, tip)
	if not hit.is_empty():
		return hand.move_toward(hit.position, maxf(0.0, hand.distance_to(hit.position) - 0.06))
	return tip


func weapon_cast_direction(origin: Vector3, aim: Vector3, reach: float) -> Vector3:
	# Converge on the original aim point so the lateral hand offset does not
	# pull close shots past their target. Preserve explicit stick directions.
	var target := get_basic_attack_target_point(reach)
	var intended := (target - global_position).slide(Vector3.UP)
	if intended.normalized().dot(aim) < 0.999:
		target = global_position + aim * reach
	var path := (target - origin).slide(Vector3.UP)
	return path.normalized() if path.length_squared() > 0.001 else aim


func get_projectile_aim_direction(spawn_position: Vector3) -> Vector3:
	if not _cast_aim_point_valid:
		_refresh_skill_aim_point()
	var toward_target := _skill_aim_point - spawn_position
	if toward_target.length_squared() > 0.25:
		return toward_target.normalized()
	return get_skill_aim_direction()


func skill_effect_position(aim: Vector3, distance: float = 0.9, height: float = 0.65) -> Vector3:
	return global_position + Vector3.UP * height + aim * distance


func get_normal_attack_element() -> String:
	return GameManager.weapon_form if GameManager.weapon_form in ["wind", "fire", "ice", "lightning"] else ""

func normal_attack_speed_multiplier(element: String) -> float:
	return NORMAL_WIND_SPEED_MULTIPLIER if element == "wind" else 1.0

func apply_normal_attack_element(enemy: EnemyCharacter, element: String) -> void:
	if not is_instance_valid(enemy) or enemy.health <= 0.0 or enemy.is_queued_for_deletion():
		return
	match element:
		"fire":
			enemy.apply_skill_burn(self)
			BattleFX.enemy_status(enemy, "burning", EnemyCharacter.BURN_DURATION)
		"ice":
			enemy.apply_skill_slow(NORMAL_ICE_SLOW_DURATION, 0.5)
			BattleFX.enemy_status(enemy, "slowed", NORMAL_ICE_SLOW_DURATION)
		"lightning":
			enemy.apply_skill_stun(NORMAL_LIGHTNING_STUN_DURATION)
			BattleFX.enemy_status(enemy, "electrified", NORMAL_LIGHTNING_STUN_DURATION)

func _on_attack_hit(_area: Area3D) -> void:
	_melee_combo(_area)
	_weapon_hit_effect(_area, "main")
	var rewards := get_parent().get_node_or_null("ArcanaRewards")
	if rewards != null:
		rewards.on_melee_hit(self, _area)
	_try_blood_charm_heal()
	_gain_rage(NORMAL_HIT_RAGE)


func _on_skill_hit(area: Area3D, elemental_form: String = "") -> void:
	_try_blood_charm_heal()
	_gain_rage(12.5)
	var enemy := _get_enemy_from_hurt_area(area)
	if enemy != null:
		_prime_combo(enemy, elemental_form)
		if elemental_form == "fire":
			var burn_duration := EnemyCharacter.BURN_DURATION
			var burn_damage := EnemyCharacter.BURN_DAMAGE
			if GameManager.is_skill_upgraded("active_fire_1"):
				burn_duration = 2.0
				burn_damage *= 1.5
			enemy.apply_skill_burn(self, burn_damage, burn_duration, 1.0, GameManager.is_skill_upgraded("active_fire_1"))
			BattleFX.enemy_status(enemy, "burning", burn_duration)
		elif elemental_form == "ice":
			var frostbite_rank := int(GameManager.skill_allocations.get("evo_ice_frostbite", 0))
			var slow_duration := (3.0 if GameManager.is_skill_upgraded("active_ice_1") else 2.0) + float(frostbite_rank) + elemental_status_duration_bonus(true)
			enemy.apply_skill_slow(slow_duration, 0.5)
			BattleFX.enemy_status(enemy, "slowed", slow_duration)
		elif elemental_form == "lightning":
			var freeze_duration := (0.6 if GameManager.is_skill_upgraded("active_lightning_1") else 0.35) + elemental_status_duration_bonus(true)
			enemy.apply_skill_freeze(freeze_duration)
			BattleFX.enemy_status(enemy, "electrified", freeze_duration)
	var stage := get_tree().current_scene as Node3D
	if stage != null and elemental_form != "":
		var impact_direction := area.global_position - global_position
		impact_direction.y = 0.0
		if impact_direction.length_squared() < 0.001:
			impact_direction = get_skill_aim_direction()
		BattleFX.skill_hit(stage, area.global_position + Vector3.UP * 0.5, elemental_form, impact_direction.normalized())


func _get_enemy_from_hurt_area(area: Area3D) -> EnemyCharacter:
	var candidate: Node = area
	while candidate != null:
		if candidate is EnemyCharacter:
			return candidate as EnemyCharacter
		candidate = candidate.get_parent()
	return null


func _try_blood_charm_heal() -> void:
	var chance := float(GameManager.inventory.definition_for_slot("charm").get("heal_on_hit_chance", 0.0))
	if health > 0 and health < max_health and chance > 0.0 and randf() < chance:
		health = minf(max_health, health + 1)


func _gain_rage(amount: float) -> void:
	if rage >= MAX_RAGE:
		return
	rage = minf(MAX_RAGE, rage + amount)
	rage_changed.emit(rage, MAX_RAGE)


func _apply_skill_bonuses() -> void:
	_update_fire_god(0.0)
	if GameManager.passive_rank("ice", "ward") == 0:
		_ward_hp = 0.0
		_ward_time = 0.0
	var mana_rank := clampi(int(GameManager.skill_allocations.get("mana", 0)), 0, GameManager.PROGRESSION.MANA_RANKS)
	var capacity := MAX_STAMINA + mana_rank * GameManager.PROGRESSION.MANA_PER_RANK
	if max_stamina != capacity:
		max_stamina = capacity
		stamina = minf(stamina, capacity) if _equipment_initialized else capacity
		stamina_changed.emit(stamina, max_stamina)
	var extra_health := GameManager.PROGRESSION.health_growth(GameManager.player_level)
	var armor_health := int(GameManager.inventory.definition_for_slot("armor").get("health", 0))
	max_health = _base_max_health + extra_health + armor_health
	# Capacity upgrades and equipment changes preserve current HP; only a new
	# Player starts full. The final assignment also refreshes the HUD maximum.
	if not _equipment_initialized:
		health = max_health
		_equipment_initialized = true
	health = minf(health, max_health)
	attack_damage = _base_attack_damage + GameManager.PROGRESSION.attack_growth(GameManager.player_level) + _temp_attack_bonus + float(GameManager.inventory.definition_for_slot("main").get("bonus", 0.0))
	_refresh_equipment_art()
	movement_speed = _base_movement_speed + 0.3 * GameManager.passive_rank("wind", "stride") + float(GameManager.inventory.definition_for_slot("charm").get("movement_speed_bonus", 0.0)) + float(GameManager.inventory.definition_for_slot("armor").get("movement_speed_bonus", 0.0)) + _temp_speed_bonus
	dash_cooldown = _base_dash_cooldown
	parry_window = _base_parry_window + 0.03 * GameManager.passive_rank("ice", "guard")
	maxjump = 1 # Retired movement upgrades cannot restore aerial jumps.
	active_skill_slot_changed.emit(selected_active_slot, get_selected_active_skill_id())


func cast_active_skill(active_id: String) -> bool:
	if stamina_exhausted:
		return false
	if active_id.begins_with("offhand_"):
		return cast_offhand()
	if active_id == "":
		return false
	var aim := get_skill_aim_direction()
	if active_id in ["active_wind_1", "active_fire_1", "active_ice_1", "active_lightning_1"]:
		return ARCANE_Z_SKILLS.cast_z_skill(self, active_id, aim)
	var damage := scaled_skill_damage(skill_attack_power())
	match active_id:
		"active_wind_2":
			_arm_combo()
			var upgraded := GameManager.is_skill_upgraded(active_id)
			BattleFX.cast_aura(self, "wind", 7.0 if upgraded else 5.0)
			_apply_timed_buff(1.5 if upgraded else 1.0, 3.0 if upgraded else 2.0, 7.0 if upgraded else 5.0)
		"active_wind_3":
			var dash_origin := global_position
			var gale_rank := int(GameManager.skill_allocations.get("evo_wind_gale", 0))
			var dash_reach := 2.5 + 0.5 * float(gale_rank)
			_wind_dash_cooldown_reset_pending = false
			var kill_state: Dictionary = {}
			BattleFX.play_pvfx(self, "wind/wind-blade", skill_effect_position(aim, 1.25, 0.55), 1.6 + 0.18 * float(gale_rank), Color("d2fff9"), aim)
			BattleFX.slash(self, skill_effect_position(aim, 1.25, 0.7), "wind", aim, 0.8 + 0.16 * float(gale_rank))
			_damage_enemies_in_shape(dash_origin, aim, "line", dash_reach, 1.6, 0.0, damage * 2 + 2 * gale_rank, 0.0, 0.0, 0, 0.0, 0.0, "frozen", kill_state)
			_wind_dash_cooldown_reset_pending = bool(kill_state.get("any", false))
			_move_wind_skill_dash(aim * dash_reach)
		"active_wind_4":
			var tornado_rank := int(GameManager.skill_allocations.get("evo_wind_tornado", 0))
			var tornado_radius := 4.0 + 0.5 * float(tornado_rank)
			BattleFX.play_pvfx(self, "wind/whirlwind", global_position + Vector3.UP * 0.65, tornado_radius * 0.85, Color("e9fff9"), Vector3.ZERO, 2.0)
			_damage_enemies_in_shape(global_position, aim, "circle", tornado_radius, 0.0, 360.0, damage, 0.0, 2.0 + float(tornado_rank))
		"active_fire_2":
			var upgraded := GameManager.is_skill_upgraded(active_id)
			BattleFX.cast_aura(self, "fire", 1.2)
			var inferno_rank := int(GameManager.skill_allocations.get("evo_fire_inferno", 0))
			var blast_radius := (6.0 if upgraded else 5.0) + float(inferno_rank)
			var timer := get_tree().create_timer(1.2, false)
			timer.timeout.connect(func() -> void:
				if is_inside_tree() and health > 0.0 and GameManager.weapon_form == "fire":
					var blast_center := global_position
					BattleFX.fire_eruption(self, blast_center, blast_radius)
					BattleFX.play_skill_sound(self, "fire_impact")
					BattleFX.camera_impulse(self, 0.125, 0.20)
					BattleFX.combat_vibration(26)
					_damage_enemies_in_shape(blast_center, aim, "circle", blast_radius, 0.0, 360.0, damage * (3 if upgraded else 2), 0.0, 0.0, 0, 2.0 if upgraded else 0.0, EnemyCharacter.BURN_DAMAGE))
		"active_fire_3":
			if health <= 1:
				return false
			health -= 1
			_fire_rage_sequence.call_deferred(damage, aim)
		"active_fire_4":
			var meteor_rank := int(GameManager.skill_allocations.get("evo_fire_meteor", 0))
			var meteor_center := global_position + aim * 4.5
			var meteor_block := attack_obstruction(global_position + Vector3.UP * 0.75, meteor_center + Vector3.UP * 0.75)
			if not meteor_block.is_empty():
				meteor_center = meteor_block.position + meteor_block.normal * 0.05 - Vector3.UP * 0.75
			BattleFX.meteor(self, meteor_center + Vector3.UP * 0.5, aim, 3.5)
			_damage_enemies_in_shape(meteor_center, aim, "circle", 3.5, 0.0, 360.0, damage * (2 + meteor_rank), 0.0, 0.0, 0.0, 2.0, maxi(1, damage / 2))
		"active_ice_2":
			var upgraded := GameManager.is_skill_upgraded(active_id)
			var frostbite_rank := int(GameManager.skill_allocations.get("evo_ice_frostbite", 0))
			var shatter_rank := int(GameManager.skill_allocations.get("evo_ice_shatter", 0))
			var cone_reach := 7.0 if upgraded else 5.0
			var cone_half_angle := 45.0 if upgraded else 32.0
			BattleFX.frost_cone(self, weapon_cast_origin(), aim, cone_reach)
			_damage_enemies_in_shape(global_position, aim, "cone", cone_reach, 0.0, cone_half_angle, damage * (3 if upgraded else 2), (3.0 if upgraded else 2.0) + 0.5 * float(frostbite_rank), 0.0, 2 * shatter_rank)
		"active_ice_3":
			_arm_combo()
			ice_shield = 1
			_ice_shield_generation += 1
			var shield_generation := _ice_shield_generation
			_track_hud_status("shield", 8.0, true)
			_ice_shield_visual = BattleFX.shield(self, global_position, "ice", 8.0, 0.25)
			BattleFX.emberline_ring(self, global_position, "ice", aim, 1.25)
			get_tree().create_timer(8.0, false).timeout.connect(func() -> void:
				if shield_generation != _ice_shield_generation:
					return
				ice_shield = 0
				_ice_shield_visual = null
				_hud_status_time_remaining.erase("shield"))
		"active_ice_4":
			var storm_rank := int(GameManager.skill_allocations.get("evo_ice_storm", 0))
			var storm_radius := 4.0 + 0.5 * float(storm_rank)
			BattleFX.play_pvfx(self, "ice/ice-spike", global_position + Vector3.UP * 0.55, storm_radius, Color("f0fbff"))
			_damage_enemies_in_shape(global_position, aim, "circle", storm_radius, 0.0, 360.0, damage * 2, 1.5 + 0.5 * float(storm_rank))
		"active_lightning_2":
			var upgraded := GameManager.is_skill_upgraded(active_id)
			var chain_rank := int(GameManager.skill_allocations.get("evo_lightning_chain", 0))
			var chain_reach := (9.0 if upgraded else 7.0) + float(chain_rank)
			_cast_lightning_beam(aim, damage * (1.5 if upgraded else 1.0), chain_reach, chain_rank)
		"active_lightning_3":
			_arm_combo()
			var lightning_rank := int(GameManager.skill_allocations.get("evo_lightning_storm", 0))
			var stage := get_tree().current_scene
			if stage == null:
				return false
			var clone := LIGHTNING_CLONE_SCRIPT.new() as Node3D
			if clone == null:
				return false
			clone.call("configure", self, damage, lightning_rank, get_active_skill_cooldown_duration("basic_dagger"), movement_speed, sprite)
			stage.add_child(clone)
		"active_lightning_4":
			var storm_lightning_rank := int(GameManager.skill_allocations.get("evo_lightning_storm", 0))
			var storm_center := global_position
			BattleFX.play_pvfx(self, "lightning/static-burst", storm_center + Vector3.UP * 0.6, 4.8, Color("effdff"))
			for lightning_enemy_area: Node in get_tree().get_nodes_in_group("enemies"):
				if not (lightning_enemy_area is EnemyCharacter):
					continue
				var lightning_target_area := lightning_enemy_area as EnemyCharacter
				var lightning_offset_area := lightning_target_area.global_position - storm_center
				if lightning_target_area.health <= 0 or absf(lightning_offset_area.y) > 2.5 or Vector2(lightning_offset_area.x, lightning_offset_area.z).length() > 5.0:
					continue
				if lightning_target_area.get_node_or_null("Direction/HurtArea3D") == null:
					continue
				if not attack_path_clear(storm_center + Vector3.UP * 0.75, lightning_target_area.global_position + Vector3.UP * 0.75):
					continue
				BattleFX.play_pvfx(self, "lightning/lightning-strike", lightning_target_area.global_position + Vector3.UP * 0.35, 2.7, Color("f4fdff"))
			_damage_enemies_in_shape(global_position, aim, "circle", 5.0, 0.0, 360.0, damage * (2 + storm_lightning_rank), 0.8, 0.0, 0.0, 0.0, 0, "electrified")
	return true


func _cast_lightning_beam(aim: Vector3, skill_damage: float, reach: float, chain_rank: int) -> void:
	var beam_direction := Vector2(aim.x, aim.z).normalized()
	if beam_direction.length_squared() < 0.001:
		beam_direction = Vector2(forward().x, forward().z).normalized()
	var target := _find_lightning_beam_target(beam_direction, reach)
	var target_position := target.global_position if is_instance_valid(target) else global_position + Vector3(beam_direction.x, 0.0, beam_direction.y) * reach
	if not is_instance_valid(target):
		var beam_block := attack_obstruction(global_position + Vector3.UP * 0.75, target_position + Vector3.UP * 0.75)
		if not beam_block.is_empty():
			target_position = beam_block.position - Vector3.UP * 0.75
	BattleFX.lightning_beam(self, weapon_cast_origin(), target_position + Vector3.UP * 0.8)
	if not is_instance_valid(target):
		return
	var hurt_area := target.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt_area == null:
		return
	var impact_direction := target_position - global_position
	impact_direction.y = 0.0
	if impact_direction.length_squared() < 0.001:
		impact_direction = Vector3(beam_direction.x, 0.0, beam_direction.y)
	var hit_position := target_position
	hurt_area.take_damage(impact_direction.normalized(), skill_damage * 2 + _consume_combo(target, skill_damage * 2), self)
	_gain_rage(12.5)
	if is_instance_valid(target):
		var freeze_duration := (0.8 if GameManager.is_skill_upgraded("active_lightning_2") else 0.45) + 0.2 * float(chain_rank) + elemental_status_duration_bonus(true)
		target.apply_skill_freeze(freeze_duration)
		BattleFX.enemy_status(target, "electrified", freeze_duration)
	BattleFX.storm_bolt(self, hit_position)
	_teleport_behind_lightning_target(hit_position, beam_direction)


func _find_lightning_beam_target(beam_direction: Vector2, reach: float) -> EnemyCharacter:
	var closest_forward_distance := INF
	var target: EnemyCharacter
	var right_direction := Vector2(beam_direction.y, -beam_direction.x)
	for candidate: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not (candidate is EnemyCharacter):
			continue
		var enemy := candidate as EnemyCharacter
		if enemy.health <= 0 or enemy.get_node_or_null("Direction/HurtArea3D") == null:
			continue
		var offset_3d := enemy.global_position - global_position
		if absf(offset_3d.y) > 2.5:
			continue
		var offset := Vector2(offset_3d.x, offset_3d.z)
		var forward_distance := offset.dot(beam_direction)
		var lateral_distance := absf(offset.dot(right_direction))
		if forward_distance <= 0.0 or forward_distance > reach or lateral_distance > LIGHTNING_BEAM_WIDTH * 0.5:
			continue
		if not attack_path_clear(global_position + Vector3.UP * 0.75, enemy.global_position + Vector3.UP * 0.75):
			continue
		if forward_distance < closest_forward_distance:
			closest_forward_distance = forward_distance
			target = enemy
	return target


func _teleport_behind_lightning_target(target_position: Vector3, beam_direction: Vector2) -> bool:
	var body_shape := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if body_shape == null or body_shape.shape == null or get_world_3d() == null:
		return false
	var flat_direction := Vector3(beam_direction.x, 0.0, beam_direction.y).normalized()
	var space := get_world_3d().direct_space_state
	for distance in [2.4, 2.0, 1.7, 1.4]:
		var candidate_position := target_position + flat_direction * float(distance)
		if not _is_lightning_teleport_position_safe(candidate_position, body_shape, space):
			continue
		global_position = candidate_position
		velocity.x = 0.0
		velocity.z = 0.0
		change_direction(BaseCharacter.direction_from_input(Vector2(-flat_direction.x, -flat_direction.z)))
		return true
	return false


func _is_lightning_teleport_position_safe(candidate_position: Vector3, body_shape: CollisionShape3D, space: PhysicsDirectSpaceState3D) -> bool:
	var shape_query := PhysicsShapeQueryParameters3D.new()
	shape_query.shape = body_shape.shape
	shape_query.transform = Transform3D(global_transform.basis, candidate_position) * body_shape.transform
	shape_query.collision_mask = collision_mask
	shape_query.exclude = [get_rid()]
	shape_query.margin = 0.05
	if not space.intersect_shape(shape_query, 1).is_empty():
		return false
	var floor_query := PhysicsRayQueryParameters3D.create(candidate_position + Vector3.UP * 1.2, candidate_position - Vector3.UP * 0.3, collision_mask)
	floor_query.exclude = [get_rid()]
	return not space.intersect_ray(floor_query).is_empty()


func _fire_rage_sequence(damage: float, aim: Vector3) -> void:
	var radius := 3.5 + float(GameManager.skill_allocations.get("evo_fire_inferno", 0))
	for tick in 3:
		BattleFX.play_pvfx(self, "fire/lava-burst", global_position + Vector3.UP * 0.55, radius, Color("fff3df"))
		_damage_enemies_in_shape(global_position, aim, "circle", radius, 0.0, 360.0, damage)
		if tick < 2:
			await get_tree().create_timer(1.0, false).timeout


func _apply_timed_buff(attack_bonus: float, speed_bonus: float, duration: float) -> void:
	_temp_attack_bonus += attack_bonus
	_temp_speed_bonus += speed_bonus
	if attack_bonus > 0:
		_track_hud_status("attack", duration)
	if speed_bonus > 0.0:
		_track_hud_status("speed", duration)
	_apply_skill_bonuses()
	get_tree().create_timer(duration, false).timeout.connect(func() -> void:
		if is_inside_tree():
			_temp_attack_bonus -= attack_bonus
			_temp_speed_bonus -= speed_bonus
			_apply_skill_bonuses())


## World geometry blocks attacks; enemy movement bodies do not block other targets.
func _attack_world_query(from: Vector3, to: Vector3, world_mask: int = -1) -> PhysicsRayQueryParameters3D:
	var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask if world_mask < 0 else world_mask)
	var exclusions: Array[RID] = [get_rid()]
	for body: Node in get_tree().get_nodes_in_group("enemies"):
		if body is CollisionObject3D:
			exclusions.append(body.get_rid())
	query.exclude = exclusions
	query.hit_from_inside = true
	return query


func attack_obstruction(from: Vector3, to: Vector3, world_mask: int = -1) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(_attack_world_query(from, to, world_mask))


func attack_path_clear(from: Vector3, to: Vector3, world_mask: int = -1) -> bool:
	return attack_obstruction(from, to, world_mask).is_empty()


## Keep the authored dash through enemies while sweeping the Player body against the world.
func _move_wind_skill_dash(motion: Vector3) -> void:
	var body := get_node("CollisionShape3D") as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body.shape
	query.transform = body.global_transform
	query.motion = motion
	query.collision_mask = collision_mask
	query.exclude = _attack_world_query(global_position, global_position + motion).exclude
	var fraction := get_world_3d().direct_space_state.cast_motion(query)[0]
	global_position += motion * fraction


func _damage_enemies_in_shape(center: Vector3, aim: Vector3, shape: String, reach: float, width: float, half_angle: float, damage: float, freeze_duration: float = 0.0, slow_duration: float = 0.0, bonus_vs_frozen: int = 0, burn_duration: float = 0.0, burn_damage: float = 0.0, freeze_status_id: String = "frozen", kill_state: Variant = null) -> int:
	if freeze_duration > 0.0:
		freeze_duration += elemental_status_duration_bonus(true)
	if slow_duration > 0.0:
		slow_duration += elemental_status_duration_bonus(true)
	if burn_duration > 0.0 and burn_damage <= 0.0:
		burn_damage = EnemyCharacter.BURN_DAMAGE
	var aim_2d := Vector2(aim.x, aim.z).normalized()
	if aim_2d.length_squared() < 0.001:
		aim_2d = Vector2(forward().x, forward().z).normalized()
	var right_2d := Vector2(aim_2d.y, -aim_2d.x)
	var hit_count := 0
	for candidate: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not (candidate is EnemyCharacter):
			continue
		var enemy := candidate as EnemyCharacter
		var offset_3d := enemy.global_position - center
		if absf(offset_3d.y) > 2.5:
			continue
		var offset := Vector2(offset_3d.x, offset_3d.z)
		var distance := offset.length()
		var forward_distance := offset.dot(aim_2d)
		var lateral_distance := absf(offset.dot(right_2d))
		var hits := false
		match shape:
			"circle":
				hits = distance <= reach
			"global":
				hits = true
			"box", "line":
				hits = forward_distance >= 0.0 and forward_distance <= reach and lateral_distance <= width * 0.5
			"cone":
				hits = distance <= reach and (distance <= 0.001 or offset.normalized().dot(aim_2d) >= cos(deg_to_rad(half_angle)))
		if not hits or enemy.health <= 0.0:
			continue
		# Global ultimates intentionally reach the whole area; all local shapes need a clear path.
		if shape != "global" and not attack_path_clear(center + Vector3.UP * 0.75, enemy.global_position + Vector3.UP * 0.75):
			continue
		var hurt_area := enemy.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
		if hurt_area != null:
			var health_before_hit: float = enemy.health
			var impact_direction := offset_3d.normalized()
			if impact_direction.length_squared() < 0.001:
				impact_direction = Vector3(aim_2d.x, 0.0, aim_2d.y)
			var final_damage := damage + _consume_combo(enemy, damage)
			if bonus_vs_frozen > 0 and enemy.is_skill_frozen():
				final_damage += bonus_vs_frozen
			hurt_area.take_damage(impact_direction, final_damage, self)
			if enemy.health < health_before_hit:
				BattleFX.hold_impact_pose(enemy, 0.06)
			if health_before_hit > 0.0 and enemy.health <= 0.0:
				if kill_state is Dictionary:
					kill_state["any"] = true
			if not _wind_ultimate_active:
				_gain_rage(12.5)
			_try_blood_charm_heal()
			var stage := get_tree().current_scene as Node3D
			if shape == "global" and freeze_status_id == "electrified":
				BattleFX.storm_bolt(self, enemy.global_position)
			elif shape == "global":
				BattleFX.skill_hit(self, enemy.global_position, "ice", impact_direction)
			elif stage != null:
				BattleFX.impact(stage, enemy.global_position + Vector3.UP * 0.55, GameManager.weapon_form, impact_direction)
			hit_count += 1
		if freeze_duration > 0.0:
			enemy.apply_skill_freeze(freeze_duration)
			BattleFX.enemy_status(enemy, freeze_status_id, freeze_duration)
		if slow_duration > 0.0:
			enemy.apply_skill_slow(slow_duration, 0.5)
			BattleFX.enemy_status(enemy, "slowed", slow_duration)
		if burn_duration > 0.0:
			enemy.apply_skill_burn(self, burn_damage, burn_duration, 1.0, burn_duration > EnemyCharacter.BURN_DURATION)
			BattleFX.enemy_status(enemy, "burning", burn_duration)
	return hit_count


func _is_ultimate_ready(skill_id: String) -> bool:
	if skill_id == "ultimate_fire_2" and (health <= max_health * 0.1 or _fire_god_remaining > 0.0):
		return false
	return stamina >= STAMINA_ULTIMATE_COST and _ultimate_cooldown_remaining <= 0.0 and GameManager.unlocked_skills.has(skill_id)


func _start_ultimate_cinematic(skill_id: String) -> bool:
	if stamina_exhausted or _ultimate_cinematic_running or get_tree().paused:
		return false
	var camera := get_viewport().get_camera_3d()
	var scene := get_tree().current_scene
	if camera == null or scene == null:
		return false
	_refresh_skill_aim_point()
	_ultimate_aim_point = _skill_aim_point
	_ultimate_aim_point_valid = true
	var cinematic = ULTIMATE_CINEMATIC_SCRIPT.new()
	cinematic.process_mode = Node.PROCESS_MODE_ALWAYS
	_ultimate_cinematic_running = true
	cinematic.connect("finished", _on_ultimate_cinematic_finished, CONNECT_ONE_SHOT)
	cinematic.connect("aborted", _on_ultimate_cinematic_aborted, CONNECT_ONE_SHOT)
	scene.add_child(cinematic)
	cinematic.call("begin", self, skill_id, camera)
	return true


func _on_ultimate_cinematic_finished(skill_id: String) -> void:
	_ultimate_cinematic_running = false
	if is_inside_tree():
		if _ultimate_aim_point_valid:
			_skill_aim_point = _ultimate_aim_point
			_cast_aim_point_valid = true
		cast_ultimate(skill_id)
		clear_skill_cast_aim()
	_ultimate_aim_point_valid = false


func _on_ultimate_cinematic_aborted() -> void:
	_ultimate_cinematic_running = false
	_ultimate_aim_point_valid = false


func begin_ultimate_cinematic_pose() -> Dictionary:
	_cancel_skill_aim()
	var saved_pose := {
		"direction": direction,
		"next_direction": _next_direction,
		"animation": anim_player.current_animation,
		"animation_position": anim_player.current_animation_position,
		"animation_active": anim_player.is_animation_active(),
		"animation_playing": anim_player.is_playing(),
		"sprite_frame": sprite.frame,
		"sprite_flip_h": sprite.flip_h,
	}
	direction = "down"
	_next_direction = "down"
	_apply_direction()
	if anim_player.has_animation("idle_down"):
		anim_player.play("idle_down")
		anim_player.seek(0.0, true)
	_place_ultimate_weapon_in_hand()
	return saved_pose


func restore_ultimate_cinematic_pose(saved_pose: Dictionary) -> void:
	if saved_pose.is_empty():
		return
	direction = str(saved_pose.get("direction", "down"))
	_next_direction = str(saved_pose.get("next_direction", direction))
	_apply_direction()
	var saved_animation := StringName(saved_pose.get("animation", ""))
	var was_active := bool(saved_pose.get("animation_active", false))
	var was_playing := bool(saved_pose.get("animation_playing", false))
	if was_active and saved_animation != &"" and anim_player.has_animation(saved_animation):
		anim_player.play(saved_animation)
		anim_player.seek(float(saved_pose.get("animation_position", 0.0)), true)
		if not was_playing:
			anim_player.pause()
	else:
		if anim_player.is_animation_active():
			anim_player.stop()
		sprite.frame = int(saved_pose.get("sprite_frame", sprite.frame))
		sprite.flip_h = bool(saved_pose.get("sprite_flip_h", sprite.flip_h))
	$Direction/Blade.clear_temporary_position()


func _place_ultimate_weapon_in_hand() -> void:
	$Direction/Blade.update_held_pose()


func cast_ultimate(skill_id_override: String = "") -> bool:
	if stamina_exhausted:
		return false
	var skill_id: String = skill_id_override if skill_id_override != "" else GameManager.selected_ultimate_skill
	if skill_id == "ultimate_lightning_1" and _lightning_storm_active:
		return false
	if not _is_ultimate_ready(skill_id):
		return false
	if skill_id == "ultimate_fire_2" and (_fire_god_remaining > 0.0 or health <= max_health * 0.1):
		return false
	if not _cast_aim_point_valid:
		_refresh_skill_aim_point()
	if skill_id == "ultimate_wind_2":
		if _wind_ultimate_active or fsm == null or not fsm.states.has("windultimate"):
			return false
		BattleFX.play_skill_sound(self, skill_id)
		_start_ultimate_presentation(skill_id, WIND_ULTIMATE_DURATION)
		try_spend_stamina(STAMINA_ULTIMATE_COST)
		rage = 0.0
		_ultimate_cooldown_remaining = get_ultimate_cooldown_duration(skill_id)
		rage_changed.emit(rage, MAX_RAGE)
		_start_wind_ultimate()
		return true
	var aim := get_skill_aim_direction()
	BattleFX.play_skill_sound(self, skill_id)
	_start_ultimate_presentation(skill_id, _ultimate_presentation_duration(skill_id))
	var radius := 18.0 if skill_id in ["ultimate_ice_2", "ultimate_lightning_2"] else 7.0
	if skill_id == "ultimate_fire_2":
		radius += float(GameManager.skill_allocations.get("evo_fire_inferno", 0))
	var damage := scaled_skill_damage(skill_attack_power() * (4 if radius < 10.0 else 2))
	var vfx_position := global_position + Vector3.UP * 0.6
	if skill_id == "ultimate_wind_1":
		BattleFX.ultimate_impact(self, "wind/wind-gust", vfx_position, 5.8, Color("d2fff9"), aim)
		BattleFX.ultimate_impact(self, "impacts/shockwave-ring", vfx_position, 7.0, Color("c0fff5"))
		for angle_index in 8:
			var angle := TAU * float(angle_index) / 8.0
			var radial := Vector3(cos(angle), 0.0, sin(angle))
			BattleFX.slash(self, global_position + Vector3.UP * 0.75 + radial * 3.5, "wind", radial, 1.1)
	elif skill_id == "ultimate_fire_1":
		_apply_timed_buff(2, 0.0, 5.0)
		BattleFX.ultimate_impact(self, "fire/fire-pillar", global_position + Vector3.UP * 0.45, 3.8, Color("fff5e4"))
		BattleFX.ultimate_impact(self, "explosions/fire-nova", vfx_position, 5.8, Color("fff3df"))
		BattleFX.slash(self, skill_effect_position(aim, 0.65, 0.8), "fire", aim, 0.8)
	elif skill_id == "ultimate_fire_2":
		_start_fire_god()
	elif skill_id == "ultimate_ice_1":
		BattleFX.shield(self, global_position, "ice", 2.0, 1.0)
	elif skill_id == "ultimate_lightning_1":
		BattleFX.ultimate_impact(self, "lightning/static-burst", vfx_position, 5.2, Color("fff2a8"))
	elif skill_id == "ultimate_lightning_2":
		BattleFX.elemental_wave(self, global_position, "lightning", 4.8)
	else:
		BattleFX.elemental_wave(self, global_position, "ice", 6.5)
		BattleFX.slash(self, vfx_position + Vector3.UP * 0.2, "ice", aim, 1.1)
	if skill_id == "ultimate_wind_1":
		movement_speed *= 1.5
		_track_hud_status("speed", 4.0)
		get_tree().create_timer(4.0, false).timeout.connect(func() -> void:
			if is_inside_tree():
				_apply_skill_bonuses())
	if skill_id == "ultimate_ice_1":
		_ice_pillar_pulses.call_deferred(damage)
	elif skill_id == "ultimate_lightning_1":
		pass # Finite periodic damage starts after the rage/cooldown transaction below.
	elif skill_id != "ultimate_fire_2":
		var ultimate_shape := "global" if skill_id in ["ultimate_ice_2", "ultimate_lightning_2"] else "circle"
		var upgraded := GameManager.is_skill_upgraded(skill_id)
		if upgraded:
			damage *= 1.5
		var ultimate_freeze := (2.0 if upgraded else 1.0) if skill_id in ["ultimate_ice_2", "ultimate_lightning_2"] else (0.8 if skill_id == "ultimate_lightning_1" else 0.0)
		var ultimate_burn := EnemyCharacter.BURN_DURATION if skill_id.begins_with("ultimate_fire_") else 0.0
		var ultimate_freeze_status := "electrified" if skill_id.begins_with("ultimate_lightning") else "frozen"
		_damage_enemies_in_shape(global_position, aim, ultimate_shape, radius, 0.0, 360.0, damage, ultimate_freeze, 0.0, 0.0, ultimate_burn, EnemyCharacter.BURN_DAMAGE, ultimate_freeze_status)
	try_spend_stamina(STAMINA_ULTIMATE_COST)
	rage = 0.0
	_ultimate_cooldown_remaining = get_ultimate_cooldown_duration(skill_id)
	rage_changed.emit(rage, MAX_RAGE)
	if skill_id == "ultimate_lightning_1":
		_start_lightning_storm(damage)
	return true


func fire_god_damage_multiplier() -> float:
	return (1.75 if _fire_god_empowered else 1.5) if _fire_god_remaining > 0.0 else 1.0


func _start_fire_god() -> void:
	_fire_god_empowered = GameManager.is_skill_upgraded("ultimate_fire_2")
	_fire_god_remaining = FIRE_GOD_DURATION
	_fire_god_visual = FIRE_GOD_STAND.new()
	_fire_god_visual.name = "FireGodStand"
	add_child(_fire_god_visual)


func _update_fire_god(delta: float) -> void:
	if _fire_god_remaining <= 0.0:
		return
	_fire_god_remaining = maxf(0.0, _fire_god_remaining - delta)
	if _fire_god_remaining <= 0.0 or health <= 0.0 or GameManager.weapon_form != "fire" or not GameManager.unlocked_skills.has("ultimate_fire_2"):
		_finish_fire_god()


func begin_fire_god_swing() -> float:
	# Called once by the melee state for each swing, including a miss.
	_update_fire_god(0.0)
	var multiplier := fire_god_damage_multiplier()
	if _fire_god_remaining <= 0.0:
		return multiplier
	var aim := get_melee_attack_direction()
	var echo_damage := scaled_skill_damage(skill_attack_power(), "fire") * (1.0 if _fire_god_empowered else 0.75)
	if is_instance_valid(_fire_god_visual):
		_fire_god_visual.punch(aim)
	BattleFX._spawn_pixelfx(self, "fire/fire-god-impact", skill_effect_position(aim, 1.25, 0.75), "fire", aim, 1.0)
	_damage_enemies_in_shape(global_position, aim, "cone", 4.0 if _fire_god_empowered else 3.0, 0.0, 50.0 if _fire_god_empowered else 40.0, echo_damage, 0.0, 0.0, 0, EnemyCharacter.BURN_DURATION, EnemyCharacter.BURN_DAMAGE)
	# Only the swing cost stops at 10%. Never heal damage taken below that threshold.
	var fee_floor := max_health * 0.1
	if health > fee_floor:
		health = maxf(fee_floor, health - max_health * 0.05)
	return multiplier


func _finish_fire_god() -> void:
	var was_active := _fire_god_remaining > 0.0 or is_instance_valid(_fire_god_visual)
	_fire_god_remaining = 0.0
	_fire_god_empowered = false
	if is_instance_valid(_fire_god_visual):
		_fire_god_visual.queue_free()
	_fire_god_visual = null
	if was_active:
		_finish_ultimate_presentation()


func _start_lightning_storm(total_damage: float) -> void:
	_lightning_storm_active = true
	_lightning_storm_elapsed = 0.0
	_lightning_storm_tick = 0
	_lightning_storm_total_damage = total_damage
	_lightning_storm_contacts.clear()
	_update_lightning_storm(0.0)

func _update_lightning_storm(delta: float) -> void:
	if not _lightning_storm_active:
		return
	if health <= 0.0 or is_talking or not is_inside_tree():
		_lightning_storm_active = false
		_lightning_storm_contacts.clear()
		return
	_lightning_storm_elapsed = minf(LIGHTNING_STORM_DURATION, _lightning_storm_elapsed + delta)
	while _lightning_storm_tick < LIGHTNING_STORM_TICKS and _lightning_storm_elapsed + 0.00001 >= float(_lightning_storm_tick) * LIGHTNING_STORM_INTERVAL:
		_apply_lightning_storm_pulse()
		_lightning_storm_tick += 1
	if _lightning_storm_elapsed >= LIGHTNING_STORM_DURATION:
		_lightning_storm_active = false
		_lightning_storm_contacts.clear()

func _apply_lightning_storm_pulse() -> void:
	var damage := float(_lightning_storm_total_damage) / float(LIGHTNING_STORM_TICKS)
	for candidate: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := candidate as EnemyCharacter
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health <= 0.0 or not enemy.is_visible_in_tree() or bool(enemy.get_meta("mentor_fog_hidden", false)):
			continue
		var offset := enemy.global_position - global_position
		if absf(offset.y) > 2.5 or Vector2(offset.x, offset.z).length() > LIGHTNING_STORM_RADIUS:
			continue
		if not attack_path_clear(global_position + Vector3.UP * 0.75, enemy.global_position + Vector3.UP * 0.75):
			continue
		var id := enemy.get_instance_id()
		var first := not _lightning_storm_contacts.has(id)
		var bonus := _consume_combo(enemy, _lightning_storm_total_damage) if first else 0
		var direction := Vector3(offset.x, 0.0, offset.z).normalized()
		if not enemy.apply_periodic_skill_hit(self, direction, damage + float(bonus)):
			continue
		_lightning_storm_contacts[id] = true
		if first:
			enemy.apply_skill_freeze(0.8 + elemental_status_duration_bonus(true))
			_try_blood_charm_heal()
		BattleFX.enemy_status(enemy, "electrified", LIGHTNING_STORM_INTERVAL + 0.05)
		BattleFX.impact(self, enemy.global_position + Vector3.UP * 0.55, "lightning", direction, 0.5)

func _ultimate_presentation_duration(skill_id: String) -> float:
	match skill_id:
		"ultimate_wind_1": return 1.4
		"ultimate_fire_2": return FIRE_GOD_DURATION
		"ultimate_fire_1", "ultimate_ice_2": return 2.4
		"ultimate_ice_1": return 2.0
		"ultimate_lightning_1": return LIGHTNING_STORM_DURATION
		"ultimate_lightning_2": return 0.9
	return 1.2


func _start_ultimate_presentation(skill_id: String, duration: float) -> void:
	_finish_ultimate_presentation()
	BattleFX.camera_impulse(self, 0.165, 0.275)
	BattleFX.combat_vibration(42)
	_ultimate_visual_remaining = maxf(duration, 0.1)
	_ultimate_visual_elapsed = 0.0
	var element_color := _ultimate_element_color(skill_id)
	var scene := get_tree().current_scene
	if scene != null:
		_ultimate_visual_layer = CanvasLayer.new()
		_ultimate_visual_layer.name = "UltimateElementGlow"
		_ultimate_visual_layer.layer = 23
		scene.add_child(_ultimate_visual_layer)
		var screen_rect := ColorRect.new()
		screen_rect.name = "ScreenGlow"
		screen_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ultimate_screen_material = ShaderMaterial.new()
		_ultimate_screen_material.shader = ULTIMATE_SCREEN_GLOW_SHADER
		_ultimate_screen_material.set_shader_parameter("element_color", element_color)
		_ultimate_screen_material.set_shader_parameter("strength", 0.0)
		screen_rect.material = _ultimate_screen_material
		_ultimate_visual_layer.add_child(screen_rect)
	if is_instance_valid(sprite):
		_ultimate_previous_material_overlay = sprite.material_overlay
		_ultimate_neon_material = ShaderMaterial.new()
		_ultimate_neon_material.shader = ULTIMATE_NEON_SHADER
		_ultimate_neon_material.set_shader_parameter("sprite_texture", sprite.texture)
		_ultimate_neon_material.set_shader_parameter("element_color", element_color)
		_ultimate_neon_material.set_shader_parameter("intensity", 0.0)
		sprite.material_overlay = _ultimate_neon_material
		_update_ultimate_neon_frame_region()


func _update_ultimate_neon_frame_region() -> void:
	if not is_instance_valid(sprite) or _ultimate_neon_material == null:
		return
	_ultimate_neon_material.set_shader_parameter("sprite_texture", sprite.texture)
	var columns := maxi(sprite.hframes, 1)
	var rows := maxi(sprite.vframes, 1)
	var frame_index := clampi(sprite.frame, 0, columns * rows - 1)
	var frame_width := 1.0 / float(columns)
	var frame_height := 1.0 / float(rows)
	var frame_column := frame_index % columns
	var frame_row := floori(float(frame_index) / float(columns))
	var frame_rect := Vector4(float(frame_column) * frame_width, float(frame_row) * frame_height, frame_width, frame_height)
	_ultimate_neon_material.set_shader_parameter("frame_uv_rect", frame_rect)


func _finish_ultimate_presentation() -> void:
	if is_instance_valid($Direction/Blade):
		$Direction/Blade.clear_temporary_position()
	_ultimate_visual_elapsed = 0.0
	_ultimate_visual_remaining = 0.0
	if _ultimate_neon_material != null:
		_ultimate_neon_material.set_shader_parameter("intensity", 0.0)
	if is_instance_valid(sprite) and sprite.material_overlay == _ultimate_neon_material:
		sprite.material_overlay = _ultimate_previous_material_overlay
	_ultimate_previous_material_overlay = null
	_ultimate_neon_material = null
	_ultimate_screen_material = null
	if is_instance_valid(_ultimate_visual_layer):
		_ultimate_visual_layer.queue_free()
	_ultimate_visual_layer = null


func _ultimate_element_color(skill_id: String) -> Color:
	match skill_id.get_slice("_", 1):
		"fire": return Color("ff6549")
		"ice": return Color("64dfff")
		"lightning": return Color("fff068")
		_: return Color("67ffe5")


func _start_wind_ultimate() -> void:
	_wind_ultimate_active = true
	_wind_ultimate_elapsed = 0.0
	_wind_ultimate_pulse_timer = 0.0
	_wind_ultimate_trail_timer = 0.0
	_wind_ultimate_target = _find_nearest_wind_ultimate_target()
	_wind_ultimate_center = global_position
	if _wind_ultimate_target != null:
		_wind_ultimate_center.x = _wind_ultimate_target.global_position.x
		_wind_ultimate_center.z = _wind_ultimate_target.global_position.z
	var radial := global_position - _wind_ultimate_center
	radial.y = 0.0
	if _wind_ultimate_target != null:
		_wind_ultimate_radius = clampf(radial.length(), 1.7, 2.6)
	else:
		_wind_ultimate_radius = 2.2
	if radial.length_squared() < 0.001:
		radial = forward()
	_wind_ultimate_start_angle = atan2(radial.z, radial.x)
	is_invulnerable = true
	invincible = true
	if blade != null:
		suppress_blade(true)
		_wind_ultimate_blade_suppressed = true
	fsm.change_state(fsm.states.get("windultimate") as FSMState)


func _find_nearest_wind_ultimate_target() -> EnemyCharacter:
	var nearest: EnemyCharacter = null
	var nearest_distance_squared := INF
	for candidate: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not (candidate is EnemyCharacter):
			continue
		var enemy := candidate as EnemyCharacter
		if enemy.health <= 0:
			continue
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		if offset.length_squared() >= 64.0:
			continue # Preserve the existing 8 m eligibility range.
		var to_pointer := enemy.global_position - _skill_aim_point
		to_pointer.y = 0.0
		var distance_squared := to_pointer.length_squared()
		if distance_squared < nearest_distance_squared:
			nearest = enemy
			nearest_distance_squared = distance_squared
	return nearest


func _enter_wind_ultimate_state() -> void:
	if not _wind_ultimate_active:
		return
	var tangent := _wind_ultimate_tangent(_wind_ultimate_start_angle)
	BattleFX.cast_aura(self, "wind", WIND_ULTIMATE_DURATION, true)
	BattleFX.dash_trail_start(self, tangent)
	_apply_wind_ultimate_pulse(tangent)


func _update_wind_ultimate(delta: float) -> void:
	if not _wind_ultimate_active:
		return
	_wind_ultimate_elapsed += delta
	if is_instance_valid(_wind_ultimate_target) and _wind_ultimate_target.health > 0:
		_wind_ultimate_center.x = _wind_ultimate_target.global_position.x
		_wind_ultimate_center.z = _wind_ultimate_target.global_position.z
	else:
		_wind_ultimate_target = null
	var progress := clampf(_wind_ultimate_elapsed / WIND_ULTIMATE_DURATION, 0.0, 1.0)
	var angle := _wind_ultimate_start_angle + TAU * WIND_ULTIMATE_ROTATIONS * progress
	var target_position := _wind_ultimate_center + Vector3(cos(angle), 0.0, sin(angle)) * _wind_ultimate_radius
	var dash_vector := target_position - global_position
	dash_vector.y = 0.0
	var dash_velocity := dash_vector / maxf(delta, 0.0001)
	if dash_velocity.length() > WIND_ULTIMATE_DASH_SPEED:
		dash_velocity = dash_velocity.normalized() * WIND_ULTIMATE_DASH_SPEED
	velocity.x = dash_velocity.x
	velocity.z = dash_velocity.z
	velocity.y = 0.0
	var tangent := _wind_ultimate_tangent(angle)
	if tangent.length_squared() > 0.001:
		change_direction(BaseCharacter.direction_from_input(Vector2(tangent.x, tangent.z)))
	if anim_player.has_animation("dash_%s" % direction):
		change_animation("dash")
	else:
		change_animation("run")
	_wind_ultimate_pulse_timer -= delta
	if _wind_ultimate_pulse_timer <= 0.0:
		_wind_ultimate_pulse_timer = WIND_ULTIMATE_PULSE_INTERVAL
		_apply_wind_ultimate_pulse(tangent)
	_wind_ultimate_trail_timer += delta
	if _wind_ultimate_trail_timer >= WIND_ULTIMATE_TRAIL_INTERVAL:
		_wind_ultimate_trail_timer = 0.0
		BattleFX.dash_trail_afterimage(self, tangent)
	if _wind_ultimate_elapsed >= WIND_ULTIMATE_DURATION:
		fsm.change_state(fsm.states.idle)


func _wind_ultimate_tangent(angle: float) -> Vector3:
	return Vector3(-sin(angle), 0.0, cos(angle))


func _apply_wind_ultimate_pulse(tangent: Vector3) -> void:
	var damage := scaled_skill_damage(maxf(1.0, skill_attack_power()), "wind")
	var upgraded := GameManager.is_skill_upgraded("ultimate_wind_2")
	if upgraded:
		damage *= 1.5
	BattleFX.slash(self, global_position + Vector3.UP * 0.82, "wind", tangent, 0.95)
	_damage_enemies_in_shape(global_position, tangent, "circle", 4.2 if upgraded else WIND_ULTIMATE_DAMAGE_RADIUS, 0.0, 360.0, damage, 0.0, WIND_ULTIMATE_SLOW_DURATION)


func _finish_wind_ultimate() -> void:
	if not _wind_ultimate_active:
		return
	_wind_ultimate_active = false
	_finish_ultimate_presentation()
	is_invulnerable = false
	invincible = false
	stop_horizontal()
	if _wind_ultimate_blade_suppressed:
		suppress_blade(false)
		_wind_ultimate_blade_suppressed = false
	var vortex := get_node_or_null("WindVortex")
	if vortex:
		vortex.queue_free()
	BattleFX.elemental_wave(self, global_position, "wind", 4.8)
	var cooldowns_cleared := false
	for slot in range(1, 5):
		var skill_id := "active_wind_%d" % slot
		if not GameManager.unlocked_skills.has(skill_id):
			continue
		_active_skill_cooldowns.erase(skill_id)
		cooldowns_cleared = true
	if cooldowns_cleared:
		active_skill_slot_changed.emit(selected_active_slot, get_selected_active_skill_id())


func _ice_pillar_pulses(damage: float) -> void:
	for pulse in 3:
		if not is_inside_tree():
			return
		BattleFX.shield(self, global_position, "ice", 0.7, 1.0)
		_damage_enemies_in_shape(global_position, Vector3.ZERO, "circle", 4.0, 0.0, 360.0, damage, 0.5)
		if pulse < 2:
			await get_tree().create_timer(0.7, false).timeout


## Every state of the fox can take damage, so this calls straight into the current state; whichever
## state doesn't want to lose health (Dead) overrides take_damage().
func _on_hurt_area_3d_hurt(hit_direction: Vector3, damage: float) -> void:
	print("Nhan sat thuong")
	if is_invulnerable or _brimstone_grace_remaining > 0.0:
		return
	if ice_shield > 0:
		BattleFX.play_skill_sound(self, "player_hit")
		ice_shield = 0
		_ice_shield_generation += 1
		_hud_status_time_remaining.erase("shield")
		if is_instance_valid(_ice_shield_visual):
			_ice_shield_visual.queue_free()
		_ice_shield_visual = null
		return
	hit_direction.y = 0.0
	if hit_direction.length_squared() < 0.0001:
		var source: Node3D = $Direction/HurtArea3D.attacker
		if is_instance_valid(source):
			hit_direction = global_position - source.global_position
			hit_direction.y = 0.0
	hurt_push_direction = hit_direction.normalized()
	fsm.current_state.take_damage(damage)


func uses_offhand(_slot: int = 1) -> bool:
	# Retired equipment is retained only for old-save compatibility.
	return false

func cast_offhand() -> bool:
	if not uses_offhand(selected_active_slot):
		return false
	var projectile := OFFHAND_PROJECTILE.new()
	projectile.definition = GameManager.inventory.id_for_slot("offhand")
	if projectile.definition.begins_with("bow"):
		projectile.speed = 25.2
		projectile.max_distance = 10.0
	projectile.elemental_form = GameManager.weapon_form
	projectile.thrower = self
	projectile.damage = scaled_skill_damage(skill_attack_power() + projectile_bonus(GameManager.weapon_form))
	var rolled_damage := roll_weapon_damage(projectile.damage, "offhand")
	projectile.is_critical = rolled_damage > projectile.damage
	projectile.damage = rolled_damage
	var origin := weapon_cast_origin()
	var projectile_aim := get_projectile_aim_direction(origin)
	if projectile.definition.begins_with("bow"):
		# Bows fire a level, straight shot across the ground plane. A floor hit on
		# the camera ray must not pull the arrow sharply down as it leaves the bow.
		projectile_aim.y = 0.0
		if projectile_aim.length_squared() < 0.01:
			projectile_aim = get_skill_aim_direction()
	projectile.direction = projectile_aim.normalized()
	var muzzle := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, origin, collision_mask)
	var exclusions: Array[RID] = [get_rid()]
	for enemy_body: Node in get_tree().get_nodes_in_group("enemies"):
		if enemy_body is CollisionObject3D:
			exclusions.append(enemy_body.get_rid())
	muzzle.exclude = exclusions
	if not get_world_3d().direct_space_state.intersect_ray(muzzle).is_empty():
		projectile.free()
		return true
	get_parent().add_child(projectile)
	projectile.global_position = origin
	return true


func _refresh_equipment_art() -> void:
	if blade == null:
		return
	var blade_sprite := blade.get_node_or_null("Sprite3D") as Sprite3D
	if blade_sprite == null:
		return
	var id := GameManager.inventory.id_for_slot("main")
	has_weapon = id != ""
	var weapon_tex := GameManager.inventory.texture_for_slot("main")
	blade_sprite.texture = weapon_tex if weapon_tex != null else _original_blade_texture
	blade_sprite.pixel_size = ITEM_CATALOG.weapon_pixel_size(id, GameManager.inventory.weapon_evolution_tier) if weapon_tex != null else _original_blade_pixel_size

func projectile_bonus(form: String) -> float:
	return (0.2 if form == "wind" else 0.3) * GameManager.passive_rank(form, "focus")


func melee_crit_chance() -> float:
	var native := float(GameManager.inventory.definition_for_slot("main").get("crit", 0.0))
	return minf(0.35, native + 0.04 * GameManager.passive_rank("lightning", "crit"))


func on_melee_critical(position_hit: Vector3) -> void:
	BattleFX.critical_hit(self, position_hit)
	var rank := GameManager.passive_rank("lightning", "surge")
	if rank <= 0 or _surge_lock > 0.0:
		return
	for id in GameManager.active_skill_loadout():
		if id != "" and _active_skill_cooldowns.get(id, 0.0) > 0.0:
			_active_skill_cooldowns[id] = maxf(0.0, float(_active_skill_cooldowns[id]) - 0.2 * rank)
			_surge_lock = 2.0


func roll_weapon_damage(base: float, slot: String = "main") -> float:
	var chance := float(GameManager.inventory.definition_for_slot(slot).get("crit", 0.0))
	return base * 2 if randf() < chance else base

func _weapon_hit_effect(area: Area3D, slot: String) -> void:
	var enemy := _get_enemy_from_hurt_area(area)
	if enemy == null:
		return
	if slot == "main" and GameManager.inventory.definition_for_slot("main").get("kind", "") == "axe":
		var push := enemy.global_position - global_position
		push.y = 0.0
		if push.length_squared() > 0.001:
			push = push.normalized() * 4.0
			enemy.velocity.x += push.x
			enemy.velocity.z += push.z

# Apply half the weapon bonus (including evolution) before skill multipliers.
# Character ranks, buffs, charms and resonance retain their full contribution.
func skill_attack_power() -> float:
	var weapon_bonus := float(GameManager.inventory.definition_for_slot("main").get("bonus", 0.0))
	return attack_damage - 0.5 * weapon_bonus


func scaled_skill_damage(base: float, form: String = "") -> float:
	if form == "":
		form = GameManager.weapon_form
	if form == "":
		return base
	var bonus := float(GameManager.inventory.definition_for_slot("charm").get("skill_damage_bonus", 0.0))
	var main_weapon: Dictionary = GameManager.inventory.definition_for_slot("main")
	if main_weapon.get("resonance", "") == form:
		bonus += ITEM_CATALOG.RESONANCE_BONUS
	return maxf(1.0, base + bonus) * fire_god_damage_multiplier()

func elemental_status_duration_bonus(include_control: bool = false) -> float:
	var bonus := 0.0
	if include_control:
		bonus += float(GameManager.inventory.definition_for_slot("charm").get("control_duration_bonus", 0.0))
	return bonus


func begin_offhand_cast() -> void:
	if not uses_offhand(selected_active_slot):
		return
	var definition := GameManager.inventory.id_for_slot("offhand")
	if definition == "":
		return
	if not is_instance_valid(_offhand_cast_sprite):
		_offhand_cast_sprite = Sprite3D.new()
		_offhand_cast_sprite.name = "OffhandCastWeapon"
		_offhand_cast_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_offhand_cast_sprite.pixel_size = 0.009
		_offhand_cast_sprite.no_depth_test = false
		add_child(_offhand_cast_sprite)
	_offhand_cast_sprite.texture = ITEM_CATALOG.texture(definition)
	_offhand_cast_sprite.show()
	if not _offhand_cast_suppressed_blade:
		suppress_blade(true)
		_offhand_cast_suppressed_blade = true
	_update_offhand_cast_pose()

func _update_offhand_cast_pose() -> void:
	if not is_instance_valid(_offhand_cast_sprite) or not _offhand_cast_sprite.visible:
		return
	var camera := get_viewport().get_camera_3d()
	var side := camera.global_basis.x if camera != null else global_basis.x
	_offhand_cast_sprite.global_position = global_position + Vector3.UP * 0.9 + forward().normalized() * 0.3 + side * 0.45
	if camera != null:
		_offhand_cast_sprite.global_basis = camera.global_basis
	place_weapon_below_body(_offhand_cast_sprite)

func end_offhand_cast() -> void:
	if is_instance_valid(_offhand_cast_sprite):
		_offhand_cast_sprite.hide()
	if _offhand_cast_suppressed_blade:
		suppress_blade(false)
		_offhand_cast_suppressed_blade = false


func place_weapon_below_body(weapon_sprite: SpriteBase3D) -> void:
	# Keep the visible screen position while switching weapon occlusion with the
	# Player's camera-relative facing. The back-facing "up" pose covers the weapon.
	var depth_offset := 0.06 if _view_direction() == "up" else -0.06
	_place_sprite_at_body_depth(weapon_sprite, depth_offset, true)


func place_weapon_fx_behind_body(effect_sprite: SpriteBase3D) -> void:
	# Weapon attack FX remain behind Player at every facing; terrain still occludes them.
	_place_sprite_at_body_depth(effect_sprite, 0.06)


func _place_sprite_at_body_depth(sprite: SpriteBase3D, depth_offset: float, body_ordered: bool = false) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(sprite):
		return
	var body := get_node("Sprite3D") as Sprite3D
	var at := sprite.global_position
	var depth := (body.global_position - camera.global_position).dot(-camera.global_basis.z) + depth_offset
	if depth_offset < 0.0 and camera.get_parent() is CameraRig and camera.get_parent().view_mode == CameraRig.ViewMode.TOP_DOWN:
		# A front weapon already closer than the feet plane must stay at its native
		# height. Pushing it back along a steep Top-down ray buries it in the floor.
		var native_depth := (at - camera.global_position).dot(-camera.global_basis.z)
		depth = minf(depth, native_depth)
	var screen := camera.unproject_position(at)
	var ray_origin := camera.project_ray_origin(screen)
	var ray := camera.project_ray_normal(screen)
	var along := ray.dot(-camera.global_basis.z)
	if absf(along) < 0.001:
		return
	var origin_depth := (ray_origin - camera.global_position).dot(-camera.global_basis.z)
	sprite.global_position = ray_origin + ray * ((depth - origin_depth) / along)
	if body_ordered:
		sprite.no_depth_test = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		sprite.render_priority = 121 if depth_offset < 0.0 else 119
	else:
		sprite.no_depth_test = false


func get_melee_attack_direction() -> Vector3:
	var movement := get_camera_movement_input()
	var aim := movement.normalized() if movement.length() > 0.1 else forward().normalized()
	var controls := get_tree().get_first_node_in_group("mobile_controls") as Control
	var touch := controls != null and controls.is_visible_in_tree()
	if touch:
		if controls.has_method("get_attack_vector"):
			var stick: Vector2 = controls.call("get_attack_vector")
			if stick.length_squared() > 0.01:
				var active_camera := get_viewport().get_camera_3d()
				if active_camera != null and active_camera.get_parent() is CameraRig:
					return (active_camera.get_parent() as CameraRig).movement_vector(stick).normalized()
				return Vector3(stick.x, 0.0, stick.y).normalized()
	var auto_aim := bool(GameSettings.values.get("auto_aim_basic", true)) if GameSettings != null else true
	if not auto_aim and not touch:
		var mouse_pt := _get_mouse_ground_point()
		var to_mouse := mouse_pt - global_position
		to_mouse.y = 0.0
		if to_mouse.length_squared() > 0.01:
			return to_mouse.normalized()
		return aim
	# Auto-aim ON: movement priority, then nearest enemy within weapon range.
	var target: EnemyCharacter
	if not touch and movement.length() > 0.1:
		target = _find_melee_aim_target(aim, true)
	if target == null:
		target = _find_melee_aim_target(aim, false)
	if target != null:
		var offset := target.global_position - global_position
		offset.y = 0.0
		return offset.normalized()
	return aim


func _get_mouse_ground_point() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return global_position + forward().normalized() * 6.0
	var mouse := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mouse)
	if camera.get_parent() is CameraRig:
		from = (camera.get_parent() as CameraRig).project_aim_ray_origin(mouse)
	var ray := camera.project_ray_normal(mouse)
	var ground: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(from, ray)
	if ground is Vector3:
		return ground
	return global_position + forward().normalized() * 6.0


func get_basic_attack_target_point(max_range: float = 8.5) -> Vector3:
	var auto_aim := bool(GameSettings.values.get("auto_aim_basic", true)) if GameSettings != null else true
	var controls := get_tree().get_first_node_in_group("mobile_controls") as Control
	var touch := controls != null and controls.is_visible_in_tree()
	if not auto_aim and not touch:
		var pt := _get_mouse_ground_point()
		var delta := pt - global_position
		delta.y = 0.0
		if delta.length() > max_range:
			delta = delta.normalized() * max_range
		return global_position + delta
	var aim := get_melee_attack_direction()
	var target := _find_auto_aim_target(max_range, aim, true)
	if target == null:
		target = _find_auto_aim_target(max_range, aim, false)
	if target != null:
		return Vector3(target.global_position.x, global_position.y, target.global_position.z)
	return global_position + aim.normalized() * minf(max_range, 5.5)


func _find_melee_aim_target(aim: Vector3, directional: bool) -> EnemyCharacter:
	var equip: Dictionary = GameManager.inventory.definition_for_slot("main")
	var radius := clampf(float(equip.get("range", 8.5)) + 0.75, 5.0, 12.0)
	return _find_auto_aim_target(radius, aim, directional)


func _find_auto_aim_target(radius: float, aim: Vector3 = Vector3.ZERO, directional: bool = false) -> EnemyCharacter:
	var min_alignment := cos(deg_to_rad(25.0)) if directional else -1.0
	var best: EnemyCharacter
	var best_score := INF
	var sight: PhysicsRayQueryParameters3D
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyCharacter
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health <= 0 or not enemy.is_visible_in_tree() or bool(enemy.get_meta("mentor_fog_hidden", false)):
			continue
		if enemy.process_mode == Node.PROCESS_MODE_DISABLED and not time_core.can_target_frozen(enemy):
			continue
		if enemy.get_node_or_null("Direction/HurtArea3D") == null:
			continue
		var offset := enemy.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		var distance := offset.length()
		if distance < 0.05 or distance > radius:
			continue
		var alignment := aim.dot(offset / distance)
		if directional and alignment < min_alignment:
			continue
		# Match attack obstruction rules. Two enemies can blink onto the same pad.
		var point := enemy.global_position + Vector3.UP * 0.75
		if sight == null:
			sight = _attack_world_query(global_position + Vector3.UP * 0.75, point)
		else:
			sight.to = point
		if not get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
			continue
		# Automatic mode always selects the closest eligible enemy.
		var score := (1.0 - alignment) / (1.0 - min_alignment) * 2.0 + distance / radius if directional else distance
		if score < best_score:
			best_score = score
			best = enemy
	return best


func get_mouse_throw_target() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var point := global_position + forward().normalized() * 7.0
	if camera != null:
		var mouse := get_viewport().get_mouse_position()
		if camera.get_parent() is CameraRig:
			mouse = camera.get_parent().get_aim_screen_point()
		var from := camera.project_ray_origin(mouse)
		if camera.get_parent() is CameraRig:
			from = (camera.get_parent() as CameraRig).project_aim_ray_origin(mouse)
		var ray := camera.project_ray_normal(mouse)
		var ground: Variant = Plane(Vector3.UP, global_position.y).intersects_ray(from, ray)
		if ground is Vector3:
			point = ground
	# Resolve the floor from below ceiling height, rather than selecting a roof
	# between the camera and the mouse. Throw on the Player's current floor.
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.5, point + Vector3.DOWN * 3.0, collision_mask)
	query.exclude = [get_rid()]
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is CollisionObject3D:
			query.exclude = query.exclude + [enemy.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() and hit.normal.y > 0.5 else global_position


func can_start_ground_jump() -> bool:
	return false # Grounded combat; gravity and forced falling remain.


func jump() -> void:
	pass # Retired Player action; BaseCharacter/enemies are unchanged.
