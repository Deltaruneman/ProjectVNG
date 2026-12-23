extends EnemyCharacter
## All coordinates are on the stage's XZ plane. Only the pocket uses a
## separate island. Damage always enters the player's regular hurt area.
signal defeated
signal shift_requested(destination: Vector3)
const Art := preload("space_art.gd")
const ATLAS := preload("regent.png")
# Rows are hover, casting, lunge and collapse. Keep the crown anchored on turns.
const FRAMES := [
	Rect2(35,0,260,294),Rect2(347,0,260,294),Rect2(660,0,260,294),Rect2(976,0,260,294),
	Rect2(33,313,260,294),Rect2(345,313,260,294),Rect2(666,313,250,294),Rect2(952,289,302,318),
	Rect2(35,628,236,287),Rect2(278,628,316,287),Rect2(600,628,346,287),Rect2(970,628,280,287),
	Rect2(22,931,278,290),Rect2(338,931,270,290),Rect2(639,931,295,290),Rect2(955,931,296,290)
]
const FX := preload("res://scenes/enemies/spell_fx.gd")
var _frames := Art.frames(ATLAS, FRAMES)
var _row := 0
var _pose_time := 0.0
var _cel := -1
const CENTER := Vector3(0, 1, 0)
const VOID := Vector3(64, 1, 0)
const LINE_WIDTH := 1.12
const BLAST := 2.95
enum Move { REST, AIM, RUSH, HIDE, RELAY, OPEN, RIFT }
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


func _ready() -> void:
	damage_stagger_enabled = false
	status_effects_immune = true
	invincible = true
	set_meta("boss_intro_pending", true)
	super._ready()
	_effects.name = "Rifts"
	add_child(_effects)
	_effects.top_level = true
	_effects.global_transform = Transform3D.IDENTITY
	_pose("idle")


func _setup_boss_presentation() -> void:
	if not is_queued_for_deletion():
		var hud := preload("res://ui/boss_health_hud.gd").new()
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
	found_player = hero
	_hero = hero
	set_meta("boss_intro_pending", false)
	_recover(1.25)


func _pose(key: String) -> void:
	_row = {"idle":0, "cast":4, "dash":8, "fall":12}[key]
	_pose_time = 0.0
	sprite.flip_h = key == "dash" and _to.x > _from.x
	_animate(0.0)


func _animate(delta: float) -> void:
	_pose_time += delta
	var index := 0
	match _row:
		0: index = int(_pose_time * 5.0) % 4
		4: index = mini(3, int(_pose_time * 6.0))
		8: index = mini(3, int(_pose_time * 10.5))
		12: index = mini(3, int(_pose_time * 5.8))
	if _cel == _row + index:
		return
	_cel = _row + index
	var frame := _frames[_cel]
	sprite.texture = frame
	sprite.offset.y = (frame.get_height() - 294) * 0.5
	sprite.pixel_size = 0.0127


func _state(which: Move, seconds: float, message: String) -> void:
	move = which
	_elapsed = 0.0
	_duration = seconds
	hint = message
	_struck = false


func _clear() -> void:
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
	_pose("idle")
	_state(Move.REST, seconds, "")


func _physics_process(delta: float) -> void:
	_clock += delta
	_animate(delta)
	if health <= 0:
		return
	sprite.position.y = 1.8 + 0.12 * sin(_clock * 3.2)
	_flash = maxf(0, _flash - delta)
	sprite.modulate = Color(1, 0.46, 0.65) if _flash > 0 else (Color("ffd5fc") if phase == 2 else Color.WHITE)
	if not active or _hero.health <= 0 or _hero.is_talking:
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
				global_position = global_position.move_toward(_hero.global_position.slide(Vector3.UP) + Vector3.UP, delta * 3.6)
			if t >= 1.0:
				_next_move()
		Move.AIM:
			if t >= 1.0:
				_pose("dash")
				_state(Move.RUSH, 0.38, "")
		Move.RUSH:
			var before := global_position
			global_position = _from.lerp(_to, t)
			_sweep(before, global_position, LINE_WIDTH)
			if t >= 1.0:
				_recover(1.55)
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
				_recover(1.65)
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
				_recover(1.3)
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
	var which := _turn % (4 if phase == 2 else 3)
	_turn += 1
	var target := _hero.global_position
	target.y = 1
	_pose("cast")
	FX.play(self, FX.CHARGE, global_position + Vector3.UP*1.55, 3.5, Color("ff95f3"), 0.84)
	match which:
		0:
			_lane(target, false)
		1:
			_to = CENTER + (target - CENTER).limit_length(8.55)
			_immune(true)
			sprite.hide()
			Art.portal(_effects, global_position, false)
			Art.portal(_effects, _to, true)
			_mark = Art.mark(_effects, _to, Vector2.ONE * BLAST * 2.0, true)
			_state(Move.HIDE, 1.12, "Dịch ảnh · Rời khỏi vòng đỏ")
		2:
			_lane(target, true)
		3:
			Art.portal(_effects, global_position, true, 3.7)
			_state(Move.OPEN, 1.15, "Khe nứt mở · Tìm cổng xanh")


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
		_state(Move.RELAY, 2.65, "Đạn xuyên cổng · Né đường đỏ")
	else:
		Art.portal(_effects, _to, false)
		global_position = _from
		_state(Move.AIM, 0.98 if phase == 1 else 0.78, "Xuyên giới · Né sang bên")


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


func take_damage(damage: float) -> void:
	if not active or invincible or health <= 0 or damage <= 0:
		return
	super.take_damage(damage)
	_flash = 0.12
	if health <= 0:
		active = false
		_clear()
		_immune(true)
		_pose("fall")
		_burst(global_position)
		defeated.emit()
		var fade := create_tween()
		fade.tween_interval(0.84)
		fade.tween_property(sprite, "scale", Vector3.ONE * 0.01, 0.42)
		fade.tween_callback(queue_free)
	elif phase == 1 and health <= max_health * 0.5:
		phase = 2
		_turn = 3
