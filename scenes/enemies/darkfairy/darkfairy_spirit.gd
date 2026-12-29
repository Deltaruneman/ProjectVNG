extends EnemyCharacter

const CHASE_RANGE := 8.0

var target: Node3D
var state: StringName = &"summoned"
var lifetime := 12.0
## Stable across scene reloads. The encounter allocates this only to early summons.
var gold_reward_slot := -1


func _ready() -> void:
	super._ready()
	$HitArea3D.attacker = self
	$HitArea3D.damage = attack_damage
	anim_player.animation_finished.connect(_on_animation_finished)
	anim_player.play("spirit_summoned")


func _drop_gold_coins() -> void:
	if _gold_dropped or gold_reward_slot < 0 or not is_inside_tree():
		return
	_gold_dropped = true
	var source := "dark_fairy_spirit_gold:%d" % gold_reward_slot
	if GameManager.collected_exp_points.has(source):
		return
	var coin := GOLD_COIN_SCENE.instantiate() as GoldCoinPickup
	coin.amount = 1
	coin.pickup_id = source
	coin.burst = Vector3(0.7, 0.9, 0.6)
	get_parent().add_child(coin)
	coin.global_position = global_position + Vector3.UP * 0.25


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 and state != &"death":
		_die()
	if state != &"idle":
		return
	if not is_instance_valid(target) or target.health <= 0:
		_die()
		return
	var offset := target.global_position - global_position
	offset.y = 0.0
	if offset.length_squared() > CHASE_RANGE * CHASE_RANGE:
		release_player()
		stop_horizontal()
		return
	if not try_engage_player(target as Player) or not can_continue_chase(delta):
		stop_horizontal()
		return
	velocity = offset.normalized() * movement_speed
	move_and_slide()
	sprite.flip_h = offset.x < 0.0
	if absf(target.global_position.y - global_position.y) > 3.0:
		_die()


func _on_hurt_area_3d_hurt(_hit_direction: Vector3, damage: float) -> void:
	if state == &"death" or (state == &"hurt" and not _skill_burn_applying):
		return
	take_damage(damage)
	if health <= 0:
		_die()
	elif not _skill_burn_applying:
		_hurt()


func _enter_parry_hurt(_hit_direction: Vector3) -> void:
	if state != &"death":
		_hurt()


func _hurt() -> void:
	state = &"hurt"
	$HitArea3D.set_deferred("monitoring", false)
	anim_player.play("spirit_hurt")


func _die() -> void:
	release_player()
	state = &"death"
	$HitArea3D.set_deferred("monitoring", false)
	$Direction/HurtArea3D.set_deferred("collision_layer", 0)
	anim_player.play("spirit_death")


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"spirit_death":
		queue_free()
	else:
		state = &"idle"
		$HitArea3D.set_deferred("monitoring", true)
		anim_player.play("spirit_idle")
