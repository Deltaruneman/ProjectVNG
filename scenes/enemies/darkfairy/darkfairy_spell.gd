extends Node3D

var phase := 1
var radius := 1.25
var damage := 1
var source: Node3D
var elapsed := 0.0
var impacted := false
var duration := 1.0
var _tell: MeshInstance3D

@onready var hit: Area3D = $HitArea3D


func _ready() -> void:
	add_to_group("hostile_projectiles")
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.8
	$HitArea3D/CollisionShape3D.shape = shape
	$Warning.hide()
	_tell = preload("res://scenes/enemies/castle/boss_telegraph.gd").new()
	_tell.setup_ring(radius,Color("da81ff"))
	_tell.set_duration(0.6 if phase == 1 else 0.72)
	_tell.position.y = 0.06
	add_child(_tell)
	$Sprite3D.scale = Vector3.ONE * radius / 1.25
	$AnimationPlayer.play("phase%d_spell" % phase)
	duration = $AnimationPlayer.get_animation("phase%d_spell" % phase).length


func _physics_process(delta: float) -> void:
	elapsed += delta
	# The ring and the first spell frames give the player time to dodge.
	var impact_time := 0.6 if phase == 1 else 0.72
	if not impacted:
		_tell.advance(delta)
	if elapsed >= impact_time and not impacted:
		impacted = true
		_tell.hide()
		preload("res://scenes/enemies/spell_fx.gd").burst(get_parent(),global_position+Vector3.UP*0.55,radius*3.4,Color("e3a2ff"))
		for area in hit.get_overlapping_areas():
			if area is HurtArea3D:
				var direction := area.global_position - global_position
				direction.y = 0.0
				area.take_damage(direction.normalized(), damage, source)
	if elapsed >= duration:
		queue_free()
