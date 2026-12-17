extends Node3D

const SPRITES := preload("res://assets/bosses/chronos/chronos_effects.tres")
const WARN := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const DAY := Color("ffac62")
const NIGHT := Color("93acff")
const RADIUS := 10.1
const HEAVY_RADIUS := 3.55
const HEAVY_WINDUP := 1.05

var boss
var hero: Player
var cast_name: StringName = &""
var sweeping := false
var sweep_angle := 0.0
var in_quicksand := false
var resolving_heavy := false
var _windup := 0.0
var _cast_angle := 0.0
var _minute_start := 0.0
var _elapsed := 0.0
var _sweep_hit := false
var _targets: Array[Vector3] = []
var _warnings: Array[MeshInstance3D] = []
var _hazards: Array[Dictionary] = []
var _visuals: Array[Dictionary] = []
var _hour_shadow: Sprite3D
var _hour_shadow_image: Image


func configure(actor: EnemyCharacter, player: Player) -> void:
	boss = actor
	hero = player
	var shadow_frame := SPRITES.get_frame_texture(&"hand_shadow", 0) as AtlasTexture
	_hour_shadow_image = shadow_frame.atlas.get_image().get_region(Rect2i(shadow_frame.region))
	_hour_shadow = Sprite3D.new()
	_hour_shadow.name = "HourShadow"
	_hour_shadow.texture = shadow_frame
	_hour_shadow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hour_shadow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hour_shadow.pixel_size = 0.17
	# Place the center of the tip pixel at the pivot and widen across the hand.
	_hour_shadow.offset = Vector2(29.5, -3.5)
	_hour_shadow.position.y = 0.048
	_hour_shadow.rotation.x = -PI / 2.0
	_hour_shadow.scale.y = 1.3
	add_child(_hour_shadow)
	_hour_shadow.hide()


func is_casting() -> bool:
	return cast_name != &""


func start_attack(action: StringName, hour: float, minute: float) -> String:
	cast_name = action
	_cast_angle = hour
	_minute_start = minute
	_targets.clear()
	var caption := ""
	match action:
		&"heavy":
			_windup = HEAVY_WINDUP
			_ring(global_position, HEAVY_RADIUS, DAY if not boss.night else NIGHT)
			caption = "Đập Trục Giờ · Lướt ra khỏi vòng hoặc đỡ khi lóe sáng"
		&"sweep":
			_windup = 1.2
			_ring(global_position, RADIUS, DAY)
			spawn_fx(&"minute_sweep", global_position, 0.31, 1.3)
			caption = "Kim Phút Quét · Né qua kim hoặc vào sát tâm"
		&"solar":
			_windup = 1.0
			_ring(global_position, 5.7, DAY)
			_ring(global_position, 4.35, DAY)
			caption = "Nhật Luân Chém · Tránh quỹ đạo bánh răng"
		&"meteor":
			_windup = 1.2
			var target := _floor_position(hero.global_position)
			_targets.append(target)
			for i in 4:
				_targets.append(_floor_position(target + axis(i * TAU / 4.0 + _minute_start) * 3.1))
			for point in _targets:
				_ring(point, 1.35, DAY)
				spawn_fx(&"day_meteor", point, 0.049, 1.56)
			caption = "Sao Băng Ban Ngày · Rời các vòng sáng"
		&"noon":
			_windup = 3.0
			_ring(global_position, RADIUS, DAY)
			_ring(global_position, 8.4, DAY)
			_hour_shadow.rotation.y = PI / 2.0 - hour
			_hour_shadow.show()
			caption = "Chính Ngọ · Đứng trong bóng của kim giờ"
		&"freeze":
			_windup = 1.0
			_ring(global_position, RADIUS, NIGHT)
			caption = "Thời Gian Đóng Băng · Lướt qua vòng đang khép"
		&"poison":
			_windup = 0.85
			_targets.append(global_position + axis(hour + PI) * 2.4)
			_ring(_targets[0], 0.8, NIGHT)
			caption = "Giờ Hấp Hối · Dùng mốc giờ để giải độc"
		&"sand":
			_windup = 1.0
			_targets.append(_floor_position(hero.global_position, 6.1))
			_ring(_targets[0], _sand_radius(), NIGHT)
			caption = "Cát Chảy · Ra khỏi vùng cát để chạy nhanh"
		&"midnight":
			_windup = 1.3
			_ring(global_position, RADIUS, NIGHT)
			caption = "Nửa Đêm · Mốc giờ giải hiệu ứng hồi chiêu chậm"
		&"chaos":
			_windup = 1.45
			_sector(hour + PI / 2.0, DAY)
			_sector(hour - PI / 2.0, NIGHT)
			caption = "Thời Gian Rối Loạn · Nửa sọc gây sát thương, nửa chấm làm chậm"
	for warning in _warnings:
		warning.set_duration(_windup)
	# The first warning pose begins immediately; the release pose follows the tell.
	if action == &"heavy":
		boss.play_heavy_pose()
	else:
		var cast := action not in [&"solar", &"sweep"]
		boss.play_attack_pose(cast)
		if cast:
			boss._sound("enemy_attack")
	return caption


func advance(delta: float) -> void:
	for i in range(_visuals.size() - 1, -1, -1):
		var entry := _visuals[i]
		entry.left -= delta
		if entry.left <= 0.0:
			entry.node.queue_free()
			_visuals.remove_at(i)
	_tick_hazards(delta)
	if sweeping:
		_elapsed += delta
		var direction := -1.0 if boss.phase == 3 else 1.0
		sweep_angle = _minute_start + direction * TAU * minf(1.0, _elapsed / 1.35)
		var offset := hero.global_position - global_position
		var radius := Vector2(offset.x, offset.z).length()
		var angle := angle_to(hero.global_position)
		var gap := radius > 7.65 and absf(wrapf(angle + TAU / 24.0, 0.0, TAU / 12.0) - TAU / 24.0) < 0.105
		if not _sweep_hit and radius > 2.0 and radius <= RADIUS and not gap and absf(angle_difference(angle, sweep_angle)) < 0.16:
			_sweep_hit = boss.strike(0.25)
		if _elapsed >= 1.35:
			sweeping = false
			cast_name = &""
		return
	if cast_name == &"":
		return
	if cast_name == &"chaos":
		_cast_angle = boss.hour_angle()
		_warnings[0].rotation.y = PI - _cast_angle - PI / 2.0
		_warnings[1].rotation.y = PI - _cast_angle + PI / 2.0
	elif cast_name == &"noon":
		_hour_shadow.rotation.y = PI / 2.0 - boss.hour_angle()
	_windup -= delta
	for warning in _warnings:
		warning.advance(delta)
	if _windup <= 0.0 and cast_name != &"heavy":
		_resolve_cast()


func resolve_heavy_impact() -> void:
	_clear_warnings()
	var impact := _make_ring(global_position, HEAVY_RADIUS, Color("fff0bc") if not boss.night else Color("d4dbff"))
	_visuals.append({"node": impact, "left": 0.28})
	spawn_fx(&"night_warning" if boss.night else &"day_warning", global_position, 0.1, 0.3)
	if flat_distance(hero.global_position, global_position) <= HEAVY_RADIUS:
		resolving_heavy = true
		boss.strike(0.30 if not boss.night else 0.12)
		resolving_heavy = false
	cast_name = &""


func _resolve_cast() -> void:
	_clear_warnings()
	boss.play_attack_pose(cast_name not in [&"solar", &"sweep"])
	match cast_name:
		&"sweep":
			_elapsed = 0
			_sweep_hit = false
			sweeping = true
			sweep_angle = _minute_start
			_solar_gears()
		&"solar":
			_solar_gears()
		&"meteor":
			for point in _targets:
				if flat_distance(hero.global_position, point) <= 1.35:
					boss.strike(0.15)
		&"noon":
			var direction: float = boss.hour_angle()
			var effect := spawn_fx(&"high_noon", global_position, 0.325, 0.73)
			effect.rotation.y = -direction + PI * 0.75
			effect.set_frame_and_progress(1, 0.0)
			if not noon_safe(hero.global_position):
				boss.strike(0.4)
		&"freeze":
			var ring := _make_ring(global_position, RADIUS, NIGHT)
			_hazards.append({"kind": &"freeze", "node": ring, "left": 2.55, "age": 0.0, "hit": false, "angle": 0.0})
			_add_hazard(&"poison", &"dying_hour", global_position + axis(_cast_angle + PI) * 2.4, 5.5, 0.044)
		&"poison":
			_add_hazard(&"poison", &"dying_hour", _targets[0], 5.5, 0.044)
		&"sand":
			_add_hazard(&"sand", &"quicksand", _targets[0], 7.0, _sand_radius() * 0.031)
		&"midnight":
			spawn_fx(&"midnight", global_position, 0.31, 1.0)
			boss.strike(0.04, &"midnight")
		&"chaos":
			var effect := spawn_fx(&"time_chaos", global_position, 0.31, 1.05)
			effect.rotation.y = -_cast_angle
			if sin(angle_to(hero.global_position) - _cast_angle) >= 0.0:
				boss.strike(0.23)
			else:
				boss.strike(0.04, &"midnight")
	if not sweeping:
		cast_name = &""


func _tick_hazards(delta: float) -> void:
	in_quicksand = false
	for i in range(_hazards.size() - 1, -1, -1):
		var item := _hazards[i]
		var node := item.node as Node3D
		item.left -= delta
		item.age += delta
		if item.left <= 0.0:
			node.queue_free()
			_hazards.remove_at(i)
			continue
		match item.kind:
			&"solar":
				item.angle += delta * 1.55
				node.global_position = global_position + axis(item.angle) * 5.05 + Vector3.UP * 0.08
				if not item.hit and flat_distance(hero.global_position, node.global_position) < 0.83:
					item.hit = boss.strike(0.20)
			&"poison":
				var destination := _floor_position(hero.global_position)
				node.global_position = node.global_position.move_toward(destination + Vector3.UP * 0.45, delta * 3.1)
				if not item.hit and flat_distance(hero.global_position, node.global_position) < 0.7:
					item.hit = boss.strike(0.04, &"poison")
					if item.hit:
						item.left = 0.12
			&"sand":
				in_quicksand = in_quicksand or (hero.is_on_floor() and flat_distance(hero.global_position, node.global_position) < _sand_radius())
			&"freeze":
				var radius := lerpf(RADIUS, 1.2, item.age / 2.55)
				node.scale = Vector3(radius / RADIUS, 1.0, radius / RADIUS)
				if not item.hit and absf(flat_distance(hero.global_position, global_position) - radius) < 0.5:
					item.hit = boss.strike(0.04, &"freeze")
					if item.hit:
						spawn_fx(&"freeze_time", hero.global_position, 0.035, 0.42)
			&"obstacle":
				item.angle -= delta * 0.94
				node.position = axis(item.angle) * 6.65 + Vector3.UP * 0.5


func _solar_gears() -> void:
	for i in 3:
		var angle := _cast_angle + i * TAU / 3.0
		_add_hazard(&"solar", &"solar_gears", global_position + axis(angle) * 5.05, 4.2, 0.024, angle)


func _sand_radius() -> float:
	return 3.25 if boss.phase >= 2 else 2.65


func _add_hazard(kind: StringName, animation: StringName, point: Vector3, life: float, pixel: float, heading: float = 0.0) -> void:
	var effect := _new_fx(animation, pixel, kind == &"poison")
	effect.global_position = point + Vector3.UP * (0.45 if kind == &"poison" else 0.045)
	_hazards.append({"kind": kind, "node": effect, "left": life, "age": 0.0, "hit": false, "angle": heading})


func spawn_obstacle(angle: float) -> void:
	var obstacle := AnimatableBody3D.new()
	obstacle.name = "RollingGear"
	obstacle.collision_layer = 1
	obstacle.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.62
	cylinder.height = 1.0
	shape.shape = cylinder
	obstacle.add_child(shape)
	add_child(obstacle)
	obstacle.position = axis(angle) * 6.65 + Vector3.UP * 0.5
	var effect := _new_fx(&"rolling_obstacle", 0.028, true)
	effect.reparent(obstacle, false)
	_hazards.append({"kind": &"obstacle", "node": obstacle, "left": 5.0, "age": 0.0, "hit": false, "angle": angle})


func spawn_fx(animation: StringName, point: Vector3, pixel: float, lifetime: float, standing: bool = false) -> AnimatedSprite3D:
	var effect := _new_fx(animation, pixel, standing)
	effect.global_position = point + Vector3.UP * 0.075
	_visuals.append({"node": effect, "left": lifetime})
	return effect


func _new_fx(animation: StringName, pixel: float, standing: bool) -> AnimatedSprite3D:
	var effect := AnimatedSprite3D.new()
	effect.sprite_frames = SPRITES
	effect.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	effect.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	effect.pixel_size = pixel
	if standing:
		effect.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		effect.rotation.x = -PI / 2.0
		effect.scale.y = 1.3
	add_child(effect)
	effect.play(animation)
	return effect


func _ring(point: Vector3, radius: float, tint: Color) -> void:
	_warnings.append(_make_ring(point, radius, tint))


func _make_ring(point: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var outline := WARN.new()
	outline.setup_ring(radius, tint)
	add_child(outline)
	outline.global_position = point + Vector3.UP * 0.055
	return outline


func _sector(angle: float, tint: Color) -> void:
	var outline := WARN.new()
	outline.setup_sector(RADIUS, PI / 2.0, tint)
	add_child(outline)
	outline.position.y = 0.065
	outline.rotation.y = PI - angle
	_add_sector_marks(outline, tint)
	_warnings.append(outline)


func _add_sector_marks(outline: MeshInstance3D, tint: Color) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	var dash := BoxMesh.new()
	dash.size = Vector3(0.32 if tint == DAY else 0.14, 0.015, 0.14)
	dash.material = material
	for i in 12:
		var angle := (float(i) + 0.5) * PI / 12.0 - PI / 2.0
		var mark := MeshInstance3D.new()
		mark.mesh = dash
		mark.position = -axis(-angle) * (RADIUS - 0.42)
		mark.rotation.y = PI / 4.0 - angle if tint == DAY else 0.0
		outline.add_child(mark)


func _clear_warnings() -> void:
	_hour_shadow.hide()
	for warning in _warnings:
		warning.queue_free()
	_warnings.clear()


func clear() -> void:
	if cast_name == &"heavy" and is_instance_valid(boss._parry_cue):
		boss._parry_cue.queue_free()
	_clear_warnings()
	for items in [_visuals, _hazards]:
		for item in items:
			item.node.queue_free()
		items.clear()
	sweeping = false
	in_quicksand = false
	cast_name = &""


func _floor_position(point: Vector3, max_radius: float = 8.5) -> Vector3:
	var offset := point - global_position
	offset.y = 0.0
	return global_position + offset.limit_length(max_radius)


func angle_to(point: Vector3) -> float:
	var offset := point - global_position
	return atan2(offset.x, -offset.z)


func noon_safe(point: Vector3) -> bool:
	var local := _hour_shadow.to_local(point)
	# Sample the same opaque texel the ground sprite draws with nearest filtering.
	var pixel := Vector2(local.x, -local.y) / _hour_shadow.pixel_size - _hour_shadow.get_item_rect().position
	var texel := Vector2i(pixel.floor())
	return Rect2i(Vector2i.ZERO, _hour_shadow_image.get_size()).has_point(texel) \
		and _hour_shadow_image.get_pixelv(texel).a >= _hour_shadow.alpha_scissor_threshold


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func axis(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))
