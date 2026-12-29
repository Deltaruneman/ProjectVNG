class_name Stage
extends Node3D

## Local encounter pacing. Other stages retain the original combat values.
@export_range(1.0, 3.0) var enemy_attack_interval_scale := 1.0
@export_range(0.1, 1.0) var enemy_projectile_speed_scale := 1.0

## The root node of every level. In _ready() it hands itself to GameManager, which decides where
## the fox appears. Keep the node NAMED "Stage": Node3DFactory finds the level's containers through
## find_parent("Stage").

@onready var player: Player = $Player
@onready var camera_rig: CameraRig = $CameraRig


func _ready() -> void:
	# Scene signs and interaction prompts are Label3D, outside the Control theme.
	for label: Label3D in find_children("*", "Label3D", true, false):
		if label.font == null:
			label.font = preload("res://ui/pixel_theme.gd").font()
	var story := preload("res://dialog/arcana_story.gd").new()
	story.name = "ArcanaStory"
	add_child(story)
	if get_node_or_null("Hud") == null:
		add_child(preload("res://ui/hud.tscn").instantiate())
	# Divine powers replace the former random inscription reward system.
	GameManager.register_stage(self)
	var cracks := preload("res://levels/objects/floor_cracks.gd").new()
	cracks.name = "FloorCracks"
	add_child(cracks)
	var mentor := preload("res://ui/mentor_guide.gd").new()
	mentor.name = "MentorGuide"
	add_child(mentor)
	if scene_file_path.get_file() in ["basement_1.tscn", "basement_2.tscn", "basement_3.tscn"]:
		var fog := preload("res://levels/level_1/exploration_fog.gd").new()
		fog.name = "ExplorationFog"
		add_child(fog)
	preload("res://ui/mini_map/mini_map.gd").attach(self)
	var cycle := preload("res://scripts/world_cycle_stage.gd").new()
	cycle.name = "WorldCycle"
	add_child(cycle)
	var backdrop := preload("res://ui/gameplay_background.gd").new()
	backdrop.name = "GameplayBackdrop"
	add_child(backdrop)
	var map_art := preload("res://levels/level_1/map_art.gd").new()
	map_art.name = "MapArt"
	add_child(map_art)
	load("res://levels/objects/experience_point/floor_clear_chest.gd").restore_pending.call_deferred(self)


## Moves the fox to the spawn point `spawn_name`. Every door and checkpoint joins the
## "spawn_points" group, has an `id`, and has a Marker3D child named Spawn. Returns false (and
## warns) if this stage has no such point.
func place_player_at(spawn_name: String) -> bool:
	for point: Node in get_tree().get_nodes_in_group("spawn_points"):
		if is_ancestor_of(point) and point.id == spawn_name:
			player.global_position = point.get_node("Spawn").global_position
			player.velocity = Vector3.ZERO
			camera_rig.snap_to_target()
			return true
	push_warning("%s has no spawn point '%s'" % [scene_file_path, spawn_name])
	return false
