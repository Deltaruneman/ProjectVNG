extends EnemyCharacter
## All coordinates are on the stage's XZ plane. Only the pocket uses a
## separate island. Damage always enters the player's regular hurt area.
signal defeated
signal eclipse_changed(intensity: float)
signal shift_requested(destination: Vector3)
const Art := preload("space_art.gd")
@export var phase_two_hp := 210.0
@export var phase_two_damage := 3.0
const ASCENDED := preload("regent_ascended.png")
const WEAPONS := [
	preload("res://assets/items/equipment_evolution_v1/sword_evolution_2.png"),
	preload("res://assets/items/equipment_evolution_v1/spear_evolution_2.png"),
]
const ASCEND_TIME := 1.6
const SMALL_SIZE := 3.55
const LARGE_SIZE := 6.5
const VOLLEY_WARN := 1.1
const VOLLEY_FLIGHT := 0.86
const VOLLEY_WIDTH := 0.60
const ATLAS := preload("regent.png")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")
const SCREEN := preload("res://scenes/player/combat_screen.gd")
# Row four of the first sheet transforms. Row four of the second collapses.
var _frames := Art.animation_frames(ATLAS, 4)
var _ascended_frames := Art.animation_frames(ASCENDED, 4)
var _corona := MeshInstance3D.new()
var _eclipse := ShaderMaterial.new()
var _volley: Array[Dictionary] = []
var _row := 0
var _pose_time := 0.0
var _cel := -1
const CENTER := Vector3(0, 1, 0)
const VOID := Vector3(64, 1, 0)
const LINE_WIDTH := 1.12
const BLAST := 2.95
enum Move { REST, AIM, RUSH, HIDE, RELAY, OPEN, RIFT, COMBO, ASCEND, VOLLEY }
var active := false
var phase := 1
var hint := ""
var move := Move.REST
var _hero: Player
var _clock := 0.0
var _elapsed := 0.0
var _duration := 0.0
var _turn := 0
var _from: Vector3
var _to: Vector3
var _orb: AnimatedSprite3D
var _mark: MeshInstance3D
var _struck := false
var _effects := Node3D.new()
var _flash := 0.0
var _combo_pending := false
var _captured := false
var _combo_step := 0
var _saved_movement := true
var _saved_multiplier := 1.0
var _capture_at := Vector3.ZERO


func _ready() -> void:
	damage_stagger_enabled = false
	status_effects_immune = true
	invincible = true
	set_meta("boss_intro_pending", true)
	super._ready()
	_corona.name = "Eclipse"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 9.6
	_eclipse.shader = preload("eclipse.gdshader")
	_eclipse.set_shader_parameter("awakening", 0.0)
	quad.material = _eclipse
	_corona.mesh = quad
	_corona.position = Vector3(0, 0.4, -0.8)
	_corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.add_child(_corona)
	_effects.name = "Rifts"
	add_child(_effects)
	_effects.top_level = true
	_effects.global_transform = Transform3D.IDENTITY
	_pose("idle")


func _setup_boss_presentation() -> void:
	if not is_queued_for_deletion():
		var hud := preload("regent_hud.gd").new()
		hud.name = "AstralHUD"
		add_child(hud)
		# Leave a lane between the player's gauges and the local island map.
		var fit := func() -> void:
			var width := get_viewport().get_visible_rect().size.x
			var scale_factor := clampf((width-265.0)/280.0,0.52,0.82)
			hud.scale = Vector2.ONE * scale_factor
			hud.offset = Vector2(width*0.5*(1.0-scale_factor)+30, 8.0-44.0*scale_factor)
		get_viewport().size_changed.connect(fit)
		fit.call()


func _refresh_world_phase() -> void:
	# The two phases belong to the encounter, independent of the day cycle.
	pass


func begin(hero: Player) -> void:
	if active or health <= 0.0:
		return
	active = true
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	found_player = hero
	_hero = hero
	set_meta("boss_intro_pending", false)
	_recover(0.8)


func _pose(key: String) -> void:
	_row = {"idle":0, "cast":4, "dash":8, "fall":12}[key]
	_pose_time = 0.0
	sprite.flip_h = key == "dash" and _to.x > _from.x
	_animate(0.0)


func _animate(delta: float) -> void:
	_pose_time += delta
	if move == Move.ASCEND:
		var t := clampf(_pose_time / ASCEND_TIME, 0.0, 1.0)
		# Break the seal, spread the wings and reveal the second silhouette
		# during the flare. The second health pool only opens on landing.
		if t < 0.68:
			sprite.texture = _frames[12 + mini(3, int(t / 0.17))]
		else:
			sprite.texture = _ascended_frames[mini(3, int((t - 0.68) / 0.08))]
		sprite.pixel_size = lerpf(SMALL_SIZE, LARGE_SIZE, smoothstep(0.12, 0.97, t)) / sprite.texture.get_height()
		return
	var index := 0
	match _row:
		0: index = int(_pose_time * 5.0) % 4
		4: index = mini(3, int(_pose_time * 6.0))
		8: index = mini(3, int(_pose_time * 10.5))
		12: index = mini(3, int(_pose_time * 5.8))
	_show_frame(_row + index)


func _show_frame(index: int) -> void:
	if _cel == index:
		return
	_cel = index
	sprite.texture = _ascended_frames[index] if phase == 2 else _frames[index]
	sprite.pixel_size = (LARGE_SIZE if phase == 2 else SMALL_SIZE) / sprite.texture.get_height()


func _update_eclipse() -> void:
	var rising := move == Move.ASCEND
	var t := clampf(_pose_time / ASCEND_TIME, 0.0, 1.0) if rising else float(phase - 1)
	var surge := sin(t * PI) if rising else 0.0
	_corona.visible = (health > 0 or rising) and move not in [Move.COMBO, Move.RUSH, Move.RIFT]
	_eclipse.set_shader_parameter("clock", _clock)
	_eclipse.set_shader_parameter("surge", surge)
	sprite.position.y = lerpf(1.52, 2.65, t) + surge * 0.75 + 0.12 * sin(_clock * 3.2)
	var opacity := 1.0
	if active and (rising or phase == 2):
		var offset := _hero.global_position - global_position
		if offset.z > -4.0 and offset.z < 0.1:
			opacity = lerpf(0.38, 1.0, smoothstep(0.8, 2.9, absf(offset.x)))
	sprite.modulate.a = opacity
	_eclipse.set_shader_parameter("opacity", opacity)
	if rising:
		var strength := smoothstep(0.17, 0.92, t)
		_eclipse.set_shader_parameter("awakening", strength)
		eclipse_changed.emit(strength)


func _state(which: Move, seconds: float, message: String) -> void:
	move = which
	_elapsed = 0.0
	_duration = seconds
	hint = message
	_struck = false


func _clear() -> void:
	_volley.clear()
	for effect in _effects.get_children():
		effect.hide()
		effect.queue_free()
	_mark = null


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
	_clock += delta
	_animate(delta)
	_update_eclipse()
	if move == Move.ASCEND:
		if _pose_time >= ASCEND_TIME:
			phase = 2
			max_health = phase_two_hp
			attack_damage = phase_two_damage
			health = max_health
			_turn = 0
			_recover(0.75)
			SCREEN.play(self, 0.78)
			_burst(global_position)
		return
	if health <= 0:
		return
	_flash = maxf(0, _flash - delta)
	sprite.modulate = Color(Color(1, 0.46, 0.65) if _flash > 0 else Color.WHITE, sprite.modulate.a)
	if not active or _hero.health <= 0 or _hero.is_talking:
		if _captured:
			_release_capture()
		return
	_elapsed += delta
	var t := minf(1.0, _elapsed / _duration)
	if _mark:
		_mark.mesh.material.set_shader_parameter("progress", 1.0 if move == Move.RUSH else t)
	match move:
		Move.REST:
			var gap := _hero.global_position - global_position
			gap.y = 0
			if gap.length() > 2.65:
				global_position = global_position.move_toward(_hero.global_position.slide(Vector3.UP) + Vector3.UP, delta * (4.5 if phase == 2 else 3.6))
			if t >= 1.0:
				_next_move()
		Move.AIM:
			if t >= 1.0:
				_pose("dash")
				_state(Move.RUSH, 0.22, "")
		Move.RUSH:
			var before := global_position
			global_position = _from.lerp(_to, t)
			_sweep(before, global_position, LINE_WIDTH)
			if t >= 1.0 and move==Move.RUSH:
				_combo_pending=false
				_recover(0.85)
		Move.HIDE:
			if t >= 1.0:
				# Leave the hero room if they stayed at the centre of the burst.
				var away := (_to - CENTER).normalized()
				global_position = _to
				if _flat_distance(_hero.global_position, _to) < 1.75:
					global_position -= (Vector3.BACK if away.is_zero_approx() else away) * 1.9
				sprite.show()
				if _flat_distance(_hero.global_position, _to) <= BLAST:
					_hit(_to)
				_recover(0.9)
				Impact.floor_burst(self, Impact.COLLAPSE, _to, BLAST, Color("ff67c5"))
				_burst(_to)
		Move.RELAY:
			# The orb disappears into one gate, then resumes on a new axis.
			if t < 0.35:
				_orb.global_position = global_position.lerp(_orb.get_meta("entry"), t / 0.35) + Vector3.UP
			else:
				var p := (t - 0.35) / 0.65
				var before := _from.lerp(_to, maxf(0.0, p - delta / (_duration * 0.65)))
				var now := _from.lerp(_to, p)
				_orb.global_position = now + Vector3.UP
				_sweep(before, now, LINE_WIDTH)
			if t >= 1.0:
				_recover(0.8)
		Move.VOLLEY:
			_update_volley(delta)
		Move.COMBO:
			_update_combo(t)
		Move.OPEN:
			if t >= 1.0:
				_pocket()
		Move.RIFT:
			var escaped := _flat_distance(_hero.global_position, _to) < 1.68
			if escaped or t >= 1.0:
				if not escaped:
					_hit(VOID)
				_return_home()
				_recover(2.5 if escaped else 1.2)
				hint = "Phản công!" if escaped else ""


func _next_move() -> void:
	_clear()
	_combo_pending=false
	var order := [5,1,4,2,3,0,5,4,1,3] if phase==2 else [0,1,4,2,5]
	var which: int = order[_turn % order.size()]
	_turn += 1
	var target := _hero.global_position
	target.y = 1
	_pose("cast")
	FX.play(self, FX.CHARGE, global_position + Vector3.UP*1.55, 3.5, Color("ff95f3"), 0.84)
	match which:
		5:
			_start_volley(target)
		0:
			_lane(target, false)
		1:
			_to = CENTER + (target - CENTER).limit_length(8.55)
			_immune(true)
			sprite.hide()
			Art.portal(_effects, global_position, false)
			Art.portal(_effects, _to, true)
			_mark = Art.mark(_effects, _to, Vector2.ONE * BLAST * 2.0, true)
			_state(Move.HIDE, 0.72, "Dịch ảnh · Rời khỏi vòng đỏ")
		2:
			_lane(target, true)
		4:
			_combo_pending=true
			_lane(target,false)
			hint="Liên hoàn xuyên giới · Né cú bắt đầu!"
		3:
			Art.portal(_effects, global_position, true, 3.7)
			_state(Move.OPEN, 0.85, "Khe nứt mở · Tìm cổng xanh")


func _start_volley(target: Vector3) -> void:
	# Parallel chords leave safe lanes between the announced sword and spear paths.
	var rows := 3 if phase == 2 else 2
	var angle := 0.0 if _turn % 2 else PI * 0.5
	var across := Vector3.RIGHT.rotated(Vector3.UP, angle)
	var forward := Vector3.BACK.rotated(Vector3.UP, angle)
	var spacing := 2.4
	var offset := wrapf((target - CENTER).dot(across), -spacing * 0.5, spacing * 0.5)
	for i in range(-rows, rows + 1):
		var lateral := offset + spacing * i
		var half := sqrt(9.6 * 9.6 - lateral * lateral)
		var mid := CENTER + across * lateral
		var depth := clampf(6.2 - (target - CENTER).dot(forward), 2.5, half)
		var start := mid - forward * depth
		var finish := mid + forward * half
		Art.portal(_effects, start, true, 1.9)
		var lane := Art.mark(_effects, (start + finish) * 0.5, Vector2(half + depth, VOLLEY_WIDTH * 2), false, angle - PI * 0.5)
		var blade := Sprite3D.new()
		blade.texture = WEAPONS[(i + rows) % 2]
		blade.pixel_size = 2.05 / blade.texture.get_width()
		blade.position = start + Vector3.UP * 1.1
		blade.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -PI/2) * Basis(Vector3.BACK, PI * 0.75)
		blade.scale = Vector3.ONE * 0.25
		blade.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_effects.add_child(blade)
		_volley.append({"start":start, "end":finish, "blade":blade, "lane":lane, "delay":abs(i)*0.07})
	_state(Move.VOLLEY, VOLLEY_WARN + VOLLEY_FLIGHT + rows * 0.07, "Vạn binh · Đứng giữa hai vệt đỏ")


func _update_volley(delta: float) -> void:
	for shot in _volley:
		var elapsed: float = _elapsed - shot.delay
		shot.lane.mesh.material.set_shader_parameter("progress", clampf(elapsed / VOLLEY_WARN,0,1))
		shot.blade.scale = Vector3.ONE * clampf(elapsed / VOLLEY_WARN,0.25,1.0)
		if elapsed < VOLLEY_WARN or not shot.blade.visible:
			continue
		var t := minf(1.0, (elapsed - VOLLEY_WARN) / VOLLEY_FLIGHT)
		var before: Vector3 = shot.start.lerp(shot.end, maxf(0.0, t - delta / VOLLEY_FLIGHT))
		var now: Vector3 = shot.start.lerp(shot.end, t)
		shot.blade.position = now + Vector3.UP * 1.1
		_sweep(before, now, VOLLEY_WIDTH)
		if t >= 1.0:
			shot.blade.hide()
			shot.lane.hide()
	if _elapsed >= _duration:
		_recover(1.1)


func _lane(target: Vector3, relay: bool) -> void:
	var axis := Vector3.RIGHT.rotated(Vector3.UP, _turn * 1.16)
	var side := axis.cross(Vector3.UP)
	var center := CENTER + side * clampf((target-CENTER).dot(side), -8.1, 8.1)
	var half := sqrt(9.36 * 9.36 - center.distance_squared_to(CENTER))
	_from = center - axis * half
	_to = center + axis * half
	_mark = Art.mark(_effects, center, Vector2(half * 2, LINE_WIDTH * 2), false, atan2(-axis.z, axis.x))
	Art.portal(_effects, _from, true)
	if relay:
		var entry := global_position.move_toward(CENTER, 2.8)
		if entry.distance_to(global_position) < 1.0:
			entry = CENTER + Vector3.FORWARD * 3.0
		Art.portal(_effects, entry, false)
		_orb = FX.play(_effects, FX.ORB, global_position + Vector3.UP, 3.7, Color("ff80d4"))
		_orb.set_meta("entry", entry)
		_state(Move.RELAY, 1.65, "Đạn xuyên cổng · Né đường đỏ")
	else:
		Art.portal(_effects, _to, false)
		global_position = _from
		_state(Move.AIM, 0.72 if phase == 1 else 0.56, "Xuyên giới · Né sang bên")


func _pocket() -> void:
	_clear()
	_immune(true)
	global_position = VOID + Vector3.FORWARD * 1.3
	_to = VOID + Vector3(4.5 if _turn % 8 == 0 else -4.5, 0, -0.5)
	Art.portal(_effects, _to, false, 2.8)
	_mark = Art.mark(_effects, VOID, Vector2.ONE * 15.8, true)
	shift_requested.emit(VOID + Vector3.BACK * 3.25)
	_state(Move.RIFT, 4.5, "Hư giới · Chạy vào cổng xanh!")


func _return_home() -> void:
	global_position = CENTER + Vector3.FORWARD * 1.5
	shift_requested.emit(CENTER + Vector3.BACK * 1.8)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _sweep(a: Vector3, b: Vector3, width: float) -> void:
	var p := _hero.global_position
	p.y = 1.0
	var closest := Geometry3D.get_closest_point_to_segment(p, a, b)
	if p.distance_to(closest) <= width:
		if _combo_pending:
			_try_capture(a)
		else:
			_hit(a)


func _hit(source: Vector3) -> void:
	if _struck or _hero.global_position.y > 2.65 and move != Move.RIFT:
		return
	_struck = true
	var direction := (_hero.global_position - source).slide(Vector3.UP).normalized()
	var hurt := _hero.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.take_damage(direction, attack_damage, self)


func _burst(at: Vector3) -> void:
	FX.burst(get_parent(), at + Vector3.UP * 0.55, 7.8, Color("ff84de"))
	var star := Art.prop(_effects, "star", at + Vector3.UP, 3.5)
	star.offset = Vector2.ZERO
	var tween := star.create_tween()
	tween.tween_property(star, "scale", Vector3.ONE * 0.02, 0.28)
	tween.tween_callback(star.queue_free)


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func _on_feedback_health_changed(current: float, maximum: float) -> void:
	# The first depleted gauge is not an enemy death.
	if phase == 1 and current <= 0:
		return
	super._on_feedback_health_changed(current, maximum)


func take_damage(damage: float) -> void:
	if not active or invincible or health <= 0 or damage <= 0:
		return
	super.take_damage(damage)
	_flash = 0.12
	if health <= 0 and phase == 1:
		_release_capture()
		_combo_pending = false
		_clear()
		_immune(true)
		sprite.show()
		sprite.modulate = Color.WHITE
		sprite.flip_h = false
		_cel = -1
		_pose_time = 0.0
		_state(Move.ASCEND, ASCEND_TIME, "Nhật thực toàn phần")
		_burst(global_position)
	elif health <= 0:
		active = false
		_corona.hide()
		eclipse_changed.emit(0.0)
		_release_capture()
		_clear()
		_immune(true)
		_pose("fall")
		_burst(global_position)
		defeated.emit()
		var fade := create_tween()
		fade.tween_interval(0.84)
		fade.tween_property(sprite, "scale", Vector3.ONE * 0.01, 0.42)
		fade.tween_callback(queue_free)


func _try_capture(source: Vector3) -> void:
	if _struck or _hero.global_position.y>2.65: return
	_struck=true
	var before := _hero.health
	var hurt := _hero.get_node("Direction/HurtArea3D") as HurtArea3D
	hurt.take_damage((_hero.global_position-source).slide(Vector3.UP).normalized(),attack_damage*0.25,self)
	# Successful shield, dash, parry and other protections keep the opener from grabbing.
	if _hero.health>=before or _hero.health<=0: return
	_captured=true
	_combo_pending=false
	_saved_movement=_hero.movement_enabled
	_saved_multiplier=_hero.encounter_move_multiplier
	_hero.movement_enabled=false
	_hero.encounter_move_multiplier=0
	_hero.velocity=Vector3.ZERO
	_capture_at=CENTER+(_hero.global_position-CENTER).slide(Vector3.UP).limit_length(5)
	_capture_at.y=1
	_combo_step=0
	_clear()
	_pose("dash")
	_state(Move.COMBO,1.72,"Liên hoàn xuyên giới!")


func _update_combo(t: float) -> void:
	if not _captured: return
	if _hero.health<=0 or _hero.time_core.active:
		cancel_portal_combo()
		return
	_hero.velocity=Vector3.ZERO
	var height := pow(sin(t*PI*3.0),2.0)*5.0
	_hero.global_position=_capture_at+Vector3.UP*height
	var step := mini(9,int(t*9))
	if step>=_combo_step:
		_combo_step=step+1
		var angle := step*2.39996
		var side := Vector3(cos(angle),0,sin(angle))
		_capture_at=CENTER+side*3.6
		shift_requested.emit(_capture_at+Vector3.UP*height)
		global_position=_capture_at-side*1.9+Vector3.UP*height
		_combo_portal(global_position,step%2==0,step)
		_combo_portal(_capture_at+Vector3.UP*height,step%2!=0,step+2)
		SCREEN.play(_hero,0.8 if step%3==0 else 0.48)
		FX.burst(_effects,_capture_at+Vector3.UP*(height+1.0),3.6,Color("c9faff") if step%2==0 else Color("ff86ef"))
		_pose("dash")
		if step in [3,6,9]:
			var hurt := _hero.get_node("Direction/HurtArea3D") as HurtArea3D
			hurt.take_damage(side,attack_damage*(0.5 if step==9 else 0.28),self)
		if _effects.get_child_count()>24:
			var oldest := _effects.get_child(0)
			oldest.hide()
			oldest.queue_free()
	if t>=1:
		_release_capture()
		_recover(1.15)
		SCREEN.play(_hero,1.0)
		BattleFX.play_skill_sound(self, "heavy_contact")
		Impact.lance(self, _capture_at, 4.8, Color("8dfaff"))
		_burst(_capture_at)


func _release_capture() -> void:
	if not _captured: return
	_captured=false
	position.y=1.0
	if is_instance_valid(_hero):
		_hero.movement_enabled=_saved_movement
		_hero.encounter_move_multiplier=_saved_multiplier
		_hero.global_position=Vector3(_hero.global_position.x,1.05,_hero.global_position.z)
		_hero.velocity=Vector3.ZERO


func cancel_portal_combo() -> void:
	if not _captured: return
	_release_capture()
	_recover(1.15)


func _exit_tree() -> void:
	_release_capture()

func _combo_portal(at: Vector3,pink: bool,step: int) -> void:
	var ring := Art.portal(_effects,at,pink,2.1)
	ring.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	ring.rotation_degrees=Vector3(-20+step*12,step*29,-38+step*37)
	var turn := ring.create_tween()
	turn.tween_property(ring,"rotation:z",ring.rotation.z+0.7,0.18)
