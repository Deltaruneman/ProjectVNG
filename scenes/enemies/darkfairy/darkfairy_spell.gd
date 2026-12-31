extends Node3D
const Impact := preload("res://scenes/enemies/boss_impact.gd")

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
		Impact.floor_burst(self, Impact.BLOOM, global_position, radius, Color("eb9aff") if phase == 1 else Color("ff65bd"))
		if radius > 2.0:
			Impact.lance(self, global_position, 4.2, Color("f2bcff"))
		for area in hit.get_overlapping_areas():
			if area is HurtArea3D:
				var direction := area.global_position - global_position
				direction.y = 0.0
				area.take_damage(direction.normalized(), damage, source)
	if elapsed >= duration:
		queue_free()
