extends Node3D
## Observe the existing terminal boss event and room-clear signal in B3 only.
const QUEST := preload("res://scripts/b3_rescue_quest.gd")
const KEY_SCENE := preload("res://levels/objects/npc/b3_rescue/rescue_key.tscn")
const FAIRY_SCENE := "res://scenes/enemies/darkfairy/darkfairy.tscn"

@export var room: BasementRoom
@export var fallback: Marker3D

var _defeat_at: Variant
var _key: Node3D
var _placing := false


func _ready() -> void:
	room.enemies.child_entered_tree.connect(_watch_boss)
	room.cleared.connect(_place_key, CONNECT_DEFERRED)
	# Completed saves load without a boss. Restore the key until it's collected.
	_place_key.call_deferred()


func _watch_boss(enemy: Node) -> void:
	if enemy.scene_file_path == FAIRY_SCENE:
		enemy.connect("defeated", _boss_defeated.bind(enemy), CONNECT_ONE_SHOT)


func _boss_defeated(enemy: Node3D) -> void:
	_defeat_at = enemy.global_position


func _place_key() -> void:
	if _placing or is_instance_valid(_key) or not QUEST.key_pending():
		return
	_placing = true
	await get_tree().physics_frame
	# Direct-space access happens on a physics frame, after the room registered its maps.
	var landing := QUEST.saved_landing(fallback.global_position)
	var previous_landing := landing
	if _defeat_at is Vector3:
		landing = _safe_landing(_defeat_at)
	if QUEST.key_pending():
		if landing != previous_landing or not QUEST.state().has("key_landing"):
			QUEST.record_landing(landing)
		_key = KEY_SCENE.instantiate()
		_key.position = to_local(landing)
		add_child(_key)
		if _defeat_at is Vector3:
			_key.toss_from(_defeat_at + Vector3.UP * 1.1)
	_placing = false


func _safe_landing(origin: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	for offset: Vector3 in [Vector3(1.5, 0, 0.8), Vector3(-1.5, 0, 0.8), Vector3(0, 0, -1.6), Vector3.ZERO]:
		var at := origin + offset
		at.y = fallback.global_position.y
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3, at - Vector3.UP * 0.5, 1))
		if hit.is_empty() or hit.normal.y < 0.7 or absf(hit.position.y - at.y) > 0.2:
			continue
		var safe := true
		for hazard: Node3D in room.get_node("Hazards").get_children():
			if Vector2(at.x, at.z).distance_to(Vector2(hazard.global_position.x, hazard.global_position.z)) < 1.75:
				safe = false
				break
		if safe:
			return hit.position
	return fallback.global_position
