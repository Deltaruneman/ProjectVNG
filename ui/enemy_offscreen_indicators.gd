extends Control

const INDICATOR := preload("res://ui/chest_offscreen_indicator.gd")
var _markers: Dictionary = {}
var _refresh_remaining := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Stage also mounts a fallback HUD; the Player HUD owns these markers.
	var hud := get_parent().get_parent()
	if hud.get_parent() is Stage and hud.get_parent().has_node("Player/Hud/EnemyIndicatorLayer"):
		visible = false
		set_process(false)

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	visible = player != null and player.health > 0 and not player.is_talking and not get_tree().paused
	if not visible:
		return
	_refresh_remaining -= delta
	if _refresh_remaining > 0.0:
		return
	_refresh_remaining = 0.15
	var live: Dictionary = {}
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyCharacter
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health <= 0 or not enemy.is_visible_in_tree() or enemy.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if absf(enemy.global_position.y - player.global_position.y) > 1.5:
			continue
		if enemy.get_script() == preload("res://scenes/enemies/training_dummy.gd"):
			continue
		var id := enemy.get_instance_id()
		live[id] = true
		if not _markers.has(id):
			var marker := INDICATOR.new()
			marker.target = enemy
			marker.enemy_marker = true
			marker.marker_scale = 0.5
			marker.marker_color = Color("ff424f")
			add_child(marker)
			_markers[id] = marker
	for id in _markers.keys():
		if not live.has(id):
			_markers[id].queue_free()
			_markers.erase(id)
