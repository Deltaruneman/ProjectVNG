extends Node
const POWERS := preload("res://scripts/divine_powers.gd")
const Art := preload("res://levels/level_1/space_castle/space_art.gd")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const SCREEN := preload("combat_screen.gd")
const COST := 35.0
const COOLDOWN := 26.0
var active := false
var cooldown := 0.0
var remaining := 0.0
var _hero: Player
var _target: EnemyCharacter
var _elapsed := 0.0
var _step := -1
var _origin := Vector3.ZERO
var _anchor := Vector3.ZERO
var _mode := Node.PROCESS_MODE_INHERIT
var _modes := {}
var _saved := []
var _effects: Node3D
var _damage := 1.0
var _movable := false
var _path: Array[Vector3]=[]
var _hero_path: Array[Vector3]=[]
const PATH := [Vector2(0,0),Vector2(-2,0.5),Vector2(2.2,-0.4),Vector2(-1.5,-1.6),Vector2(1.8,1.2),Vector2(-2.2,0.2),Vector2(2,-1.4),Vector2(-1.2,1.6),Vector2(1.3,0.7),Vector2(0,0)]

func _ready() -> void:
	_hero=get_parent()
	process_physics_priority=50

func unlocked() -> bool:
	return "astral" in POWERS.owned()

func activate() -> bool:
	if active or cooldown>0 or _hero.time_core.active or _hero.time_core.cooldown>0 or POWERS.equipped()!="astral":
		return false
	if not _hero.can_interact() or not _hero._can_use_skills() or _hero._ultimate_cinematic_running: return false
	if not _hero.try_spend_stamina(COST): return false
	cooldown=COOLDOWN
	_origin=_hero.global_position
	_target=null
	var facing: Vector3 = _hero.get_node("Direction").global_basis.z.slide(Vector3.UP).normalized()
	var nearest := 8.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not node is EnemyCharacter or node.health<=0 or node.invincible: continue
		var gap: Vector3=(node.global_position-_origin).slide(Vector3.UP)
		if gap.length()<nearest and (gap.length()<1.5 or gap.normalized().dot(facing)>0.55):
			_target=node
			nearest=gap.length()
	_effects=Node3D.new()
	_effects.name="AstralPowerEffects"
	_hero.get_parent().add_child(_effects)
	_ring(_origin+Vector3.UP,false,0)
	if not is_instance_valid(_target):
		_effects.get_tree().create_timer(0.5,false).timeout.connect(_effects.queue_free)
		SCREEN.play(_hero,0.3)
		return true
	_damage=maxf(0.7,_hero.attack_damage)
	var before := _target.health
	_target.get_node("Direction/HurtArea3D").take_damage((_target.global_position-_origin).normalized(),_damage*0.6,_hero)
	if _target.health>=before or _target.health<=0:
		_effects.get_tree().create_timer(0.5,false).timeout.connect(_effects.queue_free)
		return true
	active=true
	remaining=1.8
	_elapsed=0
	_step=-1
	_anchor=_target.global_position
	_movable=not _target.status_effects_immune and not _target.is_in_group("bosses")
	_path.clear()
	_hero_path.clear()
	var hero_base := _anchor+Vector3.BACK*1.5 if _movable else _origin
	for offset: Vector2 in PATH:
		var delta := Vector3(offset.x,0,offset.y)
		_path.append(_safe_segment(_path[-1] if not _path.is_empty() else _anchor,_anchor+delta))
		_hero_path.append(_safe_segment(_hero_path[-1] if not _hero_path.is_empty() else _origin,hero_base+delta))
	_saved=[_hero.movement_enabled,_hero.encounter_move_multiplier,_hero.invincible,_hero.is_talking]
	_hero.movement_enabled=false
	_hero.encounter_move_multiplier=0
	_hero.invincible=true
	_hero.is_talking=true
	_hero.get_node("Direction/HurtArea3D").time_guard=true
	_mode=_target.process_mode
	if _movable:
		for body in _target.find_children("*","CollisionObject3D",true,false)+[_target]:
			_modes[body]=body.disable_mode
			body.disable_mode=CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		_target.process_mode=Node.PROCESS_MODE_DISABLED
	return true

func _ring(at: Vector3,pink: bool,step: int) -> void:
	var ring := Art.portal(_effects,at,pink,2.0)
	ring.billboard=BaseMaterial3D.BILLBOARD_DISABLED
	ring.rotation_degrees=Vector3(-28+step*17,step*33,-48+step*41)
	var spin:=ring.create_tween()
	spin.tween_property(ring,"rotation:z",ring.rotation.z+0.8,0.24)
	spin.parallel().tween_property(ring,"scale",Vector3.ONE*0.12,0.28)
	spin.tween_callback(ring.queue_free)

func _physics_process(delta: float) -> void:
	if get_tree().paused: return
	cooldown=maxf(0,cooldown-delta)
	if not active: return
	if not is_instance_valid(_target) or _target.health<=0 or _hero.health<=0 or GameManager.is_changing():
		cancel()
		return
	_elapsed+=delta
	remaining=maxf(0,1.8-_elapsed)
	var t:=minf(1,_elapsed/1.8)
	var height:=pow(sin(t*PI*3),2)*4.0
	var segment := mini(8,int(t*9))
	var progress := smoothstep(0.0,1.0,t*9-segment)
	if _movable: _target.global_position=_path[segment].lerp(_path[segment+1],progress)+Vector3.UP*height
	_hero.global_position=_hero_path[segment].lerp(_hero_path[segment+1],progress)+Vector3.UP*height
	_hero.velocity=Vector3.ZERO
	var step:=mini(9,int(t*9))
	if step>_step:
		_step=step
		_ring(_target.global_position+Vector3.UP,step%2==0,step)
		_ring(_hero.global_position+Vector3.UP,step%2!=0,step+2)
		SCREEN.play(_hero,1.0 if step==9 else 0.58)
		FX.burst(_effects,_target.global_position+Vector3.UP,3.7,Color("c6ffff") if step%2==0 else Color("ff7be5"))
		if step in [3,6,9]:
			_target.get_node("Direction/HurtArea3D").take_damage(Vector3.FORWARD,_damage*(1.4 if step==9 else 0.85),_hero)
	if t>=1: cancel()

func cancel() -> void:
	if active:
		active=false
		if is_instance_valid(_target):
			if _movable: _target.global_position=_anchor
			_target.process_mode=_mode
		for body in _modes:
			if is_instance_valid(body): body.disable_mode=_modes[body]
		_modes.clear()
		if is_instance_valid(_hero):
			_hero.movement_enabled=_saved[0]
			_hero.encounter_move_multiplier=_saved[1]
			_hero.invincible=_saved[2]
			_hero.is_talking=_saved[3]
			var hurt := _hero.get_node_or_null("Direction/HurtArea3D")
			if hurt: hurt.time_guard=false
			_hero.global_position=_origin
			_hero.velocity=Vector3.ZERO
	remaining=0
	if is_instance_valid(_effects): _effects.queue_free()

func _exit_tree() -> void:
	cancel()

func _safe_point(candidate: Vector3,fallback: Vector3) -> Vector3:
	var world := _hero.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*0.15,candidate+Vector3.DOWN*1.5,1)
	var hit := world.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<0.7 or absf(hit.position.y-fallback.y)>0.45:
		return fallback
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius=0.4
	query.shape=sphere
	query.transform=Transform3D(Basis.IDENTITY,candidate+Vector3.UP*0.8)
	query.collision_mask=1
	if not world.intersect_shape(query,1).is_empty(): return fallback
	return candidate

func _safe_segment(from: Vector3,to: Vector3) -> Vector3:
	for i in range(1,7):
		var sample := from.lerp(to,i/6.0)
		if _safe_point(sample,from).distance_to(sample)>0.01: return from
	return to


