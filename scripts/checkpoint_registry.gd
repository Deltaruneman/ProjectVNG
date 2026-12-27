extends RefCounted
## Canonical list of playable area checkpoints and visited-area tracking for Portal of Astral.

const VISITED_KEY := "visited_checkpoints"
const SAVED_KEY := "saved_checkpoints"

const ENTRIES: Array[Dictionary] = [
	{
		"stage": "res://levels/level_1/basement_1.tscn",
		"id": "f1_start",
		"area_key": "basement_1",
		"area_title": "Hầm ngục · Tầng 1",
		"group": "Hầm ngục",
		"title": "Hầm ngục B1 · Lối vào",
		"short_label": "Lối vào B1",
		"pos": Vector2(13.0, 13.0),
		"entry_default": true,
		"infer_flags": [
			"story_possession", "b1_practice_v2", "bsm1_room1", "b1_split_cleared",
			"story_b1_clear", "story_b2_arrival", "story_b3_arrival",
			"story_garden_first_arrival_seen", "space_visited", "space_regent_defeated",
			"exploration_v1:res://levels/level_1/basement_1.tscn",
		],
	},
	{
		"stage": "res://levels/level_1/basement_1.tscn",
		"id": "b1_annex_entry",
		"area_key": "basement_1",
		"area_title": "Hầm ngục · Tầng 1",
		"group": "Hầm ngục",
		"title": "Hầm ngục B1 · Khu mở rộng",
		"short_label": "Khu mở rộng B1",
		"pos": Vector2(10.0, 41.2),
		"entry_default": false,
		"infer_flags": ["b1_annex_secret_1_open"],
	},
	{
		"stage": "res://levels/level_1/basement_2.tscn",
		"id": "f2_start",
		"area_key": "basement_2",
		"area_title": "Hầm ngục · Tầng 2",
		"group": "Hầm ngục",
		"title": "Hầm ngục B2 · Tầng hầm sâu",
		"short_label": "Lối vào B2",
		"pos": Vector2(-11.0, 13.0),
		"entry_default": true,
		"infer_flags": [
			"story_b2_arrival", "bsm2_room1", "b2_cleared", "story_b3_arrival",
			"story_garden_first_arrival_seen", "space_visited", "space_regent_defeated",
			"exploration_v1:res://levels/level_1/basement_2.tscn",
		],
	},
	{
		"stage": "res://levels/level_1/basement_2.tscn",
		"id": "b2_annex_entry",
		"area_key": "basement_2",
		"area_title": "Hầm ngục · Tầng 2",
		"group": "Hầm ngục",
		"title": "Hầm ngục B2 · Khu mở rộng",
		"short_label": "Khu mở rộng B2",
		"pos": Vector2(22.0, 43.2),
		"entry_default": false,
		"infer_flags": [],
	},
	{
		"stage": "res://levels/level_1/basement_3.tscn",
		"id": "f3_start",
		"area_key": "basement_3",
		"area_title": "Hầm ngục · Tầng 3",
		"group": "Hầm ngục",
		"title": "Hầm ngục B3 · Phòng kẻ canh giữ",
		"short_label": "Phòng canh giữ B3",
		"pos": Vector2(23.0, -12.18),
		"entry_default": true,
		"infer_flags": [
			"story_b3_arrival", "bsm3_boss", "story_garden_first_arrival_seen",
			"space_visited", "space_regent_defeated",
			"exploration_v1:res://levels/level_1/basement_3.tscn",
		],
	},
	{
		"stage": "res://levels/level_1/garden.tscn",
		"id": "garden_start",
		"area_key": "garden",
		"area_title": "Khu vườn",
		"group": "Khu vườn",
		"title": "Khu vườn · Điểm lưu trung tâm",
		"short_label": "Tinh thể Khu vườn",
		"pos": Vector2(19.0, 8.0),
		"entry_default": true,
		"infer_flags": [
			"story_garden_first_arrival_seen", "garden_before_castle",
			"story_castle_first_arrival_seen", "space_visited", "space_regent_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/castle.tscn",
		"id": "castle_start",
		"area_key": "castle:0",
		"area_title": "Tower of Time · Tầng 1",
		"group": "Tower of Time",
		"title": "Tower of Time F1 · Sảnh đồng hồ",
		"short_label": "Sảnh đồng hồ F1",
		"pos": Vector2(90.0, 10.0),
		"entry_default": true,
		"infer_flags": [
			"story_castle_first_arrival_seen", "castle_executioner_defeated",
			"castle_f2_cleared", "castle_b2_cleared", "castle_summit_chronos_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/castle.tscn",
		"id": "castle_f2_start",
		"area_key": "castle:1",
		"area_title": "Tower of Time · Tầng 2",
		"group": "Tower of Time",
		"title": "Tower of Time F2 · Tầng trên",
		"short_label": "Tầng trên F2",
		"pos": Vector2(7.0, 8.44),
		"entry_default": false,
		"infer_flags": [
			"castle_f2_room_a", "castle_f2_room_b", "castle_f2_room_c",
			"castle_f2_cleared", "castle_b2_cleared", "castle_summit_chronos_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/castle_b2.tscn",
		"id": "castle_b2_start",
		"area_key": "castle_b2",
		"area_title": "Tower of Time · Nội điện B2",
		"group": "Tower of Time",
		"title": "Tower of Time · Nội điện B2",
		"short_label": "Nội điện B2",
		"pos": Vector2(23.0, 80.0),
		"entry_default": true,
		"infer_flags": [
			"castle_b2_cleared", "story_chronos_arrival", "castle_summit_chronos_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/castle_summit.tscn",
		"id": "castle_summit_start",
		"area_key": "castle_summit",
		"area_title": "Tower of Time · Đỉnh Chronos",
		"group": "Tower of Time",
		"title": "Tower of Time · Đỉnh Chronos",
		"short_label": "Đỉnh tháp Chronos",
		"pos": Vector2(3.0, -4.0),
		"entry_default": true,
		"infer_flags": ["story_chronos_arrival", "castle_summit_chronos_defeated"],
	},
	{
		"stage": "res://levels/level_1/space_castle.tscn",
		"id": "space_crystal",
		"area_key": "space_castle",
		"area_title": "Tower of Space I · Bến Tinh Vân",
		"group": "Tower of Space",
		"title": "Tower of Space I · Bến Tinh Vân",
		"short_label": "Bến Tinh Vân",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": [
			"space_visited", "space_zone_0_0", "space_zone_0_1", "space_zone_0_2",
			"space_regent_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/space_archive.tscn",
		"id": "space_region_1_crystal",
		"area_key": "space_archive",
		"area_title": "Tower of Space II · Thư viện Đứt Gãy",
		"group": "Tower of Space",
		"title": "Tower of Space II · Thư viện Đứt Gãy",
		"short_label": "Thư viện Đứt Gãy",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": [
			"space_zone_1_0", "space_zone_1_1", "space_zone_1_2", "space_zone_1_3",
			"space_zone_2_0", "space_regent_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/space_bastion.tscn",
		"id": "space_region_2_crystal",
		"area_key": "space_bastion",
		"area_title": "Tower of Space III · Pháo đài Tinh Tú",
		"group": "Tower of Space",
		"title": "Tower of Space III · Pháo đài Tinh Tú",
		"short_label": "Pháo đài Tinh Tú",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": [
			"space_zone_2_0", "space_zone_2_1", "space_zone_2_2", "space_zone_2_3",
			"space_regent_defeated",
		],
	},
	{
		"stage": "res://levels/level_1/space_throne.tscn",
		"id": "space_throne_crystal",
		"area_key": "space_throne",
		"area_title": "Tower of Space IV · Ngai sao",
		"group": "Tower of Space",
		"title": "Tower of Space IV · Ngai sao",
		"short_label": "Ngai sao",
		"pos": Vector2(-3.0, 18.6),
		"entry_default": true,
		"infer_flags": ["space_regent_defeated"],
	},
	{
		"stage": "res://levels/level_1/orbit.tscn",
		"id": "orbit_crystal",
		"area_key": "orbit",
		"area_title": "Tower of Gravity I · Vành Đai Đón Khách",
		"group": "Tower of Gravity",
		"title": "Tower of Gravity I · Vành Đai Đón Khách",
		"short_label": "Vành Đai Đón Khách",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": ["orbit_visited", "orbit_zone_0_0", "orbit_zone_0_1", "orbit_zone_0_2", "orbit_boss_defeated"],
	},
	{
		"stage": "res://levels/level_1/orbit_observatory.tscn",
		"id": "orbit_region_1_crystal",
		"area_key": "orbit_observatory",
		"area_title": "Tower of Gravity II · Đài Thiên Cầu",
		"group": "Tower of Gravity",
		"title": "Tower of Gravity II · Đài Thiên Cầu",
		"short_label": "Đài Thiên Cầu",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": ["orbit_zone_1_0", "orbit_zone_1_1", "orbit_zone_1_2", "orbit_zone_1_3", "orbit_boss_defeated"],
	},
	{
		"stage": "res://levels/level_1/orbit_foundry.tscn",
		"id": "orbit_region_2_crystal",
		"area_key": "orbit_foundry",
		"area_title": "Tower of Gravity III · Pháo Đài Quỹ Đạo",
		"group": "Tower of Gravity",
		"title": "Tower of Gravity III · Pháo Đài Quỹ Đạo",
		"short_label": "Pháo Đài Quỹ Đạo",
		"pos": Vector2(-5.0, 35.0),
		"entry_default": true,
		"infer_flags": ["orbit_zone_2_0", "orbit_zone_2_1", "orbit_zone_2_2", "orbit_zone_2_3", "orbit_boss_defeated"],
	},
	{
		"stage": "res://levels/level_1/orbit_sanctum.tscn",
		"id": "orbit_sanctum_crystal",
		"area_key": "orbit_sanctum",
		"area_title": "Tower of Gravity IV · Tâm Điểm Quỹ Đạo",
		"group": "Tower of Gravity",
		"title": "Tower of Gravity IV · Tâm Điểm Quỹ Đạo",
		"short_label": "Tâm Điểm Quỹ Đạo",
		"pos": Vector2(-3.0, 18.6),
		"entry_default": true,
		"infer_flags": ["orbit_boss_defeated"],
	},
]


static func key_for(stage_path: String, checkpoint_id: String) -> String:
	return "%s::%s" % [stage_path, checkpoint_id]


static func find_entry(stage_path: String, checkpoint_id: String) -> Dictionary:
	for entry in ENTRIES:
		if entry.stage == stage_path and entry.id == checkpoint_id:
			return entry
	return {}


static func area_key_for_stage(stage: Stage) -> String:
	if not is_instance_valid(stage):
		return ""
	var base := stage.scene_file_path.get_file().get_basename()
	if base == "castle":
		return "castle:1" if stage.player.global_position.y >= 5.0 else "castle:0"
	return base


static func display_name(stage_path: String, checkpoint_id: String) -> String:
	var entry := find_entry(stage_path, checkpoint_id)
	if not entry.is_empty():
		return str(entry.title)
	if checkpoint_id in ["b1_start", "f1_start"]:
		return "B1 · Lối vào tầng hầm"
	if checkpoint_id in ["b2_start", "f2_start"]:
		return "B2 · Tầng hầm sâu"
	if checkpoint_id in ["b3_start", "f3_start"]:
		return "B3 · Phòng kẻ canh giữ"
	return "điểm bắt đầu" if checkpoint_id.is_empty() else checkpoint_id.replace("_", " ")


static func record_visited(flags: Dictionary, stage_path: String, checkpoint_id: String) -> bool:
	if stage_path.is_empty() or checkpoint_id.is_empty():
		return false
	if find_entry(stage_path, checkpoint_id).is_empty():
		return false
	var visited: Dictionary = flags.get(VISITED_KEY, {}) if flags.get(VISITED_KEY) is Dictionary else {}
	var key := key_for(stage_path, checkpoint_id)
	if bool(visited.get(key, false)):
		return false
	visited = visited.duplicate(true)
	visited[key] = true
	flags[VISITED_KEY] = visited
	return true


static func record_saved(flags: Dictionary, stage_path: String, checkpoint_id: String) -> bool:
	if stage_path.is_empty() or checkpoint_id.is_empty():
		return false
	var saved: Dictionary = flags.get(SAVED_KEY, {}) if flags.get(SAVED_KEY) is Dictionary else {}
	var key := key_for(stage_path, checkpoint_id)
	if bool(saved.get(key, false)):
		return false
	saved = saved.duplicate(true)
	saved[key] = true
	flags[SAVED_KEY] = saved
	return true


static func is_saved(flags: Dictionary, stage_path: String, checkpoint_id: String, active_stage: String = "", active_id: String = "") -> bool:
	if stage_path.is_empty() or checkpoint_id.is_empty():
		return false
	if active_stage == stage_path and active_id == checkpoint_id:
		return true
	var saved: Variant = flags.get(SAVED_KEY, {})
	return saved is Dictionary and bool(saved.get(key_for(stage_path, checkpoint_id), false))


static func record_stage_visit(flags: Dictionary, stage_path: String, spawn_name: String = "", player_y: float = 0.0) -> bool:
	var changed := false
	if stage_path == "res://levels/level_1/castle.tscn":
		var is_f2 := spawn_name in ["castle_f2_start", "castle_to_next"] or player_y >= 5.0
		changed = record_visited(flags, stage_path, "castle_f2_start" if is_f2 else "castle_start") or changed
		return changed
	if stage_path == "res://levels/level_1/basement_1.tscn" and spawn_name in ["b1_annex_from_b2", "b1_annex_entry"]:
		changed = record_visited(flags, stage_path, "b1_annex_entry") or changed
		return changed
	if stage_path == "res://levels/level_1/basement_2.tscn" and spawn_name in ["b2_annex_from_b3", "b2_annex_entry"]:
		changed = record_visited(flags, stage_path, "b2_annex_entry") or changed
		return changed
	for entry in ENTRIES:
		if entry.stage == stage_path and bool(entry.entry_default):
			changed = record_visited(flags, stage_path, str(entry.id)) or changed
	return changed


static func is_entry_visited(entry: Dictionary, flags: Dictionary, active_stage: String, active_id: String, current_stage_path: String) -> bool:
	var stage_path := str(entry.stage)
	var checkpoint_id := str(entry.id)
	if not ResourceLoader.exists(stage_path):
		return false
	if active_stage == stage_path and active_id == checkpoint_id:
		return true
	if current_stage_path == stage_path and bool(entry.entry_default):
		return true
	var visited: Variant = flags.get(VISITED_KEY, {})
	if visited is Dictionary and bool(visited.get(key_for(stage_path, checkpoint_id), false)):
		return true
	for raw_flag in entry.infer_flags:
		var flag := str(raw_flag)
		if not flags.has(flag):
			continue
		var value: Variant = flags[flag]
		if value is bool:
			if value:
				return true
		elif value is Dictionary:
			if not value.is_empty():
				return true
		elif value != null:
			return true
	return false


static func available_destinations(flags: Dictionary, active_stage: String, active_id: String, current_stage_path: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in ENTRIES:
		if is_entry_visited(entry, flags, active_stage, active_id, current_stage_path):
			result.append(entry)
	return result
