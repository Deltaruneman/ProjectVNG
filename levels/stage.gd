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
	# PlayerHUD would discard a duplicate only after its children built the full UI.
	if not player.has_node("Hud") and not has_node("Hud"):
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
	if get_tree().paused and GameManager.is_changing() and DisplayServer.get_name() != "headless":
		# The low walls switch from GridMap to individual meshes on the first physics tick.
		if camera_rig.waist_high_dungeon_walls:
			var gap := ShaderMaterial.new()
			gap.shader = map_art.CHASM
			warm_up_mesh(PlaneMesh.new(), gap)
		if get_tree().has_group("checkpoints"):
			preload("res://levels/objects/checkpoint/checkpoint_save_vfx.gd").warm_up(self)
	load("res://levels/objects/experience_point/floor_clear_chest.gd").restore_pending.call_deferred(self)


## Submit the real material variant once while the opaque loading screen is up.
func warm_up_mesh(mesh: Mesh, material: Material) -> void:
	var preview := MeshInstance3D.new()
	preview.name = "MapShaderWarmup"
	preview.mesh = mesh
	preview.material_override = material
	preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(preview, true, Node.INTERNAL_MODE_BACK)
	preview.global_position = player.global_position
	RenderingServer.frame_post_draw.connect(preview.queue_free, CONNECT_ONE_SHOT)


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
