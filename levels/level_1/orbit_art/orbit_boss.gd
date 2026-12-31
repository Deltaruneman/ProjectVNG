extends EnemyCharacter
## Boss Orbit (Tower of Gravity): 2-phase encounter inspired by Blox Fruits Gravity fruit
## (Gravity Pull, Gravity Push, Meteor Pitch, Meteor Rain, Orbital Crush, Planetary Devastation).

signal defeated
signal singularity_changed(intensity: float)

const GVFX := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")
const SCREEN := preload("res://scenes/player/combat_screen.gd")
const ATLAS := preload("res://levels/level_1/orbit_art/orbit_boss.png")
const ASCENDED := preload("res://levels/level_1/orbit_art/orbit_boss_ascended.png")

@export var phase_two_hp := 260.0
@export var phase_two_damage := 3.4
@export var arena_center := Vector3(0.0, 1.0, 0.0)
@export var arena_radius := 11.4
@export var deck_y := 1.0

const ASCEND_TIME := 1.8
const SMALL_SIZE := 3.7
const LARGE_SIZE := 6.5

enum Move {
	REST,
	GRAVITY_PULL,
	PULL_PUSH_FOLLOWUP,
	GRAVITY_PUSH,
	METEOR_PITCH,
	METEOR_RAIN,
	ORBITAL_CRUSH,
	SINGULARITY_SLAM,
	ASCEND,
}

var active := false
var phase := 1
var hint := ""
var move := Move.REST

var _frames := GVFX.animation_frames(ATLAS, 4, 4)
var _ascended_frames := GVFX.animation_frames(ASCENDED, 4, 4)
var _well := MeshInstance3D.new()
var _well_mat := ShaderMaterial.new()
var _effects := Node3D.new()

var _hero: Player
var _clock := 0.0
var _elapsed := 0.0
var _duration := 0.0
var _turn := 0
var _row := 0
var _pose_time := 0.0
var _cel := -1
var _flash := 0.0
var _struck := false

var _push_vel := Vector3.ZERO
var _push_time := 0.0

var _marks: Array[MeshInstance3D] = []
var _push_lanes: Array[Dictionary] = []
var _pitch_shots: Array[Dictionary] = []
var _rain_meteors: Array[Dictionary] = []
var _rain_waves_left := 0
var _rain_wave_timer := 0.0
var _orbit_rocks: Array[Dictionary] = []
var _mega_meteor: Sprite3D
var _mega_start := Vector3.ZERO


func _ready() -> void:
	damage_stagger_enabled = false
	status_effects_immune = true
	invincible = true
	set_meta("boss_intro_pending", true)
	super._ready()

	_well.name = "GravityWell"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 9.8
	_well_mat.shader = preload("res://levels/level_1/orbit_art/gravity_well.gdshader")
	_well_mat.set_shader_parameter("awakening", 0.0)
	quad.material = _well_mat
	_well.mesh = quad
	_well.position = Vector3(0.0, 0.35, -0.85)
	_well.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(_well)

	_effects.name = "GravityEffects"
	add_child(_effects)
	_effects.top_level = true
	_effects.global_transform = Transform3D.IDENTITY

	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_pose("idle")


func _setup_boss_presentation() -> void:
	if is_queued_for_deletion():
		return
	var hud := preload("res://levels/level_1/orbit_art/orbit_hud.gd").new()
	hud.name = "OrbitHUD"
	add_child(hud)
	var fit := func() -> void:
		var width := get_viewport().get_visible_rect().size.x
		var scale_factor := clampf((width - 265.0) / 280.0, 0.52, 0.82)
		hud.scale = Vector2.ONE * scale_factor
		hud.offset = Vector2(width * 0.5 * (1.0 - scale_factor) + 30.0, 8.0 - 44.0 * scale_factor)
	get_viewport().size_changed.connect(fit)
	fit.call()


func _refresh_world_phase() -> void:
	pass


func begin(hero: Player) -> void:
	if active or health <= 0.0:
		return
	active = true
	found_player = hero
	_hero = hero
	set_meta("boss_intro_pending", false)
	_recover(0.85)
	hint = "Orbit · Người Giữ Trọng Lực thức giấc!"


func _clamp_arena(pt: Vector3, margin := 1.6) -> Vector3:
	var offset := Vector2(pt.x - arena_center.x, pt.z - arena_center.z)
	var lim := maxf(2.0, arena_radius - margin)
	if offset.length() > lim:
		offset = offset.normalized() * lim
	return Vector3(arena_center.x + offset.x, deck_y, arena_center.z + offset.y)


func _shift_hero(delta_xz: Vector3) -> void:
	GVFX.apply_gravity_shift_circle(_hero, delta_xz, arena_center, arena_radius - 0.9)


func _pose(key: String) -> void:
	_row = {"idle": 0, "cast": 4, "attack": 8, "fall": 12}[key]
	_pose_time = 0.0
	_cel = -1
	_animate(0.0)


func _animate(delta: float) -> void:
	_pose_time += delta
	if move == Move.ASCEND:
		var t := clampf(_pose_time / ASCEND_TIME, 0.0, 1.0)
		if t < 0.66:
			sprite.texture = _frames[12 + mini(3, int(t / 0.165))]
		else:
			sprite.texture = _ascended_frames[mini(3, int((t - 0.66) / 0.085))]
		sprite.pixel_size = lerpf(SMALL_SIZE, LARGE_SIZE, smoothstep(0.12, 0.96, t)) / float(sprite.texture.get_height())
		return
	var idx := 0
	match _row:
		0: idx = int(_pose_time * 5.2) % 4
		4: idx = mini(3, int(_pose_time * 5.6))
		8: idx = mini(3, int(_pose_time * 9.0))
		12: idx = mini(3, int(_pose_time * 5.2))
	_show_frame(_row + idx)


func _show_frame(index: int) -> void:
	if _cel == index:
		return
	_cel = index
	sprite.texture = _ascended_frames[index] if phase == 2 else _frames[index]
	sprite.pixel_size = (LARGE_SIZE if phase == 2 else SMALL_SIZE) / float(sprite.texture.get_height())


func _update_well() -> void:
	var rising := move == Move.ASCEND
	var t := clampf(_pose_time / ASCEND_TIME, 0.0, 1.0) if rising else float(phase - 1)
	var surge := sin(t * PI) if rising else 0.0
	_well.visible = health > 0.0 or rising
	_well_mat.set_shader_parameter("clock", _clock)
	_well_mat.set_shader_parameter("surge", surge)
	var lift := 0.85 if move in [Move.METEOR_RAIN, Move.SINGULARITY_SLAM] else 0.0
	sprite.position.y = lerpf(1.62, 2.75, t) + surge * 0.85 + lift + 0.14 * sin(_clock * 3.1)
	var opacity := 1.0
	if active and is_instance_valid(_hero) and (rising or phase == 2):
		var offset := _hero.global_position - global_position
		if offset.z > -4.2 and offset.z < 0.15:
			opacity = lerpf(0.42, 1.0, smoothstep(0.85, 3.0, absf(offset.x)))
	sprite.modulate.a = opacity
	_well_mat.set_shader_parameter("opacity", opacity)
	if rising:
		var strength := smoothstep(0.15, 0.92, t)
		_well_mat.set_shader_parameter("awakening", strength)
		singularity_changed.emit(strength)


func _state(which: Move, seconds: float, message: String) -> void:
	move = which
	_elapsed = 0.0
	_duration = maxf(0.05, seconds)
	hint = message
	_struck = false


func _clear() -> void:
	_marks.clear()
	_push_lanes.clear()
	_pitch_shots.clear()
	_rain_meteors.clear()
	_orbit_rocks.clear()
	_mega_meteor = null
	for child in _effects.get_children():
		child.hide()
		child.queue_free()


func _immune(value: bool) -> void:
	invincible = value
	$Direction/HurtArea3D.set_deferred("collision_layer", 0 if value else 16)
	$CollisionShape3D.set_deferred("disabled", value)


func _recover(seconds: float) -> void:
	_clear()
	_immune(false)
	_state(Move.REST, seconds, "")
	_pose("idle")


func _physics_process(delta: float) -> void:
	if _push_time > 0.0 and is_instance_valid(_hero):
		_push_time = maxf(0.0, _push_time - delta)
		_shift_hero(_push_vel * delta)
		_push_vel = _push_vel.lerp(Vector3.ZERO, minf(1.0, delta * 6.8))

	_clock += delta
	_animate(delta)
	_update_well()

	if move == Move.ASCEND:
		if _pose_time >= ASCEND_TIME:
			phase = 2
			max_health = phase_two_hp
			attack_damage = phase_two_damage
			health = max_health
			_turn = 0
			_well_mat.set_shader_parameter("awakening", 1.0)
			singularity_changed.emit(1.0)
			_recover(0.85)
			SCREEN.play(self, 0.85)
			GVFX.slam(get_parent(), global_position, 9.0, GVFX.PULL_COLOR, 0.72)
			GVFX.burst(get_parent(), global_position, 8.8, GVFX.GOLD_COLOR)
			hint = "Orbit · Tâm Điểm Hố Đen đã thức tỉnh!"
		return

	if health <= 0.0:
		return

	_flash = maxf(0.0, _flash - delta)
	sprite.modulate = Color(Color("ff70d8") if _flash > 0.0 else Color.WHITE, sprite.modulate.a)

	if not active or not is_instance_valid(_hero) or _hero.health <= 0.0 or _hero.is_talking:
		return
	if _hero.time_core.active:
		return

	_elapsed += delta
	var t := minf(1.0, _elapsed / _duration)

	match move:
		Move.REST:
			_update_rest(delta, t)
		Move.GRAVITY_PULL:
			_update_gravity_pull(delta, t)
		Move.PULL_PUSH_FOLLOWUP:
			_update_pull_push_followup(t)
		Move.GRAVITY_PUSH:
			_update_gravity_push(t)
		Move.METEOR_PITCH:
			_update_meteor_pitch(delta)
		Move.METEOR_RAIN:
			_update_meteor_rain(delta)
		Move.ORBITAL_CRUSH:
			_update_orbital_crush(delta, t)
		Move.SINGULARITY_SLAM:
			_update_singularity_slam(delta, t)


func _update_rest(delta: float, t: float) -> void:
	var target_pos := _clamp_arena(_hero.global_position, 3.2)
	var gap := target_pos - global_position
	gap.y = 0.0
	if gap.length() > 3.4:
		global_position = global_position.move_toward(target_pos, delta * (4.6 if phase == 2 else 3.5))
	if t >= 1.0:
		_next_move()


func _next_move() -> void:
	_clear()
	var order := [0, 2, 1, 4, 3] if phase == 1 else [5, 0, 2, 3, 1, 4, 5, 2]
	var which: int = order[_turn % order.size()]
	_turn += 1
	_pose("cast")
	GVFX.charge(self, global_position + Vector3.UP * 1.9, 3.8, GVFX.PULL_COLOR if phase == 1 else GVFX.GOLD_COLOR, 0.75)

	match which:
		0: _start_gravity_pull()
		1: _start_gravity_push()
		2: _start_meteor_pitch()
		3: _start_meteor_rain()
		4: _start_orbital_crush()
		5: _start_singularity_slam()


# ==============================================================================
# SKILL 1: GRAVITY PULL (Blox Fruits [X] — Hấp Lực Hút)
# ==============================================================================
func _start_gravity_pull() -> void:
	var dur := 1.28 if phase == 1 else 1.08
	var outer := 10.6 if phase == 2 else 9.4
	var inner := 4.1 if phase == 2 else 3.7
	_marks.append(GVFX.mark(_effects, global_position, Vector2.ONE * outer * 2.0, true, GVFX.PULL_COLOR))
	_marks.append(GVFX.mark(_effects, global_position, Vector2.ONE * inner * 2.0, true, GVFX.DANGER_COLOR))
	GVFX.vortex(_effects, global_position, outer * 1.85, GVFX.PULL_COLOR, dur + 0.2, true)
	_state(Move.GRAVITY_PULL, dur, "Hấp Lực Hút · Lướt ra khỏi tâm xoáy!")


func _update_gravity_pull(delta: float, t: float) -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.mesh.material.set_shader_parameter("progress", t)
	var outer := 10.6 if phase == 2 else 9.4
	var to_boss := (global_position - _hero.global_position).slide(Vector3.UP)
	var dist := to_boss.length()
	if dist > 0.9 and dist <= outer:
		var strength := (5.2 if phase == 2 else 4.0) * (0.7 + 0.55 * t)
		_shift_hero((to_boss / dist) * strength * delta)

	if t < 1.0:
		return

	_pose("attack")
	var inner := 4.1 if phase == 2 else 3.7
	GVFX.slam(get_parent(), global_position, inner * 2.2, GVFX.PULL_COLOR, 0.62)
	BattleFX.play_skill_sound(self, "heavy_contact", -0.1)
	Impact.floor_burst(self, Impact.COLLAPSE, global_position, inner, GVFX.PULL_COLOR, 2.1)
	SCREEN.play(self, 0.55)
	if _flat_dist(_hero.global_position, global_position) <= inner:
		_hit(global_position, attack_damage)

	if phase == 2:
		_clear()
		_marks.append(GVFX.mark(_effects, global_position, Vector2.ONE * 11.8, true, GVFX.PUSH_COLOR))
		_state(Move.PULL_PUSH_FOLLOWUP, 0.62, "Phản Xung Trọng Lực · Chuẩn bị bị đẩy văng!")
	else:
		_recover(0.95)


func _update_pull_push_followup(t: float) -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.mesh.material.set_shader_parameter("progress", t)
	if t < 1.0:
		return
	_pose("attack")
	GVFX.slam(get_parent(), global_position, 9.2, GVFX.PUSH_COLOR, 0.6)
	BattleFX.play_skill_sound(self, "heavy_contact", 0.18)
	Impact.floor_burst(self, Impact.FRACTURE, global_position, 5.9, GVFX.PUSH_COLOR)
	SCREEN.play(self, 0.72)
	var offset := (_hero.global_position - global_position).slide(Vector3.UP)
	if offset.length() <= 5.9:
		var push_dir := offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
		_push_vel = push_dir * 16.0
		_push_time = 0.34
		_hit(global_position, attack_damage * 0.85)
	_recover(0.9)


# ==============================================================================
# SKILL 2: GRAVITY PUSH (Blox Fruits [Z] — Xung Lực Đẩy)
# ==============================================================================
func _start_gravity_push() -> void:
	var dur := 0.95 if phase == 1 else 0.78
	var ring_r := 4.6 if phase == 1 else 5.2
	_marks.append(GVFX.mark(_effects, global_position, Vector2.ONE * ring_r * 2.0, true, GVFX.PUSH_COLOR))
	var base_dir := (_hero.global_position - global_position).slide(Vector3.UP).normalized()
	if base_dir.is_zero_approx():
		base_dir = Vector3.BACK
	var base_angle := atan2(base_dir.z, base_dir.x)
	var count := 3 if phase == 1 else 5
	var spread := 0.42 if phase == 1 else 0.34
	var lane_len := 10.5 if phase == 1 else 11.8
	var lane_w := 2.0
	for i in count:
		var offset_idx := float(i) - float(count - 1) * 0.5
		var ang := base_angle + offset_idx * spread
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var center := global_position + dir * (lane_len * 0.5)
		var m := GVFX.mark(_effects, center, Vector2(lane_len, lane_w), false, GVFX.PUSH_COLOR, -ang)
		_marks.append(m)
		_push_lanes.append({"dir": dir, "len": lane_len, "w": lane_w})
	_state(Move.GRAVITY_PUSH, dur, "Xung Lực Đẩy · Né khỏi các dải sóng xanh!")


func _update_gravity_push(t: float) -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.mesh.material.set_shader_parameter("progress", t)
	if t < 1.0:
		return

	_pose("attack")
	var ring_r := 4.6 if phase == 1 else 5.2
	GVFX.slam(get_parent(), global_position, ring_r * 2.1, GVFX.PUSH_COLOR, 0.62)
	for lane in _push_lanes:
		var dir: Vector3 = lane.dir
		GVFX.burst(get_parent(), global_position + dir * 4.2, 4.6, GVFX.PUSH_COLOR)
		GVFX.burst(get_parent(), global_position + dir * 8.2, 4.2, GVFX.PUSH_COLOR)
	SCREEN.play(self, 0.65)

	var offset := (_hero.global_position - global_position).slide(Vector3.UP)
	var hit_dir := Vector3.ZERO
	if offset.length() <= ring_r:
		hit_dir = offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
	else:
		for lane in _push_lanes:
			var dir: Vector3 = lane.dir
			var along := offset.dot(dir)
			var across := absf(offset.dot(dir.cross(Vector3.UP)))
			if along >= 0.0 and along <= float(lane.len) and across <= float(lane.w) * 0.5:
				hit_dir = dir
				break
	if not hit_dir.is_zero_approx():
		_push_vel = hit_dir * (14.0 if phase == 1 else 16.5)
		_push_time = 0.34
		_hit(global_position, attack_damage)
	_recover(0.9 if phase == 1 else 0.78)


# ==============================================================================
# SKILL 3: METEOR PITCH (Blox Fruits [C] — Ném Thiên Thạch)
# ==============================================================================
func _start_meteor_pitch() -> void:
	var count := 3 if phase == 1 else 5
	var warn := 0.92 if phase == 1 else 0.76
	var flight := 0.62 if phase == 1 else 0.52
	var stagger := 0.24 if phase == 1 else 0.19
	var target := _hero.global_position
	var base_dir := (target - global_position).slide(Vector3.UP).normalized()
	if base_dir.is_zero_approx():
		base_dir = Vector3.BACK
	var side := base_dir.cross(Vector3.UP)

	for i in count:
		var idx_off := float(i) - float(count - 1) * 0.5
		var start := _clamp_arena(global_position + side * (idx_off * 2.4), 1.8)
		var aim := (target + side * (idx_off * 2.6) - start).slide(Vector3.UP).normalized()
		if aim.is_zero_approx():
			aim = base_dir
		var finish := _clamp_arena(start + aim * 13.5, 1.4)
		var lane_len := maxf(3.0, _flat_dist(start, finish))
		var lane := GVFX.mark(_effects, (start + finish) * 0.5, Vector2(lane_len, 1.95), false, GVFX.DANGER_COLOR, atan2(-aim.z, aim.x))
		var rock := GVFX.meteor_sprite(_effects, 1, start + Vector3.UP * 2.0, 2.25)
		rock.scale = Vector3.ONE * 0.25
		_pitch_shots.append({
			"start": start,
			"end": finish,
			"dir": aim,
			"lane": lane,
			"rock": rock,
			"delay": float(i) * stagger,
			"warn": warn,
			"flight": flight,
			"hit": false,
			"done": false,
		})
	var total := warn + flight + float(count - 1) * stagger + 0.15
	_state(Move.METEOR_PITCH, total, "Ném Thiên Thạch · Đứng giữa khoảng trống các đường đỏ!")


func _update_meteor_pitch(delta: float) -> void:
	for shot in _pitch_shots:
		if shot.done:
			continue
		var local_t: float = _elapsed - float(shot.delay)
		if local_t < 0.0:
			continue
		var warn: float = shot.warn
		var flight: float = shot.flight
		var s_start: Vector3 = shot.start
		var s_end: Vector3 = shot.end
		var s_dir: Vector3 = shot.dir
		if local_t < warn:
			var wt := clampf(local_t / warn, 0.0, 1.0)
			if is_instance_valid(shot.lane):
				shot.lane.mesh.material.set_shader_parameter("progress", wt)
			if is_instance_valid(shot.rock):
				shot.rock.scale = Vector3.ONE * lerpf(0.25, 1.0, wt)
				shot.rock.global_position = s_start + Vector3.UP * lerpf(2.8, 1.25, wt)
			continue
		var ft := clampf((local_t - warn) / flight, 0.0, 1.0)
		var prev_ft := clampf((local_t - delta - warn) / flight, 0.0, 1.0)
		var a := s_start.lerp(s_end, prev_ft)
		var b := s_start.lerp(s_end, ft)
		if is_instance_valid(shot.rock):
			shot.rock.global_position = b + Vector3.UP * 1.15
		if not shot.hit and _segment_hits_hero(a, b, 1.08):
			shot.hit = true
			_push_vel = s_dir * 9.2
			_push_time = 0.22
			_hit(a, attack_damage * 0.9, true)
		if ft >= 1.0:
			shot.done = true
			if is_instance_valid(shot.rock):
				shot.rock.hide()
			if is_instance_valid(shot.lane):
				shot.lane.hide()
			GVFX.slam(get_parent(), s_end, 4.3, GVFX.PULL_COLOR, 0.5)
			GVFX.burst(get_parent(), s_end, 4.1, GVFX.GOLD_COLOR)
	if _elapsed >= _duration:
		_recover(0.95)


# ==============================================================================
# SKILL 4: METEOR RAIN (Blox Fruits [V] — Mưa Thiên Thạch)
# ==============================================================================
func _start_meteor_rain() -> void:
	_rain_waves_left = 2 if phase == 1 else 3
	_rain_wave_timer = 0.0
	var total := 2.9 if phase == 1 else 3.9
	_state(Move.METEOR_RAIN, total, "Mưa Thiên Thạch · Di chuyển liên tục tránh vòng đỏ!")
	_spawn_meteor_rain_wave()


func _spawn_meteor_rain_wave() -> void:
	_rain_waves_left -= 1
	_rain_wave_timer = 1.05 if phase == 1 else 0.88
	var count := 5 if phase == 1 else 7
	var warn := 1.02 if phase == 1 else 0.86
	var points: Array[Vector3] = []
	points.append(_clamp_arena(_hero.global_position, 2.2))
	for i in count - 1:
		var chosen := arena_center
		for attempt in 14:
			var ang := randf() * TAU
			var rad := sqrt(randf()) * (arena_radius - 2.4)
			var candidate := arena_center + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			var clear := true
			for prev in points:
				if _flat_dist(candidate, prev) < 3.8:
					clear = false
					break
			if clear:
				chosen = candidate
				break
		points.append(chosen)

	for i in points.size():
		var pt := points[i]
		var big := (phase == 2 and _rain_waves_left == 0 and i == 0)
		var rad := 3.0 if big else 2.1
		var m := GVFX.mark(_effects, pt, Vector2.ONE * rad * 2.0, true, GVFX.DANGER_COLOR)
		var start_pos := pt + Vector3(2.6, 11.5, -1.8)
		var vis := GVFX.meteor_sprite(_effects, 3 if big else 2, start_pos, 4.1 if big else 2.75)
		_rain_meteors.append({
			"target": pt,
			"start": start_pos,
			"radius": rad,
			"mark": m,
			"visual": vis,
			"age": 0.0,
			"warn": warn + (0.28 if big else float(i) * 0.05),
			"big": big,
		})


func _update_meteor_rain(delta: float) -> void:
	if phase == 2:
		var to_center := (arena_center - _hero.global_position).slide(Vector3.UP)
		if to_center.length() > 1.2:
			_shift_hero(to_center.normalized() * 1.4 * delta)

	if _rain_waves_left > 0:
		_rain_wave_timer -= delta
		if _rain_wave_timer <= 0.0:
			_spawn_meteor_rain_wave()

	for i in range(_rain_meteors.size() - 1, -1, -1):
		var item := _rain_meteors[i]
		item.age += delta
		var p := clampf(float(item.age) / float(item.warn), 0.0, 1.0)
		if is_instance_valid(item.mark):
			item.mark.mesh.material.set_shader_parameter("progress", p)
		var s_start: Vector3 = item.start
		var s_target: Vector3 = item.target
		if is_instance_valid(item.visual):
			item.visual.global_position = s_start.lerp(s_target + Vector3.UP * 0.75, pow(p, 1.9))
		if p >= 1.0:
			var pt: Vector3 = item.target
			var rad: float = item.radius
			var big: bool = item.big
			if is_instance_valid(item.mark):
				item.mark.queue_free()
			if is_instance_valid(item.visual):
				item.visual.queue_free()
			_rain_meteors.remove_at(i)
			GVFX.slam(get_parent(), pt, rad * 2.35, GVFX.GOLD_COLOR if big else GVFX.PULL_COLOR, 0.6)
			GVFX.burst(get_parent(), pt, rad * 2.25, GVFX.PULL_COLOR)
			if big:
				SCREEN.play(self, 0.75)
			var offset := (_hero.global_position - pt).slide(Vector3.UP)
			if offset.length() <= rad:
				var push_dir := offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
				_push_vel = push_dir * (10.2 if big else 6.6)
				_push_time = 0.24
				_hit(pt, attack_damage * (1.15 if big else 0.85), true)

	if _rain_waves_left <= 0 and _rain_meteors.is_empty():
		_recover(1.1)


# ==============================================================================
# SKILL 5: ORBITAL CRUSH (Vành Đai Quỹ Đạo)
# ==============================================================================
func _start_orbital_crush() -> void:
	var count := 4 if phase == 1 else 6
	var dur := 2.9 if phase == 1 else 2.65
	for i in count:
		var ang := float(i) * TAU / float(count)
		var rock := GVFX.meteor_sprite(_effects, 0 if i % 2 == 0 else 1, global_position + Vector3(cos(ang), 0.0, sin(ang)) * 2.4 + Vector3.UP * 1.1, 2.1)
		_orbit_rocks.append({"node": rock, "angle": ang, "cooldown": 0.0})
	GVFX.vortex(_effects, global_position, 10.0, GVFX.PUSH_COLOR, dur * 0.5, true)
	_state(Move.ORBITAL_CRUSH, dur, "Vành Đai Quỹ Đạo · Luồn qua khe thiên thạch đang xoay!")


func _update_orbital_crush(delta: float, t: float) -> void:
	var expanding := t < 0.52
	var phase_t := t / 0.52 if expanding else (t - 0.52) / 0.48
	var radius := lerpf(2.3, 9.6, smoothstep(0.0, 1.0, phase_t)) if expanding else lerpf(9.6, 2.3, smoothstep(0.0, 1.0, phase_t))
	var spin_speed := 1.65 if phase == 1 else 2.1

	var radial := (_hero.global_position - global_position).slide(Vector3.UP)
	if radial.length() > 1.0 and radial.length() < 11.2:
		var force_dir := radial.normalized() * (1.0 if expanding else -1.0)
		_shift_hero(force_dir * 1.6 * delta)

	for item in _orbit_rocks:
		var ang: float = float(item.angle) + delta * spin_speed
		item.angle = ang
		item.cooldown = maxf(0.0, float(item.cooldown) - delta)
		var pos := global_position + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
		if is_instance_valid(item.node):
			item.node.global_position = pos + Vector3.UP * 1.1
		if float(item.cooldown) <= 0.0 and _flat_dist(_hero.global_position, pos) <= 1.22:
			item.cooldown = 0.65
			_hit(pos, attack_damage * 0.75, true)

	if t >= 1.0:
		GVFX.burst(get_parent(), global_position, 5.2, GVFX.PULL_COLOR)
		_recover(0.95)


# ==============================================================================
# SKILL 6: SINGULARITY SLAM / PLANETARY DEVASTATION (Phase 2 Ultimate!)
# ==============================================================================
func _start_singularity_slam() -> void:
	global_position = arena_center
	var dur := 2.2
	var impact_r := 5.5
	var pull_r := 11.2
	_marks.append(GVFX.mark(_effects, arena_center, Vector2.ONE * pull_r * 2.0, true, GVFX.PULL_COLOR))
	_marks.append(GVFX.mark(_effects, arena_center, Vector2.ONE * impact_r * 2.0, true, GVFX.DANGER_COLOR))
	GVFX.vortex(_effects, arena_center, pull_r * 1.75, GVFX.PULL_COLOR, dur, true)
	_mega_start = arena_center + Vector3(0.0, 14.0, -1.8)
	_mega_meteor = GVFX.meteor_sprite(_effects, 3, _mega_start, 7.2)
	_mega_meteor.scale = Vector3.ONE * 0.45
	_state(Move.SINGULARITY_SLAM, dur, "THIÊN THẠCH HỦY DIỆT · Lướt ra ngoài vòng đỏ!")


func _update_singularity_slam(delta: float, t: float) -> void:
	for m in _marks:
		if is_instance_valid(m):
			m.mesh.material.set_shader_parameter("progress", t)
	var to_center := (arena_center - _hero.global_position).slide(Vector3.UP)
	var dist := to_center.length()
	if dist > 1.2 and dist <= 11.4:
		var pull_mult := 4.2 if t < 0.78 else 2.1
		_shift_hero((to_center / dist) * pull_mult * delta)

	if is_instance_valid(_mega_meteor):
		var drop_t := pow(t, 2.2)
		_mega_meteor.global_position = _mega_start.lerp(arena_center + Vector3.UP * 2.0, drop_t)
		_mega_meteor.scale = Vector3.ONE * lerpf(0.45, 1.12, smoothstep(0.0, 0.85, t))

	if t < 1.0:
		return

	_pose("attack")
	SCREEN.play(self, 0.98)
	GVFX.slam(get_parent(), arena_center, 12.2, GVFX.GOLD_COLOR, 0.82)
	BattleFX.play_skill_sound(self, "fire_impact", -0.24)
	Impact.floor_burst(self, Impact.FRACTURE, arena_center, 5.5, GVFX.GOLD_COLOR, 1.15)
	Impact.lance(self, arena_center, 5.4, GVFX.PULL_COLOR)
	GVFX.vortex(get_parent(), arena_center, 12.0, GVFX.PUSH_COLOR, 0.7, true)

	var offset := (_hero.global_position - arena_center).slide(Vector3.UP)
	if offset.length() <= 5.5:
		var push_dir := offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
		_push_vel = push_dir * 17.0
		_push_time = 0.36
		_hit(arena_center, attack_damage * 1.35, true)
	elif offset.length() <= 9.0:
		_push_vel = offset.normalized() * 10.5
		_push_time = 0.25

	_recover(2.0)
	hint = "Thiên thạch đã vỡ · Phản công!"


# ==============================================================================
# HELPERS & DAMAGE / PHASE TRANSITION
# ==============================================================================
func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _segment_hits_hero(a: Vector3, b: Vector3, width: float) -> bool:
	var p := _hero.global_position
	var flat_a := Vector3(a.x, deck_y, a.z)
	var flat_b := Vector3(b.x, deck_y, b.z)
	var flat_p := Vector3(p.x, deck_y, p.z)
	var closest := Geometry3D.get_closest_point_to_segment(flat_p, flat_a, flat_b)
	return flat_p.distance_to(closest) <= width


func _hit(source: Vector3, dmg: float, allow_multi := false) -> void:
	if (not allow_multi and _struck) or _hero.global_position.y > deck_y + 2.8:
		return
	if not allow_multi:
		_struck = true
	var direction := (_hero.global_position - source).slide(Vector3.UP).normalized()
	if direction.is_zero_approx():
		direction = Vector3.BACK
	var hurt := _hero.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
	if hurt != null:
		hurt.take_damage(direction, dmg, self)


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func _on_feedback_health_changed(current: float, maximum: float) -> void:
	if phase == 1 and current <= 0.0:
		return
	super._on_feedback_health_changed(current, maximum)


func take_damage(damage: float) -> void:
	if not active or invincible or health <= 0.0 or damage <= 0.0:
		return
	super.take_damage(damage)
	_flash = 0.12
	if health <= 0.0 and phase == 1:
		_clear()
		_immune(true)
		sprite.show()
		sprite.modulate = Color.WHITE
		_cel = -1
		_pose_time = 0.0
		_state(Move.ASCEND, ASCEND_TIME, "Tâm Điểm Hố Đen thức tỉnh!")
		GVFX.slam(get_parent(), global_position, 8.0, GVFX.GOLD_COLOR, 0.7)
		GVFX.burst(get_parent(), global_position, 8.2, GVFX.PULL_COLOR)
		SCREEN.play(self, 0.72)
	elif health <= 0.0:
		active = false
		_well.hide()
		singularity_changed.emit(0.0)
		_clear()
		_immune(true)
		_pose("fall")
		GVFX.slam(get_parent(), global_position, 10.0, GVFX.GOLD_COLOR, 0.78)
		GVFX.burst(get_parent(), global_position, 9.6, GVFX.PULL_COLOR)
		SCREEN.play(self, 0.9)
		defeated.emit()
		var fade := create_tween()
		fade.tween_interval(0.95)
		fade.tween_property(sprite, "scale", Vector3.ONE * 0.01, 0.45)
		fade.tween_callback(queue_free)


func _exit_tree() -> void:
	_clear()
