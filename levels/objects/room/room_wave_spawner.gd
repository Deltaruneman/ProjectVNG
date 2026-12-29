class_name RoomWaveSpawner
extends Node

signal wave_changed(current: int, total: int)
signal wave_spawned(current: int, total_enemies: int)
signal waves_completed

@export var config: RoomWaveConfig
## Only the five main Basement encounters opt in. One bonus per wave, in EXP.
@export var basement_wave_exp_bonus: Array[int] = []

const BASEMENT_ENEMY_REWARDS := {
	"res://scenes/enemies/skeleton/skeleton_warrior.tscn": Vector2i(4, 3),
	"res://scenes/enemies/skeleton/skeleton_mage.tscn": Vector2i(4, 3),
	"res://scenes/enemies/arcane/evil_wizard_1.tscn": Vector2i(7, 6),
	"res://scenes/enemies/arcane/evil_wizard_2.tscn": Vector2i(7, 6),
	"res://scenes/enemies/arcane/undead_executioner.tscn": Vector2i(22, 20),
	"res://scenes/enemies/arcane/necromancer.tscn": Vector2i(30, 24),
}
@export var spawn_points: Node3D
@export var enemies_container: Node3D
@export_range(0.0, 30.0, 0.25) var min_player_distance := 5.0
@export_range(0.0, 10.0, 0.1) var inter_wave_delay := 1.5
@export_range(0.1, 3.0, 0.05) var spawn_reveal_duration := 0.65
@export var fall_height := -10.0

var _started := false
var _completed := false
var _spawning_wave := false
var _advancing_wave := false
var _exiting := false
var _active_wave := 0
var _pending_spawns := 0
var _spawned_count := 0
var _remaining: Dictionary = {}
var _sound: AudioStreamPlayer3D
var _wave_label: Label
var _ui_layer: CanvasLayer
var _spawn_clearance: CapsuleShape3D


func _ready() -> void:
	_spawn_clearance = CapsuleShape3D.new()
	_spawn_clearance.radius = 0.75
	_spawn_clearance.height = 3.0
	_spawn_clearance.get_rid()
	_sound = AudioStreamPlayer3D.new()
	_sound.name = "EncounterSound"
	add_child(_sound)
	var trigger := get_parent().get_node_or_null("Trigger") as Node3D
	if trigger != null:
		_sound.global_position = trigger.global_position
	if enemies_container != null:
		enemies_container.child_entered_tree.connect(_on_enemy_entered)
	_create_enemy_fall_area()


func _exit_tree() -> void:
	# Child tree_exited callbacks may already be queued when the Stage is removed.
	# Cancelling here prevents them from advancing waves or persisting a false clear.
	_exiting = true


func mark_completed() -> void:
	_completed = true
	_started = true
	if _ui_layer != null:
		_ui_layer.queue_free()


func start_waves() -> void:
	if _started or _completed:
		return
	_started = true
	_run_wave(0)


func play_gate_sound(closing: bool) -> void:
	_sound.stream = preload("res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Doors Gates and Chests/Gate Close.ogg") if closing else preload("res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Doors Gates and Chests/Gate Open.ogg")
	_sound.play()


func _run_wave(index: int) -> void:
	if _exiting or not is_inside_tree() or _completed:
		return
	if config == null or config.waves.is_empty():
		push_error("%s has no RoomWaveConfig or waves." % get_path())
		return
	if index >= config.waves.size():
		_finish_encounter()
		return
	var wave := config.waves[index]
	var scenes: Array[PackedScene] = []
	if wave != null:
		for entry in wave.entries:
			if entry != null and entry.enemy_scene != null:
				for _i in maxi(0, entry.count):
					scenes.append(entry.enemy_scene)
	if scenes.is_empty():
		push_error("Wave %d in %s has no valid enemies." % [index + 1, config.resource_path])
		return
	_active_wave = index
	_pending_spawns = scenes.size()
	_spawned_count = 0
	_spawning_wave = true
	wave_changed.emit(index + 1, config.waves.size())
	_show_wave(index + 1, config.waves.size())
	await _animate_wave_label()
	if _exiting or not is_inside_tree() or _completed:
		return
	for scene in scenes:
		if scene.resource_path == "res://scenes/enemies/arcane/undead_executioner.tscn":
			var stage := get_tree().current_scene
			var story := stage.get_node_or_null("BasementStory") if stage != null else null
			if story != null and story.has_method("prepare_executioner_intro"):
				var ready_for_boss: bool = await story.prepare_executioner_intro()
				if not ready_for_boss or _exiting or not is_inside_tree() or _completed:
					return
			break
		if scene.resource_path == "res://scenes/enemies/arcane/necromancer.tscn":
			var current_stage := get_tree().current_scene
			var current_story := current_stage.get_node_or_null("BasementStory") if current_stage != null else null
			if current_stage != null and current_stage.scene_file_path == "res://levels/level_1/basement_2.tscn" \
			and current_story != null and current_story.has_method("prepare_necromancer_intro"):
				var ready_for_necromancer: bool = await current_story.prepare_necromancer_intro()
				if not ready_for_necromancer or _exiting or not is_inside_tree() or _completed:
					return
			break
	var positions: Array[Vector3] = await _find_spawn_positions(scenes.size())
	if positions.size() != scenes.size():
		return
	# Once shown, the rings commit this wave to these positions even if the player moves in.
	await _play_spawn_effects(positions)
	if _exiting or not is_inside_tree() or _completed:
		return
	# No await inside this loop: the whole batch enters in one frame.
	for i in scenes.size():
		if not _spawn_enemy(scenes[i], positions[i]):
			_spawning_wave = false
			return
		_spawned_count += 1
		_pending_spawns -= 1
	_spawning_wave = false
	wave_spawned.emit(index + 1, _spawned_count)
	_try_finish_wave()


func _find_spawn_positions(count: int) -> Array[Vector3]:
	if spawn_points == null:
		push_error("%s needs a SpawnPoints node." % get_path())
		return []
	var candidates: Array[Vector3] = []
	for child in spawn_points.get_children():
		if not child is Marker3D:
			continue
		candidates.append(child.global_position)
		# Larger waves can use separated offsets around the authored markers.
		for ring in [1, 2]:
			for step in 8 * ring:
				var angle := TAU * float(step) / float(8 * ring)
				candidates.append(child.global_position + Vector3(cos(angle), 0, sin(angle)) * (1.8 * ring))
	if candidates.is_empty():
		push_error("%s has no Marker3D spawn points." % spawn_points.get_path())
		return []
	# A newly created physics shape can return zero overlaps until its first sync.
	# Reuse the ready-time shape and wait before testing this batch against cover.
	var clearance := _spawn_clearance
	await get_tree().physics_frame
	if _exiting or not is_inside_tree() or _completed: return []
	# Offset rings can otherwise land beyond the room and across a closed gate.
	var room_node: Node = enemies_container
	while room_node != null and not room_node is BasementRoom:
		room_node = room_node.get_parent()
	var bounds := room_node.get_node_or_null("Trigger/CollisionShape3D") as CollisionShape3D if room_node != null else null
	while is_inside_tree() and not _exiting and not _completed:
		candidates.shuffle()
		var selected: Array[Vector3] = []
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var space := spawn_points.get_world_3d().direct_space_state
		for candidate in candidates:
			if bounds != null and bounds.shape is BoxShape3D:
				var local := bounds.to_local(candidate)
				var half := (bounds.shape as BoxShape3D).size * 0.5
				if absf(local.x) > half.x - clearance.radius or absf(local.z) > half.z - clearance.radius:
					continue
			if player != null and _flat_distance(player.global_position, candidate) < min_player_distance:
				continue
			var separated := true
			for previous in selected:
				if _flat_distance(previous, candidate) < 1.6:
					separated = false
					break
			if not separated:
				continue
			var ray := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 2.0, candidate - Vector3.UP * 3.0, 1)
			var floor_hit := space.intersect_ray(ray)
			if floor_hit.is_empty() or floor_hit.normal.y < 0.7 or absf(floor_hit.position.y - candidate.y) > 0.6:
				continue
			var position: Vector3 = floor_hit.position + Vector3.UP * 0.04
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = clearance
			query.collision_mask = 1
			query.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.5)
			query.margin = 0.01
			if not space.intersect_shape(query, 1).is_empty():
				continue
			selected.append(position)
			if selected.size() == count:
				return selected
		await get_tree().create_timer(0.25, false).timeout
	return []


func _spawn_enemy(scene: PackedScene, position: Vector3) -> bool:
	if enemies_container == null:
		push_error("%s needs an Enemies container." % get_path())
		return false
	var instance := scene.instantiate()
	if not instance is EnemyCharacter:
		push_error("Wave scene %s must instantiate EnemyCharacter." % scene.resource_path)
		instance.free()
		return false
	var enemy := instance as EnemyCharacter
	enemy._combat_wave_spawner = self
	if not basement_wave_exp_bonus.is_empty() and BASEMENT_ENEMY_REWARDS.has(scene.resource_path):
		var reward: Vector2i = BASEMENT_ENEMY_REWARDS[scene.resource_path]
		enemy.gold_drop = reward.x
		enemy.exp_point_drop = reward.y
	# Boss _ready() must see the final position, never the scene origin.
	enemy.position = enemies_container.to_local(position)
	enemies_container.add_child(enemy)
	return true


func _on_enemy_entered(node: Node) -> void:
	if _completed or not node is EnemyCharacter:
		return
	var enemy := node as EnemyCharacter
	var instance_id := enemy.get_instance_id()
	if _remaining.has(instance_id):
		return
	_remaining[instance_id] = true
	# Bosses finish their defeat dialogue/cinematic before emitting defeated.
	# Opening gates on zero HP would let the player leave during that sequence.
	if enemy.has_signal("defeated"):
		enemy.connect("defeated", _mark_enemy_removed.bind(instance_id))
	else:
		enemy.health_changed.connect(_on_enemy_health_changed.bind(instance_id))
	enemy.tree_exited.connect(_on_enemy_tree_exited.bind(instance_id, weakref(enemy)))


func _on_enemy_health_changed(current: float, _maximum: float, instance_id: int) -> void:
	if current <= 0.0:
		_mark_enemy_removed(instance_id)


func _on_enemy_tree_exited(instance_id: int, enemy_ref: WeakRef) -> void:
	_check_enemy_removed.call_deferred(instance_id, enemy_ref)


func _check_enemy_removed(instance_id: int, enemy_ref: WeakRef) -> void:
	if _exiting or not is_inside_tree() or is_queued_for_deletion():
		return
	var enemy := enemy_ref.get_ref() as EnemyCharacter
	# A live enemy may be reparented. Only queue_free/removal is a fallback clear.
	if enemy == null or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		_mark_enemy_removed(instance_id)


func _mark_enemy_removed(instance_id: int) -> void:
	if _exiting or not is_inside_tree() or is_queued_for_deletion():
		return
	if not _remaining.has(instance_id):
		return
	_remaining.erase(instance_id)
	_try_finish_wave()


func _try_finish_wave() -> void:
	if _started and not _completed and not _spawning_wave \
			and _pending_spawns == 0 and _remaining.is_empty():
		_advance_wave()


func _advance_wave() -> void:
	if _exiting or not is_inside_tree() or is_queued_for_deletion() \
			or _completed or _advancing_wave or _spawning_wave \
			or _pending_spawns > 0 or not _remaining.is_empty():
		return
	_advancing_wave = true
	if not basement_wave_exp_bonus.is_empty():
		# Death handlers defer the pickup spawn. Settle pickups before the gates open.
		await get_tree().process_frame
		if _exiting or not is_inside_tree() or is_queued_for_deletion() or _completed:
			return
		_collect_basement_wave_rewards()
	if _active_wave + 1 >= config.waves.size():
		_finish_encounter()
		return
	var next_wave := _active_wave + 1
	await get_tree().create_timer(inter_wave_delay, false).timeout
	_advancing_wave = false
	if is_inside_tree() and not _completed:
		_run_wave(next_wave)


func _collect_basement_wave_rewards() -> void:
	var player := get_tree().get_first_node_in_group("player") as BaseCharacter
	if player == null or player.health <= 0 or GameManager.is_changing():
		return
	for pickup in enemies_container.get_children():
		if pickup is ExpPointPickup or pickup is GoldCoinPickup:
			pickup._collect(player)
	var room := get_parent() as BasementRoom
	if room != null and _active_wave >= 0 and _active_wave < basement_wave_exp_bonus.size():
		GameManager.award_experience(basement_wave_exp_bonus[_active_wave],
			"basement_wave_exp:%s:%d" % [room.clear_flag, _active_wave])


func _show_wave(current: int, total: int) -> void:
	_show_announcement("Wave %d/%d" % [current, total])


func _finish_encounter() -> void:
	if _completed:
		return
	_completed = true
	_show_announcement("Đã dọn sạch phòng!")
	waves_completed.emit()
	await _animate_wave_label()
	_hide_wave_label()


func _show_announcement(text: String) -> void:
	if _ui_layer == null:
		_ui_layer = CanvasLayer.new()
		_ui_layer.name = "WaveAnnouncementLayer"
		_ui_layer.layer = 30
		get_tree().current_scene.add_child(_ui_layer)
		_wave_label = Label.new()
		_wave_label.add_theme_font_override("font", preload("res://ui/pixel_theme.gd").font())
		_wave_label.name = "WaveAnnouncement"
		_wave_label.add_to_group(&"wave_announcements")
		_wave_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_wave_label.custom_minimum_size = Vector2(360, 70)
		_wave_label.position = Vector2(-180, -35)
		_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_wave_label.clip_text = true
		_wave_label.add_theme_font_size_override("font_size", 40)
		_wave_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.52))
		_wave_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		_wave_label.add_theme_constant_override("shadow_offset_x", 3)
		_wave_label.add_theme_constant_override("shadow_offset_y", 3)
		_ui_layer.add_child(_wave_label)
	_wave_label.text = text
	# Keep the longer completion message inside the same centered announcement box.
	_wave_label.add_theme_font_size_override("font_size", 40 if text.begins_with("Wave ") else 32)
	_wave_label.modulate.a = 0.0
	_wave_label.scale = Vector2(0.72, 0.72)
	_wave_label.show()


func _animate_wave_label() -> void:
	if _wave_label == null:
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_wave_label, "modulate:a", 1.0, 0.22)
	tween.tween_property(_wave_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	tween.set_parallel(false)
	tween.tween_interval(1.35)
	tween.tween_property(_wave_label, "modulate:a", 0.0, 0.3)
	await tween.finished
	if is_instance_valid(_wave_label):
		_wave_label.hide()


func _hide_wave_label() -> void:
	if _ui_layer != null:
		_ui_layer.queue_free()
		_ui_layer = null
		_wave_label = null


func _play_spawn_effects(positions: Array[Vector3]) -> void:
	var rings: Array[MeshInstance3D] = []
	var tween := create_tween().set_parallel(true)
	for position in positions:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.28
		mesh.outer_radius = 0.38
		ring.mesh = mesh
		ring.top_level = true
		ring.position = position
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.42, 0.78, 1.0, 0.8)
		material.emission_enabled = true
		material.emission = Color(0.22, 0.55, 1.0)
		material.emission_energy_multiplier = 1.4
		ring.material_override = material
		get_tree().current_scene.add_child(ring)
		rings.append(ring)
		tween.tween_property(ring, "scale", Vector3(2.2, 2.2, 2.2), spawn_reveal_duration)
		tween.tween_property(material, "albedo_color:a", 0.0, spawn_reveal_duration)
	await tween.finished
	for ring in rings:
		if is_instance_valid(ring):
			ring.queue_free()


func _create_enemy_fall_area() -> void:
	var area := Area3D.new()
	area.name = "EnemyFallWatcher"
	area.collision_layer = 0
	area.collision_mask = 8
	area.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300.0, 4.0, 300.0)
	shape.shape = box
	shape.position.y = fall_height
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_enemy_fell)


func _on_enemy_fell(body: Node3D) -> void:
	if body is EnemyCharacter and _remaining.has(body.get_instance_id()):
		if not basement_wave_exp_bonus.is_empty() and body.health > 0:
			# A fall already counts as a defeat. Let the regular reward handler
			# create its pickups before the actor is removed.
			body.health = 0
		body.queue_free()


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
