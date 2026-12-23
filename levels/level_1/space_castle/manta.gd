extends EnemyCharacter
## Optional treasury guardian. The ring stays where the victim was when casting began.
signal defeated
const Art := preload("space_art.gd")
const FX := preload("res://scenes/enemies/spell_fx.gd")
const CUTS := [
	Rect2(18,8,344,342),Rect2(369,8,344,342),Rect2(716,8,370,342),Rect2(1089,8,346,342),
	Rect2(20,355,340,344),Rect2(370,355,329,344),Rect2(701,355,385,344),Rect2(1088,355,356,344),
	Rect2(16,725,345,345),Rect2(375,725,331,345),Rect2(720,725,345,345),Rect2(1086,725,355,345)
]
const RADIUS := 1.85
var _frames := Art.frames(preload("manta.png"), CUTS)
var _elapsed := 0.0
var _rest := 0.65
var _cast := 0.0
var _ring: MeshInstance3D
var _flash := 0.0
var _target: Vector3
var _hero: Player


func _ready() -> void:
	damage_stagger_enabled = false
	super._ready()
	sprite.pixel_size = 0.0071
	sprite.texture = _frames[0]
	_hero = get_parent().player


func _physics_process(delta: float) -> void:
	if health <= 0:
		_elapsed += delta
		sprite.texture = _frames[8 + mini(3,int(_elapsed * 5.0))]
		if _elapsed >= 0.8:
			queue_free()
		return
	if is_skill_frozen() or _skill_stun_running:
		return
	_elapsed += delta
	_flash = maxf(0, _flash-delta)
	sprite.modulate = Color("ff709d") if _flash > 0 else Color.WHITE
	sprite.position.y = 1.32 + 0.1 * sin(_elapsed * 4.0)
	sprite.texture = _frames[[0,1,2,3,2,1][int(_elapsed * 8) % 6]]
	var p := _hero.global_position
	if _hero.health <= 0 or _hero.is_talking or not Rect2(18,13,13,8.5).has_point(Vector2(p.x,p.z)):
		_clear_mark()
		_rest = 0.65
		found_player = null
		return
	found_player = _hero
	if _ring:
		_cast += delta
		sprite.texture = _frames[4 + mini(3,int(_cast * 4))]
		_ring.mesh.material.set_shader_parameter("progress", minf(1.0,_cast))
		if _cast >= 1.0:
			FX.burst(get_parent(), _target + Vector3.UP * 0.4, 5.8, Color("ff72d9"))
			_clear_mark()
			_rest = 1.8
			if p.y < 2.5 and (p-_target).slide(Vector3.UP).length() <= RADIUS:
				_hero.get_node("Direction/HurtArea3D").take_damage((p-global_position).normalized(),attack_damage,self)
		return
	var before := _rest
	_rest -= delta
	if before >= 1.15 and _rest < 1.15:
		var pad := Vector3(22 if position.x > 25 else 28,1,18)
		if p.distance_to(pad) > 1.8:
			FX.burst(get_parent(), global_position + Vector3.UP, 3.2, Color.CYAN)
			position = pad
	if _rest <= 0:
		_target = Vector3(p.x,1,p.z)
		_cast = 0
		_ring = Art.mark(get_parent(), _target, Vector2.ONE * 2 * RADIUS, true)
		FX.play(self, FX.CHARGE, global_position + Vector3.UP * 1.32, 2.8, Color("ff7ae6"), 1.0)


func _clear_mark() -> void:
	if _ring:
		_ring.queue_free()
		_ring = null


func _on_hurt_area_3d_hurt(_direction: Vector3, damage: float) -> void:
	take_damage(damage)


func take_damage(damage: float) -> void:
	if health <= 0 or invincible:
		return
	super.take_damage(damage)
	_flash = 0.13
	if health <= 0:
		_clear_mark()
		_elapsed = 0
		$CollisionShape3D.set_deferred("disabled",true)
		$Direction/HurtArea3D.set_deferred("collision_layer",0)
		defeated.emit()
