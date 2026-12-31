extends EnemyCharacter
## B1. Lock the strike point before the claw falls so a dash can dodge it.
signal defeated

const SHEET := preload("void_combat.png")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const MARK := preload("res://levels/level_1/orbit_art/gravity_vfx.gd")
const VIOLET := Color("d479ff")
const Impact := preload("res://scenes/enemies/boss_impact.gd")
const RADIUS := 2.65
# Uneven padding around claws. Feet are at the bottom of each cut.
const CELLS := [
	Rect2(10, 4, 398, 376), Rect2(418, 4, 398, 376), Rect2(840, 4, 398, 376),
	Rect2(4, 410, 381, 376), Rect2(386, 405, 457, 376), Rect2(847, 415, 402, 376),
	Rect2(4, 836, 397, 376), Rect2(416, 836, 398, 376), Rect2(850, 836, 398, 376),
]
enum Step { WATCH, FADE, HIDDEN, WINDUP, SLASH, RECOVER, DYING }
var step := Step.WATCH
var phase := 1
var _hero: Player
var _poses: Array[AtlasTexture] = []
var _veil: ShaderMaterial
var _darkness := 0.0
var _elapsed := 0.0
var _strikes := 0
var _corner := 0
var _target := Vector3.ZERO
var _start := Vector3.ZERO
var _warning: MeshInstance3D
var _ground := 0.0


func _ready() -> void:
	damage_stagger_enabled = false
	set_meta("health_bar_top", 3.9)
	super._ready()
	_ground = global_position.y
	for cell in CELLS:
		var pose := AtlasTexture.new()
		pose.atlas = SHEET
		pose.region = cell
		pose.filter_clip = true
		_poses.append(pose)
	sprite.texture = _poses[0]
	sprite.pixel_size = 0.011
	sprite.shaded = false
	invincible = true
	set_meta("boss_intro_pending", true)
	set_physics_process(false)


func _setup_boss_presentation() -> void:
	# Use the story film instead of the standard AnimationPlayer showcase.
	add_to_group("bosses")
	var stage := get_parent()
	while stage != null and not stage is Stage:
		stage = stage.get_parent()
	if not is_instance_valid(stage) or not is_instance_valid(stage.player):
		invincible = false
		remove_meta("boss_intro_pending")
		return
	_hero = stage.player
	var story := stage.get_node_or_null("BasementStory")
	if story != null and not GameManager.flags.get("story_void_ascent", false):
		while story.busy or not _hero.can_interact() or get_tree().paused:
			if _hero.health <= 0.0 or GameManager.is_changing(): return
			await get_tree().process_frame
		await story.play_event("void_ascent", "story_void_ascent")
	if not is_inside_tree() or GameManager.is_changing():
		return
	var hud := preload("res://ui/boss_health_hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)
	var layer := CanvasLayer.new()
	layer.name = "Eclipse"
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil = ShaderMaterial.new()
	_veil.shader = preload("eclipse.gdshader")
	rect.material = _veil
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	found_player = _hero
	remove_meta("boss_intro_pending")
	invincible = false
	set_physics_process(true)


func _begin(next: Step) -> void:
	step = next
	$ClawLight.visible = next in [Step.WINDUP, Step.SLASH]
	_elapsed = 0.0
	if next == Step.FADE:
		_clear_warning()
		FX.burst(self, global_position + Vector3.UP, 3.5, VIOLET)
	elif next == Step.HIDDEN:
		invincible = true
		sprite.hide()
		$CollisionShape3D.set_deferred("disabled", true)
	elif next == Step.WINDUP:
		_ambush()
	elif next == Step.SLASH:
		sprite.texture = _poses[4]
		_clear_warning()
		BattleFX.play_skill_sound(self, "weapon_throw", -0.3)
		Impact.floor_burst(self, Impact.COLLAPSE, _target, RADIUS, VIOLET)
		FX.burst(self, _target + Vector3.UP, RADIUS * 1.5, VIOLET)
		var offset := _hero.global_position - _target
		if Vector2(offset.x, offset.z).length() <= RADIUS and absf(offset.y) < 2.4:
			var dir := _target - _start
			_hero.get_node("Direction/HurtArea3D").take_damage(dir.normalized(), attack_damage, self)
	elif next == Step.RECOVER:
		_strikes = 0


func _ambush() -> void:
	_target = _hero.global_position
	_target.y = _ground
	# Use the authored room bounds and avoid landing in the corner pillars.
	var center := _room_trigger.global_position
	var half := (_room_trigger.shape as BoxShape3D).size * 0.5
	_corner = (_corner + randi_range(1, 3)) % 4
	var best := -INF
	for i in 4:
		var angle := PI * 0.5 * ((_corner + i) % 4) + PI * 0.25
		var at := _target + Vector3(cos(angle), 0, sin(angle)) * 3.6
		at.x = clampf(at.x, center.x - half.x + 0.6, center.x + half.x - 0.6)
		at.z = clampf(at.z, center.z - half.z + 0.6, center.z + half.z - 0.6)
		var score := at.distance_to(_target) - i * 0.1
		if score > best:
			_start = at
			best = score
	global_position = _start
	sprite.texture = _poses[2]
	sprite.flip_h = _target.x > _start.x
	sprite.show()
	$CollisionShape3D.set_deferred("disabled", false)
	invincible = false
	_warning = MARK.mark(self, _target, Vector2.ONE * RADIUS * 2.0, true, VIOLET)
	_warning.top_level = true
	_warning.global_position = _target + Vector3.UP * 0.09
	FX.burst(self, _start + Vector3.UP, 3.0, VIOLET)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if step == Step.DYING:
		sprite.texture = _poses[mini(8, 6 + int(_elapsed * 4))]
		if _elapsed >= 0.84:
			set_physics_process(false)
			defeated.emit()
			queue_free()
		return
	if not is_instance_valid(_hero) or _hero.health <= 0.0 or GameManager.is_changing():
		_clear_warning()
		_veil.set_shader_parameter("amount", 0.0)
		return
	if _hero.is_talking or is_skill_frozen() or _skill_stun_running:
		_elapsed -= delta
		return
	phase = 2 if health <= max_health * 0.5 else 1
	var camera := get_viewport().get_camera_3d()
	if camera:
		var focus := camera.unproject_position(_hero.global_position + Vector3.UP)
		var size := get_viewport().get_visible_rect().size
		_veil.set_shader_parameter("focus", focus / size)
		_veil.set_shader_parameter("hunter", camera.unproject_position(global_position + Vector3.UP * 1.8) / size)
	_darkness = move_toward(_darkness, 0.0 if step in [Step.WATCH, Step.RECOVER] else 1.0, delta * 2.3)
	_veil.set_shader_parameter("amount", _darkness)
	match step:
		Step.WATCH, Step.RECOVER:
			sprite.texture = _poses[int(_elapsed * 4.0) % 2]
			if _elapsed >= (1.1 if step == Step.WATCH else 2.1):
				_begin(Step.FADE)
		Step.FADE:
			sprite.texture = _poses[mini(8, 6 + int(_elapsed * 8))]
			if _elapsed >= 0.37:
				_begin(Step.HIDDEN)
		Step.HIDDEN:
			if _elapsed >= 0.22:
				_begin(Step.WINDUP)
		Step.WINDUP:
			sprite.texture = _poses[2 if _elapsed < 0.18 else 3]
			if _elapsed >= (0.64 if phase == 1 else 0.48):
				_begin(Step.SLASH)
		Step.SLASH:
			sprite.texture = _poses[4 if _elapsed < 0.19 else 5]
			global_position = _start.lerp(_target, 0.68 * smoothstep(0.0, 0.15, _elapsed))
			if _elapsed >= 0.34:
				_strikes += 1
				_begin(Step.RECOVER if _strikes >= (3 if phase == 1 else 5) else Step.FADE)


func on_orbit_lift() -> void:
	# Breaking the combo also removes its warning and the darkness during the slam.
	_clear_warning()
	_darkness = 0.0
	_veil.set_shader_parameter("amount", 0.0)
	sprite.texture = _poses[6]
	_begin(Step.RECOVER)


func _clear_warning() -> void:
	if is_instance_valid(_warning):
		_warning.queue_free()
		_warning = null


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func take_damage(damage: float) -> void:
	if invincible or health <= 0.0:
		return
	super.take_damage(damage)
	if health <= 0.0:
		_clear_warning()
		if _veil != null:
			_veil.set_shader_parameter("amount", 0.0)
		$CollisionShape3D.set_deferred("disabled", true)
		$Direction/HurtArea3D.set_deferred("collision_layer", 0)
		_begin(Step.DYING)
		set_physics_process(true)
