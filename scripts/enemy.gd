class_name EnemyCharacter
extends BaseCharacter

signal fallback_hurt_finished

const DAMAGE_FLINCH_SECONDS := 0.20

var _fallback_hurt_running := false
var _fallback_previous_physics := true
var _fallback_animation_playing := false
## Boss attacks continue through ordinary hits; parry still explicitly interrupts.
var damage_stagger_enabled := true
## Opt-in; all other enemies keep their existing status behavior.
var status_effects_immune := false

const HEALTH_BAR_SCENE := preload("res://scenes/ui/enemy_health_bar.tscn")
const SKILL_POINT_SCENE := preload("res://levels/objects/experience_point/exp_point.tscn")
const GOLD_COIN_SCENE := preload("res://levels/objects/experience_point/gold_coin.tscn")
const BattleFX := preload("res://scenes/player/battle_vfx.gd")

@export var exp_point_drop := 1
@export var gold_drop := 0
var _exp_point_dropped := false
var _gold_dropped := false
var _feedback_health := 0.0
var _death_feedback_played := false
var projectile_speed_scale := 1.4
var _basic_damage_override := 0.0
const DAY_NIGHT_PROFILE := preload("res://scripts/day_night_enemy.gd")
const BOSS_CATALOG := preload("res://scripts/boss_catalog.gd")
const BASEMENT_MOB_BALANCE := preload("res://scripts/basement_mob_balance.gd")
const CASTLE_MOB_BALANCE := preload("res://scripts/castle_mob_balance.gd")
const REGULAR_HEALTH_SCALE := 1.2
const OTHER_REGULAR_MOBS := [
	"res://levels/level_1/space_castle/manta.tscn",
	"res://levels/level_1/orbit_art/gravity_mob.tscn",
	"res://scenes/enemies/crab/crab.tscn",
	"res://scenes/enemies/zone_crab/zone_crab.tscn",
	"res://scenes/enemies/mushroom/mushroom.tscn",
	"res://scenes/enemies/pelican/pelican.tscn",
	"res://scenes/enemies/starfish/starfish.tscn",
]
const MOB_DETECTION_SCALE := 1.35
const RANGED_DETECTION_SCALE := 1.5
const BOSS_DETECTION_SCALE := 1.75
const MAX_ENGAGED_MOBS := 4
const MOB_CHASE_DURATION := 3.5
const MOB_CHASE_REST := 0.35
const HEAVY_ATTACK_INTERVAL := 3.8
const HEAVY_ATTACK_ANIMATION := &"heavy_attack"
const ATTACK_PARRY_CUE_FRAMES := preload("res://assets/effects/pixelfx/impacts/parry-cue/parry-cue.tres")

## Common framework for every enemy. Every child node below is OPTIONAL — attach whichever an
## enemy needs: a stationary barrel doesn't need a RayCast, a crab doesn't need a detection area.
##
##   <Enemy> (EnemyCharacter)
##   └── Direction (Node3D)
##       ├── FrontRayCast3D      hit a wall yet?
##       ├── DownRayCast3D       still floor ahead?
##       ├── DetectPlayerArea3D  is the fox in range yet?
##       └── HurtArea3D          takes hits from the fox

# Two rays that check for walls and floor edges. They sit under Direction so they ROTATE
# automatically with the facing direction — the 2D version had to flip them by hand with scale.x,
# here that's not needed.
var front_ray_cast: RayCast3D
var down_ray_cast: RayCast3D

# Area that detects the fox
var detect_player_area: Area3D
var found_player: Node3D = null
var _combat_room: BasementRoom
var _combat_wave_spawner: RoomWaveSpawner
var _room_trigger: CollisionShape3D
var _room_awareness_remaining := 0.0
var _last_chase_frame := -2
var _chase_elapsed := 0.0
var _pursuit_path := PackedVector3Array()
var _pursuit_index := 1
var _pursuit_refresh := 0.0
var _pursuit_goal := Vector3.INF
## Capture before stage scaling so the day/night profile rounds the original HP.
var regular_base_health := 0.0
var _heavy_attack_enabled := false
var _heavy_attack_remaining := HEAVY_ATTACK_INTERVAL
var _heavy_attack_windup := false
var _heavy_tell: MeshInstance3D
var _heavy_contact := 0.0
var _heavy_attack_reach := 0.0
var _heavy_attack_direction := Vector3.ZERO
var _parry_cue: AnimatedSprite3D
var _parry_cue_attack := &""
var _parry_cue_impact_time := 0.0
var _skill_slow_base_speed := -1.0
var _skill_slow_factor := 1.0
var _skill_slow_remaining := 0.0
var _skill_freeze_until_msec := 0
var _skill_freeze_running := false
var _skill_stun_remaining := 0.0
var _skill_stun_running := false
var _stun_previous_physics := true
var _stun_animation_playing := false
const BURN_DAMAGE := 0.5
const BURN_DURATION := 1.0
var _skill_burn_remaining := 0.0
var _skill_burn_elapsed := 0.0
var _skill_burn_applying := false
var _skill_burn_damage := 0.0
var _skill_burn_source: Node3D = null
var _skill_burn_running := false


## Only ordinary strikes use the stage target. Heavy attacks, spells and
## boss patterns still read their authored, stage-scaled attack_damage.
func basic_attack_damage() -> float:
	return _basic_damage_override if _basic_damage_override > 0.0 else attack_damage


func _configure_basic_damage(stage_path: String) -> void:
	if attack_damage <= 0.0 or BOSS_CATALOG.is_boss(self) or is_in_group("mini_bosses"):
		return
	if scene_file_path not in BASEMENT_MOB_BALANCE.REGULAR_MOBS and not "evolved_phase_role" in self:
		return
	if stage_path in BASEMENT_MOB_BALANCE.STAGES:
		_basic_damage_override = 1.2
	elif stage_path == "res://levels/level_1/garden.tscn":
		_basic_damage_override = 1.5
	elif stage_path in CASTLE_MOB_BALANCE.STAGES:
		_basic_damage_override = 1.8


func scaled_mob_health(maximum: float) -> float:
	return maximum * REGULAR_HEALTH_SCALE if regular_base_health > 0.0 else maximum


func _ready() -> void:
	var ancestor := get_parent()
	while ancestor != null and not ancestor is Stage:
		if ancestor is BasementRoom:
			var trigger := ancestor.get_node_or_null("Trigger/CollisionShape3D") as CollisionShape3D
			if trigger != null and trigger.shape is BoxShape3D:
				_combat_room = ancestor
				_room_trigger = trigger
			break
		ancestor = ancestor.get_parent()
	var stage := get_parent()
	while stage != null and not stage is Stage:
		stage = stage.get_parent()
	if stage is Stage:
		if not has_boss_pursuit() and (
				scene_file_path in BASEMENT_MOB_BALANCE.REGULAR_MOBS or "evolved_phase_role" in self
				or scene_file_path in OTHER_REGULAR_MOBS):
			regular_base_health = max_health
		BASEMENT_MOB_BALANCE.apply(self, stage.scene_file_path)
		CASTLE_MOB_BALANCE.apply(self, stage.scene_file_path)
		max_health = scaled_mob_health(max_health)
		_configure_basic_damage(stage.scene_file_path)
		projectile_speed_scale = stage.enemy_projectile_speed_scale * 1.4
		# Instance values only: never mutate shared scenes/resources or Castle defaults.
		for property in ["attack_cooldown", "cooldown"]:
			if property in self:
				set(property, float(get(property)) * stage.enemy_attack_interval_scale)
	GameManager.world_cycle_changed.connect(_refresh_world_phase)
	_refresh_world_phase.call_deferred()
	add_to_group("enemies")
	_init_ray_cast()
	_init_detect_player_area()
	_init_hurt_area()
	super._ready()
	health = max_health
	_feedback_health = health
	health_changed.connect(_on_feedback_health_changed)
	add_child(HEALTH_BAR_SCENE.instantiate())
	_setup_boss_presentation.call_deferred()
	if exp_point_drop > 0:
		health_changed.connect(_on_exp_point_health_changed)
	if anim_player != null:
		anim_player.animation_started.connect(_on_enemy_animation_started)


func _refresh_world_phase() -> void:
	DAY_NIGHT_PROFILE.apply(self, GameManager.is_night())


func _on_feedback_health_changed(current: float, _maximum: float) -> void:
	var previous := _feedback_health
	_feedback_health = current
	if current <= 0.0 and previous > 0.0 and not _death_feedback_played:
		_death_feedback_played = true
		BattleFX.enemy_death(self)


func _on_enemy_animation_started(animation_name: StringName) -> void:
	var animation := str(animation_name).to_lower()
	if animation.contains("attack") or animation.contains("shoot") or animation.contains("castspell") \
			or animation.contains("closeattack") or animation.contains("explosion") \
			or animation.contains("skill") or animation.ends_with("_atk") or animation == "atk":
		BattleFX.play_skill_sound(self, "enemy_attack")


func _on_exp_point_health_changed(current: float, _maximum: float) -> void:
	if current == 0:
		_drop_exp_points_on_death.call_deferred()


func _drop_exp_points_on_death() -> void:
	if health == 0:
		_drop_exp_points(exp_point_drop)
		_drop_gold_coins()


func _drop_gold_coins() -> void:
	if _gold_dropped or not is_inside_tree() or exp_point_drop <= 0:
		return
	if scene_file_path.ends_with("/training_dummy.tscn"):
		return
	_gold_dropped = true
	var total_gold := gold_drop
	if total_gold <= 0:
		if has_boss_pursuit():
			total_gold = 40
		elif exp_point_drop >= 3:
			total_gold = 12
		else:
			total_gold = 6
	var coin_count := clampi(ceili(float(total_gold) / 5.0), 1, 8)
	var base_value := maxi(1, total_gold / coin_count)
	var remainder := total_gold - base_value * coin_count
	for i in coin_count:
		var coin = GOLD_COIN_SCENE.instantiate()
		coin.amount = base_value + (1 if i < remainder else 0)
		var angle := TAU * float(i) / float(coin_count) + randf_range(-0.25, 0.25)
		coin.burst = Vector3(cos(angle) * 2.4, 0.9, sin(angle) * 2.4)
		coin.attraction_delay = 0.32 + float(i) * 0.04
		get_parent().add_child(coin)
		coin.global_position = global_position + Vector3.UP * 0.25


func _drop_exp_points(points: int, pickup_id: String = "") -> void:
	if _exp_point_dropped or not is_inside_tree():
		return
	_exp_point_dropped = true
	var pickup := SKILL_POINT_SCENE.instantiate() as ExpPointPickup
	pickup.points = points
	pickup.pickup_id = pickup_id
	get_parent().add_child(pickup)
	pickup.global_position = global_position


## Unlike movement-only freeze on legacy mobs, stun also suspends AI/cast frames.
func apply_skill_stun(duration: float) -> void:
	if status_effects_immune or is_heavy_attack_winding_up():
		return
	apply_gravity_stun(duration)


# A divine slam can also stop enemies that resist ordinary status effects.
func apply_gravity_stun(duration: float) -> void:
	if duration <= 0.0 or health <= 0.0:
		return
	if not _skill_stun_running:
		_stun_previous_physics = _fallback_previous_physics if _fallback_hurt_running else is_physics_processing()
		_stun_animation_playing = _fallback_animation_playing if _fallback_hurt_running else (anim_player != null and anim_player.is_playing())
	_skill_stun_running = true
	_skill_stun_remaining = maxf(_skill_stun_remaining, duration)
	stop_horizontal()
	set_physics_process(false)
	if anim_player != null:
		anim_player.pause()

func _update_skill_stun(delta: float) -> void:
	if not _skill_stun_running:
		return
	_skill_stun_remaining = maxf(0.0, _skill_stun_remaining - delta)
	if health <= 0.0:
		_skill_stun_running = false
		_skill_stun_remaining = 0.0
		return # Let the lethal hurt callback own death animation/removal.
	if _skill_stun_remaining <= 0.0:
		_skill_stun_running = false
		if not _fallback_hurt_running:
			set_physics_process(_stun_previous_physics)
			if _stun_animation_playing and anim_player != null and not anim_player.is_playing():
				anim_player.play()

func is_freeze_immune() -> bool:
	return status_effects_immune or BOSS_CATALOG.is_boss(self) or is_in_group("mini_bosses") or is_heavy_attack_winding_up()


func apply_skill_freeze(duration: float) -> void:
	if is_freeze_immune():
		return
	if duration <= 0.0 or health <= 0:
		return
	movement_enabled = false
	_skill_freeze_until_msec = maxi(_skill_freeze_until_msec, Time.get_ticks_msec() + int(duration * 1000.0))
	if not _skill_freeze_running:
		_skill_freeze_running = true
		_finish_skill_freeze.call_deferred()


func _finish_skill_freeze() -> void:
	while is_inside_tree() and health > 0 and Time.get_ticks_msec() < _skill_freeze_until_msec:
		var remaining := maxf(0.01, float(_skill_freeze_until_msec - Time.get_ticks_msec()) / 1000.0)
		await get_tree().create_timer(remaining, false).timeout
	if is_inside_tree() and health > 0:
		movement_enabled = true
	_skill_freeze_running = false


func is_skill_frozen() -> bool:
	return Time.get_ticks_msec() < _skill_freeze_until_msec


func is_skill_slowed() -> bool:
	return _skill_slow_base_speed >= 0.0 and _skill_slow_remaining > 0.0

func apply_skill_slow(duration: float, speed_factor: float = 0.5) -> void:
	if status_effects_immune:
		return
	if duration <= 0.0 or health <= 0:
		return
	if _skill_slow_base_speed < 0.0:
		_skill_slow_base_speed = movement_speed
	_skill_slow_factor = minf(_skill_slow_factor, clampf(speed_factor, 0.1, 1.0))
	movement_speed = _skill_slow_base_speed * _skill_slow_factor
	_skill_slow_remaining = maxf(_skill_slow_remaining, duration)

func _update_skill_slow(delta: float) -> void:
	if _skill_slow_base_speed < 0.0:
		return
	_skill_slow_remaining = maxf(0.0, _skill_slow_remaining - delta)
	if _skill_slow_remaining <= 0.00001 or health <= 0.0:
		movement_speed = _skill_slow_base_speed
		_skill_slow_base_speed = -1.0
		_skill_slow_factor = 1.0
		_skill_slow_remaining = 0.0


## Burning has fixed balance: 0.5 HP each second, refreshed for one second.
## Process elapsed game time so timer overshoot cannot discard the final tick.
## Periodic skill damage must survive ordinary hurt frames without re-staggering.
## Reuse the existing synchronous DOT guard; lethal hits still use real hurt/death callbacks.
func apply_periodic_skill_hit(source: Node3D, direction: Vector3, damage: float) -> bool:
	if health <= 0.0 or damage <= 0.0 or is_queued_for_deletion():
		return false
	var hurt := get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt == null:
		return false
	var before := health
	var previous := _skill_burn_applying
	_skill_burn_applying = true
	hurt.take_damage(direction, damage, source)
	_skill_burn_applying = previous
	return health < before

func apply_skill_burn(source: Node3D, _damage_per_tick: float = BURN_DAMAGE, _duration: float = BURN_DURATION, _tick_interval: float = 1.0, upgraded: bool = false) -> void:
	if status_effects_immune:
		return
	if health <= 0:
		return
	_skill_burn_damage = maxf(BURN_DAMAGE, _damage_per_tick) if upgraded else BURN_DAMAGE
	_skill_burn_source = source
	_skill_burn_remaining = maxf(BURN_DURATION, _duration) if upgraded else BURN_DURATION
	_skill_burn_running = true


func _process(delta: float) -> void:
	_update_player_awareness(delta)
	_update_parry_cue()
	if is_instance_valid(_heavy_tell):
		if not is_heavy_attack_winding_up() or health <= 0 or anim_player.current_animation != HEAVY_ATTACK_ANIMATION:
			_clear_heavy_tell()
		else:
			_heavy_tell.advance(maxf(0.0, anim_player.current_animation_position - _heavy_tell._charge_elapsed))
	if _heavy_attack_enabled and not is_heavy_attacking() and is_instance_valid(found_player) and found_player.health > 0:
		_heavy_attack_remaining = maxf(0.0, _heavy_attack_remaining - delta)
	_update_skill_slow(delta)
	_update_skill_stun(delta)
	if not _skill_burn_running:
		return
	if health > 0:
		_skill_burn_elapsed += minf(delta, _skill_burn_remaining)
		_skill_burn_remaining = maxf(0.0, _skill_burn_remaining - delta)
		if _skill_burn_elapsed >= 1.0 - 0.00001:
			_skill_burn_elapsed = maxf(0.0, _skill_burn_elapsed - 1.0)
			var hurt_area := get_node_or_null("Direction/HurtArea3D") as HurtArea3D
			if hurt_area != null:
				var source: Node3D = _skill_burn_source if is_instance_valid(_skill_burn_source) else null
				_skill_burn_applying = true
				hurt_area.take_damage(Vector3.ZERO, _skill_burn_damage, source)
				_skill_burn_applying = false
	if health <= 0 or _skill_burn_remaining <= 0.0:
		_skill_burn_running = false
		_skill_burn_elapsed = 0.0
		_skill_burn_source = null


## Encounter bounds keep targets on the correct floor and inside the fight.
func is_player_in_combat_room(candidate: Node3D) -> bool:
	if not is_instance_valid(_combat_room) or not is_instance_valid(_room_trigger) or not _room_trigger.shape is BoxShape3D:
		return false
	if not is_instance_valid(candidate) or not candidate is Player or candidate.health <= 0 or candidate.is_queued_for_deletion():
		return false
	var local := _room_trigger.global_transform.affine_inverse() * candidate.global_position
	# Include the player's body at the edge and ordinary jump height on this floor.
	var half_size := (_room_trigger.shape as BoxShape3D).size * 0.5 + Vector3(0.8, 1.5, 0.8)
	return absf(local.x) <= half_size.x and absf(local.y) <= half_size.y and absf(local.z) <= half_size.z


func has_boss_pursuit() -> bool:
	return BOSS_CATALOG.is_boss(self) or is_in_group("mini_bosses")


## A started, uncleared wave alerts its own room, regardless of local sight radius.
func has_wave_pursuit() -> bool:
	if not is_instance_valid(_combat_room) or _combat_room.is_cleared:
		return false
	# Preplaced banquet actors share room pursuit without spawning or a wave HUD.
	if _combat_room.preplaced_pursuit:
		return _combat_room._locked_in
	# Tutorial's provider lives under Onboarding, outside the enemy's room.
	var provider := _combat_wave_spawner if is_instance_valid(_combat_wave_spawner) else _combat_room.wave_spawner
	return is_instance_valid(provider) and provider._started and not provider._completed


func uses_ranged_detection() -> bool:
	return "ranged" in self and get("ranged")


func setup_heavy_attack() -> void:
	if has_boss_pursuit() or uses_ranged_detection() or not anim_player.has_animation(HEAVY_ATTACK_ANIMATION):
		return
	_heavy_attack_enabled = true
	anim_player.animation_finished.connect(_on_heavy_attack_finished)


func is_heavy_attacking() -> bool:
	return _heavy_attack_enabled and get("state") == HEAVY_ATTACK_ANIMATION


func is_heavy_attack_winding_up() -> bool:
	return _heavy_attack_windup and is_heavy_attacking()


func update_heavy_attack(can_start: bool, reach: float) -> bool:
	if not _heavy_attack_enabled:
		return false
	if is_heavy_attacking():
		if not is_instance_valid(found_player) or found_player.health <= 0 or not is_visible_in_tree():
			cancel_heavy_attack()
			return false
		stop_horizontal()
		return true
	if not can_start or _heavy_attack_remaining > 0.0 or not can_cast_at(found_player, reach):
		return false
	_heavy_attack_remaining = HEAVY_ATTACK_INTERVAL
	_heavy_attack_reach = reach * 1.25
	_heavy_attack_direction = found_player.global_position - global_position
	_heavy_attack_direction.y = 0.0
	_heavy_attack_direction = _heavy_attack_direction.normalized()
	if absf(_heavy_attack_direction.x) > 0.01:
		sprite.flip_h = _heavy_attack_direction.x < 0.0
	_heavy_attack_windup = true
	set("state", HEAVY_ATTACK_ANIMATION)
	stop_horizontal()
	anim_player.speed_scale = 1.0
	anim_player.play(HEAVY_ATTACK_ANIMATION)
	_clear_heavy_tell()
	var clip := anim_player.get_animation(HEAVY_ATTACK_ANIMATION)
	_heavy_contact = clip.length
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key in clip.track_get_key_count(track):
			if clip.method_track_get_name(track,key) == &"heavy_attack_impact":
				_heavy_contact = clip.track_get_key_time(track,key)
				break
	_heavy_tell = preload("res://scenes/enemies/castle/boss_telegraph.gd").new()
	_heavy_tell.name = "HeavyTell"
	_heavy_tell.setup_sector(_heavy_attack_reach, acos(0.05), Color("ff5c38"))
	_heavy_tell.set_duration(_heavy_contact)
	add_child(_heavy_tell)
	_heavy_tell.position.y = 0.055
	_heavy_tell.rotation.y = atan2(_heavy_attack_direction.x,_heavy_attack_direction.z)
	return true


func _clear_heavy_tell() -> void:
	if is_instance_valid(_heavy_tell):
		_heavy_tell.hide()
		_heavy_tell.queue_free()
		_heavy_tell = null


func show_attack_parry_cue(weapon_pixel: Vector2, impact_time: float) -> void:
	if health <= 0.0 or not is_visible_in_tree() or not is_instance_valid(found_player) or found_player.health <= 0.0:
		return
	if is_instance_valid(_parry_cue) and _parry_cue.is_queued_for_deletion():
		remove_child(_parry_cue)
		_parry_cue = null
	if not is_instance_valid(_parry_cue):
		_parry_cue = AnimatedSprite3D.new()
		_parry_cue.name = "ParryCue"
		_parry_cue.sprite_frames = ATTACK_PARRY_CUE_FRAMES
		_parry_cue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_parry_cue.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_parry_cue.pixel_size = 0.025
		_parry_cue.render_priority = 1
		add_child(_parry_cue)
		_parry_cue.animation_finished.connect(_parry_cue.queue_free, CONNECT_ONE_SHOT)
	# Authored pixel anchors are measured on the unflipped weapon pose in each clip.
	var rect := sprite.get_item_rect()
	var weapon_x := rect.size.x - weapon_pixel.x if sprite.flip_h else weapon_pixel.x
	var weapon_offset := Vector2(rect.position.x + weapon_x, rect.end.y - weapon_pixel.y)
	var camera := get_viewport().get_camera_3d()
	var axes := camera.global_basis.orthonormalized() if camera != null else sprite.global_basis.orthonormalized()
	var sprite_scale := sprite.global_basis.get_scale()
	var width_offset := axes.x * weapon_offset.x * sprite.pixel_size * sprite_scale.x
	var height_offset := axes.y * weapon_offset.y * sprite.pixel_size * sprite_scale.y
	_parry_cue.global_position = sprite.global_position + width_offset + height_offset + axes.z * 0.05
	_parry_cue_attack = anim_player.current_animation
	_parry_cue_impact_time = impact_time
	_parry_cue.stop()
	_parry_cue.play(&"default")


func _update_parry_cue() -> void:
	if not is_instance_valid(_parry_cue) or _parry_cue_impact_time <= 0.0:
		return
	if anim_player.current_animation != _parry_cue_attack or not is_instance_valid(found_player) or found_player.health <= 0.0:
		_parry_cue.queue_free()
		_parry_cue_impact_time = 0.0
	elif anim_player.current_animation_position >= _parry_cue_impact_time:
		_parry_cue_impact_time = 0.0


func heavy_attack_impact() -> void:
	if not is_heavy_attack_winding_up():
		return
	_parry_cue_impact_time = 0.0
	_heavy_attack_windup = false
	_clear_heavy_tell()
	BattleFX.enemy_cleave(self, global_position + Vector3.UP * 0.95, _heavy_attack_direction, _heavy_attack_reach * 1.6, Color("ff9d66"))
	if health <= 0.0 or not can_cast_at(found_player, _heavy_attack_reach):
		return
	var offset := found_player.global_position - global_position
	offset.y = 0.0
	if offset.length_squared() > 0.01 and _heavy_attack_direction.dot(offset.normalized()) < 0.05:
		return
	var hurt := found_player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt != null:
		hurt.take_damage(offset.normalized(), attack_damage * 2.0, self)


func cancel_heavy_attack() -> void:
	if not is_heavy_attacking():
		return
	_heavy_attack_windup = false
	_clear_heavy_tell()
	set("state", &"idle")
	anim_player.play(&"idle")


func _on_heavy_attack_finished(animation: StringName) -> void:
	if animation == HEAVY_ATTACK_ANIMATION:
		cancel_heavy_attack()


func _update_player_awareness(delta: float) -> void:
	var in_room := is_instance_valid(_combat_room)
	var boss := has_boss_pursuit()
	if health <= 0 or not is_visible_in_tree():
		if not boss:
			release_player()
		return
	if (boss and not in_room) or (not boss and not has_wave_pursuit() and detect_player_area == null):
		return
	_room_awareness_remaining -= delta
	if _room_awareness_remaining > 0.0:
		return
	_room_awareness_remaining = 0.15
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.health > 0 and (not in_room or is_player_in_combat_room(player)) and (
		boss or has_wave_pursuit() or detect_player_area.overlaps_body(player)
	):
		try_engage_player(player)
	else:
		release_player()


func try_engage_player(player: Player) -> bool:
	if not is_instance_valid(player) or player.health <= 0:
		return false
	if is_instance_valid(_combat_room) and not is_player_in_combat_room(player):
		return false
	if uses_ranged_detection() and "attack_range" in self and not has_boss_pursuit() and not has_wave_pursuit():
		if not can_cast_at(player, float(get("attack_range"))):
			if found_player == player:
				release_player()
			return false
	if found_player == player:
		return true
	if not has_boss_pursuit():
		if not is_visible_in_tree() or health <= 0 or is_queued_for_deletion():
			return false
		if not has_wave_pursuit():
			var engaged := 0
			for enemy: EnemyCharacter in get_tree().get_nodes_in_group("engaged_mobs"):
				if not enemy.has_wave_pursuit() and enemy.found_player == player and enemy.health > 0 and enemy.is_visible_in_tree() and not enemy.is_queued_for_deletion():
					engaged += 1
			if engaged >= MAX_ENGAGED_MOBS:
				return false
		add_to_group("engaged_mobs")
	found_player = player
	_on_player_in_sight(player.global_position)
	return true


func release_player() -> void:
	if is_in_group("engaged_mobs"):
		remove_from_group("engaged_mobs")
	if found_player != null:
		found_player = null
		_on_player_not_in_sight()


func _init_ray_cast() -> void:
	if has_node("Direction/FrontRayCast3D"):
		front_ray_cast = $Direction/FrontRayCast3D
	if has_node("Direction/DownRayCast3D"):
		down_ray_cast = $Direction/DownRayCast3D


func _init_detect_player_area() -> void:
	if not has_node("Direction/DetectPlayerArea3D"):
		return
	detect_player_area = $Direction/DetectPlayerArea3D
	# Instance-only tuning; authored/shared shape resources stay unchanged.
	var collider := detect_player_area.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider != null and collider.shape != null:
		collider.shape = collider.shape.duplicate()
		var detection_scale := RANGED_DETECTION_SCALE if uses_ranged_detection() else MOB_DETECTION_SCALE
		if has_boss_pursuit():
			detection_scale = BOSS_DETECTION_SCALE
		if collider.shape is SphereShape3D:
			collider.shape.radius *= detection_scale
		elif collider.shape is BoxShape3D:
			collider.shape.size *= Vector3(detection_scale, 1.0, detection_scale)
		elif collider.shape is CapsuleShape3D:
			collider.shape.radius *= detection_scale
			collider.shape.height = maxf(collider.shape.height, collider.shape.radius * 2.0)
	movement_speed *= 1.1
	for property in ["attack_cooldown", "cooldown"]:
		if property in self:
			set(property, float(get(property)) * 0.8)
	detect_player_area.body_entered.connect(_on_body_entered)
	detect_player_area.body_exited.connect(_on_body_exited)


func _init_hurt_area() -> void:
	if has_node("Direction/HurtArea3D"):
		$Direction/HurtArea3D.hurt.connect(_on_hurt_area_3d_hurt)


func is_touch_wall() -> bool:
	return front_ray_cast != null and front_ray_cast.is_colliding()


func is_can_fall() -> bool:
	return down_ray_cast != null and not down_ray_cast.is_colliding()


func enable_check_player_in_sight() -> void:
	if detect_player_area != null:
		detect_player_area.get_node("CollisionShape3D").disabled = false


func disable_check_player_in_sight() -> void:
	if detect_player_area != null:
		detect_player_area.get_node("CollisionShape3D").disabled = true


func _on_body_entered(body: Node3D) -> void:
	if not body is Player or body.health <= 0:
		return
	if is_instance_valid(_combat_room) and not is_player_in_combat_room(body):
		return
	try_engage_player(body)


func _on_body_exited(body: Node3D) -> void:
	if body != found_player:
		return
	if (has_boss_pursuit() or has_wave_pursuit()) and is_player_in_combat_room(body):
		return
	release_player()


## The current state decides how to take the hit — the Dead state overrides this to skip it.
func _on_hurt_area_3d_hurt(direction: Vector3, damage: float) -> void:
	if health <= 0:
		return
	# Do not discard damage or restart a fallback flinch while it is playing.
	if _skill_burn_applying or _fallback_hurt_running:
		take_damage(damage)
		if health <= 0:
			if fsm != null and fsm.states.has("dead"):
				fsm.change_state(fsm.states.dead)
			else:
				queue_free()
		return
	if fsm != null and fsm.states.has("hurt") and fsm.current_state != null:
		fsm.current_state.take_damage(direction, damage)
	else:
		take_damage(damage)
		if health <= 0:
			queue_free()


func has_hurt_animation() -> bool:
	for animation in anim_player.get_animation_list():
		if "hurt" in animation.to_lower():
			return true
	return false


func _can_stagger_from_damage() -> bool:
	return damage_stagger_enabled and not _skill_burn_applying and not is_heavy_attack_winding_up()


## Speed up this playback only. Parry and stun keep the authored animation.
func _play_damage_flinch() -> void:
	var length := anim_player.get_animation(&"hurt").length
	anim_player.play(&"hurt", -1.0, maxf(1.0, length / DAMAGE_FLINCH_SECONDS))


func take_damage(damage: float) -> void:
	# A committed heavy swing resists flinch, but still loses HP.
	if damage > 0.0 and not is_heavy_attack_winding_up():
		cancel_heavy_attack()
	var previous_health := health
	super.take_damage(damage)
	if health <= 0 and is_heavy_attack_winding_up():
		cancel_heavy_attack()
	if previous_health > 0 and health <= 0 and _skill_stun_running:
		# A pending FSM Dead state still needs its physics ticks to enter/finish.
		# Death replaces stun; never leave the corpse suspended in Hurt.
		_skill_stun_running = false
		_skill_stun_remaining = 0.0
		set_physics_process(_stun_previous_physics)
	if health < previous_health:
		BattleFX.play_skill_sound(self, "enemy_hit")
		if health > 0:
			var heavy_hit := damage >= maxf(max_health * 0.22, 2.5)
			BattleFX.hit_flash_and_squash(self, Vector3.ZERO, heavy_hit, _skill_burn_applying)
	if health > 0 and health < previous_health and _can_stagger_from_damage() and not has_hurt_animation():
		_play_fallback_hurt()


## Pause the current pose and AI without changing the enemy's existing state.
func _play_fallback_hurt() -> void:
	if _fallback_hurt_running:
		return
	_fallback_hurt_running = true
	var previous_color: Color = sprite.get_meta(&"vfx_base_modulate", sprite.modulate)
	if sprite.has_meta(&"vfx_hit_flash_tween"):
		var flash_tween: Variant = sprite.get_meta(&"vfx_hit_flash_tween")
		if flash_tween is Tween and is_instance_valid(flash_tween):
			flash_tween.kill()
		sprite.remove_meta(&"vfx_hit_flash_tween")
	# A flinch and a skill stun share the original resume state, not each
	# other's temporarily disabled state. Neither may release the other early.
	var physics_enabled := _stun_previous_physics if _skill_stun_running else is_physics_processing()
	var animation_was_playing := _stun_animation_playing if _skill_stun_running else anim_player.is_playing()
	_fallback_previous_physics = physics_enabled
	_fallback_animation_playing = animation_was_playing
	anim_player.pause()
	set_physics_process(false)
	stop_move()
	sprite.modulate = Color(1.0, 0.15, 0.15, previous_color.a)
	await get_tree().create_timer(DAMAGE_FLINCH_SECONDS, false).timeout
	sprite.modulate = previous_color
	_fallback_hurt_running = false
	if health > 0 and not _skill_stun_running:
		set_physics_process(physics_enabled)
		if animation_was_playing:
			anim_player.play()
	fallback_hurt_finished.emit()


## Interrupt an existing hurt state without applying damage.
func on_parried(direction: Vector3) -> void:
	if health <= 0:
		return
	_parry_cue_impact_time = 0.0
	cancel_heavy_attack()
	if fsm != null:
		if not fsm.states.has("hurt"):
			return
		velocity.x = direction.x * EnemyState.KNOCKBACK_SPEED
		velocity.z = direction.z * EnemyState.KNOCKBACK_SPEED
		fsm.change_state(fsm.states.hurt)
	else:
		_enter_parry_hurt(direction)


## Only enemies with an existing hurt state override this.
func _enter_parry_hurt(_direction: Vector3) -> void:
	pass


func register_projectile(projectile: Node) -> void:
	projectile.add_to_group("hostile_projectiles")
	for area in projectile.find_children("*", "HitArea3D", true, false):
		area.attacker = self


## Called when the fox comes into range. Override this in whichever enemy needs it.
func _on_player_in_sight(_player_pos: Vector3) -> void:
	pass


## Called when the fox leaves range.
func _on_player_not_in_sight() -> void:
	pass


func combat_line_clear(target_position: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, target_position + Vector3.UP * 0.7, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func can_cast_at(target: Node3D, reach: float) -> bool:
	if not is_instance_valid(target) or not target is BaseCharacter or target.health <= 0:
		return false
	var offset := target.global_position - global_position
	return absf(offset.y) < 1.5 and Vector2(offset.x, offset.z).length_squared() <= reach * reach and combat_line_clear(target.global_position)

## Break up sustained approaches while leaving attacks and repositioning available.
func can_continue_chase(delta: float) -> bool:
	if has_boss_pursuit() or has_wave_pursuit():
		return true
	var frame := Engine.get_physics_frames()
	if frame > _last_chase_frame + 1 or _chase_elapsed >= MOB_CHASE_DURATION + MOB_CHASE_REST:
		_chase_elapsed = 0.0
	_last_chase_frame = frame
	var can_chase := _chase_elapsed < MOB_CHASE_DURATION
	_chase_elapsed += delta
	return can_chase


func combat_approach_direction(target_position: Vector3, delta: float) -> Vector3:
	if not can_continue_chase(delta):
		return Vector3.ZERO
	var offset := target_position - global_position
	offset.y = 0.0
	if has_wave_pursuit():
		return _wave_approach_direction(target_position, offset, delta)
	if combat_line_clear(target_position):
		return offset.normalized()
	var finder := GridPathfinder.find(self)
	if finder != null:
		var route := finder.find_path(global_position, target_position)
		for index in range(1, route.size()):
			# The first point is the nearest cell, often behind us; following it
			# afresh every frame makes the actor oscillate across cell boundaries.
			var step: Vector3 = route[index] - global_position
			step.y = 0.0
			if step.length() > 0.65:
				return step.normalized()
	return Vector3.ZERO


func _wave_approach_direction(target_position: Vector3, offset: Vector3, delta: float) -> Vector3:
	var step := offset.normalized() * minf(0.8, offset.length())
	var floor_ray := PhysicsRayQueryParameters3D.create(global_position + step + Vector3.UP * 0.5, global_position + step - Vector3.UP * 0.7, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(floor_ray)
	if combat_line_clear(target_position) and not test_move(global_transform, step) \
		and not floor_hit.is_empty() and absf(floor_hit.position.y - global_position.y) < 0.45:
		return offset.normalized()
	_pursuit_refresh -= delta
	if _pursuit_refresh <= 0.0 or _pursuit_goal.distance_squared_to(target_position) > 1.0:
		var navigation := preload("res://scripts/room_pursuit_navigation.gd").for_actor(self)
		_pursuit_path = navigation.path(global_position, target_position, self) if navigation != null else PackedVector3Array()
		_pursuit_index = 1
		_pursuit_goal = target_position
		_pursuit_refresh = 0.45
	while _pursuit_index < _pursuit_path.size():
		var direction := _pursuit_path[_pursuit_index] - global_position
		direction.y = 0.0
		if direction.length() > 0.25: return direction.normalized()
		_pursuit_index += 1
	return Vector3.ZERO


func _setup_boss_presentation() -> void:
	if not preload("res://scripts/boss_catalog.gd").is_boss(self): return
	add_to_group("bosses")
	if not has_node("BossHUD"):
		var hud := preload("res://ui/boss_health_hud.gd").new()
		hud.name = "BossHUD"
		add_child(hud)
	# Presentation needs a real stage camera/player. Standalone AI fixtures keep native behavior.
	var stage := get_parent()
	while stage != null and not stage is Stage: stage = stage.get_parent()
	if stage == null: return
	var presentation := preload("res://scripts/boss_presentation.gd").new()
	presentation.name = "BossPresentation"
	add_child(presentation)
