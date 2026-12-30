extends RigidBody3D

const POOL := preload("res://scripts/scene_node_pool.gd")
const KIND := &"skeleton_shot"
var _pooled := false
var _expiry: Timer

@export var lifetime: float = 4.0
var _reflected := false
var _consumed := false


func _ready() -> void:
	$HitArea3D.hitted.connect(_on_hitted)
	body_entered.connect(_on_body_entered)
	_expiry = Timer.new()
	_expiry.one_shot = true
	add_child(_expiry)
	_expiry.timeout.connect(_consume)
	_expiry.start(lifetime)


## Only plain Skeleton shots opt in. Elite variants and independent instances
## retain their own lifetimes and destruction semantics.
static func spawn(host: Node, scene: PackedScene) -> RigidBody3D:
	var shot := POOL.take(host, KIND) as RigidBody3D
	if shot == null:
		shot = scene.instantiate() as RigidBody3D
		shot._pooled = true
	else:
		shot._consumed = false
		shot.sleeping = false
		shot.linear_velocity = Vector3.ZERO
		shot.angular_velocity = Vector3.ZERO
		var hit := shot.get_node("HitArea3D") as HitArea3D
		hit.projectile_consumed = false
		hit.monitoring = true
	host.add_child(shot)
	shot._expiry.start(shot.lifetime)
	return shot


func _on_hitted(area: Area3D) -> void:
	# The Player HurtArea contact that triggers a successful parry is not a returned hit.
	if _reflected and (area.collision_layer & 4) != 0:
		return
	_consume()


func _on_body_entered(_body: Node) -> void:
	_consume()


func _consume() -> void:
	if _consumed:
		return
	_consumed = true
	$HitArea3D.projectile_consumed = true
	$HitArea3D.set_deferred("monitoring", false)
	if _pooled and not _reflected and not freeze:
		_retire.call_deferred()
	else:
		queue_free()


func _retire() -> void:
	# Physics may be flushing contacts on impact. Never reuse a reflected shot
	# or a body still held by the time-stop controller.
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if freeze or _reflected or process_mode == Node.PROCESS_MODE_DISABLED:
		queue_free()
		return
	_expiry.stop()
	remove_from_group(&"hostile_projectiles")
	$HitArea3D.attacker = null
	POOL.recycle(self, KIND, 16)


func parry_from_player(_player: Node3D) -> void:
	if _reflected:
		return
	_reflected = true
	remove_from_group("hostile_projectiles")
	var speed := maxf(linear_velocity.length(), 1.0)
	var reverse := -linear_velocity
	if reverse.length_squared() < 0.0001:
		reverse = Vector3.BACK
	linear_velocity = reverse.normalized() * speed
	$HitArea3D.attacker = _player
	$HitArea3D.set_deferred("collision_mask", 16)


func destroy_by_melee() -> bool:
	if _consumed or _reflected:
		return false
	_consume()
	return true
