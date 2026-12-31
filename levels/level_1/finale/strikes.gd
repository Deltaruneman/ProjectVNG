extends Node3D
## Every warning owns its actual damaging footprint. Everything in world space.
const BattleFX := preload("res://scenes/player/battle_vfx.gd")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const Impact := preload("res://scenes/enemies/boss_impact.gd")
const G := preload("../orbit_art/gravity_vfx.gd")
const SPACE := preload("../space_castle/space_art.gd")
const HUES := [Color("ffcb56"), Color("4ddfff"), Color("ff4868"), Color("bd64ff")]
const CENTER := Vector3(0,1,0)
var marks: Array[MeshInstance3D] = []
var missiles: Array[Dictionary] = []
var cues: Array[Node3D] = []
var owner_boss: EnemyCharacter
var hero: Player
var target := Vector3.ZERO
var portal_exit := Vector3.ZERO
var axis := Vector2.DOWN
var spell := ""
var tint := Color.WHITE


func _ready() -> void:
	top_level = true
	global_position = Vector3.ZERO
	owner_boss = get_parent()
	hero = owner_boss.get_parent().player


func clear_cast() -> void:
	for node in cues:
		if is_instance_valid(node): node.queue_free()
	cues.clear()
	marks.clear()


func reset() -> void:
	clear_cast()
	for shot in missiles:
		if is_instance_valid(shot.node): shot.node.queue_free()
	missiles.clear()
	for child in get_children():
		child.queue_free()


func _mark(at: Vector3, span: Vector2, circle := false, angle := 0.0) -> void:
	var mesh := G.mark(self, at, span, circle, tint, angle)
	if not circle:
		var mat := ShaderMaterial.new()
		mat.shader = preload("omen.gdshader")
		mat.set_shader_parameter("span",span)
		mat.set_shader_parameter("hue",tint)
		mat.set_shader_parameter("shape",3)
		mesh.mesh.material = mat
	cues.append(mesh)
	marks.append(mesh)


func _line(at: Vector3, normal: Vector2, width: float) -> void:
	_mark(at, Vector2(26.0, width), false, atan2(normal.x,normal.y))


func _orb(at: Vector3, velocity: Vector3, delay := 0.0) -> void:
	var ball := FX.play(self,FX.ORB,at,1.35,tint)
	missiles.append({"node":ball,"velocity":velocity,"delay":delay,"life":3.4+delay})


func prepare(id: String, final: bool, turn: int) -> void:
	clear_cast()
	spell = id
	target = hero.global_position
	target.y = 1.0
	axis = Vector2.DOWN.rotated((turn % 4) * PI / 4.0)
	match spell:
		"ink":
			tint = HUES[3]
			G.charge(self,owner_boss.global_position + Vector3.UP * 1.6,3.3,tint,0.64)
		"clock":
			tint = HUES[0]
			_mark(target,Vector2.ONE * 4.6,true)
			cues.append(FX.play(self,FX.CLOCK,target + Vector3.UP,5.4,tint,1.55))
			var count := 12 if final else 8
			for i in count:
				var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/count)
				_orb(target + v * 5.6 + Vector3.UP, -v * 6.2,1.35)
		"portal":
			tint = HUES[1]
			portal_exit = Vector3(clampf(target.x + (-3.2 if target.x > 0 else 3.2),-7,7),1,clampf(target.z - 1.4,-6,6))
			for point in [owner_boss.global_position,portal_exit]:
				cues.append(SPACE.portal(self,point,false,3.2,true))
			_mark(target, Vector2.ONE * 5.0,true)
			if final: _line(target,Vector2.RIGHT,2.4)
		"orbit":
			tint = HUES[2]
			_mark(target, Vector2.ONE * (7.2 if final else 5.9),true)
			G.vortex(self,target,6.8,tint,1.38)
			if final:
				for side in [-1,1]:
					_mark(target + Vector3(side*5.8,0,0),Vector2.ONE*4.4,true)
		"cut", "cross", "eclipse":
			tint = Color("ef91ff") if spell == "eclipse" else Color("fb4b36")
			if spell == "cut":
				axis = Vector2.DOWN if turn % 2 == 0 else Vector2.RIGHT
			_line(CENTER,axis,3.4)
			if spell != "cut":
				_line(CENTER,axis.orthogonal(),3.4)
			if spell == "eclipse":
				_mark(target,Vector2.ONE*5.0,true)
				G.vortex(self,CENTER,6.0,tint,1.2)
		"judgment":
			tint = Color("ffc353")
			# Three quadrants burn. The uncovered quarter carries the cyan star.
			var safe := turn % 4
			for i in 4:
				var p := Vector3(4.5 if i%2 else -4.5,1,4.5 if i>1 else -4.5)
				if i == safe:
					cues.append(SPACE.prop(self,"star",p,2.3))
					G.vortex(self,p,4.4,HUES[1],2.3)
				else:
					_mark(p, Vector2(9,9))
					G.charge(self,p + Vector3.UP * 1.4,4.5,tint,2.2)


func tick(delta: float, progress: float) -> void:
	for mark in marks:
		mark.mesh.material.set_shader_parameter("progress",progress)
	for i in range(missiles.size()-1,-1,-1):
		var shot := missiles[i]
		shot.life -= delta
		shot.delay -= delta
		if shot.delay > 0: continue
		var orb: Node3D = shot.node
		orb.global_position += shot.velocity * delta
		var d := hero.global_position + Vector3.UP - orb.global_position
		var hit := d.length() <= 0.88
		if hit or shot.life <= 0 or maxf(absf(orb.position.x),absf(orb.position.z)) > 14:
			if hit: _damage(orb.global_position,1.6)
			orb.queue_free()
			missiles.remove_at(i)


func _contains(mark: MeshInstance3D) -> bool:
	var span: Vector2 = mark.mesh.size
	var p := mark.to_local(hero.global_position)
	if mark.mesh.material.get_shader_parameter("shape") == 0:
		return Vector2(p.x,p.z).length() <= span.x * 0.5
	return absf(p.x) <= span.x * 0.5 and absf(p.z) <= span.y * 0.5


func fire(final: bool) -> void:
	var caught := false
	if spell == "judgment":
		BattleFX.play_skill_sound(self, "fire_impact", -0.2)
	for mark in marks:
		caught = caught or _contains(mark)
		var size: Vector2 = mark.mesh.size
		if size.x > 20:
			var along := mark.global_basis.x
			for side in [-1,1]:
				# This sweep owns a position tween beyond the ordinary animation lifetime.
				var slash := BattleFX.enemy_cleave(self,CENTER+Vector3.UP*0.34,along*side,5.1,Color("ffdaa4"),false)
				if slash:
					var sweep := slash.create_tween()
					sweep.tween_property(slash,"global_position",slash.global_position+along*side*8.65,0.25)
			for j in range(-8,9,2):
				var point := mark.to_global(Vector3(j,0.12,0))
				var sparks := BattleFX.boss_fx(self,"impacts/hit-spark",point,2.6,Color("ffcd86"),false,1.15)
				if sparks: sparks.flip_h = j < 0
		else:
			match spell:
				"judgment":
					Impact.lance(self, mark.global_position, 5.6, tint)
				"clock":
					Impact.floor_burst(self, Impact.DIAL, mark.global_position, size.x * 0.5, tint)
				"orbit", "eclipse":
					Impact.floor_burst(self, Impact.COLLAPSE, mark.global_position, size.x * 0.5, tint)
			G.slam(self,mark.global_position,size.x*1.32,tint,0.62)
	match spell:
		"ink":
			var dir := (target - owner_boss.global_position).slide(Vector3.UP).normalized()
			if dir.is_zero_approx(): dir = Vector3.BACK
			var count := 4 if final else 2
			for i in range(-count,count+1):
				_orb(owner_boss.global_position+Vector3.UP, dir.rotated(Vector3.UP,i*0.27)*8.4)
		"portal":
			owner_boss.global_position = portal_exit
			G.burst(self,portal_exit + Vector3.UP,5.0,tint)
			if caught: _damage(portal_exit,3.0)
		"orbit", "clock":
			if caught and not hero.invincible and not hero.is_invulnerable:
				owner_boss.get_parent().bind_player(spell == "orbit")
		_:
			if spell != "judgment":
				owner_boss.get_parent().dais.split(axis,spell != "cut")
			BattleFX.camera_impulse(owner_boss,0.12,0.25)
			if caught: _damage(CENTER,4.3 if final else 3.2)
	clear_cast()


func _damage(source: Vector3, amount: float) -> void:
	if hero.health <= 0 or hero.is_talking: return
	var dir := (hero.global_position - source).slide(Vector3.UP).normalized()
	hero.get_node("Direction/HurtArea3D").take_damage(dir,amount,owner_boss)
