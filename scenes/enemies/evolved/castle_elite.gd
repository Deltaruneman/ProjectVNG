extends EnemyCharacter
const Spell := preload("res://scenes/enemies/spell_fx.gd")
## Castle-only evolved combat. Visual source scenes and Basement behavior stay native.
signal defeated
const TELEGRAPH = preload("res://scenes/enemies/castle/boss_telegraph.gd")
const BULLET = preload("res://scenes/enemies/skeleton/skeleton_bullet.tscn")
const PROJECTILE = preload("res://scenes/enemies/evolved/elite_projectile.gd")
const HAZARD = preload("res://scenes/enemies/evolved/elite_hazard.gd")
const MOTION = preload("res://scenes/enemies/enemy_tactics.gd")
@export_enum("warrior","mage","solar","lunar") var archetype := "warrior"
@export_enum("knight","mage","heavy") var evolved_phase_role := "knight"
# Compatibility with authored properties on the inherited visual roots.
@export var ranged := false
@export var kind := "wizard_1"
@export var attack_range := 3.0
@export var attack_cooldown := 1.0
var state: StringName = &"idle"
var cooldown := 0.8
var action := ""
var action_count := 0
var locked_direction := Vector3.FORWARD
var locked_target := Vector3.ZERO
var windup_remaining := 0.0
var recovery_remaining := 0.0
var _dash_remaining := 0.0
var _dash_speed := 0.0
var _escape_cooldown := 0.0
var _combo_remaining := 0
var _impact_fired := true
var _frozen_animation := false
var _move_direction := Vector3.ZERO
var _warning: MeshInstance3D
var _motion: RefCounted
var _owned: Array = []
var _impact_flash: MeshInstance3D
var _flash_remaining := 0.0
var impacts := 0
var retaliation := 0.0
var _cast_origin := Vector3.ZERO

func _ready() -> void:
	super._ready()
	_motion=MOTION.new(self)
	add_to_group("castle_elites")
	preload("clockwork_frames.gd").install(sprite, anim_player, archetype)
	setup_heavy_attack()
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("idle")
	cooldown += float(get_instance_id()%7)*0.055

func uses_ranged_detection() -> bool:
	return archetype in ["mage", "solar"]


func _physics_process(delta: float) -> void:
	if state==&"death": return
	if is_skill_frozen():
		anim_player.pause()
		_frozen_animation=true
		stop_horizontal()
		return
	if _frozen_animation:
		_frozen_animation=false
		anim_player.play()
	cooldown=maxf(0,cooldown-delta)
	retaliation=maxf(0,retaliation-delta)
	_escape_cooldown=maxf(0,_escape_cooldown-delta)
	if _flash_remaining>0:
		_flash_remaining=maxf(0,_flash_remaining-delta)
		if _flash_remaining<=0 and is_instance_valid(_impact_flash):_impact_flash.queue_free()
	if state==&"hurt":
		velocity.x=move_toward(velocity.x,0,delta*14)
		velocity.z=move_toward(velocity.z,0,delta*14)
		_update_movement(delta)
		return
	if update_heavy_attack(state in [&"idle", &"walk"] and _valid_target() and _attack_slot_available(), attack_range):
		_update_movement(delta)
		return
	if not _valid_target():
		if state in [&"windup",&"attack",&"attack2",&"reposition"] or not _owned.is_empty():_cancel_action()
		if _motion.patrol():
			if state!=&"walk":
				state=&"walk"
				anim_player.speed_scale=1.0
				anim_player.play("walk")
		else:
			_play_idle()
		_update_movement(delta)
		return
	if state==&"windup":
		stop_horizontal()
		if is_instance_valid(_warning):_warning.advance(delta)
		windup_remaining=maxf(0,windup_remaining-delta)
		if windup_remaining<=0:_start_strike()
	elif state in [&"attack",&"attack2"]:
		stop_horizontal()
		if is_instance_valid(_warning):
			_warning.advance(delta)
		if _dash_remaining>0:
			_dash_remaining=maxf(0,_dash_remaining-delta)
			_move_safely(locked_direction,_dash_speed,delta)
	elif state==&"reposition":
		recovery_remaining=maxf(0,recovery_remaining-delta)
		_move_safely(_move_direction,movement_speed*1.4,delta)
		if recovery_remaining<=0:
			state=&"recover"
			recovery_remaining=0.3
			stop_horizontal()
	elif state==&"recover":
		stop_horizontal()
		recovery_remaining=maxf(0,recovery_remaining-delta)
		if recovery_remaining<=0:_play_idle()
	else:
		_decide(delta)
	_update_movement(delta)

func _valid_target() -> bool:
	return is_instance_valid(found_player) and found_player is Player and found_player.health>0 and absf(found_player.global_position.y-global_position.y)<1.5 and (not is_instance_valid(_combat_room) or is_player_in_combat_room(found_player))

func _decide(delta: float) -> void:
	var offset: Vector3=found_player.global_position-global_position
	offset.y=0
	var distance:=offset.length()
	sprite.flip_h=offset.x<0
	var ranged:=uses_ranged_detection()
	var camera:=get_viewport().get_camera_3d()
	var in_view:=camera==null or camera.is_position_in_frustum(global_position+Vector3.UP)
	var reach:=attack_range if ranged else 7.8
	if cooldown<=0 and distance<=reach and combat_line_clear(found_player.global_position) and _attack_slot_available():
		if in_view:
			if archetype=="warrior":
				_combo_remaining=2 if distance<=attack_range else 1
				begin_action("cleave" if distance<=attack_range else "charge")
			elif archetype=="mage":begin_action("bone_trap" if action_count%3==2 else "bone_fan")
			elif archetype=="solar":begin_action("nova" if distance<3.0 else ("solar_marks" if action_count%2==1 else "sun_lance"))
			else:begin_action("lunar_sweep" if distance<=attack_range else ("crescent_wave" if action_count%2==1 else "lunar_lunge"))
			return
	if ranged and (not has_wave_pursuit() or (in_view and can_cast_at(found_player, attack_range))):
		_play_idle()
		return
	if _escape_cooldown<=0 and archetype=="lunar" and distance>3.5 and distance<7.5:
		var radial:=offset.normalized()
		_move_direction=Vector3(-radial.z,0,radial.x)*(1.0 if action_count%2==0 else -1.0)
		if not _motion.safe_direction(_move_direction,1.7).is_zero_approx():
			state=&"reposition"
			recovery_remaining=0.24
			_escape_cooldown=3.2
			anim_player.play("walk")
			return
	_move_safely(combat_approach_direction(found_player.global_position,delta),movement_speed,delta)
	if Vector2(velocity.x,velocity.z).length()>0.05:
		if state!=&"walk":state=&"walk";anim_player.play("walk")
	else:_play_idle()

func _attack_slot_available() -> bool:
	var count:=0
	for actor in get_tree().get_nodes_in_group("castle_elites"):
		if actor==self or not is_instance_valid(actor) or actor.health<=0:continue
		if actor._combat_room==_combat_room and actor.global_position.distance_to(global_position)<14 and actor.state in [&"windup",&"attack",&"attack2",HEAVY_ATTACK_ANIMATION]:count+=1
	return count<2

func _move_safely(direction: Vector3,speed: float,delta: float) -> void:
	var safe:Vector3=_motion.safe_direction(direction,maxf(0.55,speed*delta+0.35))
	velocity.x=safe.x*speed
	velocity.z=safe.z*speed

func begin_action(next_action: String) -> void:
	if not _valid_target() or health<=0:return
	_clear_warning()
	action=next_action
	action_count+=1
	state=&"windup"
	_cast_origin=global_position
	locked_target=found_player.global_position
	locked_direction=Vector3(locked_target.x-global_position.x,0,locked_target.z-global_position.z).normalized()
	if locked_direction.is_zero_approx():locked_direction=Vector3.FORWARD
	windup_remaining=0.56 if action in ["sun_lance","solar_marks","bone_trap","nova"] else (0.42 if action in ["charge","lunar_lunge","crescent_wave"] else 0.28)
	_impact_fired=true
	stop_horizontal()
	anim_player.speed_scale=1.0
	anim_player.play("idle")
	anim_player.advance(0)
	anim_player.pause()
	_warning=TELEGRAPH.new()
	add_child(_warning)
	_warning.top_level=true
	var tint:=_tint()
	var depth:=7.8 if action in ["charge","lunar_lunge"] else attack_range
	var yaw:=atan2(locked_direction.x,locked_direction.z)
	if action in ["bone_trap","solar_marks"]:
		_warning.setup_ring(1.6,tint)
		_warning.global_transform=Transform3D(Basis.IDENTITY,locked_target+Vector3.UP*0.05)
	elif action=="nova":
		_warning.setup_ring(3.0,tint)
		_warning.global_transform=Transform3D(Basis.IDENTITY,_cast_origin+Vector3.UP*0.05)
	elif action in ["bone_fan","crescent_wave"]:
		_warning.setup_sector(11.0 if archetype=="mage" else 9.0,deg_to_rad(45.0 if archetype=="mage" else 30.0),tint)
		_warning.global_transform=Transform3D(Basis(Vector3.UP,yaw),_cast_origin+Vector3.UP*0.05)
	elif action in ["cleave","lunar_sweep"]:
		_warning.setup_sector(attack_range*1.12,deg_to_rad(90 if action=="lunar_sweep" else 80),tint)
		_warning.global_transform=Transform3D(Basis(Vector3.UP,yaw),_cast_origin+Vector3.UP*0.05)
	else:
		var width:=1.1 if action=="sun_lance" else 1.6
		_warning.setup_rectangle(width,depth,tint)
		_warning.global_transform=Transform3D(Basis(Vector3.UP,yaw),_cast_origin+locked_direction*depth*0.5+Vector3.UP*0.05)
	_warning.set_duration(windup_remaining+_strike_impact_delay())
	Spell.play(self,Spell.CHARGE,global_position+Vector3.UP*1.1+locked_direction*0.5,2.6,tint,windup_remaining)

func _strike_impact_delay() -> float:
	var clip_name:=&"attack2" if archetype=="lunar" and action in ["lunar_sweep","crescent_wave"] else &"attack"
	if anim_player==null or not anim_player.has_animation(clip_name):
		return 0.0
	var clip:=anim_player.get_animation(clip_name)
	var impact:=clip.length
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_METHOD:
			continue
		for key in clip.track_get_key_count(track):
			var event:Variant=clip.track_get_key_value(track,key)
			if event is Dictionary and event.get("method")==&"attack":
				impact=minf(impact,clip.track_get_key_time(track,key))
	var spd:=1.35 if archetype=="warrior" else (1.28 if archetype=="lunar" else 1.0)
	return impact/maxf(spd,0.01)

func _start_strike() -> void:
	state=&"attack2" if archetype=="lunar" and action in ["lunar_sweep","crescent_wave"] else &"attack"
	_impact_fired=false
	anim_player.speed_scale=1.35 if archetype=="warrior" else (1.28 if archetype=="lunar" else 1.0)
	anim_player.play(state)
	_dash_remaining=0.34 if action in ["charge","lunar_lunge"] else 0.0
	_dash_speed=(15.5 if archetype=="warrior" else 13.5)*float(get_meta("phase_dash_scale",1.0))

func show_attack_parry_cue(weapon_pixel: Vector2, impact_time: float) -> void:
	if action != "crescent_wave" or is_heavy_attacking():
		var size := sprite.texture.get_size()
		weapon_pixel = size * Vector2(0.78, 0.25)
		super.show_attack_parry_cue(weapon_pixel, impact_time)

## Called by the original visible animation impact track.
func attack() -> void:
	if state not in [&"attack",&"attack2"] or _impact_fired or health<=0 or is_skill_frozen() or _skill_stun_running:return
	_impact_fired=true
	_clear_warning()
	if uses_ranged_detection() and not can_cast_at(found_player,attack_range):return
	impacts+=1
	var point := global_position + Vector3.UP * 0.7
	if action=="sun_lance":
		for step in 4:
			Spell.burst(get_parent(),point + locked_direction*attack_range*(step+0.5)/4.0,2.0,_tint())
	elif action=="nova":
		Spell.burst(get_parent(),point,8.7,_tint())
	else:
		Spell.burst(get_parent(),point+locked_direction*1.25,3.6,_tint())
	match action:
		"bone_fan":_fan(3,18,9.0)
		"crescent_wave":_fan(3,13,8.0)
		"bone_trap":_trap(locked_target,1.7,0)
		"solar_marks":
			var side:=Vector3(-locked_direction.z,0,locked_direction.x)
			for index in 3:_trap(locked_target+side*float(index-1)*2.7,1.45,float(index)*0.18)
		"sun_lance":_hit_shape("line",attack_range,1.1);_show_line_flash(attack_range,1.1)
		"nova":_hit_shape("circle",3.0,0);_show_circle_flash(3.0)
		"charge","lunar_lunge":
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.0, locked_direction, attack_range * 1.65, _tint())
			_hit_shape("charge",7.8,1.6)
		"lunar_sweep":
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.0, locked_direction, attack_range * 1.65, _tint())
			_hit_shape("cone",attack_range*1.12,cos(deg_to_rad(90.0)))
		_:
			BattleFX.enemy_cleave(self, global_position + Vector3.UP * 1.0, locked_direction, attack_range * 1.6, _tint())
			_hit_shape("cone",attack_range*1.12,cos(deg_to_rad(80.0)))

func _hit_shape(shape: String,reach: float,width_or_dot: float) -> void:
	if not _valid_target() or not combat_line_clear(found_player.global_position):return
	var offset:Vector3=found_player.global_position-global_position
	offset.y=0
	var distance:=offset.length()
	var inside:=distance<=reach
	if shape=="charge":
		var from_origin:=found_player.global_position-_cast_origin
		var along:=from_origin.dot(locked_direction)
		inside=along>=0 and along<=reach and offset.dot(locked_direction)>=-0.2 and absf(from_origin.dot(Vector3(-locked_direction.z,0,locked_direction.x)))<=width_or_dot*0.5
	elif shape=="line":
		var along:=offset.dot(locked_direction)
		inside=along>=0 and along<=reach and absf(offset.dot(Vector3(-locked_direction.z,0,locked_direction.x)))<=width_or_dot*0.5
	elif shape=="cone":inside=inside and (distance<0.01 or locked_direction.dot(offset.normalized())>=width_or_dot)
	if inside:
		var damage := basic_attack_damage() if action in ["cleave", "sun_lance", "lunar_sweep"] else attack_damage
		found_player.get_node("Direction/HurtArea3D").take_damage(offset.normalized(),damage,self)

func _fan(count: int,degrees: float,speed: float) -> void:
	_owned=_owned.filter(func(child):return is_instance_valid(child))
	if _owned.size()+count>12:return
	var volley_contacts:Dictionary={}
	for index in count:
		var direction:=locked_direction.rotated(Vector3.UP,deg_to_rad(float(index-(count-1)/2)*degrees))
		var bullet:=BULLET.instantiate() as RigidBody3D
		bullet.set_script(PROJECTILE)
		bullet.set("lifetime",(11.0 if archetype=="mage" else 9.0)/maxf(speed*projectile_speed_scale,1.0))
		get_tree().current_scene.add_child(bullet)
		bullet.global_position=global_position+Vector3.UP*0.7
		bullet.linear_velocity=direction*speed*projectile_speed_scale
		var hit:=bullet.get_node("HitArea3D") as HitArea3D
		hit.damage = basic_attack_damage() if action == "bone_fan" else attack_damage
		hit.contact_filter=func(area: Area3D) -> bool:
			var id:=area.get_instance_id()
			if volley_contacts.has(id):
				bullet.call_deferred("_consume")
				return false
			volley_contacts[id]=true
			return true
		bullet.get_node("Sprite3D").hide()
		Spell.play(bullet,Spell.ORB,bullet.global_position,1.65,_tint())
		register_projectile(bullet)
		_owned.append(bullet)

func _trap(point: Vector3,radius: float,delay: float) -> void:
	_owned=_owned.filter(func(child):return is_instance_valid(child))
	if _owned.size()>=6 or not combat_line_clear(point):return
	var ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.5,point-Vector3.UP*0.8,1)
	var floor_hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if floor_hit.is_empty() or absf(floor_hit.position.y-global_position.y)>0.45:return
	var spell:=HAZARD.new()
	spell.source=self
	spell.radius=radius
	spell.damage=attack_damage
	spell.delay=delay
	spell.tint=_tint()
	get_tree().current_scene.add_child(spell)
	spell.global_position=floor_hit.position+Vector3.UP*0.05
	_owned.append(spell)

func _show_line_flash(depth: float,width: float) -> void:
	if is_instance_valid(_impact_flash):_impact_flash.queue_free()
	_impact_flash=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(width,depth)
	_impact_flash.mesh=plane
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(_tint(),0.55)
	_impact_flash.material_override=mat
	add_child(_impact_flash)
	_impact_flash.position=locked_direction*depth*0.5+Vector3.UP*0.06
	_impact_flash.rotation.y=atan2(locked_direction.x,locked_direction.z)
	_flash_remaining=0.14

func _show_circle_flash(radius: float) -> void:
	if is_instance_valid(_impact_flash):_impact_flash.queue_free()
	_impact_flash=MeshInstance3D.new()
	var disk:=CylinderMesh.new()
	disk.top_radius=radius
	disk.bottom_radius=radius
	disk.height=0.035
	_impact_flash.mesh=disk
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(_tint(),0.45)
	_impact_flash.material_override=mat
	add_child(_impact_flash)
	_impact_flash.position=Vector3.UP*0.06
	_flash_remaining=0.14

func _on_animation_finished(animation: StringName) -> void:
	if state==&"death":
		if animation==&"death":queue_free()
		return
	if animation in [&"attack",&"attack2"] and state in [&"attack",&"attack2"]:
		_clear_warning()
		if archetype=="warrior" and action=="cleave" and _combo_remaining>1 and _valid_target():
			_combo_remaining-=1
			begin_action("cleave")
			return
		state=&"recover"
		recovery_remaining=0.36 if archetype in ["warrior","lunar"] else 0.34
		cooldown=attack_cooldown
		anim_player.speed_scale=1.0
		anim_player.play("idle")
	elif animation==&"hurt" and state==&"hurt":
		retaliation=1.8
		state=&"recover"
		recovery_remaining=0.4
		cooldown=maxf(cooldown,0.5)
		anim_player.play("idle")

func _play_idle() -> void:
	stop_horizontal()
	if state!=&"idle":state=&"idle";anim_player.speed_scale=1.0;anim_player.play("idle")

func _clear_warning() -> void:
	if is_instance_valid(_warning):_warning.queue_free()
	_warning=null

func _cancel_action() -> void:
	_clear_warning()
	if is_instance_valid(_impact_flash):_impact_flash.queue_free()
	_flash_remaining=0
	windup_remaining=0
	_dash_remaining=0
	_combo_remaining=0
	_impact_fired=true
	stop_horizontal()
	for child in _owned:
		if is_instance_valid(child) and child.is_in_group("castle_elite_hazards"):child.queue_free()

func _can_stagger_from_damage() -> bool:
	if state in [&"hurt", &"attack", &"attack2"] or (state == &"windup" and retaliation > 0.0):
		return false
	return super._can_stagger_from_damage()

func _on_hurt_area_3d_hurt(direction: Vector3,damage: float) -> void:
	if state==&"death" or blocks_windup_damage():return
	var stagger:=_can_stagger_from_damage()
	take_damage(damage)
	if health<=0:_die();return
	if not stagger:return
	_cancel_action()
	state=&"hurt"
	velocity.x=direction.x*2.0
	velocity.z=direction.z*2.0
	anim_player.speed_scale=1.0
	_play_damage_flinch()

func _enter_parry_hurt(direction: Vector3) -> void:
	retaliation=0.0
	if health<=0:return
	_cancel_action()
	state=&"hurt"
	velocity.x=direction.x*2.0
	velocity.z=direction.z*2.0
	anim_player.speed_scale=1.0
	anim_player.play("hurt")

func apply_skill_freeze(duration: float) -> void:
	if is_heavy_attack_winding_up():return
	if duration>0 and health>0:
		_cancel_action()
		state=&"idle"
		cooldown=maxf(cooldown,0.6)
		anim_player.speed_scale=1.0
		anim_player.play("idle")
	super.apply_skill_freeze(duration)

func apply_skill_stun(duration: float) -> void:
	if is_heavy_attack_winding_up():return
	if duration>0 and health>0:
		_cancel_action()
		state=&"hurt"
		anim_player.speed_scale=1.0
		anim_player.play("hurt")
	super.apply_skill_stun(duration)

func _die() -> void:
	_cancel_action()
	health=0
	movement_enabled=false
	get_node("Direction/HurtArea3D").set_deferred("collision_layer",0)
	get_node("CollisionShape3D").set_deferred("disabled",true)
	_clear_owned()
	state=&"death"
	anim_player.speed_scale=1.0
	anim_player.play("death")
	defeated.emit()

func _clear_owned() -> void:
	for child in _owned:
		if not is_instance_valid(child):continue
		# Reflected bullets belong to Player and must survive their former caster.
		if "_reflected" in child and child.get("_reflected"):continue
		child.queue_free()
	_owned.clear()

func _exit_tree() -> void:
	_clear_warning()
	_clear_owned()

func _tint() -> Color:
	match archetype:
		"mage":return Color("7edbe7")
		"solar":return Color("ffce62")
		"lunar":return Color("bbaaff")
	return Color("ffa269")
