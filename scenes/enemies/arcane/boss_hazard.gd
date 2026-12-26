extends Node3D
## Telegraphed floor eruption hazard with custom PixelFX for Basement mini-bosses.
const TELEGRAPH := preload("res://scenes/enemies/castle/boss_telegraph.gd")
const BATTLE_FX := preload("res://scenes/player/battle_vfx.gd")

var source: EnemyCharacter
var radius := 1.65
var damage := 1.5
var warning_time := 0.58
var delay := 0.0
var tint := Color("e76c78")
var fx_id := "bosses/reaper-void-spikes"
var fx_width := 3.6
var flat_fx := false

var elapsed := 0.0
var impacted := false
var warning: MeshInstance3D


func _ready() -> void:
	add_to_group("boss_hazards")
	warning = TELEGRAPH.new()
	add_child(warning)
	warning.setup_ring(radius, tint)
	warning.set_duration(warning_time)
	warning.visible = delay <= 0.0


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if not is_instance_valid(source) or source.health <= 0.0 or source.is_queued_for_deletion():
		queue_free()
		return
	if source.is_skill_frozen() or source._skill_stun_running:
		return
	if delay > 0.0:
		delay = maxf(0.0, delay - delta)
		if delay <= 0.0 and is_instance_valid(warning):
			warning.show()
		return
	elapsed += delta
	if not impacted:
		if is_instance_valid(warning):
			warning.advance(delta)
		if elapsed >= warning_time:
			impacted = true
			if is_instance_valid(warning):
				warning.hide()
			BATTLE_FX.boss_fx(self, fx_id, global_position + Vector3.UP * 0.08, fx_width, Color.WHITE, flat_fx, 1.15)
			BATTLE_FX.camera_impulse(source, 0.045, 0.14)
			var player := get_tree().get_first_node_in_group("player") as Player
			if player != null and player.health > 0.0:
				var offset := player.global_position - global_position
				if absf(offset.y) < 1.5 and Vector2(offset.x, offset.z).length() <= radius:
					var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, player.global_position + Vector3.UP * 0.7, 1)
					if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
						var push_dir := Vector3(offset.x, 0.0, offset.z)
						if push_dir.length_squared() < 0.001:
							push_dir = Vector3.FORWARD
						var hurt := player.get_node_or_null("Direction/HurtArea3D") as HurtArea3D
						if hurt != null:
							hurt.take_damage(push_dir.normalized(), damage, source)
	elif elapsed >= warning_time + 0.35:
		queue_free()
