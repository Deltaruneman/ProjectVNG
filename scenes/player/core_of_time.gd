extends Node
## Pause only hostile actors. Keeping their hurt volumes in physics lets the
## normal sword, ranged and skill filters decide which hits actually connect.
const CLEAR := "castle_summit_chronos_defeated"
const DURATION := 5.0
const COOLDOWN := 30.0
const COST := 40.0
const FX := preload("res://scenes/enemies/spell_fx.gd")
var active := false
var remaining := 0.0
var cooldown := 0.0
var _frozen := {}
var _modes := {}
var _shots := {}
var _hits := {}
var _screen: CanvasLayer
var _shader: ShaderMaterial
var _hero: Player


func _ready() -> void:
	_hero = get_parent() as Player
	process_physics_priority = -90


func unlocked() -> bool:
	return GameManager.is_door_unlocked(CLEAR)


func activate() -> bool:
	if _hero.orbit_core.active or _hero.orbit_core.cooldown > 0 or active or cooldown > 0 or not unlocked() or GameManager.is_changing() or _hero.astral_power.active or _hero.astral_power.cooldown>0:
		return false
	if not _hero.can_interact() or not _hero._can_use_skills() or _hero._ultimate_cinematic_running:
		return false
	if not _hero.try_spend_stamina(COST):
		return false
	_hero._cancel_skill_aim()
	active = true
	remaining = DURATION
	cooldown = COOLDOWN
	_hero.get_node("Direction/HurtArea3D").time_guard = true
	_freeze_threats()
	_screen = CanvasLayer.new()
	_screen.layer = 0
	add_child(_screen)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader = ShaderMaterial.new()
	_shader.shader = preload("time_wave.gdshader")
	rect.material = _shader
	_screen.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var camera := get_viewport().get_camera_3d()
	if camera:
		var center := camera.unproject_position(_hero.global_position + Vector3.UP)
		_shader.set_shader_parameter("origin", center / get_viewport().get_visible_rect().size)
	var clock := FX.play(_hero, FX.CLOCK, _hero.global_position + Vector3.UP, 8.0, Color("ffeab2"), DURATION)
	clock.top_level = true
	clock.modulate.a = 0.68
	return true


func can_target_frozen(enemy: EnemyCharacter) -> bool:
	# Keep unavailable encounters excluded even if Core also recorded them.
	return active and _frozen.get(enemy, Node.PROCESS_MODE_DISABLED) != Node.PROCESS_MODE_DISABLED


func _freeze_threats() -> void:
	for group in [&"enemies", &"hostile_projectiles", &"castle_elite_hazards"]:
		for node in get_tree().get_nodes_in_group(group):
			if not _frozen.has(node) and not node.is_queued_for_deletion():
				_freeze(node)


func _freeze(node: Node) -> void:
	_frozen[node] = node.process_mode
	if node is RigidBody3D:
		_shots[node] = [node.freeze, node.linear_velocity, node.angular_velocity]
		node.freeze = true
	if node is EnemyCharacter:
		var shapes := node.find_children("*", "CollisionObject3D", true, false)
		shapes.append(node)
		for body: CollisionObject3D in shapes:
			if not _modes.has(body):
				_modes[body] = body.disable_mode
				body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
			if body is HurtArea3D:
				body.time_capture = _capture
	node.process_mode = Node.PROCESS_MODE_DISABLED


func _capture(area: HurtArea3D, direction: Vector3, damage: float, critical: bool) -> void:
	if damage <= 0:
		return
	# A single accumulated impact per hurt volume avoids losing the second hit
	# to invulnerability or stagger triggered by the first replayed hit.
	var prior: Array = _hits.get(area,[0.0, direction, false])
	_hits[area] = [prior[0] + damage, direction, prior[2] or critical]


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if not active:
		return
	remaining = maxf(0.0, remaining - delta)
	_shader.set_shader_parameter("elapsed", DURATION - remaining)
	if remaining < 0.0001 or _hero.health <= 0 or GameManager.is_changing():
		_release(true)
	else:
		_freeze_threats()


func _release(deliver: bool) -> void:
	var natural_end := deliver and remaining<=0.0001 and _hero.health>0 and not GameManager.is_changing()
	active = false
	remaining = 0
	if is_instance_valid(_screen):
		_screen.queue_free()
	var guard := _hero.get_node_or_null("Direction/HurtArea3D")
	if guard:
		guard.time_guard = false
	for node in _frozen:
		if is_instance_valid(node):
			node.process_mode = _frozen[node]
	for body in _modes:
		if is_instance_valid(body):
			body.disable_mode = _modes[body]
			if body is HurtArea3D:
				body.time_capture = Callable()
	for shot in _shots:
		if is_instance_valid(shot):
			shot.freeze = _shots[shot][0]
			shot.linear_velocity = _shots[shot][1]
			shot.angular_velocity = _shots[shot][2]
	_frozen.clear()
	_modes.clear()
	_shots.clear()
	if deliver:
		for area in _hits:
			if not is_instance_valid(area) or not area.is_inside_tree() or area.is_queued_for_deletion():
				continue
			var strike: Array = _hits[area]
			FX.burst(_hero.get_parent(), area.global_position, 3.9, Color("ffe0a1"))
			area.take_damage(strike[1], strike[0], _hero, strike[2])
	_hits.clear()
	if natural_end:
		preload("res://scenes/player/combat_screen.gd").play(_hero,1.0,true)


func _exit_tree() -> void:
	if active:
		_release(false)
