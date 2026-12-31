extends Node3D
const Impact := preload("res://scenes/enemies/boss_impact.gd")
## A single warned strike using the supplied Bringer spell art; owned by the boss.
var source: EnemyCharacter
var damage := 1.0
var radius := 1.8
var warning_seconds := 0.64
var elapsed := 0.0
var impacted := false
const TELEGRAPH := preload("res://scenes/enemies/castle/boss_telegraph.gd")
var _warning: MeshInstance3D
var _sprite: Sprite3D

func _ready() -> void:
	var outline := TELEGRAPH.new()
	outline.setup_ring(radius,Color(0.72,0.3,1.0))
	outline.set_duration(warning_seconds + 0.34)
	_warning = outline
	_warning.position.y = 0.05
	add_child(_warning)
	_sprite = Sprite3D.new()
	_sprite.texture = preload("res://assets/monsters/Bringer-Of-Death/SpriteSheet/Bringer-of-Death-SpritSheet.png")
	_sprite.region_enabled = true
	_sprite.pixel_size = 0.065
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.offset.x = -30.0
	_sprite.position.y = 2.7
	_sprite.hide()
	add_child(_sprite)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(source) or source.health <= 0.0 or source.is_queued_for_deletion():
		queue_free()
		return
	# Freeze also suspends an already warned spell; it never expires invisibly.
	if source.is_skill_frozen(): return
	if not impacted: _warning.advance(delta)
	elapsed += delta
	if elapsed < warning_seconds: return
	_sprite.show()
	var frame := mini(15,int((elapsed-warning_seconds)/0.085)) + 48
	_sprite.region_rect = Rect2((frame%8)*140,(frame/8)*93,140,93)
	# The first four frames gather energy; damage coincides with the rising pillar.
	if not impacted and elapsed >= warning_seconds + 0.34:
		impacted = true
		_warning.hide()
		Impact.floor_burst(self, Impact.COLLAPSE, global_position, radius, Color("b251ff"))
		Impact.lance(self, global_position, 3.3, Color("d093ff"))
		var player := get_tree().get_first_node_in_group("player") as Player
		if player != null and player.health > 0 and absf(player.global_position.y-global_position.y) < 1.5:
			var offset := player.global_position-global_position
			offset.y = 0
			if offset.length() <= radius and (source._combat_room == null or source.is_player_in_combat_room(player)):
				var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.7,player.global_position+Vector3.UP*0.7,1)
				if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					if offset.is_zero_approx(): offset = player.global_position-source.global_position
					player.get_node("Direction/HurtArea3D").take_damage(offset.normalized(),damage,source)
	if elapsed >= warning_seconds+1.36: queue_free()
