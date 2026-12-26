extends Area3D
class_name GoldCoinPickup

const UI_FEEDBACK := preload("res://ui/ui_feedback.gd")
const BATTLE_FX := preload("res://scenes/player/battle_vfx.gd")

@export var pickup_id := ""
@export var amount := 5
@export var attraction_delay := 0.35
@export var flight_speed := 6.0
@export var acceleration := 24.0

var burst := Vector3.ZERO
var _collected := false
var _age := 0.0
var _speed := 0.0
var _target: BaseCharacter
var _visual: Node3D


func _ready() -> void:
	add_to_group("gold_coin_pickups")
	area_entered.connect(_on_area_entered)
	_visual = get_node_or_null("CoinVisual") as Node3D
	if _visual == null:
		_visual = Node3D.new()
		_visual.name = "CoinVisual"
		add_child(_visual)
	var coin_sprite := BATTLE_FX.attach_pixelfx_sprite(_visual, "pickups/gold-coin", 0.68, 0.0, Color.WHITE, true)
	if coin_sprite != null:
		coin_sprite.name = "GoldCoinSprite"
		coin_sprite.frame = randi() % maxi(1, coin_sprite.sprite_frames.get_frame_count("default"))
	if pickup_id != "" and GameManager.collected_exp_points.has(pickup_id):
		queue_free()


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	if _age < attraction_delay and not burst.is_zero_approx():
		position += burst * delta
		burst = burst.move_toward(Vector3.ZERO, 7.5 * delta)
	if _visual != null:
		var hop := absf(sin(_age * 6.5)) * 0.24 * maxf(0.0, 1.0 - _age / maxf(attraction_delay, 0.01))
		_visual.position = Vector3(0.0, 0.65 + hop + sin(_age * 5.2) * 0.06, 0.0)
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		_target = get_tree().get_first_node_in_group("player") as BaseCharacter
	if _target == null or _target.health <= 0 or GameManager.is_changing() or _age < attraction_delay:
		return
	_speed = minf(32.0, maxf(flight_speed, _speed) + acceleration * delta)
	global_position = global_position.move_toward(_target.global_position, _speed * delta)
	if global_position.distance_to(_target.global_position) <= 0.45:
		_collect(_target)


func _on_area_entered(area: Area3D) -> void:
	if _age < attraction_delay * 0.5:
		return
	var actor: Node = area
	while actor != null and not actor.is_in_group("player"):
		actor = actor.get_parent()
	_collect(actor as BaseCharacter)


func _collect(player: BaseCharacter) -> void:
	if _collected or player == null or player.health <= 0 or GameManager.is_changing():
		return
	_collected = true
	UI_FEEDBACK.play_gold_pickup(player)
	BATTLE_FX.gold_pickup(player)
	GameManager.award_gold(amount, pickup_id)
	queue_free()
