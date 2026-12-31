extends EnemyCharacter
signal defeated

@export_enum("bringer", "nightborne") var archetype := "bringer"
@export var boss_title := "Bringer of Death"
@export var attack_range := 4.5
@export var attack_cooldown := 1.3
const ANIMATIONS := preload("res://scenes/enemies/castle/castle_boss_animations.gd")
const TELEGRAPH := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const PILLAR := preload("res://scenes/enemies/castle/shadow_pillar.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")
var state: StringName = &"idle"
var action := "slash"
var cooldown := 0.8
var attack_count := 0
var attack_direction := Vector3.FORWARD
var attack_target := Vector3.ZERO
var enraged := false
var hazards: Array[Node3D] = []
var _warning: MeshInstance3D
var _windup := 0.0
var _attack_elapsed := 0.0
var _impacts: Dictionary = {}
var _frozen_animation := false
var _death_emitted := false
var _safety: RefCounted

func _ready() -> void:
	damage_stagger_enabled = false
	anim_player.add_animation_library("",ANIMATIONS.build(archetype == "bringer"))
	add_to_group("bosses")
	super._ready()
	_safety = preload("res://scenes/enemies/enemy_tactics.gd").new(self)
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("idle")
	var hud := preload("res://scenes/enemies/castle/castle_boss_hud.gd").new()
	hud.name = "BossHUD"
	add_child(hud)

func _physics_process(delta: float) -> void:
	if state == &"death": return
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation = true
		return
	if _frozen_animation:
		_frozen_animation = false
		if state != &"windup": anim_player.play()
	cooldown = maxf(0,cooldown-delta)
	if state == &"windup":
		if is_instance_valid(_warning): _warning.advance(delta)
		stop_horizontal()
		if not _has_target():
			_cancel_attack()
			_play(&"idle")
		else:
			_windup -= delta
			if _windup <= 0:
				_clear_warning()
				_attack_elapsed = 0
				_play(&"cast" if action in ["pillar","combo"] else &"attack")
	elif state in [&"attack",&"cast"]:
		_attack_elapsed += delta
		stop_horizontal()
		if action == "dash" and _attack_elapsed <= 0.28:
			var safe: Vector3 = _safety.safe_direction(attack_direction,8.0*delta+0.4)
			velocity.x = safe.x*8.0
			velocity.z = safe.z*8.0
	elif state in [&"idle",&"walk"]:
		stop_horizontal()
		if _has_target():
			var offset := found_player.global_position-global_position
			offset.y = 0
			_face(offset)
			var reach := 9.0 if archetype == "bringer" and attack_count%3 == 2 else attack_range
			if offset.length() <= reach and combat_line_clear(found_player.global_position):
				if cooldown <= 0: begin_attack()
				else: _play(&"idle")
			else:
				var desired := combat_approach_direction(found_player.global_position, delta)
				var safe: Vector3 = _safety.safe_direction(desired,movement_speed*delta+0.4)
				velocity.x = safe.x*movement_speed
				velocity.z = safe.z*movement_speed
				_play(&"walk")
		else: _play(&"idle")
	else: stop_horizontal()
	_update_movement(delta)

func _face(offset: Vector3) -> void:
	# Bringer is left-facing natively; NightBorne faces right with its blade trailing.
	sprite.flip_h = offset.x < 0 if archetype == "nightborne" else offset.x > 0
	if archetype == "bringer": sprite.offset.x = 30.0 if sprite.flip_h else -30.0

func _has_target() -> bool:
	return is_instance_valid(found_player) and found_player.health > 0 and absf(found_player.global_position.y-global_position.y) < 1.5 and (_combat_room == null or is_player_in_combat_room(found_player))

## Every target and heading locks BEFORE the visible tell; no mid-swing homing.
func begin_attack(forced_action: String = "") -> void:
	if not _has_target() or state not in [&"idle",&"walk"] or is_skill_frozen(): return
	attack_count += 1
	action = forced_action
	if action.is_empty():
		if archetype == "bringer": action = "pillar" if attack_count%3 == 0 else "slash"
		else: action = "dash" if attack_count%3 == 2 else ("combo" if attack_count%3 == 0 else "slash")
	attack_target = found_player.global_position
	attack_direction = attack_target-global_position
	attack_direction.y = 0
	attack_direction = attack_direction.normalized()
	if attack_direction.is_zero_approx(): attack_direction = Vector3.FORWARD
	_face(attack_direction)
	_impacts.clear()
	_windup = 0.56 if action in ["pillar","dash"] else 0.32
	state = &"windup"
	stop_horizontal()
	anim_player.pause()
	_make_warning()

func _make_warning() -> void:
	_clear_warning()
	var outline := TELEGRAPH.new()
	outline.name = "AttackWarning"
	var tint := Color(1.0,0.7,0.12)
	if action == "pillar": outline.setup_ring(1.8,Color(0.8,0.25,1.0))
	elif action == "dash": outline.setup_rectangle(2.0,5.5,tint)
	else: outline.setup_sector(attack_range,acos(0.35),tint)
	outline.set_duration(_windup)
	var spell := preload("res://scenes/enemies/spell_fx.gd")
	spell.play(self,spell.CHARGE,global_position + Vector3.UP * 1.4,3.2,Color("c673ff") if action == "pillar" else tint,_windup)
	_warning = outline
	add_child(_warning)
	_warning.top_level = true
	_warning.global_basis = Basis.IDENTITY
	if action == "pillar":
		_warning.global_position = attack_target+Vector3.UP*0.06
	else:
		_warning.global_position = global_position+Vector3.UP*0.06
		if action == "dash": _warning.global_position += attack_direction*2.75
		_warning.rotation.y = atan2(attack_direction.x,attack_direction.z)

## Animation method keys align damage with the supplied weapon/effect frames.
func impact(index: int) -> void:
	if state not in [&"attack",&"cast"] or health <= 0 or is_skill_frozen() or _impacts.has(index): return
	_impacts[index] = true
	if action == "dash" or (action == "combo" and index == 2):
		var contact := global_position + attack_direction * 1.35
		BattleFX.play_skill_sound(self, "lightning_hit", -0.38)
		Impact.lance(self, contact, 3.1, Color("85dfff"))
		BattleFX.boss_fx(self, "lightning/thunderclap", contact, 5.0, Color("a2cbff"), false, 3.2)
	if action != "pillar":
		BattleFX.skill_hit(self, global_position + Vector3.UP + attack_direction * 1.35, "lightning" if archetype=="nightborne" else "fire", attack_direction)
	if action == "pillar":
		_spawn_pillar(attack_target)
		if enraged:
			var side := Vector3(-attack_direction.z,0,attack_direction.x)
			_spawn_pillar(attack_target+side*3.5)
		return
	if not _has_target(): return
	var offset := found_player.global_position-global_position
	offset.y = 0
	if offset.length() > attack_range or (offset.length() > 0.1 and attack_direction.dot(offset.normalized()) < 0.35): return
	if not combat_line_clear(found_player.global_position): return
	found_player.get_node("Direction/HurtArea3D").take_damage(offset.normalized(),attack_damage,self)

func _spawn_pillar(point: Vector3) -> void:
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.8,point-Vector3.UP*1.2,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.7 or absf(hit.position.y-global_position.y) > 0.8: return
	hazards = hazards.filter(func(node): return is_instance_valid(node))
	if hazards.size() >= 4: return
	var pillar := Node3D.new()
	pillar.set_script(PILLAR)
	pillar.source = self
	pillar.damage = attack_damage
	pillar.name = "ShadowPillar"
	add_child(pillar)
	pillar.top_level = true
	pillar.global_transform = Transform3D(Basis.IDENTITY,hit.position)
	hazards.append(pillar)

func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	if health <= 0 or invincible or damage <= 0: return
	take_damage(damage)
	if health <= 0: _die()
	elif health <= max_health*0.5: enraged = true

func _enter_parry_hurt(_direction: Vector3) -> void:
	if health <= 0: return
	_cancel_attack()
	stop_horizontal()
	cooldown = 1.1
	_play(&"hurt")

func _cancel_attack() -> void:
	_clear_warning()
	_clear_hazards()
	_windup = 0
	_attack_elapsed = 1
	_impacts.clear()

func _clear_warning() -> void:
	if is_instance_valid(_warning): _warning.queue_free()
	_warning = null

func _clear_hazards() -> void:
	for node in hazards:
		if is_instance_valid(node): node.queue_free()
	hazards.clear()

func _die() -> void:
	if _death_emitted: return
	_death_emitted = true
	_cancel_attack()
	_clear_hazards()
	stop_move()
	movement_enabled = false
	$Direction/HurtArea3D.set_deferred("collision_layer",0)
	$CollisionShape3D.set_deferred("disabled",true)
	_play(&"death")
	defeated.emit()

func _play(next: StringName) -> void:
	if state == next: return
	state = next
	anim_player.play(next)

func _on_animation_finished(animation: StringName) -> void:
	if animation == &"death":
		queue_free()
	elif state != &"death":
		cooldown = maxf(cooldown,attack_cooldown*(0.72 if enraged else 1.0))
		_play(&"idle")

func _exit_tree() -> void:
	_clear_warning()
	_clear_hazards()
