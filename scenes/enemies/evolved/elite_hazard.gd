extends Node3D
## A bounded, once-only warned pulse owned by a Castle evolved caster.
const TELEGRAPH = preload("res://scenes/enemies/castle/boss_telegraph.gd")
var source: EnemyCharacter
var radius := 1.6
var damage := 2.0
var warning_time := 0.60
var delay := 0.0
var tint := Color("8bdfed")
var elapsed := 0.0
var impacted := false
var warning: MeshInstance3D
var _flash: MeshInstance3D

func _ready() -> void:
	add_to_group("castle_elite_hazards")
	warning = TELEGRAPH.new()
	add_child(warning)
	warning.setup_ring(radius,tint)
	warning.set_duration(warning_time)
	warning.visible = delay <= 0

func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():return
	if not is_instance_valid(source) or source.health <= 0 or source.is_queued_for_deletion():
		queue_free()
		return
	if source.is_skill_frozen() or source._skill_stun_running:
		return
	if delay > 0:
		delay = maxf(0,delay-delta)
		if delay <= 0: warning.show()
		return
	elapsed += delta
	if not impacted:
		warning.advance(delta)
		if elapsed >= warning_time:
			impacted = true # Latch before re-entrant parry callbacks.
			warning.hide()
			_show_flash()
			var player := get_tree().get_first_node_in_group("player") as Player
			if player != null and player.health > 0:
				var offset := player.global_position-global_position
				if absf(offset.y)<1.4 and Vector2(offset.x,offset.z).length()<=radius and source.combat_line_clear(player.global_position):
					var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.7,player.global_position+Vector3.UP*0.7,1)
					if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
						player.get_node("Direction/HurtArea3D").take_damage(Vector3(offset.x,0,offset.z).normalized(),damage,source)
	elif elapsed >= warning_time+0.18:
		queue_free()

func _show_flash() -> void:
	_flash = MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius=radius
	disk.bottom_radius=radius
	disk.height=0.035
	_flash.mesh=disk
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(tint,0.35)
	mat.emission_enabled=true
	mat.emission=tint
	_flash.material_override=mat
	add_child(_flash)
