extends Node

signal finished(skill_id: String)
signal aborted

const DURATION := 1.6
const IMPACT := 0.66
const BURSTS := {"wind": "arcane/mana-burst", "fire": "fire/fire-ring", "ice": "ice/frost-nova", "lightning": "lightning/thunderclap"}
# Contact time in the source sheet, playback speed.
const BURST_TIMING := {"wind": Vector2(0.22, 2.3), "fire": Vector2(0.32, 2.7), "ice": Vector2(0.52, 2.7), "lightning": Vector2(0.12, 1.65)}
const FIRE_SPIRIT := preload("res://assets/effects/fire_god/fire_god_stand.png")
const GOLD := Color("ffde93")
var _tree: SceneTree
var _player: Player
var _camera: Camera3D
var _skill_id: String
var _accent: Color
var _tier: int
var _elapsed := 0.0
var _resolved := false
var _was_paused := false
var _overlay: CanvasLayer
var _stage: Node2D
var _hero: Sprite2D
var _effect: AnimatedSprite2D
var _form: String
var _poses := {}
var _guardian: Sprite2D
var _burst: AnimatedSprite2D
var _titles: Node2D


func begin(player: Player, skill_id: String, camera: Camera3D) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		_resolve(false)
		return
	_player = player
	_camera = camera
	_tree = get_tree()
	_skill_id = skill_id
	_was_paused = _tree.paused
	_tree.paused = true
	_form = skill_id.get_slice("_", 1)
	_accent = _element_color(_form)
	_tier = GameManager.skill_visual_tier(skill_id)
	_overlay = CanvasLayer.new()
	_overlay.name = "UltimateCinematicOverlay"
	_overlay.layer = 42 # Above floating damage and combat HUD.
	add_child(_overlay)
	_stage = Node2D.new()
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay.add_child(_stage)
	_stage.draw.connect(_draw_backdrop)

	_effect = _make_effect("%s/c%d" % [_form, _tier], 146.0)
	_effect.name = "ElementalBurst"
	_effect.play()
	if _form == "fire":
		_guardian = Sprite2D.new()
		_guardian.texture = FIRE_SPIRIT
		_guardian.hframes = 4
		_guardian.vframes = 2
		_guardian.scale = Vector2.ONE * (154.0 if _tier == 2 else 132.0) / (FIRE_SPIRIT.get_width() / 4.0)
		_stage.add_child(_guardian)
	_burst = _make_effect(BURSTS[_form], 404.0 if _tier == 2 else 322.0)
	if _form == "wind":
		_burst.modulate = _accent
	_hero = Sprite2D.new()
	_hero.texture = player.sprite.texture
	_hero.hframes = player.sprite.hframes
	_hero.vframes = player.sprite.vframes
	_stage.add_child(_hero)
	for clip in ["attack_right", "jump_right", "fall_right", "attack_down"]:
		var anim := player.anim_player.get_animation(clip)
		var track := anim.find_track(^"Sprite3D:frame", Animation.TYPE_VALUE)
		var sequence: Array[int] = []
		for i in anim.track_get_key_count(track):
			sequence.append(int(anim.track_get_key_value(track, i)))
		_poses[clip] = sequence

	_titles = Node2D.new()
	_stage.add_child(_titles)
	var title := _ultimate_title(skill_id)
	if _tier == 2:
		title = GameManager.PROGRESSION.UPGRADE_NAMES[_form][2]
	var band := ColorRect.new()
	band.color = Color("090b20")
	band.position = Vector2(-148, 58)
	band.size = Vector2(296, 39)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titles.add_child(band)
	for y in [57, 97]:
		var trim := ColorRect.new()
		trim.position = Vector2(-148, y)
		trim.size = Vector2(296, 1)
		trim.color = GOLD if _tier == 2 else _accent
		trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_titles.add_child(trim)
	_caption(_element_title(_form) + ("  II" if _tier == 2 else "  I"), 58, 10, _accent)
	_caption(title.to_upper(), 71, 18, Color("fff6d7"))
	_animate(0.0)


func _caption(text: String, y: int, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
	label.add_theme_font_size_override("font_size", font_size * 2)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("090b20"))
	label.add_theme_constant_override("outline_size", 5)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	label.size = Vector2(640, 52)
	label.scale = Vector2.ONE * 0.5
	label.position = Vector2(-160, y)
	_titles.add_child(label)


func _process(delta: float) -> void:
	if _resolved:
		return
	if not is_instance_valid(_player) or not is_instance_valid(_camera):
		_resolve(false)
		return
	_elapsed += delta
	_animate(minf(1.0, _elapsed / DURATION))
	if _elapsed >= DURATION:
		_resolve(true)


func _make_effect(id: String, width: float) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = BattleVFX.prepare_frames("pixelfx", id)
	var meta: Dictionary = BattleVFX._pixel_frames_cache[id + ":metadata"]
	sprite.centered = false
	sprite.offset = -Vector2(meta.pivot[0], meta.pivot[1])
	sprite.scale = Vector2.ONE * width / float(meta.frameSize[0])
	_stage.add_child(sprite)
	return sprite


# Read only the frame tracks. No combat callbacks or movement on the real Player.
func _pose(clip: String, progress: float) -> void:
	var frames: Array = _poses[clip]
	_hero.frame = frames[roundi(clampf(progress, 0.0, 1.0) * (frames.size() - 1))]


func _animate(t: float) -> void:
	var view := get_viewport().get_visible_rect().size
	_stage.position = view * 0.5
	_stage.scale = Vector2.ONE * minf(view.x / 320.0, view.y / 216.0)
	_stage.modulate.a = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.91, 1.0, t))
	var rise := clampf((t - 0.14) / 0.26, 0.0, 1.0)
	var fall := clampf((t - 0.52) / (IMPACT - 0.52), 0.0, 1.0)
	var lift := 1.0 - pow(1.0 - rise, 2.0) - fall * fall
	var close_up := smoothstep(0.28, 0.43, t) - smoothstep(0.52, 0.61, t)
	var recoil := sin(clampf((t - IMPACT) / 0.17, 0.0, 1.0) * PI)
	var travel := smoothstep(0.11, IMPACT, t)
	var x := -68.0 * (1.0 - travel)
	match _form:
		"wind": x -= 50.0 * sin(travel * TAU)
		"fire": x += 45.0 * smoothstep(0.43, IMPACT, t)
		"ice": x *= 0.25
		"lightning": x += 72.0 * (smoothstep(0.21, 0.28, t) - smoothstep(0.49, 0.55, t))
	var drop := 9.0 * sin(PI * minf(t / 0.14, 1.0))
	var shake := 3.5 * maxf(0.0, 1.0 - absf(t - IMPACT - 0.025) * 17.0)
	_hero.position = Vector2(x, 9.0 + drop - 67.0 * lift + 35.0 * close_up - 24.0 * fall * fall + recoil * 5.0)
	_hero.position.y += shake * sin(t * 310.0)
	_hero.scale = Vector2.ONE * (1.65 + close_up * 1.65 + 0.55 * travel)
	if t < 0.14:
		_pose("attack_right", t * 2.2)
	elif t < 0.36:
		_pose("jump_right", rise)
	elif t < 0.54:
		_pose("attack_down", (t - 0.36) * 3.5)
	elif t < IMPACT:
		_pose("fall_right", fall)
	else:
		_pose("attack_down", 0.65 + (t - IMPACT) * 1.9)

	_effect.position = _hero.position + Vector2(0, 39 + 26 * close_up)
	_effect.modulate.a = 1.0 - smoothstep(0.59, IMPACT, t) * 0.65
	# Sample each sheet relative to its own contact frame, even if a render frame is skipped.
	var timing: Vector2 = BURST_TIMING[_form]
	var seconds := timing.x + (t - IMPACT) * DURATION * timing.y
	_burst.visible = seconds >= 0.0
	var frames := _burst.sprite_frames
	_burst.frame = clampi(floori(seconds * frames.get_animation_speed("default")), 0, frames.get_frame_count("default") - 1)
	_burst.position = Vector2(0, 28 + shake * sin(t * 310.0))
	if _guardian:
		_guardian.position = Vector2(-95 + 34 * fall, 32 - 60 * smoothstep(0.26, 0.51, t))
		_guardian.modulate.a = smoothstep(0.29, 0.54, t)
		_guardian.frame = clampi(floori((t - 0.53) * 16.0) + 4, 4, 7) if t >= 0.53 else int(t * 12) % 4
	_titles.modulate.a = smoothstep(0.49, 0.7, t)
	_titles.position.x = (1.0 - _titles.modulate.a) * -78
	_stage.queue_redraw()


func _draw_backdrop() -> void:
	var t := _elapsed / DURATION
	var half := get_viewport().get_visible_rect().size / _stage.scale * 0.5
	var center := Vector2(0, -20)
	var pulse := maxf(0.0, 1.0 - absf(t - IMPACT) * 11.0)
	var sky: Color = {"fire": Color("631622"), "ice": Color("104675"), "wind": Color("065553"), "lightning": Color("451a6d")}[_form]
	_stage.draw_rect(Rect2(-half, half * 2), Color("07071b"))
	for i in 32:
		_stage.draw_circle(center, (32 - i) * 8, Color(sky.lightened(pulse * 0.55), 0.095))
	# Flecks and silhouettes drift in separate planes below the airborne caster.
	for i in 70:
		var star := Vector2(sin(i * 31.7) * half.x, fposmod(i * 91.3 - t * 65, half.y * 2) - half.y)
		_stage.draw_rect(Rect2(star, Vector2.ONE * (1 + i % 2)), Color(_accent, 0.5 + 0.4 * sin(t * 17 + i)))
	for layer in 2:
		var ground := PackedVector2Array([Vector2(-half.x, half.y)])
		for i in 81:
			var x := lerpf(-half.x, half.x, i / 80.0)
			var y := 26.0 + 17 * layer + 7 * sin(i * 0.64 + layer) - 16 * absf(sin(i * 2.11 + layer))
			ground.append(Vector2(x, y - _hero.position.y * (0.1 + layer * 0.15)))
		ground.append(Vector2(half.x, half.y))
		_stage.draw_colored_polygon(ground, Color("0a0b21b0") if layer == 0 else Color("08091c"))
	var radius := 64.0 + 14 * sin(t * PI) + pulse * 12
	for ring in _tier:
		var r := radius + 9 * ring
		var spin := t * (1.2 if ring == 0 else -0.9)
		var ink := _accent if ring == 0 else GOLD
		for i in 12:
			var angle := spin + i * TAU / 12.0
			var point := center + Vector2.from_angle(angle) * r
			_stage.draw_arc(center, r, angle + 0.05, angle + 0.47, 12, Color(ink, 0.6), 1.0)
			_stage.draw_line(point - Vector2.UP * 3, point + Vector2.UP * 3, ink)
			_stage.draw_line(point - Vector2.RIGHT * 2, point + Vector2.RIGHT * 2, ink)
	_draw_element(t, center)
	var wave := clampf((t - IMPACT) / 0.28, 0.0, 1.0)
	if wave > 0.0 and wave < 1.0:
		var origin := Vector2(0, 16)
		var reach := sqrt(wave) * half.length()
		for i in 58:
			var ray := Vector2.from_angle(i * 2.4)
			var tip := origin + ray * reach * (0.6 + fmod(i * 0.37, 0.4))
			_stage.draw_line(tip, tip - ray * pulse * 55, Color(GOLD if i % 3 == 0 else _accent, 1.0 - wave), 1 + i % 3)
		_stage.draw_arc(origin, reach * 0.75, 0, TAU, 96, Color(_accent, 1.0 - wave), 3)
		_stage.draw_rect(Rect2(-half, half * 2), Color(_accent, pulse * 0.32))


func _draw_element(t: float, center: Vector2) -> void:
	var power := smoothstep(0.13, 0.55, t)
	if power < 0.01: return
	match _form:
		"wind":
			for i in 5:
				var angle := TAU * t + i * TAU / 5.0
				for line in 5:
					_stage.draw_arc(center, 105 - 8 * line, angle, angle + (1.2 - line * 0.21) * power, 28, Color(_accent, 0.85 - line * 0.14), 2)
		"ice":
			for i in 8:
				var x := (i - 3.5) * 38.0
				var root := Vector2(x * 0.8, 54)
				var peak := root + Vector2(x * 0.36, -(70 + 35 * sin(i * 4.4))) * power
				var ridge := root.lerp(peak, 0.72)
				for side in [-1, 1]:
					var points := PackedVector2Array([root, ridge + Vector2(14 * side * power, 0), peak, ridge])
					_stage.draw_colored_polygon(points, Color(_accent, (0.5 + 0.3 * side) * power))
		"lightning":
			var tick := int(t * 16)
			for side in [-1, 1]:
				var last := center + Vector2(0, 50)
				for j in range(1, 14):
					var tip := last + Vector2(side * (12 + 9 * sin(j * 5 + tick)), -11 + 19 * sin(tick + j * 2 + side))
					_stage.draw_line(last, tip, Color("b467ff", 0.55 * power), 6)
					_stage.draw_line(last, tip, Color(GOLD, power), 1.7)
					last = tip
		"fire":
			for i in 38:
				var pos := Vector2(sin(i * 4.3 + t) * 168, 57 - fposmod(t * 190 + i * 29, 167))
				_stage.draw_line(pos, pos + Vector2(2, -6), Color(GOLD, power), 2)


func _element_color(element: String) -> Color:
	match element:
		"fire": return Color("ff7958")
		"ice": return Color("72d8ff")
		"lightning": return Color("ffe56a")
		_: return Color("78f0cf")


func _element_title(element: String) -> String:
	match element:
		"fire": return "HỎA · TUYỆT KỸ"
		"ice": return "BĂNG · TUYỆT KỸ"
		"lightning": return "LÔI · TUYỆT KỸ"
		_: return "PHONG · TUYỆT KỸ"


func _ultimate_title(skill_id: String) -> String:
	var names := {
		"ultimate_wind_1": "Cái Chết Tựa Cơn Gió",
		"ultimate_wind_2": "Trăng Tối",
		"ultimate_fire_1": "Hỏa Kiếm",
		"ultimate_fire_2": "Hỏa Thần Giáng Lâm",
		"ultimate_ice_1": "Chân Băng",
		"ultimate_ice_2": "Kỷ Băng Hà",
		"ultimate_lightning_1": "Tâm Bão",
		"ultimate_lightning_2": "Thiên Lôi",
	}
	return str(names.get(skill_id, skill_id.replace("_", " ")))


func _resolve(completed: bool) -> void:
	if _resolved:
		return
	_resolved = true
	if is_instance_valid(_overlay):
		_overlay.hide()
	if _tree != null:
		_tree.paused = _was_paused
	if completed:
		finished.emit(_skill_id)
	else:
		aborted.emit()
	if not is_queued_for_deletion() and is_inside_tree():
		queue_free()


func _exit_tree() -> void:
	if not _resolved:
		_resolve(false)
